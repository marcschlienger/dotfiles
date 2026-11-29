# Org export through the teaching classes

An Org file with `#+latex_class: msheet`, `mtest` or `mexam` exports through the matching LaTeX class: a top-level heading becomes a numbered exercise, deeper headings become unnumbered headings, and the PDF compiles without a LaTeX error.

## Sub-features

- `export-class` shows the document class the export writes.
- `export-exercise` shows a top-level heading written as an exercise.
- `export-subheading` shows a deeper heading written unnumbered.
- `export-compiles` shows the PDF built with no LaTeX error.

## How to get to it (user POV)

- `C-c C-e l p` in an Org buffer whose header names one of the classes.

## Driving it with scripts/record

Preconditions:

- `$SK/doctor` reports `latexmk` found and the `msheet` class on the TeX search path; otherwise skip this feature and say so.
- The throwaway server `$N` is running.

- **Write the source.** Run `W=$ST/export; mkdir -p $W; printf '#+title: Probe\n#+latex_class: msheet\n#+options: toc:nil num:t tags:nil\n\n* Kettenregel\nText mit $x^2$. \\mscore{3}\n\n** Zusatz\nMehr.\n' >| $W/probe.org`.
- **Export.** Run `$SK/record "$N" "$EV/org-latex-export.txt" "(progn (require (quote ox-latex)) (let ((org-latex-remove-logfiles nil)) (with-current-buffer (find-file-noselect \"$W/probe.org\") (let ((pdf (org-latex-export-to-pdf)) (grab (lambda (re) (with-temp-buffer (insert-file-contents \"$W/probe.tex\") (and (re-search-forward re nil t) (match-string 0)))))) (list :pdf (and (file-exists-p pdf) t) :class (funcall grab \"^.documentclass.*\") :exercise (funcall grab \"^.msection.*\") :subheading (funcall grab \"^.subsection.*\") :latex-errors (with-temp-buffer (insert-file-contents \"$W/probe.log\") (count-matches \"^!\" (point-min) (point-max))))))))"`. The result is `(:pdf t :class "\\documentclass{msheet}" :exercise "\\msection[{Kettenregel}]" :subheading "\\subsection*{Zusatz}" :latex-errors 0)`.

## Gotchas

- Bind `org-latex-remove-logfiles` only after `(require (quote ox-latex))`, and keep the log: the error count is read from it.
- LaTeX writes a PDF even when it reports errors, so `:pdf t` alone proves nothing. The error count in the log is the check.
- `#+options: tags:nil` keeps a heading's tags out of the output; leave it out and tags are printed beside the heading.
- Mapping a heading to `\msection` and the other classes is in the Org section of `emacs-init.org`; a class missing from `org-latex-classes` fails the export with an unknown-class error, not a LaTeX error.
