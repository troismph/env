#!/usr/bin/env bash
#
# tp_scroll - unified high-resolution TrackPoint scrolling.
#
# Handles two devices:
#
#   1. Lenovo TrackPoint Keyboard II (17ef:60ee / 17ef:60e1)
#      The keyboard firmware turns middle-button + TrackPoint movement into
#      ordinary wheel events.  We use CapsLock as the scroll modifier and
#      turn the TrackPoint motion into REL_WHEEL_HI_RES / REL_HWHEEL_HI_RES.
#
#   2. ThinkPad X1 Nano Gen 1 embedded TPPS/2 Elan TrackPoint
#      The firmware only emits REL_X/REL_Y.  libinput's built-in button
#      scrolling adds a 200 ms delay and a 5-unit motion threshold before
#      scrolling starts.  We grab the TrackPoint and use middle-button +
#      movement directly, so scrolling starts on the first motion event.
#      Middle click is intentionally disabled in this mode.
#
# Usage:
#   sudo tp_scroll
#   sudo MODE=both tp_scroll
#   sudo MODE=internal MODIFIER=middle tp_scroll
#   sudo MODE=external MODIFIER=capslock tp_scroll
#
# Ctrl-C stops it and releases the devices.
set -euo pipefail

EVSIEVE="${EVSIEVE:-/usr/local/bin/evsieve}"
MODE="${MODE:-auto}"             # auto | both | external | internal
MODIFIER="${MODIFIER:-auto}"     # auto | capslock | middle
SCALE_X="${SCALE_X:-1}"
SCALE_Y="${SCALE_Y:-1}"
WATCH="${WATCH:-1}"              # internal mode: switch when external appears
POLL="${POLL:-2}"                # seconds between hotplug checks

KB=""
MOUSE=""
mode=""
modifier=""
child=""
p_internal=""
p_external=""
waiting=0

log() {
    printf 'tp_scroll: %s\n' "$*" >&2
}

# MODE=both runs one internal and one external instance.  They grab different
# devices, so both mappings can be active at the same time.
if [[ "$MODE" == "both" ]]; then
    self=$(readlink -f "$0")
    MODE=internal WATCH=0 "$self" &
    p_internal=$!
    MODE=external WATCH=0 "$self" &
    p_external=$!

    trap 'kill "$p_internal" "$p_external" 2>/dev/null || true; wait "$p_internal" "$p_external" 2>/dev/null || true; exit 0' INT TERM
    wait "$p_internal" "$p_external" 2>/dev/null || true
    exit 0
fi

find_external() {
    local dev props vendor product kb="" mouse=""

    for dev in /dev/input/event*; do
        [[ -c "$dev" ]] || continue

        vendor=$(cat "/sys/class/input/${dev##*/}/device/id/vendor" 2>/dev/null) || continue
        product=$(cat "/sys/class/input/${dev##*/}/device/id/product" 2>/dev/null) || continue

        [[ "$vendor" == "17ef" ]] || continue
        case "$product" in
            60ee|60e1) ;;
            *) continue ;;
        esac

        props=$(udevadm info --query=property --name="$dev" 2>/dev/null) || continue

        if grep -qx 'ID_INPUT_KEYBOARD=1' <<<"$props"; then
            kb="$dev"
        fi
        if grep -qx 'ID_INPUT_MOUSE=1' <<<"$props"; then
            mouse="$dev"
        fi
    done

    [[ -n "$kb" && -n "$mouse" && "$kb" != "$mouse" ]] || return 1
    KB="$kb"
    MOUSE="$mouse"
    return 0
}

find_internal() {
    local dev real name

    # Stable path for the i8042 PS/2 TrackPoint on the X1 Nano.
    dev=/dev/input/by-path/platform-i8042-serio-1-event-mouse
    if [[ -e "$dev" ]]; then
        real=$(readlink -f "$dev")
        name=$(cat "/sys/class/input/${real##*/}/device/name" 2>/dev/null || true)
        if [[ "$name" == *"TrackPoint"* ]]; then
            MOUSE="$dev"
            return 0
        fi
    fi

    # Fallback: find the built-in TPPS/2 device by name.
    for dev in /dev/input/event*; do
        [[ -c "$dev" ]] || continue
        name=$(cat "/sys/class/input/${dev##*/}/device/name" 2>/dev/null || true)
        case "$name" in
            "TPPS/2 "*"TrackPoint")
                MOUSE="$dev"
                return 0
                ;;
        esac
    done

    return 1
}

find_internal_keyboard() {
    local dev name

    dev=/dev/input/by-path/platform-i8042-serio-0-event-kbd
    if [[ -e "$dev" ]]; then
        KB="$dev"
        return 0
    fi

    for dev in /dev/input/event*; do
        [[ -c "$dev" ]] || continue
        name=$(cat "/sys/class/input/${dev##*/}/device/name" 2>/dev/null || true)
        if [[ "$name" == "AT Translated Set 2 keyboard" ]]; then
            KB="$dev"
            return 0
        fi
    done

    return 1
}

resolve_devices() {
    KB=""
    MOUSE=""

    case "$MODE" in
        auto)
            if find_external; then
                mode=external
                return 0
            fi
            if find_internal; then
                mode=internal
                return 0
            fi
            return 1
            ;;
        external)
            find_external || return 1
            mode=external
            return 0
            ;;
        internal|x1nano)
            find_internal || return 1
            mode=internal
            return 0
            ;;
        *)
            log "invalid MODE='$MODE' (expected auto, external, or internal)"
            return 2
            ;;
    esac
}

resolve_modifier() {
    case "$MODIFIER" in
        auto)
            if [[ "$mode" == "external" ]]; then
                modifier=capslock
            else
                modifier=middle
            fi
            ;;
        capslock|middle)
            modifier="$MODIFIER"
            ;;
        *)
            log "invalid MODIFIER='$MODIFIER' (expected auto, capslock, or middle)"
            return 1
            ;;
    esac

    if [[ "$mode" == "external" && "$modifier" == "middle" ]]; then
        log "external TrackPoint already scrolls in firmware; using CapsLock"
        modifier=capslock
    fi

    if [[ "$mode" == "internal" && "$modifier" == "capslock" ]]; then
        find_internal_keyboard || {
            log "internal keyboard not found; cannot use CapsLock mode"
            return 1
        }
    fi

    return 0
}

build_args() {
    args=()

    # In internal middle-button mode the keyboard is not touched at all.
    if [[ -n "$KB" ]]; then
        args+=(--input "$KB" domain=kb grab persist=exit)
    fi
    args+=(--input "$MOUSE" domain=mouse grab persist=exit)

    if [[ "$modifier" == "capslock" ]]; then
        args+=(
            --hook "key:capslock:1@kb" toggle=scroll-x:2 toggle=scroll-y:2
            --hook "key:capslock:0@kb" toggle=scroll-x:1 toggle=scroll-y:1
            --block "key:capslock@kb"
        )
    else
        args+=(
            --hook "btn:middle:1@mouse" toggle=scroll-x:2 toggle=scroll-y:2
            --hook "btn:middle:0@mouse" toggle=scroll-x:1 toggle=scroll-y:1
            --block "btn:middle@mouse"
        )
    fi

    args+=(
        --toggle rel:x@mouse @normal @scroll id=scroll-x
        --toggle rel:y@mouse @normal @scroll id=scroll-y

        # Preserve a real hardware wheel, if the device has one.
        --map rel:wheel@mouse rel:wheel_hi_res:120x@mouse
        --map rel:hwheel@mouse rel:hwheel_hi_res:120x@mouse

        # 120 hi-res units == one traditional wheel notch.
        --map rel:x@scroll "rel:hwheel_hi_res:${SCALE_X:-1}x@mouse"
        --map rel:y@scroll "rel:wheel_hi_res:-${SCALE_Y:-1}x@mouse"
    )

    if [[ -n "$KB" ]]; then
        args+=(--output @kb name=Virtual-Keyboard)
    fi
    args+=(--output name=Virtual-TrackPoint)
}

stop_child() {
    if [[ -n "$child" ]] && kill -0 "$child" 2>/dev/null; then
        kill "$child" 2>/dev/null || true
        wait "$child" 2>/dev/null || true
    fi
    child=""
}

trap 'stop_child; exit 0' INT TERM

if [[ "${DRY_RUN:-0}" == "1" ]]; then
    resolve_devices || { log "no supported TrackPoint found"; exit 1; }
    resolve_modifier || exit 1
    build_args
    printf '%q ' "$EVSIEVE" "${args[@]}"
    printf '\n'
    exit 0
fi

while true; do
    if ! resolve_devices; then
        if [[ "$waiting" == "0" ]]; then
            log "waiting for a supported TrackPoint..."
            waiting=1
        fi
        sleep 1
        continue
    fi
    waiting=0

    if ! resolve_modifier; then
        sleep 1
        continue
    fi

    build_args
    log "using $mode ($modifier): KB=${KB:-none} MOUSE=$MOUSE"

    "$EVSIEVE" "${args[@]}" &
    child=$!

    # While internal mode is active, switch to the external keyboard if it
    # appears.  If the external keyboard disappears, evsieve exits
    # (persist=exit) and the outer loop falls back to the internal device.
    while kill -0 "$child" 2>/dev/null; do
        sleep "$POLL"
        if [[ "$WATCH" == "1" && "$MODE" == "auto" && "$mode" == "internal" ]]; then
            if find_external; then
                log "external TrackPoint appeared; switching"
                stop_child
                break
            fi
        fi
    done

    if [[ -n "$child" ]]; then
        wait "$child" 2>/dev/null || true
        child=""
    fi
    sleep 1
done
