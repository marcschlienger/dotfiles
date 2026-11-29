# Emacs configuration verification map

This directory is the maintained source for verifying what the configuration does in a running Emacs. Read this index, then use the matching feature file as the recipe.

## Baseline preconditions

- Work from the repository root, with `SK=.agents/skills/verify-emacs-config/scripts`.
- Run `$SK/doctor`. It must report the generated files in sync and the packages installed.
- Stage a copy and start a throwaway server on it: `ST=$($SK/stage)` and `N=$($SK/daemon start "$ST")`.
- Make an evidence directory: `EV="${TMPDIR:-/tmp}/verify-emacs-config-evidence/$(date +%Y%m%dT%H%M%S)"; mkdir -p "$EV"`.
- Start every Emacs through `$SK/emacs-in`, so its cache directory is inside the copy. Never address a server that this run did not start.

## Driving conventions

- Evaluate with `$SK/record "$N" "$EV/<feature>.txt" '<expression>'`. Treat every expression as literal.
- Load a library with `require` before binding one of its variables with `let`; binding it first fails with `Defining as dynamic an already lexical var`.
- Open files with `find-file-noselect`, and make a scratch directory under `$ST` for anything a recipe writes.
- A server started in the background does not run `post-command-hook`. Where a recipe needs a mode that connects from that hook, it runs the hook itself.
- Leave the server idle for at least 8 seconds where a recipe reads the preload state; the libraries load at 2, 4 and 6 seconds of idle time.

## Proof and skip reporting

- Record the expression and its result with every artifact; `record` does both.
- Verify a side effect next to the return value: a file's name and content, a library loaded or not, a key's command.
- A feature whose tool is missing is reported as skipped, with the tool named. It is not reported as verified by another route.
- Do not remove proof artifacts during cleanup.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the user-visible behavior. It then uses exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with scripts/record`, and `Gotchas`.

## Features

- [Load state and idle preload](./startup-and-preload.md) covers what is loaded when the server starts and what loads while it is idle.
- [Denote notes](./denote-notes.md) covers creating a note from a template and the prompt mode.
- [Org export through the teaching classes](./org-latex-export.md) covers `#+latex_class:` with `msheet` and the heading mapping.
- [Language server](./language-server.md) covers Eglot starting on a Go file, its keys, and the remote-file guard.
