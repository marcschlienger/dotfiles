;;; snapshot.el --- describe what the loaded Emacs configuration does  -*- lexical-binding: t -*-

;; Usage, with a staged copy of the configuration (see `stage'):
;;
;;   SNAP_OUT=before.txt scripts/emacs-in STAGE --batch -l scripts/snapshot.el
;;
;; Loads the configuration, forces every library whose settings would otherwise
;; be applied lazily, then writes a deterministic text description: every option
;; with a standard value, the key bindings of the maps the configuration touches
;; (nested keys included), hooks, file associations, global minor modes that are
;; on, advice, and the user's own commands.  Two snapshots of the same
;; configuration are byte-identical, so `diff -a before.txt after.txt' shows
;; exactly what a change altered.  Paths inside the configuration directory
;; and the home directory are written as <UED> and <HOME>.

(setq coding-system-for-read 'utf-8-emacs coding-system-for-write 'utf-8-emacs)
(require 'package) (package-activate-all)
(advice-add 'eglot-ensure :override #'ignore)
(add-to-list 'load-path (expand-file-name "lib.d" user-emacs-directory))
(add-to-list 'load-path (expand-file-name "init.d" user-emacs-directory))
(load (expand-file-name "early-init.el" user-emacs-directory) nil t)
(dolist (m '(init-basic init-terminal init-dired init-theme init-lang init-completion init-org init-latex init-vc init-notes)) (require m))
(run-hooks 'after-init-hook 'emacs-startup-hook)
;; Force every library whose :config / :custom would otherwise be applied lazily.
(dolist (l '(eglot org org-agenda org-capture org-refile org-clock org-src ox ox-latex ox-html ox-md ox-odt ox-texinfo ol org-keys ob-core ob-python ob-C ob-R ob-shell
             calendar appt diary-lib dired dired-aux dired-x wdired image-dired ibuffer flymake hl-line display-line-numbers tex latex reftex recentf savehist saveplace
             consult vertico vertico-directory vertico-multiform vertico-repeat corfu cape embark embark-consult marginalia denote consult-denote denote-org org-web-tools
             magit diff-hl text-mode so-long jinx flyspell ispell yasnippet yasnippet-snippets which-key delsel winner repeat markdown-mode rust-mode rustic cc-mode sh-script paredit
             macrostep nerd-icons nerd-icons-dired dired-subtree dired-preview tramp project xref treesit ghostel iso-transl find-func face-remap minions spacious-padding
             rainbow-mode rainbow-delimiters go-mode swift-mode flymake-ruff ruff-format package-lint-flymake circadian solar lib-org lib-paths pdf-tools preview))
  (ignore-errors (require l)))
(defvar h-out (or (getenv "SNAP_OUT") (expand-file-name "snapshot.txt" temporary-file-directory)))
(defun h-p (x) (let ((print-length 400) (print-level 12) (print-circle nil) (print-escape-newlines t)) (prin1-to-string x)))
(with-temp-file h-out
  (let ((standard-output (current-buffer)))
    ;; 1. every option that has a standard value: current default
    (princ "### VARIABLES\n")
    (let (rows)
      (mapatoms (lambda (s) (when (and (boundp s) (get s 'standard-value) (not (memq s '(custom-enabled-themes custom-known-themes org-persist-directory circadian-next-timer))))
                              (push (cons (symbol-name s) (h-p (default-value s))) rows))))
      (dolist (r (sort rows (lambda (a b) (string< (car a) (car b))))) (princ (format "%s = %s\n" (car r) (cdr r)))))
    ;; 2. key bindings of the maps the config touches
    (princ "### KEYMAPS\n")
    (dolist (m '(global-map ctl-x-map ctl-x-x-map ctl-x-4-map ctl-x-5-map narrow-map minibuffer-local-map minibuffer-local-completion-map org-mode-map org-agenda-mode-map dired-mode-map ibuffer-mode-map
                 LaTeX-mode-map TeX-mode-map emacs-lisp-mode-map lisp-mode-shared-map eglot-mode-map flymake-mode-map vertico-map corfu-map yas-minor-mode-map yas-keymap
                 c-mode-base-map markdown-mode-map image-dired-thumbnail-mode-map cape-prefix-map embark-general-map help-map goto-map search-map winner-mode-map repeat-map))
      (when (and (boundp m) (keymapp (symbol-value m)))
        (let (rows (seen (make-hash-table :test 'eq)))
          (cl-labels ((walk (map prefix depth)
                        (when (and (< depth 5) (not (gethash map seen)))
                          (puthash map t seen)
                          (map-keymap (lambda (ev b)
                                        (let* ((k (string-trim (concat prefix " " (key-description (vector ev))))))
                                          (cond ((and (symbolp b) (fboundp b) (keymapp (symbol-function b)) (not (commandp b))) (walk (symbol-function b) k (1+ depth)))
                                                ((keymapp b) (walk b k (1+ depth)))
                                                (t (push (format "%s %s -> %s" m k (cond ((symbolp b) b) ((stringp b) (format "%S" b)) ((and (consp b) (stringp (car b))) (format "menu %S" (car b))) (t "<fn>"))) rows)))))
                                      map)
                          (remhash map seen))))
            (walk (symbol-value m) "" 0))
          (dolist (r (sort rows #'string<)) (princ r) (princ "\n")))))
    ;; 3. hooks with their member functions
    (princ "### HOOKS\n")
    (let (rows)
      (mapatoms (lambda (s) (when (and (boundp s) (string-match-p "-\\(hook\\|functions\\)\\'" (symbol-name s)) (consp (symbol-value s)) (not (string-prefix-p "tramp" (symbol-name s))))
                              (push (format "%s: %s" s (mapconcat (lambda (f) (if (symbolp f) (symbol-name f) "<lambda>")) (sort (copy-sequence (symbol-value s)) (lambda (a b) (string< (format "%s" a) (format "%s" b)))) " ")) rows))))
      (dolist (r (sort rows #'string<)) (princ r) (princ "\n")))
    ;; 4. file associations
    (princ "### MODES\n")
    (princ (format "auto-mode-alist-count: %d\n" (length auto-mode-alist)))
    (dolist (r (sort (mapcar (lambda (c) (format "%S -> %S" (car c) (if (consp (cdr c)) (cadr c) (cdr c)))) (seq-filter (lambda (c) (or (stringp (car c)))) auto-mode-alist)) #'string<)) (princ r) (princ "\n"))
    (dolist (r (sort (mapcar (lambda (c) (format "remap %S -> %S" (car c) (cdr c))) major-mode-remap-alist) #'string<)) (princ r) (princ "\n"))
    ;; 5. global minor modes that are on
    (princ "### GLOBAL MINOR MODES ON\n")
    (let (rows) (dolist (m (delete-dups (copy-sequence minor-mode-list))) (when (and (boundp m) (symbol-value m) (default-boundp m) (default-value m)) (push (symbol-name m) rows)))
      (dolist (r (sort rows #'string<)) (princ r) (princ "\n")))
    ;; 6. advice
    (princ "### ADVICE\n")
    (let (rows) (mapatoms (lambda (s) (when (and (fboundp s) (advice--p (symbol-function s)))
                                        (let (names) (advice-mapc (lambda (f props) (push (format "%s%s" (if (symbolp f) f "<lambda>") (if props (format "%S" (assq 'name props)) "")) names)) s)
                                             (push (format "%s: %s" s (mapconcat #'identity (sort names #'string<) " ")) rows)))))
      (dolist (r (sort rows #'string<)) (princ r) (princ "\n")))
    ;; 7. user commands the config defines and key autoloads
    (princ "### COMMANDS\n")
    (let (rows) (mapatoms (lambda (s) (when (and (fboundp s) (string-match-p "\\`ms[-/]" (symbol-name s))) (push (format "%s %s" s (if (commandp s) "command" "function")) rows))))
      (dolist (r (sort rows #'string<)) (princ r) (princ "\n")))))
(let* ((txt (with-temp-buffer (insert-file-contents h-out) (buffer-string)))
       (ued (directory-file-name (expand-file-name user-emacs-directory)))
       (home (directory-file-name (expand-file-name "~"))))
  (dolist (pair (list (cons ued "<UED>") (cons (abbreviate-file-name ued) "<UED>") (cons "~/.emacs.d" "<UED>") (cons (expand-file-name "~/.emacs.d") "<UED>") (cons home "<HOME>")))
    (setq txt (string-replace (car pair) (cdr pair) txt)))
  (setq txt (replace-regexp-in-string "(\"[^\"]*\\.elc\" \\. [0-9]+)" "<doc>" txt))
  (setq txt (replace-regexp-in-string "\"\\\\n\\\\n(fn [^\"]*)\"" "<doc>" txt))
  (with-temp-file h-out (insert txt)))
(message "== snapshot written: %s (%d lines)" h-out (with-temp-buffer (insert-file-contents h-out) (count-lines (point-min) (point-max))))
