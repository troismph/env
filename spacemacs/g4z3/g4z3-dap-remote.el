;;; g4z3-dap-remote.el --- Attach to remote Python debugpy sessions -*- lexical-binding: t; -*-

;;; Code:

(require 'project)
(require 'subr-x)
(require 'tramp)

(declare-function dap-debug "dap-mode" (debug-args))

(defun g4z3/dap--path-under-p (root path)
  "Return non-nil when PATH is ROOT or under ROOT."
  (let ((root (directory-file-name (expand-file-name root))))
    (or (string= path root)
        (string-prefix-p (concat root "/") path))))

(defun g4z3/dap--port-open-p (host port)
  "Return non-nil if a TCP connection to HOST:PORT succeeds."
  (condition-case nil
      (let ((proc (open-network-stream "g4z3-dap-port-check" nil host port)))
        (delete-process proc)
        t)
    (error nil)))

(defun g4z3/dap--default-remote-context ()
  "Return (USER HOST ROOT) defaults for the current remote buffer.
Return nil when the current buffer is not visiting a Tramp file or when
its Tramp host cannot be parsed."
  (when (and buffer-file-name (file-remote-p buffer-file-name))
    (require 'tramp)
    (let (user host root)
      (with-parsed-tramp-file-name buffer-file-name vec
        (setq user vec-user
              host vec-host))
      (when (and host (not (string-empty-p host)))
        (let* ((project (ignore-errors
                          (project-current nil (file-name-directory buffer-file-name))))
               (project-root (and project (ignore-errors (project-root project))))
               (local-root (and project-root (file-local-name project-root))))
          (setq root
                (if (and local-root (not (string-empty-p local-root)))
                    (directory-file-name local-root)
                  (directory-file-name
                   (file-local-name (file-name-directory buffer-file-name))))))
        (list user host root)))))

(defun g4z3/dap-ensure-tunnel (host port &optional user)
  "Ensure local 127.0.0.1:PORT forwards to remote 127.0.0.1:PORT."
  (let ((ssh-user (or user (user-login-name) "g4z3")))
    (unless (g4z3/dap--port-open-p "127.0.0.1" port)
      (let ((name (format "g4z3-dap-tunnel-%s-%s" host port)))
        (unless (process-live-p (get-process name))
          (let ((proc (start-process
                       name nil "ssh"
                       "-N" "-L"
                       (format "127.0.0.1:%d:127.0.0.1:%d" port port)
                       "-o" "ExitOnForwardFailure=yes"
                       (format "%s@%s" ssh-user host))))
            (set-process-query-on-exit-flag proc nil)))
        (dotimes (_ 40)
          (unless (g4z3/dap--port-open-p "127.0.0.1" port)
            (sleep-for 0.25))))
      (unless (g4z3/dap--port-open-p "127.0.0.1" port)
        (user-error "Could not open SSH tunnel to %s@%s:%s"
                    ssh-user host port)))))

(defun g4z3/dap--read-required (prompt &optional default)
  "Read a non-empty string with PROMPT, optionally offering DEFAULT."
  (let ((value (read-string prompt nil nil default)))
    (when (or (null value) (string-empty-p value))
      (user-error "A value is required"))
    value))

(defun g4z3/dap-remote-attach (&optional host port remote-root user)
  "Attach dap-mode to a remote debugpy server.

When called from a Tramp buffer, host, user, and remote project root
default to values parsed from that buffer.  Otherwise they are prompted
for with no host default.  Start the remote program under its remote
venv first, for example:

  cd /remote/project
  .venv/bin/python -m debugpy --listen 127.0.0.1:5678 \\
      --wait-for-client -m pytest tests/

Then run `M-x g4z3/dap-remote-attach' on the laptop.
Remote source paths under the project root are mapped to Tramp buffers,
so stack frames and breakpoints use the remote files opened through TRAMP."
  (interactive)
  (require 'dap-mode)
  (require 'dap-python nil t)
  (let* ((defaults (g4z3/dap--default-remote-context))
         (default-user (nth 0 defaults))
         (default-host (nth 1 defaults))
         (default-root (nth 2 defaults))
         (host (or host
                   (g4z3/dap--read-required
                    (if default-host
                        (format "Remote SSH host [%s]: " default-host)
                      "Remote SSH host: ")
                    default-host)))
         (user (or user
                   (g4z3/dap--read-required
                    (if default-user
                        (format "Remote SSH user [%s]: " default-user)
                      "Remote SSH user: ")
                    default-user)))
         (port (or port (read-number "Remote debugpy port: " 5678)))
         (remote-root
          (or remote-root
              (g4z3/dap--read-required
               (if default-root
                   (format "Remote project root [%s]: " default-root)
                 "Remote project root: ")
               default-root)))
         (tramp-prefix (format "/ssh:%s@%s:" user host)))
    (g4z3/dap-ensure-tunnel host port user)
    (dap-debug
     (list :type "python"
           :request "attach"
           :name (format "Python Remote Attach (%s@%s:%s)" user host port)
           :connect (list :host "127.0.0.1" :port port)
           :remote-to-local-path-fn
           (lambda (path)
              (if (g4z3/dap--path-under-p remote-root path)
                  (concat tramp-prefix path)
                path))
           :local-to-remote-path-fn
           (lambda (path)
             (if (file-remote-p path)
                 (file-local-name path)
               path))))))

(provide 'g4z3-dap-remote)
;;; g4z3-dap-remote.el ends here
