# Load state and idle preload

The server starts without loading libraries that nothing needs yet, and loads the ones a user reaches for first while it is idle, so the first note, buffer switch and action menu do not pay for it.

## Sub-features

- `startup-deferred` shows that nothing heavy is loaded right after `init.el`.
- `startup-preload` shows that Org, its helpers, Consult and Embark load while idle.
- `startup-no-global-side-effects` shows that a library with global modes stays out of the preload.
- `startup-clean` shows that start-up produces no warnings.

## How to get to it (user POV)

- Start the server, as the launch agent does at login.
- Open the first Org file, switch buffers, or open an action menu after leaving it idle.

## Driving it with scripts/record

Preconditions:

- `$SK/doctor` reports the files in sync.
- The throwaway server `$N` has been idle for at least 8 seconds for the preload checks.

- **Deferred at start.** Load `init.el` in a batch Emacs and list what is loaded. Run `$SK/emacs-in "$ST" --batch -l "$ST/init.el" --eval '(dolist (f (quote (eglot nerd-icons appt org consult embark magit tramp))) (princ (format "%-11s loaded=%s\n" f (if (featurep f) "yes" "no"))))'`. Every line reads `loaded=no`.
- **Preloaded while idle.** Run `$SK/record "$N" "$EV/startup.txt" '(list :org (featurep (quote org)) :org-indent (featurep (quote org-indent)) :cdlatex (featurep (quote cdlatex)) :consult (featurep (quote consult)) :embark (featurep (quote embark)) :magit (featurep (quote magit)) :eglot (featurep (quote eglot)) :warnings (and (get-buffer "*Warnings*") t))'`. The result has `:org t :org-indent t :cdlatex t :consult t :embark t`, and `:magit nil :eglot nil :warnings nil`.
- **Start-up time.** Run `$SK/record "$N" "$EV/startup.txt" '(emacs-init-time)'`. The result is a string of seconds; compare it with a run of the committed configuration made the same way, not with a remembered figure.

## Gotchas

- Reading the preload state in the first second after start finds nothing loaded yet. Wait for 8 seconds of idle time before the preload check, and run the deferred check in a separate batch Emacs, where no idle timer ever fires.
- Adding a library to the preload list is a behaviour change: loading one that turns on global modes, as Magit does, changes every session. The check `:magit nil` exists to catch that.
- A `use-package` form with only `:custom` or `:config` loads its package at start. If a package that should be deferred shows `loaded=yes`, look for a form without `:defer t`, `:hook`, `:bind`, `:commands` or `:mode`.
