;;; packages.el --- g4z3 layer packages file for Spacemacs.
;;
;; Copyright (c) 2012-2023 Sylvain Benner & Contributors
;;
;; Author: ph <ph@ph-work>
;; URL: https://github.com/syl20bnr/spacemacs
;;
;; This file is not part of GNU Emacs.
;;
;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; See the Spacemacs documentation and FAQs for instructions on how to implement
;; a new layer:
;;
;;   SPC h SPC layers RET
;;
;;
;; Briefly, each package to be installed or configured by this layer should be
;; added to `g4z3-packages'. Then, for each package PACKAGE:
;;
;; - If PACKAGE is not referenced by any other Spacemacs layer, define a
;;   function `g4z3/init-PACKAGE' to load and initialize the package.

;; - Otherwise, PACKAGE is already referenced by another Spacemacs layer, so
;;   define the functions `g4z3/pre-init-PACKAGE' and/or
;;   `g4z3/post-init-PACKAGE' to customize the package as it is loaded.

;;; Code:

(defconst g4z3-packages
  '(
    (org :location elpa :min-version "9.8" :step pre)
    pyim
    pyim-basedict
    ;; copilot
    ;; copilot-chat
    git-auto-commit-mode
    move-text
    crux
    sqlite3
    ag
    org-mime
    texfrag
    chatu
    org-download
    ;; treesit-fold
    ;; undo-tree
    gptel
    elysium
    org-remark
    ;; org-special-block-extras
    vterm  ;; required by ai-code
    eat    ;; required by ai-code
    (ai-code
     :location local)
    difftastic
    (magit-difftastic
     :location local)
    ultra-scroll
    helm-gtags
    agent-shell
    agent-shell-math-renderer
    with-venv
    python-docstring
    lazy-ruff
    minimail
    async  ;; required by agent-via-email
    (agent-via-email
     :location local)
    )
  "The list of Lisp packages required by the g4z3 layer.

Each entry is either:

1. A symbol, which is interpreted as a package to be installed, or

2. A list of the form (PACKAGE KEYS...), where PACKAGE is the
    name of the package to be installed or loaded, and KEYS are
    any number of keyword-value-pairs.

    The following keys are accepted:

    - :excluded (t or nil): Prevent the package from being loaded
      if value is non-nil

    - :location: Specify a custom installation location.
      The following values are legal:

      - The symbol `elpa' (default) means PACKAGE will be
        installed using the Emacs package manager.

      - The symbol `local' directs Spacemacs to load the file at
        `./local/PACKAGE/PACKAGE.el'

      - A list beginning with the symbol `recipe' is a melpa
        recipe.  See: https://github.com/milkypostman/melpa#recipe-format")

;; (defun g4z3/init-quelpa ()
;;   (use-package quelpa
;;     :ensure t)
;;   )

;; (defun g4z3/init-quelpa-use-package ()
;;   (use-package quelpa-use-package
;;     :ensure t)
;;   )

(defun g4z3/init-pyim ()
  ;; pyim settings
  (use-package pyim
    :config
    (setq default-input-method "pyim")
    ;; 显示5个候选词。
    (setq pyim-page-length 5)
    (require 'pyim-basedict)
    (pyim-basedict-enable)
    (pyim-default-scheme 'quanpin)
    ;; no fuzzy pinyin
    (setq pyim-pinyin-fuzzy-alist nil)
    ;; 半角标点符号
    (setq-default pyim-punctuation-translate-p '(no))
    ;; 设定默认输入法和切换热键
    ;; C-\\ already set to toggle-input-method by spacemacs
    ;; (global-set-key (kbd "C-\\") 'toggle-input-method)
    )
  )

(defun g4z3/init-pyim-basedict ()
  (use-package pyim-basedict
    :config
    (pyim-basedict-enable)
    )
  )

(defun g4z3/init-copilot ()
  (use-package copilot
    :config
    (with-eval-after-load 'company
      ;; disable inline previews
      (delq 'company-preview-if-just-one-frontend company-frontends))
    (with-eval-after-load 'copilot
      (define-key copilot-completion-map (kbd "<tab>") 'copilot-accept-completion)
      (define-key copilot-completion-map (kbd "TAB") 'copilot-accept-completion)
      (define-key copilot-completion-map (kbd "C-TAB") 'copilot-accept-completion-by-word)
      (define-key copilot-completion-map (kbd "C-<tab>") 'copilot-accept-completion-by-word))
    ;; default copilot-enable-predicates includes evil-insert-state-p which does not work when i am not in evil mode
    ;; so i disable it and only enable copilot--buffer-changed
    ;; copilot needs proxy on server idc-server66, so set proxy by host name
    (defun hostname-based-config ()
      (cond ((string= (system-name) "idc-server66") (setq copilot-network-proxy '(:host "10.10.10.101" :port 7890))))
      )
    (hostname-based-config)
    (setq copilot-enable-predicates '(copilot--buffer-changed))
    (setq copilot-idle-delay 1)
    (add-hook 'prog-mode-hook 'copilot-mode)
    (add-hook 'prog-mode-hook #'copilot-nes-mode)
    )
  )

(defun g4z3/init-copilot-chat ()
  (use-package copilot-chat)
  )

(defun g4z3/init-git-auto-commit-mode ()
  (use-package git-auto-commit-mode)
  )

(defun g4z3/init-move-text ()
  (use-package move-text)
  )

(defun g4z3/init-crux ()
  (use-package crux)
  )

(defun g4z3/init-sqlite3 ()
  (use-package sqlite3)
  )

(defun g4z3/init-ag ()
  (use-package ag)
  )

(defun g4z3/init-org ()
  ;; Load the activated ELPA Org before ordinary package configuration.
  (require 'org))

(defun g4z3/init-org-mime ()
  (use-package org-mime)
  )

(defun g4z3/init-texfrag ()
  ;; the following line setting variable is required
  ;; to fix a bug in auctex
  (setq TeX-active-tempdir "/tmp/texfrag")
  (use-package texfrag)
  )

;; (defun g4z3/init-undo-tree ()
;;   (use-package undo-tree)
;;   )

;; (defun g4z3/init-treesit-fold ()
;;   (use-package treesit-fold)
;;   )

(defun g4z3/init-gptel ()
  (use-package gptel
    :config
    (setq gptel-model   'deepseek-reasoner
          gptel-backend (gptel-make-deepseek "DeepSeek"
                          :stream t
                          :key "sk-d4a394fdb2ee4b8cb93a02968e8c95b4"))
    )
  ;; (gptel-make-deepseek "DeepSeek"       ;Any name you want
  ;;   :stream t                           ;for streaming responses
  ;;   :key "sk-d4a394fdb2ee4b8cb93a02968e8c95b4")
  ;; )
  )


(defun g4z3/init-elysium ()
  (use-package elysium
    :custom
    ;; Below are the default values
    (elysium-window-size 0.2) ; The elysium buffer will be 1/3 your screen
    (elysium-window-style 'vertical)) ; Can be customized to horizontal
  )

(defun g4z3/init-chatu ()
  (use-package chatu
    :hook ((org-mode markdown-mode) . chatu-mode)
    :commands (chatu-add

               chatu-open)
    :custom ((chatu-input-dir "./draws")
             (chatu-output-dir "./draws_out"))
    )
  )

(defun g4z3/init-org-download ()
  (use-package org-download)
  )

(defun g4z3/init-org-remark ()
  (use-package org-remark)
  ;; (add-hook 'org-mode-hook 'org-remark-mode)
  )

;; (defun g4z3/init-org-special-block-extras ()
;;   (use-package org-special-block-extras))

(defun g4z3/init-vterm ()
  (use-package vterm
    :defer t)
  )

(defun g4z3/init-eat ()
  (use-package eat
    :ensure t)
  )

(defun g4z3/init-ai-code ()
  (use-package ai-code
    :ensure nil
    :load-path "~/src/env/spacemacs/g4z3/ai-code-interface.el"
    :config
    (ai-code-set-backend 'agent-shell)
    (global-set-key (kbd "C-c a") #'ai-code-menu)
    (setq ai-code-menu-layout 'two-columns)
    (setq ai-code-auto-test-type 'ask-me)
    (global-auto-revert-mode 1)
    (with-eval-after-load 'magit
      (ai-code-magit-setup-transients))
    )
  )

(defun g4z3/init-difftastic ()
  (use-package difftastic)
  )

(defun g4z3/init-magit-difftastic ()
  (require 'difftastic)
  (use-package magit-difftastic
    :load-path "~/src/env/spacemacs/g4z3/magit-difftastic"
    ;; :defer t
    :after magit
    :config
    (magit-difftastic-mode 1)
    (setq magit-difftastic-display "side-by-side-show-both")
    )
  )

(defun g4z3/init-ultra-scroll ()
  (use-package ultra-scroll
    ;; :vc (:url "https://github.com/jdtsmith/ultra-scroll") ; if desired (emacs>=v30)
    :init
    (setq scroll-conservatively 3 ; or whatever value you prefer, since v0.4
          scroll-margin 0)        ; important: scroll-margin>0 not yet supported
    :config
    (ultra-scroll-mode 1))
  )

(defun g4z3/init-helm-gtags ()
  (use-package helm-gtags)
  )

(defun g4z3/init-agent-shell ()
  (use-package agent-shell
    :init
    ;; Agent-shell bytecode can expand Compat's `with-work-buffer' macro.
    ;; Load its runtime helpers explicitly on Emacs 29/30, even when an
    ;; older Compat feature was already loaded during Spacemacs startup.
    (when (< emacs-major-version 31)
      (require 'compat-31))
    :config
    (setq agent-shell-openai-codex-environment
          (agent-shell-make-environment-variables
           :load-env "~/.proxy_env"
           ))
    (setq agent-shell-session-restore-verbosity "last")
    ;; (setq agent-shell-openai-codex-environment
    ;;       (list
    ;;        "HTTPS_PROXY=http://10.10.10.101:7890"
    ;;        "HTTP_PROXY=http://10.10.10.101:7890"
    ;;        "NO_PROXY=localhost,127.0.0.1,::1,.intra.pqi-inc.com,.intra.alphaith.com,10.0.0.0/8,192.168.0.0/16"
    ;;        )
    ;;       )
    ;; (setq agent-shell-github-environment
    ;;       (list
    ;;        "HTTPS_PROXY=http://10.10.10.101:7890"
    ;;        "HTTP_PROXY=http://10.10.10.101:7890"
    ;;        "NO_PROXY=localhost,127.0.0.1,::1,.intra.pqi-inc.com,.intra.alphaith.com,10.0.0.0/8,192.168.0.0/16"
    ;;        )
    ;;       )
    )
  )

(defun g4z3/init-agent-shell-math-renderer ()
  (use-package agent-shell-math-renderer
    :if (and (fboundp 'agent-shell-prompt-ranges)
             (fboundp 'agent-shell-markdown-rerender-table)
             (fboundp 'agent-shell-markdown-table-at))
    :hook (agent-shell-mode . agent-shell-math-renderer-mode)
    ;; 可选：切换主题或字体时，让公式颜色/大小自动刷新
    :config
    (add-hook 'enable-theme-functions
              #'agent-shell-math-renderer-on-appearance-change)
    (add-hook 'after-setting-font-hook
              #'agent-shell-math-renderer-on-appearance-change)
    )
  )

(defun g4z3/init-with-venv ()
  (use-package with-venv)
  (with-eval-after-load 'dap-python
    (defun dap-python--pyenv-executable-find (command)
      (with-venv (executable-find "python")))  ;; fix dap-python's buggy method to locate python binary
    )
  )

(defun g4z3/init-python-docstring ()
  (use-package python-docstring)
  )

(defun g4z3/init-lazy-ruff ()
  (use-package lazy-ruff
    :commands (lazy-ruff-mode lazy-ruff-global-mode)
    ;; Format/fix the region, Python Org source block, or Python buffer.
    ;; Ruff must be available on PATH; enable lazy-ruff-mode for save hooks.
    :bind (("C-c f" . lazy-ruff-lint-format-dwim))))

(defun g4z3/init-minimail ()
  (use-package minimail
    :demand t)
  )

(defun g4z3/post-init-async ()
  (use-package async
    :ensure t
    :demand t)
  )

(defun g4z3/init-agent-via-email ()
  ;; agent-via-email requires a recent `transient' (newer than the one
  ;; bundled with Emacs) because minimail depends on it; make sure it is
  ;; loaded before minimail/agent-via-email-minimail pull it in.
  (require 'transient)
  (use-package agent-via-email
    :ensure nil
    :demand t
    :load-path "~/src/troismph/agent-via-email"
    :after (async minimail)
    :config
    (require 'agent-via-email-message)
    (require 'agent-via-email-minimail))
  )
