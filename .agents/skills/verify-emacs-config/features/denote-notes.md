# Denote notes

A note is created with an identifier, a title slug and keywords in its file name, optionally from a template, and Denote's prompts use Consult's preview.

## Sub-features

- `denote-create` creates a note whose file name carries the identifier, slug and keyword.
- `denote-template` starts a note from the `exercise` or `worksheet` skeleton.
- `denote-prompt-mode` shows that the Consult prompt mode is on once Denote has loaded.

## How to get to it (user POV)

- `C-c n n` for a new note, `C-c n t` to choose the file type, `M-x denote-template` for a skeleton.

## Driving it with scripts/record

Preconditions:

- The throwaway server `$N` is running on a staged copy.
- The recipe makes its own scratch notes directory and removes it; it never touches the real notes directory.

- **Create from a template.** Run `$SK/record "$N" "$EV/denote.txt" '(progn (require (quote denote)) (let* ((dir (make-temp-file "silo" t)) (denote-directory dir) (f (denote "Probe note" (list "emacs") (quote org) nil nil (alist-get (quote exercise) denote-templates)))) (with-current-buffer (find-buffer-visiting f) (save-buffer)) (prog1 (list :name (replace-regexp-in-string "[0-9]\\{8\\}T[0-9]\\{6\\}" "<id>" (file-name-nondirectory f) t) :templates (mapcar (function car) denote-templates) :consult-denote-mode consult-denote-mode :body-has-solution-heading (with-temp-buffer (insert-file-contents f) (and (re-search-forward "^\\* Solution +:solution:" nil t) t))) (kill-buffer (find-buffer-visiting f)) (delete-directory dir t))))'`. The result is `(:name "<id>--probe-note__emacs.org" :templates (exercise worksheet) :consult-denote-mode t :body-has-solution-heading t)`.

## Gotchas

- Bind `denote-directory` only after `(require (quote denote))`; binding it first fails.
- The file name's identifier is a timestamp, so assert its shape (`<id>--probe-note__emacs.org`), not its value.
- `:consult-denote-mode t` proves the mode came on when Denote loaded; it was not turned on by a Consult command having run earlier.
- A note's content is checked in the file, not in the buffer: save the buffer first.
