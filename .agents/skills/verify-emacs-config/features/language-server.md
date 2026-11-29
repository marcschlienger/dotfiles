# Language server

Opening a Go file starts the language server for it, the four Eglot keys work in that buffer, and a file on a remote host does not start a server by itself.

## Sub-features

- `lsp-start` shows `gopls` managing a Go buffer.
- `lsp-keys` shows `C-c r`, `C-c x`, `C-c q` and `C-c f` bound in a managed buffer.
- `lsp-remote-guard` shows a remote buffer not starting a server.

## How to get to it (user POV)

- Open a `.go` file; Eglot connects when the first command runs. Use `C-c r` to rename, `C-c x` for code actions, `C-c q` for a quick fix, `C-c f` to format.

## Driving it with scripts/record

Preconditions:

- `$SK/doctor` reports `gopls` found; otherwise skip the first two checks and say so.
- The throwaway server `$N` is running.

- **Write the project.** Run `G=$ST/go; mkdir -p $G; printf 'module example.test/probe\n\ngo 1.21\n' >| $G/go.mod; printf 'package main\n\nfunc main() {\n\tprintln("hi")\n}\n' >| $G/main.go`.
- **Start and keys.** Run `$SK/record "$N" "$EV/language-server.txt" "(with-current-buffer (find-file-noselect \"$G/main.go\") (run-hooks (quote post-command-hook)) (let ((n 0)) (while (and (not (and (fboundp (quote eglot-managed-p)) (eglot-managed-p))) (< n 150)) (accept-process-output nil 0.1) (setq n (1+ n)))) (prog1 (list :mode major-mode :managed (and (eglot-managed-p) t) :server (car (process-command (jsonrpc--process (eglot-current-server)))) :keys (mapcar (lambda (k) (key-binding (kbd k))) (quote (\"C-c r\" \"C-c x\" \"C-c q\" \"C-c f\")))) (ignore-errors (eglot-shutdown (eglot-current-server))) (set-buffer-modified-p nil)))"`. The result is `(:mode go-ts-mode :managed t :server "gopls" :keys (eglot-rename eglot-code-actions eglot-code-action-quickfix eglot-format-buffer))`.
- **Remote guard.** Run `$SK/record "$N" "$EV/language-server.txt" '(let ((default-directory "/ssh:no-such-host.invalid:/tmp/") (calls 0)) (cl-letf (((symbol-function (quote eglot-ensure)) (lambda () (cl-incf calls)))) (ms/eglot-ensure)) calls)'`. The result is `0`; the same call with a local `default-directory` gives `1`.

## Gotchas

- Eglot connects from `post-command-hook`, which a server driven through `emacsclient` does not run. The recipe runs it; without that, `:managed` stays `nil` for the whole wait.
- The server is shut down inside the recipe. A language server left running outlives the throwaway Emacs.
- The keys exist only in a buffer a server manages; in any other buffer `C-c r` and the rest are unbound by design.
- `:mode go-ts-mode` needs the Go grammar. With only the classic mode installed the mode differs and the rest of the result is unchanged.
