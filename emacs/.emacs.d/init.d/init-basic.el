;;-*- lexical-binding: t; -*-

;; Ensure environment variables inside Emacs look the same as in the shell.
;; A GUI or daemon Emacs inherits launchd's or systemd's environment instead
;; of the login shell's.  One started from a terminal already has the right
;; environment, and spawning a shell there only costs startup time.
(use-package exec-path-from-shell
  :ensure t
  :if (or (memq window-system '(mac ns x pgtk)) (daemonp))
  :config
  (add-to-list 'exec-path-from-shell-variables "TEXMFHOME")
  (exec-path-from-shell-initialize))

;; Delete the selected/highlighted text as soon as the user types something.
(use-package delsel
  :ensure nil
  :hook (after-init . delete-selection-mode))

;; Always end a file with a newline, and revert buffers when the file on disk
;; changes underneath them.
(use-package emacs
  :custom
  (require-final-newline t)
  :config
  (global-auto-revert-mode 1)
  (setq auto-revert-verbose t)
  ;; AUCTeX reverts the PDF itself when a compilation finishes, so Auto
  ;; Revert reverting it as well is a second revert of the same buffer.
  (setq global-auto-revert-ignore-modes '(pdf-view-mode)))

;; Scrolling.  By default point leaving the window recentres it, which throws
;; away the lines I was reading; above 100 `scroll-conservatively' never
;; recentres and Emacs scrolls just far enough instead.
(use-package emacs
  :custom
  (scroll-conservatively 101)
  (scroll-margin 3)
  (scroll-preserve-screen-position 1)
  ;; Redisplay may use stale font-lock while input is pending; both are
  ;; about scrolling long files, and neither changes what is displayed once
  ;; typing stops.
  (fast-but-imprecise-scrolling t)
  (redisplay-skip-fontification-on-input t))

;; Faces travel with killed text, so a yank from an Org or Markdown buffer
;; can arrive in a code buffer still wearing the source buffer's colours.
(use-package emacs
  :config
  (add-to-list 'yank-excluded-properties 'face))

;; Minified JavaScript, SQL dumps and large JSON have lines long enough to
;; make redisplay crawl.  `so-long' detects them and turns the expensive
;; minor modes off; keeping `font-lock-mode' out of that list leaves
;; syntax highlighting, which is the part worth the cost.
(use-package so-long
  :ensure nil
  :config
  (setq so-long-minor-modes (delq 'font-lock-mode so-long-minor-modes))
  (global-so-long-mode 1))

;; Restore point when reopening files.
(use-package saveplace
  :ensure nil
  :config
  (save-place-mode 1))

;; Include recently visited files in commands such as `consult-buffer'.
(use-package recentf
  :ensure nil
  :custom
  (recentf-max-saved-items 200)
  (remote-file-name-access-timeout 5)
  :config
  (recentf-mode 1))

;; Undo and redo changes to window layouts.
(use-package winner
  :ensure nil
  :bind (("C-c w u" . winner-undo)
         ("C-c w r" . winner-redo))
  :init
  (winner-mode 1))

;; Continue supported command families with short repeat keys.
(use-package repeat
  :ensure nil
  :config
  (repeat-mode 1))

;; Easily move the current line up or down.
(defun ms/move-line-up ()
  "Move up the current line."
  (interactive)
  ;; `transpose-lines' on the first line swaps it with the second, which
  ;; moves the line down -- the opposite of what was asked for.
  (when (> (line-number-at-pos) 1)
    (transpose-lines 1)
    (forward-line -2)
    (indent-according-to-mode)))

(defun ms/move-line-down ()
  "Move down the current line."
  (interactive)
  ;; On the last line `transpose-lines' has nothing to swap with, so it
  ;; appends a newline instead: the line stays where it is and the buffer
  ;; grows a blank one.  `count-lines' is the right measure here --
  ;; `line-number-at-pos' at `point-max' counts the empty line after a
  ;; trailing newline and would let the last real line through.
  (when (< (line-number-at-pos) (count-lines (point-min) (point-max)))
    (forward-line 1)
    (transpose-lines 1)
    (forward-line -1)
    (indent-according-to-mode)))

(global-set-key (kbd "M-<down>") #'ms/move-line-down)
(global-set-key (kbd "M-<up>") #'ms/move-line-up)

(defun ms/toggle-line-number-type ()
  "Toggle absolute and relative line numbering type."
  (interactive)
  (if (eq display-line-numbers 'relative)
      (setq display-line-numbers t)
    (setq display-line-numbers 'relative)))

;; `ctl-x-x-map' is where Emacs already keeps its buffer toggles -- C-x x t
;; for truncated lines, C-x x v for variable pitch, C-x x f to refresh font
;; lock -- so these two join that family instead of claiming two more
;; top-level keys.
(keymap-set ctl-x-x-map "b" #'mode-line-other-buffer)
(keymap-set ctl-x-x-map "l" #'ms/toggle-line-number-type)

;; MacOS specific settings
(use-package emacs
  :if (eq system-type 'darwin)
  :config
  (setq ns-command-modifier 'super
        ns-alternate-modifier 'meta
        ns-right-alternate-modifier 'none
        ns-pop-up-frames nil) ; reuse existing frames whenever possible
)

;; Loading these on first use costs 0.1 to 0.3 s: the first note of a session,
;; the first buffer switch, the first action menu.  Load them while Emacs is
;; idle instead, one group at a time so that a key pressed meanwhile waits for
;; at most one of them.  Libraries with global side effects do not belong here.
(dolist (group '((2 org org-indent cdlatex)
                 (4 consult)
                 (6 embark embark-consult)))
  (run-with-idle-timer (car group) nil
                       (lambda (libraries)
                         (dolist (library libraries) (require library nil t)))
                       (cdr group)))

(provide 'init-basic)
