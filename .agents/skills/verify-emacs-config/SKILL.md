---
name: verify-emacs-config
description: Drive the Emacs configuration in this repository the way its user does and prove a change works. Stages an isolated copy, starts a throwaway server on it, exercises load state, Denote notes, Org export through the teaching classes and the language server, and compares a before and after behaviour snapshot. Use after changing emacs/.emacs.d/emacs-init.org, after adding, removing or deferring a package, or to confirm a server restart will come up clean.
---

# Verify the Emacs configuration

The surface is an Emacs server, started at login and used through
`emacsclient` frames. The configuration is `emacs/.emacs.d/emacs-init.org`,
which is tangled into `early-init.el`, `init.el`, `init.d/*.el` and
`lib.d/*.el`. Edit the Org file only; a change to a generated file is lost at
the next tangle. Everything below runs from the repository root.

This skill proves behaviour on macOS with Emacs 29 or newer. It does not cover
Linux desktops, a terminal Emacs on another machine, or the first start of a
fresh clone, which installs packages over the network.

```sh
SK=.agents/skills/verify-emacs-config/scripts
```

## Launch

1. Run `emacs/tangle --check`. It must report `in sync`; a run against stale
   generated files proves nothing about the Org source.
2. Stage a copy: `ST=$($SK/stage)`. The copy holds the generated files; the
   installed packages, grammars and snippets are linked from the real tree and
   only read. Everything a run writes goes into the copy: history, bookmarks,
   the Org id cache, saved places, and the cache directory where the
   configuration keeps backups and auto-saves, which `emacs-in` and `daemon
   start` move inside the copy. `$SK/stage REV` copies the files as they
   are in a Git revision instead, for example `HEAD` for the committed
   configuration.
3. Start a throwaway server on it: `N=$($SK/daemon start "$ST")`. The name is
   unique to the run. The command returns when the server answers, which is
   after `init.el` has run, from a copy with no history files, the state a clean
   configuration directory has.
4. Make a place for proof that outlives cleanup:
   `EV="${TMPDIR:-/tmp}/verify-emacs-config-evidence/$(date +%Y%m%dT%H%M%S)"; mkdir -p "$EV"`

Only start servers this way, and address only the name `daemon start` printed.
The user's own server is a different process; it is never started, stopped,
evaluated in or restarted by a verification run.

## Doctor

`$SK/doctor` is read-only. It checks the Emacs version, that the generated
files match the Org source, that packages are installed, which tools the
features need (`latexmk`, `gopls`, the `msheet` class on the TeX search path),
and prints the pid of the user's own server as a reminder not to touch it. Run
it first, and again whenever a result looks wrong. A `missing` line does not
fail the run; it means the feature that needs the tool cannot be driven.

## Drive

Three recipes, in this order of cost.

**1. Behaviour snapshot, before and after.** It answers "did this change alter
anything it should not have", for every option, key binding, hook, file
association, global mode, advice and user command in one comparison.

```sh
before=$($SK/stage HEAD); after=$($SK/stage)
SNAP_OUT="$EV/before.txt" $SK/emacs-in "$before" --batch -l $SK/snapshot.el
SNAP_OUT="$EV/after.txt"  $SK/emacs-in "$after"  --batch -l $SK/snapshot.el
diff -a "$EV/before.txt" "$EV/after.txt"
```

No output means the configuration behaves identically. A listed line is a
change; each must be one the work meant to make. Two snapshots of the same
configuration are byte-identical, so a difference is never noise. Add `command`
before `diff` if a shell alias colours its output.

Prove the comparison can see a change before trusting a clean result. Make one
on purpose in the `after` copy and snapshot again:

```sh
echo '(setq-default fill-column 99)' >> "$after/init.d/init-org.el"
SNAP_OUT="$EV/control.txt" $SK/emacs-in "$after" --batch -l $SK/snapshot.el
diff -a "$EV/after.txt" "$EV/control.txt"
```

The diff must show `fill-column = 99`. If it does not, the comparison cannot be
trusted. Choose a setting that no part of the configuration sets again later:
an option that the configuration sets when a library loads would overwrite the
line and hide the change.

**2. Load time.** `$SK/emacs-in "$after" --batch -l $SK/load-time.el`
prints each module's milliseconds and the total. Run it six times for each of
`before` and `after` and compare medians; a few milliseconds is noise, the
first run after a build is slower, and the figure leaves out what only a
server does at start.

**3. The features, live.** Each file in `features/` is a recipe that runs
against the throwaway server. Start with `features/README.md`, then the file
for the area that changed. Evaluate with `$SK/record "$N" "$EV/<feature>.txt"
'<expression>'`, which prints the result and appends the expression and its
result to the evidence file.

## Evidence

- Exercise the real path: the same commands a user runs, not internal setters.
  A recipe that creates a note calls `denote`; it does not write the file.
- Record the expression and its result together; `record` does that. A result
  alone cannot be reproduced and an expression alone proves nothing.
- Check a side effect as well as the return value: the file that was written,
  the library that did or did not load, the key that resolves.
- Nothing runs against the user's real configuration directory, history or
  notes. The notes directory is never used; recipes make a scratch one.
- A skipped feature is reported as skipped, with the missing tool, and is not
  counted as verified.

## Cleanup

```sh
$SK/daemon stop "$N"
$SK/unstage "$ST"; $SK/unstage "$before"; $SK/unstage "$after"
```

`daemon stop` ends the server without saving any state, which is what keeps a
test server from writing its history over the real one. `unstage` refuses any
directory that `stage` did not create. Neither kills anything by name.
Afterwards confirm that the evidence is still in `$EV`, that the user's server
has the same pid as before (`pgrep -f fg-daemon`), and that `git status` shows
only the files the work changed.

## Helpers

| Script | Use |
| --- | --- |
| `scripts/stage [REV]` | print the path of an isolated copy of the configuration |
| `scripts/unstage DIR` | remove a copy made by `stage` |
| `scripts/emacs-in DIR ARGS...` | run Emacs on a copy, cache directory included; use it for every Emacs you start |
| `scripts/daemon start DIR` | start a throwaway server on a copy, print its name |
| `scripts/daemon eval NAME EXPR` | evaluate an expression in it |
| `scripts/daemon stop NAME` | stop it without saving state |
| `scripts/record NAME FILE EXPR` | evaluate, print, and append to an evidence file |
| `scripts/doctor` | read-only health check |
| `scripts/snapshot.el` | describe what the loaded configuration does |
| `scripts/load-time.el` | time each module |

Set `EMACS` to use a binary other than `emacs`.
