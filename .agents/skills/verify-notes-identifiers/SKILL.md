---
name: verify-notes-identifiers
description: Property-check the Denote identifier and file-name helpers in notes/.local/bin/denotefile.py, the code that decides a new note's identifier and slug. Use when a change touches denotefile.py or the way margin2org.py calls it, before promoting notes with changed code, or when a note's file name looks wrong.
---

# Verify the notes identifier and slug helpers

`notes/.local/bin/denotefile.py` is the one place that decides what a new note
is called. Both scripts that bring material into the notes directory use it.
A test checks the cases someone wrote down; this skill checks the stated
properties over several hundred generated directories and titles per run, and
shows each check failing on a broken copy of the code.

## What is checked, and what breaks if it fails

| Property | Plain statement | Harm if it fails |
| --- | --- | --- |
| `identifier_is_free_and_earliest` | `free_identifier` returns a second that no file name in the notes directory or in `attachments/` starts with, and that is not in `reserved`. It is the earliest such second at or after the one asked for. | Two files share an identifier. Denote resolves a link by identifier alone, so every link to either file becomes ambiguous. A skipped second is harmless; a reused one is not. |
| `name_carries_its_identifier` | `note_name` starts with the fifteen characters of the identifier, and `stamp_from_name` reads them back. | `free_identifier` finds taken identifiers by the first fifteen characters of a name. If names stop starting with the identifier, nothing is ever seen as taken. |
| `front_matter_matches_the_name` | The `#+identifier:` line and the file name carry the same identifier, and the keywords are written in Denote's order. | A note whose front matter disagrees with its name is two different notes to Denote. |
| `slug_is_a_clean_file_name_part` | `slugify` returns only `a-z`, `0-9` and single inner hyphens, at most `SLUG_LIMIT` long, including for titles past the limit. | File names that sync clients or shells mishandle. |
| `slug_is_stable` | Slugifying a slug changes nothing. | A title that keeps changing its name each time it passes through. |
| `slug_ignores_case` | A title and its lowercase form give the same slug. | The same title names two different files, and `margin2org.py` compares slugs to decide whether a leading headline repeats the title, so a repeated title is kept. |
| `german_letters_are_spelled_out` | `ä ö ü ß` and their capitals become `ae oe ue ss`, as the notes README promises. | `Größe` becomes `groe`. |
| `keywords_are_never_empty_and_clean` | `keywords_from` always yields at least one valid keyword. | A note with an empty or malformed `#+filetags:` line. |

## Known finding: capital letters that are dropped

`slug_ignores_case` fails, and the failure is a defect in the code, not in the
check. `slugify` replaces the letters in `TRANSLITERATE` before it lowercases,
and the table lists capitals only for `Ä Ö Ü`. Eight other characters are
lowercased afterwards and then thrown away, where their lowercase forms are
spelled out. Found by trying every code point below U+30000:

| Character | Slug | Its lowercase form gives |
| --- | --- | --- |
| `Æ` | empty | `ae` |
| `Ø` | empty | `oe` |
| `Å` and the Ångström sign `Å` | `a` | `aa` |
| `Þ` | empty | `th` |
| `Ð` | empty | `d` |
| `Œ` | empty | `oe` |
| `ẞ` | empty | `ss` |

A counterexample in the code's terms: `slugify("Øl")` returns `l` and
`slugify("øl")` returns `oel`. A title such as `Ærlighed` is filed under
`rlighed`.

Until `slugify` changes, that one failing property is the expected baseline.
Any other property failing is new. Do not weaken the property or the generator
to make it pass; fix the code, or leave the failure and say so. When the code
is fixed, the whole run passes, and this section is deleted in the same change.

## Tool and why

Python property-based testing with Hypothesis, run on the real functions. The
code is a handful of pure functions over strings and a directory listing, and
the question is "for every input of this shape", which Hypothesis answers by
generating hundreds of directories and titles and shrinking a failure to a
minimal one. A model checker would verify a hand-written model of the code
rather than the code. The tool is pinned to `hypothesis==6.141.1`, run through
`uv` so that nothing is installed into a shared environment, on the
interpreter the scripts use (`#!/usr/bin/env python3`, which is Python 3.9 on
macOS). `uv` comes from `brew install uv`.

## Run it

From the repository root:

```sh
uv run --no-project --python 3.9 --with hypothesis==6.141.1 \
    python .agents/skills/verify-notes-identifiers/check_denotefile.py
```

It takes about eight seconds and prints one line per property. `EXAMPLES=2000`
in the environment raises the number of examples per property from its default
of 400. The run is derandomized, so the same code always gives the same
result. The check builds scratch directories and never touches the real notes
directory or the code under test.

To confirm that the check can still fail, run the mutation runner. It breaks a
copy of `denotefile.py` in nine known ways and requires each to be caught:

```sh
uv run --no-project --python 3.9 --with hypothesis==6.141.1 \
    python .agents/skills/verify-notes-identifiers/mutants.py
```

It takes about a minute. Every line must say `killed`. A `SURVIVED` line means
the checks no longer reach that part of the code, so extend the generators
before trusting a pass. A mutation whose text is no longer found is an error,
which means `denotefile.py` was refactored and the mutation list needs the new
text.

## Bounds and assumptions

- A pass covers generated cases, not every case. Directories hold up to 15
  taken seconds near the requested one, up to 6 unrelated names and an optional
  `attachments/`. Titles are up to 60 characters of arbitrary text, plus
  titles of 12 to 40 short words that run past the 80-character limit.
- The case test of `slugify` is exhaustive over single characters (every code
  point below U+30000), run once when the finding was recorded; the generated
  titles cover characters in combination.
- Unicode behaviour belongs to the Python build. The same result was seen on
  Python 3.9 and 3.13; rerun on another interpreter before trusting it there.
- The properties state what the README and the docstrings promise. If a change
  is meant to alter a promise, change the property and the documentation with
  it.

## Telling a bug from a modeling error

1. Read the counterexample. The checker prints it in the code's terms, for
   example `text='ẞ'`.
2. Run the real function on it: `python3 -c "import sys; sys.path.insert(0,
   'notes/.local/bin'); import denotefile as d; print(repr(d.slugify('ẞ')))"`.
3. If the real function gives the printed result and the result breaks a
   promise in the table, it is a bug in the code.
4. If it does not, or the promise is not one the code makes, the property or
   its generator is wrong. Fix the property, then run the mutants again.

## Coverage record

| Code | Where | Checked by |
| --- | --- | --- |
| `slugify`, `TRANSLITERATE`, `SLUG_LIMIT` | `notes/.local/bin/denotefile.py` | the four slug properties, `german_letters_are_spelled_out` |
| `free_identifier`, `IDENTIFIER`, `STAMP` | same | `identifier_is_free_and_earliest`, `name_carries_its_identifier` |
| `note_name`, `stamp_from_name`, `front_matter` | same | `name_carries_its_identifier`, `front_matter_matches_the_name` |
| `keywords_from` | same | `keywords_are_never_empty_and_clean` |

Not covered: `first_line`; `write_atomically` (that a reader never sees half a
file); the check-then-write gap between `free_identifier` and the write in
`margin2org.py`, where a file created by a sync client in between would not be
seen; everything else in `margin2org.py`, including the network calls and the
Pandoc conversion.

**Sync commit: `d59e624`**, the last commit that changed `denotefile.py`
before this check was written. To see whether the covered code has moved since,
including edits that are not committed yet:

```sh
git diff d59e624 -- notes/.local/bin/denotefile.py
```

No output means the check still describes the code. If there is output, read
it, update the properties and the coverage table where the change is
intentional, run the check and the mutants, and only then move the sync commit
forward to the commit at which they agree.
