;;; load-time.el --- time each configuration module  -*- lexical-binding: t -*-

;; Usage, with a staged copy of the configuration (see `stage'):
;;
;;   scripts/emacs-in STAGE --batch -l scripts/load-time.el
;;
;; Prints the milliseconds each module takes to load and the total, then the
;; number of garbage collections.  It runs the modules in the order init.el
;; does, without init.el's package bookkeeping, and without the work that only
;; a server does at start (importing the shell environment).  Compare totals
;; from the same machine, several runs each: the first run after a build is
;; slower, and a few milliseconds is noise.

(require 'package) (package-activate-all)
(advice-add 'eglot-ensure :override #'ignore)
(defvar h-times nil)
(defun h-time (label thunk) (let ((t0 (float-time)) (gc gcs-done)) (funcall thunk) (push (list label (* 1000 (- (float-time) t0)) (- gcs-done gc)) h-times)))
(load (expand-file-name "early-init.el" user-emacs-directory) nil t)
(add-to-list 'load-path (expand-file-name "lib.d" user-emacs-directory))
(add-to-list 'load-path (expand-file-name "init.d" user-emacs-directory))
(h-time "init.el head (package setup, recompile check)" (lambda () (let ((load-file-name nil)) (require 'lib-paths))))
(dolist (m '(init-basic init-terminal init-dired init-theme init-lang init-completion init-org init-latex init-vc init-notes))
  (h-time (symbol-name m) (lambda () (require m))))
(h-time "after-init-hook + startup-hook" (lambda () (run-hooks 'after-init-hook 'emacs-startup-hook)))
(let ((total 0)) (dolist (e (reverse h-times)) (cl-incf total (nth 1 e)) (message "== %-46s %7.1f ms  (gcs %d)" (nth 0 e) (nth 1 e) (nth 2 e))) (message "== total %.1f ms ; features loaded: %d ; %d garbage collections" total (length features) gcs-done))
