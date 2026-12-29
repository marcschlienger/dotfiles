# Emacs configuration notes

This file records machine dependencies and optional improvements that are not
enforced by the configuration itself. The canonical configuration remains
`emacs/.emacs.d/emacs-init.org`.

## External dependencies

The editor configurations require this shared language-server and Python-tool
set. Install every executable on both macOS and Linux:

| Language | Executable | Used by |
| --- | --- | --- |
| C and C++ | `clangd` | Emacs and Neovim |
| Go | `gopls` | Emacs |
| Lua | `lua-language-server` | Neovim |
| Python semantics and type checking | `ty` (`ty server`) | Emacs and Neovim |
| Python linting and formatting | `ruff` (`ruff server` in Neovim) | Emacs and Neovim |
| Rust | `rust-analyzer` | Emacs and Neovim |
| LaTeX | `texlab` | Emacs and Neovim |
| Markdown | `marksman` | Emacs |

Python deliberately uses two complementary Astral tools: ty owns completion,
navigation, and type analysis, while Ruff owns lint diagnostics and formatting.
`pylsp` is neither installed nor configured. Neovim runs the two native language servers
together and also exposes Ruff fixes and import organization. Emacs uses ty
through Eglot, `flymake-ruff` for diagnostics on save (or manual `C-c ! s`),
and `ruff-format` for formatting on save.

Neovim 0.11.3 or newer is required by the current `nvim-lspconfig` and for the
native `vim.lsp.config` and `vim.lsp.enable` APIs used by this configuration.
Debian 13's standard package is Neovim 0.10.4, so it needs a newer Neovim build
from another trusted package source. Version 0.12 or newer is recommended for
automatic terminal appearance detection.

Other configured features need these executables:

| Feature | Executable |
| --- | --- |
| Rust build, Clippy, and format on save | `cargo`, Clippy, `rustfmt`, and `rust-src` |
| LaTeX compilation | A TeX distribution providing `latexmk` or `pdflatex` |
| Markdown export | `multimarkdown` |
| Org Babel Python | `python3` |
| Org Babel R | `R` |
| Org LaTeX fragment previews | `latex` and `dvisvgm` |
| Reading a web page as Org | `pandoc` |
| Building the PDF Tools server | a C compiler, `autoconf`, `automake`, `pkg-config`, and the Poppler and libpng development files |
| Org export through the `msheet`, `msheet-sections`, `mtest`, and `mexam` classes | those classes and the `mstuff` package on the TeX search path |
| Spell checking (Jinx where its module builds, Flyspell otherwise) | Enchant plus `en_US` and `de_DE` Hunspell dictionaries |

Swift development intentionally belongs to Xcode. Emacs retains `swift-mode`
for lightweight syntax highlighting, but has no Swift Eglot hook or Tree-sitter
grammar. `sourcekit-lsp` is therefore not a dotfiles dependency, including on
Linux. Apple-platform Swift development needs the full Xcode application, not
only the Command Line Tools.

The Eglot hooks and Ruff formatting hook are intentionally unconditional. If a
language server is absent, Eglot cannot start for that language. If Ruff is
absent, Python buffers still open normally, but Ruff diagnostics are unavailable
and formatting reports the missing executable when the buffer is saved. Keeping
the hooks unconditional makes an incomplete development environment visible.

Locality is the one condition on the Eglot hooks. A file opened over TRAMP
does not start a server by itself, because that server would have to be
installed on the remote host and every request to it pays the connection's
latency. `M-x eglot` starts one there deliberately.

Go's save hook is the one exception. It organizes imports and reformats through
gopls, and both are server operations, so it checks that a server is managing
the buffer and otherwise does nothing.

Emacs runs `before-save-hook` inside `with-demoted-errors`, so a signal there
does not lose the save: the error is reported and the remaining hooks are
skipped. The cost of letting it signal is therefore not a refused save but an
error on nearly every save, with the reformatting skipped along with it, since
that is the next step in the same function. gopls answers a file whose imports
are already correct with `No "source.organizeImports" code actions here`, and
Eglot raises everything as a plain `error`, so that one case is recognized by
its message and passed over while anything else -- a timeout, a server that died
mid-request -- raises a warning. Nothing is hidden by any of it, because the
unconditional `eglot-ensure` on the same buffer already reports a missing gopls.

The hook is registered at depth -10, ahead of Eglot's own `willSave`
notification, which `eglot--managed-mode` adds at the default depth: the server
should hear about the save after these edits rather than before. That is the
ordering the gopls documentation recommends.

AUCTeX shows a compiled PDF inside Emacs, in PDF Tools, with SyncTeX in both
directions. The choice is made per view rather than at startup: on a graphical
frame it is PDF Tools, and on a terminal frame, which cannot draw a page, it is
an external viewer -- Skim on macOS when its `displayline` helper is installed,
otherwise the system `open` command; on Linux Zathura, falling back to
`xdg-open`. PDF Tools is installed with the other packages but not loaded
until a PDF is opened. On a machine that has not built its `epdfinfo` server
yet, the first PDF asks whether to build it; the build uses the prerequisites
listed above and never calls the system's package manager itself. AUCTeX reverts the PDF buffer when a
compilation finishes; Auto Revert leaves PDF buffers alone. A TeX distribution
is still required to compile PDFs.

## Theme families and automatic switching

Ef Maris is the default. Ef Maris, Modus Tinted, Catppuccin Latte/Macchiato,
and Solarized light/dark pairs are installed for Emacs, Kitty, Neovim, and
Zathura. Warm Burnout light/dark is installed for Emacs only, from its Git
repository. Each application owns its theme selection. The optional
`wayland-theme` command synchronizes Kitty with Sway, Waybar, Mako, Fuzzel,
and Swaylock without coupling any of those applications to Emacs or Neovim.

### Emacs

Emacs uses Circadian with the configured coordinates, so it changes at local
sunrise and sunset. The controls affect Emacs only:

- `C-<f5>` or `M-x ms/theme-family-select`: select and persist another family.
- `<f5>` or `M-x ms/theme-pair-toggle`: temporarily toggle light/dark within
  that family. The next Circadian event resumes automatic switching.
- `M-<f5>` or `M-x consult-theme`: preview any installed Emacs theme without
  changing the automatic pair.

The Emacs family is stored per machine in
`$XDG_STATE_HOME/dotfiles/emacs-theme-family`, falling back to
`~/.local/state/dotfiles/emacs-theme-family`. It stays outside the Git
repository and is not read by Kitty or Neovim.

### Kitty

Kitty's automatic files load `themes/current-light.conf` and
`themes/current-dark.conf`; the no-preference fallback uses the light palette.
The current default is Ef Maris. To change Kitty independently, copy any named
light/dark pair from `themes/` over those two current files. To select the same
family for Kitty and the Wayland desktop at once, use `wayland-theme ef`,
`wayland-theme modus`, `wayland-theme catppuccin`, or
`wayland-theme solarized`.

Kitty has recognized `light-theme.auto.conf`, `dark-theme.auto.conf`, and
`no-preference-theme.auto.conf` since version 0.38. Use 0.42 or newer for the
subsequent automatic-theme startup and reload fixes. After installing these
dotfiles, run `stow -R kitty` and restart Kitty once. Thereafter Kitty follows
changes reported by the operating system:

- On macOS, set **System Settings → Appearance → Auto**. macOS publishes its
  transition and Kitty changes immediately.
- GNOME and KDE can publish their current light/dark preference through the
  desktop portal. GNOME commonly reports `no-preference` for its normal light
  appearance, so that fallback deliberately uses the light palette.
- Sway does not schedule an OS color preference by itself. A good companion is
  [Darkman](https://darkman.whynothugo.nl/), which calculates sunrise/sunset
  and publishes the result through the XDG settings portal. A suitable
  `~/.config/darkman/config.yaml` is:

  ```yaml
  lat: 49.0
  lng: 8.6
  usegeoclue: false
  portal: true
  ```

  With xdg-desktop-portal 1.17 or newer, its Sway portal configuration must
  prefer Darkman for settings:

  ```ini
  [preferred]
  org.freedesktop.impl.portal.Settings=darkman
  ```

  Install Darkman and enable its user service using the mechanism supplied by
  the Linux distribution. Without a working settings portal, Kitty safely
  stays on the light `no-preference` fallback rather than pretending that it
  can detect a transition.

### Neovim

Neovim 0.12 detects the host terminal's appearance; Kitty also notifies it when
the automatic color scheme changes. The configuration responds by loading the
light or dark member of Neovim's selected family. Change `default_family` in
`lua/config/theme.lua` to persist a different Neovim family. The commands
`:ThemeFamily ef-maris`, `:ThemeFamily modus-tinted`,
`:ThemeFamily catppuccin`, `:ThemeFamily solarized`, `:ThemeLight`,
`:ThemeDark`, and `:ThemeToggle` affect only the current Neovim session.

The terminal palettes intentionally share the same base colors but cannot
match the full granularity of the Emacs themes: Kitty exposes a small terminal
UI plus an ANSI palette, while Emacs themes style hundreds of semantic faces.

### Zathura

Zathura's palette is selected independently in `.config/zathura/themes/current`.
Leave exactly one include active and restart Zathura after changing it. The
default is Ef Maris Dark. Document recoloring remains disabled at startup;
`Ctrl-r` toggles recoloring with the selected palette while preserving hues
and image colors where Zathura supports them.

## Tree-sitter

Emacs provides the Tree-sitter integration, but each language still needs a
native grammar library. Those libraries are deliberately not stored in the
repository because they depend on the operating system and CPU architecture.
The generated `emacs/.emacs.d/tree-sitter/` directory is ignored by Git.

On a fresh clone, the configuration first checks `treesit-available-p` to make
sure Emacs itself has Tree-sitter support. It then checks every language with
`treesit-language-available-p`. Only grammars that can be loaded are remapped
to their Tree-sitter major modes; otherwise C, C++, Go and Python keep using
their traditional major modes. A missing grammar therefore degrades cleanly
instead of breaking file opening: `go-mode` claims `.go` on its own, and the
remapping only redirects it to `go-ts-mode` once the grammar is built. Rust
is not part of this: `rust-mode` can be told to derive from `rust-ts-mode`, but
Emacs declares the opposite relationship itself, and the two together make a
cycle that every Rust buffer reports as an inconsistent hierarchy. Rust
buffers use `rust-mode`'s own highlighting. The Emacs Lisp grammar is not
automatically remapped. YAML is the opposite case: Emacs has no classic YAML
mode to remap from, so `yaml-ts-mode` claims `.yaml` and `.yml` itself once
its grammar loads, and without the grammar such a file opens in
`fundamental-mode`. `yaml-ts-mode` descends from `text-mode`, so it is
excluded by name from the proportional font and from automatic line breaking.

Install these prerequisites before building grammars:

| Requirement | macOS | Debian/Ubuntu | Fedora | Arch Linux |
| --- | --- | --- | --- | --- |
| Emacs | Emacs 29 or newer, built with Tree-sitter support | Emacs 29 or newer, built with Tree-sitter support | Emacs 29 or newer, built with Tree-sitter support | Emacs 29 or newer, built with Tree-sitter support |
| Git, C/C++ compiler, and linker | Run `xcode-select --install` | `sudo apt install git build-essential` | `sudo dnf install git gcc gcc-c++` | `sudo pacman -S git base-devel` |
| Grammar sources | Internet access during the first build | Internet access during the first build | Internet access during the first build | Internet access during the first build |

Evaluate `M-: (treesit-available-p) RET` first; it must return non-nil. The
standalone `tree-sitter` command-line program is not required for the C, C++,
Emacs Lisp, Go, Python, or YAML recipes. Emacs must be able to find Git and the
compilers through `exec-path`.

On each macOS or Linux machine, run once after cloning:

```text
M-x ms/treesit-install-missing-grammars
```

This attempts to download and build the configured C, C++, Emacs Lisp, Go,
Markdown, Python, and YAML grammars under the local Emacs directory. The command
reports an individual warning for a grammar that fails and continues with the
others. It then enables remapping only for the grammars that loaded
successfully. The locally generated binaries will be `.dylib`-compatible on
macOS and `.so` libraries on Linux, so every machine must build its own copies.

After installation, `M-x ms/treesit-activate-remappings` is enough to pick up
C, C++, Go, Python, and YAML in the current session.
`M-x ms/treesit-install-missing-grammars` calls it for you, so the two routes
behave the same. Confirm a buffer is
using Tree-sitter by checking `M-x describe-mode`: C, C++, Go, Python, and YAML
should have a `-ts-mode` name.

The grammar recipes currently follow each repository's default branch. Pin
revisions in `treesit-language-source-alist` if reproducible grammar builds
become more important than automatically picking up parser updates.

## Org

- `org-directory` is the notes directory, `ms-paths-notes-directory`; capture,
  agenda, and refile all resolve there.
- The agenda names the task files -- `inbox.org`, `notes.org`,
  `projects.org` -- rather than the directory, which would expand to every
  note. The list is set when Org loads, not when the agenda does, because
  refiling and saving read it too.
- Refile targets are absolute paths. Org resolves a relative target against
  the current buffer's directory, not against `org-directory`.
- `#+latex_class:` accepts `msheet`, `mtest`, and `mexam` besides Org's own
  classes. They are registered without Org's default package list, which
  loads `amssymb` and `capt-of`: the classes' maths font already defines
  `\circledS` and their KOMA base class already defines `\captionof`, so both
  packages fail with "already defined", and under `nonstopmode` LaTeX writes
  a PDF anyway. In these three a top-level heading is an exercise: it becomes
  `\msection`, which prints "Aufgabe n" with the heading text as its note,
  and the starred form when the heading is unnumbered. Deeper headings are
  unnumbered, because their numbers would hang off a section counter that
  `\msection` never advances. `msheet-sections` is the `msheet` class with
  ordinary numbered sectioning, for a sheet that is prose under headings.
- A `zotero:` link type hands `zotero://` links to the system, which opens
  the item in the reference manager.
- `org-confirm-babel-evaluate` is enabled, so source blocks in cloned or
  downloaded Org files prompt before running.
- The default-notes and diary files point into the cache directory rather
  than `org-directory`. Neither feature is used; give them real paths if that
  changes.
- Refile caching is disabled: the cache is keyed on the target file's name
  alone, so a heading added to that file is not offered until the cache is
  cleared.

## Package reproducibility and startup

- A fresh clone has no installed ELPA packages and needs network access on its
  first startup. Consider a small bootstrap command that refreshes archives
  once and reports failed packages clearly.
- Packages are not pinned or locked. Consider recording package versions with
  a reproducible package manager if identical macOS and Linux installations
  become important.
- Heavy packages should remain command- or hook-driven. Magit is deferred,
  and the same rule should be applied to future additions.
- A `use-package` form that has only `:custom` or `:config` still loads its
  package at startup: neither keyword defers. Give it `:defer t`, or a
  `:hook`, `:bind`, `:commands` or `:mode`. A package that is deferred this
  way still gets its `:custom` values, which are applied when it loads.
- Org, Consult and Embark are loaded while Emacs is idle, two, four and six
  seconds after the last input, one group at a time, so the first note, buffer
  switch and action menu of a session do not pay for loading them. Only a
  library with no global side effects belongs in that list: loading Magit
  turns on global modes.
- A setting is written only where it differs from the default, or where the
  pin records a deliberate choice: a security setting, a file format, or a
  value with a comment. Before dropping a pin that equals the default, check
  the default in the oldest Emacs this configuration has to run on as well.
- `all-the-icons` was unused and has been removed; `nerd-icons` is the active
  icon package.

## Changing the configuration

Every `.el` file under `.emacs.d` is generated from `.emacs.d/emacs-init.org`;
a change made to a generated file is lost the next time it is tangled. Edit
the Org file, then run:

```sh
emacs/tangle           # write the generated files
emacs/tangle --check   # write nothing; exit 1 if they differ from the Org source
```

Both modes also fail on unbalanced parentheses. `--check` prints one line per
file (`differs:`, `missing:` or `unbalanced:`), which makes it usable as a
pre-commit check. The script is excluded from `stow`, so it is not linked into
the home directory.

## Editing and persistence choices

- `custom-file` is a fixed path in the cache directory that is never loaded,
  so Customize changes are written but have no effect on the next start. This
  is deliberate: the configuration is the Org file, not Customize. It replaced
  a `make-temp-file` call that left a stray file behind on every start.
- Lockfiles are disabled. Emacs does not write the visited file on its own;
  the earlier 30-second `auto-save-visited-mode` policy was removed because it
  pushed edits into Nextcloud before they were finished. Ordinary recovery
  auto-save still runs, into the cache directory rather than beside the file.
- The global before-save whitespace cleanup can create large unrelated diffs.
  Consider limiting it to selected programming modes or using a dedicated
  whitespace-cleanup mode.

## Running the server

One server per machine, supervised: the launch agent in `Library/LaunchAgents/`
on macOS, a user service elsewhere. It starts at login and is restarted after an
unexpected exit, while a deliberate stop stays stopped.

Clients connect to it. `emacsclient -c -n` opens a graphical frame,
`emacsclient -t` a terminal one, and `-a ""` starts a server when none answers.

Managing the service by hand:

```bash
# macOS
launchctl print gui/$(id -u)/gnu.emacs.daemon              # state, pid, run count
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/gnu.emacs.daemon.plist
launchctl kickstart gui/$(id -u)/gnu.emacs.daemon          # start
launchctl kickstart -k gui/$(id -u)/gnu.emacs.daemon       # restart in place
launchctl bootout gui/$(id -u)/gnu.emacs.daemon            # stop and unload

# Linux
systemctl --user status --no-pager emacs.service
systemctl --user start emacs.service
systemctl --user restart emacs.service
systemctl --user stop emacs.service
```

Three things are worth knowing before relying on the output:

- Stopping through the service manager gives no save prompt. Save first, or use
  `emacsclient -e '(save-some-buffers t)'`. Unsaved buffers are auto-saved as
  the server goes down and can be recovered with `M-x recover-this-file`.
- `launchctl` reports success it has not achieved: `bootstrap` fails with the
  same error whether the service is already loaded or still unloading, and
  `kickstart` exits zero for a service that does not exist. Read the state from
  `launchctl print` rather than from an exit code, and give launchd a moment
  after `bootout` before loading the service again.
- A client that starts its own server produces one the service does not own.
  While it holds the socket the service cannot start: each attempt exits
  non-zero and is respawned seconds later, which shows up as a climbing run
  count. `pgrep -fl 'Emacs --.*daemon'` names the process holding it; killing it
  lets the service take over.

## Interface and integrations

- Fonts are selected from platform-aware candidate lists for each graphical
  frame. Both lists now start with Aporetic: `Aporetic Sans Mono` for
  fixed-pitch and `Aporetic Serif` for variable-pitch, followed by
  FiraCode Nerd Font and Fira Code, then Linux Libertine O and Linux
  Libertine. macOS falls back through Menlo and Monaco, or Avenir Next,
  Helvetica Neue and Arial; Linux uses DejaVu Sans Mono and Liberation Mono,
  or Noto Serif, Liberation Serif and DejaVu Serif. Daemon-created frames are
  configured by `after-make-frame-functions`.
- `display-line-numbers-width-start` can add work when opening very large
  files; disable it or add a large-file guard if this becomes noticeable.
- Rainbow mode on every programming buffer can be expensive for large or
  generated files; selective hooks are an alternative.
- Eglot ignores document highlighting, color, and folding for every server.
  Formatting is ignored only in Python and Rust buffers, where Ruff and
  rustfmt own it; clangd, gopls, and texlab keep theirs, because nothing else
  formats C, C++, Go, or LaTeX here. Go buffers additionally organize imports
  and reformat through gopls on save.
- Eglot binds no keys of its own. In a buffer a server manages, `C-c r`
  renames, `C-c x` offers the code actions, `C-c q` applies a quick fix, and
  `C-c f` formats the buffer. The bindings live in `eglot-mode-map`, so the
  four letters are free everywhere else.
- `C-x F`, `C-x V`, and `C-x K` jump to the source of a function, a variable,
  or the command behind a key (`find-function-mode`, or its older setup
  function on Emacs 30).
- `eglot-extend-to-xref` is on: a definition reached outside the project, in
  a library for instance, stays with the server it was reached from, so
  cross references keep working there.
