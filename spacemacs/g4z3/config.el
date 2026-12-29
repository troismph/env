;; g4z3's custom configs

;; always show line numbers
(setq dotspacemacs-line-numbers t)
;; yank will replace marked region, and C-d will delete region
(delete-selection-mode 1)
;; scratch default lisp mode
(setq dotspacemacs-scratch-mode 'lisp-mode)
;; (setq dotspacemacs-scratch-buffer-unkillable 1)

;; tramp config to be compatible with defautl ssh config
(with-eval-after-load 'tramp
  (setq tramp-default-method "ssh")
  (setq tramp-ssh-controlmaster-options
        "-o ControlMaster=auto -o ControlPath='~/.ssh/sockets/tramp-%%r@%%h:%%p' -o ControlPersist=3600")
  )

;; Python and C++ use lsp-mode (see dotspacemacs); do not auto-start eglot
;; from major-mode hooks, or it will run alongside lsp-mode if eglot is loaded.

(add-hook 'c++-mode-hook 'google-set-c-style)

(defun dap-debug-current-pytest ()
  "Debug the pytest test at point (auto-detected)."
  (interactive)
  (let ((test-name (python-info-current-defun))
        (file (buffer-file-name)))
    (message "Debugging pytest test: %s::%s" file test-name)
    (if (and test-name file)
        (dap-debug (list :type "python"
                         :args `("-v" "--capture=no" ,(format "%s::%s" file test-name))
                         :module "pytest"
                         :request "launch"
                         :name (format "Pytest: %s" test-name)))
      (error "Not inside a pytest test function!"))))

;; completely disable emacs' own version control
(setq vc-handled-backends nil)

;; org config
(with-eval-after-load 'org
  (setq org-directory "~/Documents/notes")
  (setq org-log-into-drawer t)
  (setq org-hide-drawer-startup t)
  (defun capture-report-date-file (path)
    (let ((name (read-string "Name: ")))
      (expand-file-name (format "%s-%s.org"
                                name
                                (format-time-string "%Y-%m-%d"))
                        path)))

  (setq org-capture-templates
        '(("c" "g4z3's default capture template" entry
           (file "~/Documents/org/capture.org")
           (file "~/Documents/org/templates/template.capture.org"))
          ("m" "memo" entry
           (file (lambda () (capture-report-date-file  "~/Documents/org/memos")))
           (file "~/Documents/org/templates/template.capture.org"))
          ("a" "alphaith" entry
           (file (lambda () (capture-report-date-file  "~/Documents/org/alphaith/memos")))
           (file "~/Documents/org/templates/template.capture.org"))
          )
        )

  (setq org-icalendar-timezone "Asia/Shanghai")
  (setq org-log-done 'time)
  (setq org-todo-keywords
        '((sequence "TODO(t@/!)" "PROGRESS(p@/!)" "BLOCKED(b@/!)" "|" "DONE(d@/!)" "CANCELED(c@/!)")))

  (setq org-outline-path-complete-in-steps nil)
  (setq org-lowest-priority 68)
  (setq org-startup-truncated nil)
  (defun g4z3/org-refile-candidates ()
    "Return a list of all .org files in ~/org and its subdirectories."
    (directory-files-recursively "~/Documents/notes" "\\.org\\'"))
  (setq org-refile-targets
        '((org-agenda-files :maxlevel . 3)
          (nil :maxlevel . 3)
          (g4z3/org-refile-candidates :maxlevel . 3)))
  ;; (setq org-refile-targets '((org-agenda-files :maxlevel . 3)))

  (defun org-agenda-contemplations()
    (interactive)
    (org-tags-view nil "+DEADLINE=\"\"+SCHEDULED=\"\"/!")
    )
  (defun org-agenda-now()
    (interactive)
    (org-agenda-list)
    )
  (setq org-agenda-prefix-format
        '((agenda . " %i %-12:c%?-12t% s%b") ;; Include breadcrumbs in the agenda view
          (todo   . " %i %-12:c %b")          ;; Include breadcrumbs in the todo view
          (tags   . " %i %-12:c %b")
          (search . " %i %-12:c %b")))
  (setq org-src-window-setup (quote other-window))
  (setq g4z3-org-refile-exclude '("journal.org"))
  (setq g4z3-org-refile-exclude-regex "journal")
  (defun g4z3-org-refile-filter(s)
    (and (string-match "^[^#]*\.org$" s) (not (string-match g4z3-org-refile-exclude-regex s)))
    )
  (setq org-agenda-files "~/Documents/notes/agenda_files")

  (defun org-agenda-contemplations()
    (interactive)
    (org-tags-view nil "+DEADLINE=\"\"+SCHEDULED=\"\"/!")
    )
  (defun org-agenda-now()
    (interactive)
    (org-agenda-list)
    )
  (setq org-agenda-prefix-format
        '((agenda . " %i %-12:c%?-12t% s%b") ;; Include breadcrumbs in the agenda view
          (todo   . " %i %-12:c %b")          ;; Include breadcrumbs in the todo view
          (tags   . " %i %-12:c %b")
          (search . " %i %-12:c %b")))
  (setq org-src-window-setup (quote other-window))
  (setq g4z3-org-refile-exclude '("journal.org"))
  (setq g4z3-org-refile-exclude-regex "journal")
  (defun g4z3-org-refile-filter(s)
    (and (string-match "^[^#]*\.org$" s) (not (string-match g4z3-org-refile-exclude-regex s)))
    )
  (defun g4z3-expand-path-by-project (p)
    (let ((prj-root (projectile-project-root)))
      (expand-file-name p prj-root)
      )
    )
  (defun g4z3-org-refile-targets ()
    (seq-filter 'g4z3-org-refile-filter
                (mapcar 'g4z3-expand-path-by-project (projectile-current-project-files)))
    )

  (setq org-refile-use-outline-path 'file) ;; Include filenames in the refile path

  ;; export org with priority cookies
  (setq org-export-with-priority 1)

  ;; latex preview scale
  (setq org-format-latex-options (plist-put org-format-latex-options :scale 1.5))

  ;; babel settings
  ;; org-babel-load-languages’s value is ((emacs-lisp . t))
  (org-babel-do-load-languages
   'org-babel-load-languages
   '(
     (emacs-lisp . t)
     (python . t)
     (dot . t)
     ))

  ;; custom command to insert time stamp with seconds
  (defun org-insert-long-timestamp ()
    "Insert the current timestamp with seconds in Org mode."
    (interactive)
    (let ((current-time (format-time-string "[%Y-%m-%d %a %H:%M:%S]")))
      (insert current-time))
    )

  ;; latex preview scale
  (setq org-format-latex-options
        (plist-put org-format-latex-options :scale 2.0))

  ;; convenience in chat
  (defun g4z3/org-insert-heading-with-timestamp ()
    "Insert a new Org heading followed by a long (inactive) timestamp."
    (interactive)
    (org-insert-heading)
    (org-insert-long-timestamp))

  (global-set-key (kbd "C-c g c") #'g4z3/org-insert-heading-with-timestamp)

  (add-hook 'org-mode-hook
            (lambda ()
              (setq-local fill-column 120)   ; or use setq-local
              (visual-line-mode 1)
              (visual-fill-column-mode 1)))
  )

;; auto remove trailing whitespaces on saving
(add-hook 'before-save-hook 'delete-trailing-whitespace)

;; treemacs: fixed window width. DAP mode sometimes changes treemacs window width
(with-eval-after-load 'treemacs
  (setq treemacs-lock-width t)
  )

(with-eval-after-load 'dap-hydra
  ;; defhydra+ reads the original hydra at macro-expansion time.
  ;; Defer expansion as well as evaluation until dap-hydra is loaded.
  (eval '(defhydra+ dap-hydra (:color pink :hint nil :foreign-keys run)
           ("sr" dap-ui-repl "repl" :exit (dap-hydra/nil)))))

;; copilot settings
;; (with-eval-after-load 'company
;;   ;; disable inline previews
;;   (delq 'company-preview-if-just-one-frontend company-frontends))
;; (with-eval-after-load 'copilot
;;   (define-key copilot-completion-map (kbd "<tab>") 'copilot-accept-completion)
;;   (define-key copilot-completion-map (kbd "TAB") 'copilot-accept-completion)
;;   (define-key copilot-completion-map (kbd "C-TAB") 'copilot-accept-completion-by-word)
;;   (define-key copilot-completion-map (kbd "C-<tab>") 'copilot-accept-completion-by-word))
;; ;; default copilot-enable-predicates includes evil-insert-state-p which does not work when i am not in evil mode
;; ;; so i disable it and only enable copilot--buffer-changed

;; ;; copilot needs proxy on server idc-server66, so set proxy by host name
;; ;; (defun hostname-based-config ()
;; ;;   (cond ((string= (system-name) "idc-server66") (setq copilot-network-proxy '(:host "127.0.0.1" :port 17890))))
;; ;;   )
;; ;; (hostname-based-config)
;; (setq copilot-enable-predicates '(copilot--buffer-changed))
;; (setq copilot-idle-delay 1)
;; ;; (add-hook 'prog-mode-hook 'copilot-mode)

;; custom functions
(defun my-print-lsp-workspace-root ()
  "Print the root directory of the current lsp workspace."
  (interactive)
  (message "LSP Workspace Root: %s" (lsp-workspace-root)))

(setq user-mail-address "ph@alphaith.com")

;; gnus mail config
;; Get email, and store in nnml
(with-eval-after-load 'gnus
  (setq gnus-secondary-select-methods
        '(
          (nnimap "feishu"
                  (nnimap-address
                   "imap.feishu.cn")
                  (nnimap-server-port 993)
                  (nnimap-stream ssl))
          ))

  ;; Send email via Gmail:
  (setq message-send-mail-function 'smtpmail-send-it
        smtpmail-default-smtp-server "smtp.feishu.cn")

  ;; Store email in ~/gmail directory
  (setq nnml-directory "~/Documents/mail/alphaith")
  (setq message-directory "~/Documents/mail/alphaith")
  )

;; it's said this improve performance over tramp
;; ref https://sideshowcoder.com/2017/10/24/projectile-and-tramp/
(with-eval-after-load 'projectile
  (defun g4z3/projectile-on-local (original &rest arguments)
    "This should disable projectile when visiting a remote file"
    (unless (seq-some (lambda (path)
                        (and (stringp path) (file-remote-p path)))
                      (list (buffer-file-name)
                            list-buffers-directory
                            default-directory
                            (bound-and-true-p dired-directory)))
      (apply original arguments)))
  (advice-add 'projectile-on :around #'g4z3/projectile-on-local)
  (setq projectile-mode-line "Projectile")
  )
;; pytest command flags
(with-eval-after-load 'pytest
  (setq pytest-cmd-flags "-x -s -v")
  )

(push "~/src/env/spacemacs/g4z3" load-path)
(require 'thing-edit)
(autoload 'g4z3/dap-remote-attach "g4z3-dap-remote"
  "Attach dap-mode to a remote debugpy server over SSH." t)

;; navigation key bindings
(global-set-key (kbd "C-S-p") 'scroll-down-line)
(global-set-key (kbd "C-S-n") 'scroll-up-line)
(setq scroll-preserve-screen-position nil)
(global-set-key (kbd "C-x o") 'ace-window)
(global-set-key (kbd "M-S-<up>") 'move-text-up)
(global-set-key (kbd "M-S-<down>") 'move-text-down)
(global-set-key [remap move-beginning-of-line] #'crux-move-beginning-of-line)
(global-set-key (kbd "C-+") 'spacemacs/scale-up-font)
(global-set-key (kbd "C--") 'spacemacs/scale-down-font)
(global-set-key (kbd "M-k") 'thing-cut-symbol)
(global-set-key (kbd "M-s") 'thing-copy-symbol)
(global-set-key (kbd "M-y") 'thing-replace-symbol)
(global-set-key (kbd "C-s-n") 'origami-recursively-toggle-node)

;; start server if there's no such
(require 'server)
(when (eq (server-running-p) nil)
  (server-start))

;; host specific config
(load (locate-user-emacs-file "~/.emacs.d/private/g4z3/local.el") t)

;; imenu-list position control
(setq imenu-list-position 'left)

;; keep buffers when clients exit
;; (setq server-kill-new-buffers nil)

;; magit config
;; Respect each repository's submodule ignore settings.
(with-eval-after-load 'magit-status
  (put 'magit-status-mode 'magit-diff-default-arguments
       '("--no-ext-diff")))

(with-eval-after-load 'magit
  (magit-add-section-hook 'magit-status-sections-hook
                          'magit-insert-modules
                          'magit-insert-unpulled-from-pushremote)
  (setq magit-repolist-columns
        '(("Name" 25 magit-repolist-column-ident nil)
          ("Version" 25 magit-repolist-column-version nil)
          ("Status" 3 magit-repolist-column-flags nil) ; 显示所有状态
          ("B<U" 3 magit-repolist-column-unpulled-from-upstream ((:right-align t)))
          ("B>U" 3 magit-repolist-column-unpushed-to-upstream ((:right-align t)))
          ("Path" 99 magit-repolist-column-path nil)))

  (setq magit-diff-highlight-hunk-body nil)
  )

;; mail reader
;; Preserve long paragraphs when rendering plain-text mail.
(setq gnus-treat-fill-long-lines nil
      gnus-treat-fill-article nil)

;; Preserve long paragraphs when rendering HTML.
(setq shr-fill-text nil)

;; Wrap visually in Minimail's message buffers.
(with-eval-after-load 'minimail
  (add-hook 'minimail-message-mode-hook
            (lambda ()
              (setq-local visual-fill-column-width 100
                          visual-fill-column-center-text t)
              (visual-line-mode 1)
              (visual-fill-column-mode 1)))
  )

;; window title for different daemons
(setq frame-title-format
      (format "emacs_%s"
              (let ((name (daemonp)))
                (if (stringp name) name "default"))))

;; 禁用所有中键点击行为（粘贴 primary selection）
(global-set-key [mouse-2] #'ignore)

;; 如果你还想阻止 mouse-2 在 key-translation-map 里的任何转换
(define-key key-translation-map [mouse-2] #'ignore)

;; avoid (possible) white space when maximized
(setq frame-resize-pixelwise t)
