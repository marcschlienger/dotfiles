"""Show that check_denotefile.py can fail: break a copy of denotefile.py in
known ways and confirm each break is caught.

    uv run --no-project --python 3.9 --with hypothesis==6.141.1 \
        python .agents/skills/verify-notes-identifiers/mutants.py

A mutant counts as killed when the properties that fail differ from the ones
that fail on the unmodified code.  A mutation whose text is not found in the
source is an error, so that a refactor cannot turn this into a silent no-op.
"""

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REAL = HERE.parents[2] / "notes/.local/bin/denotefile.py"

MUTANTS = [
    ("ignores identifiers reserved earlier in the run",
     "    taken |= set(reserved)\n", ""),
    ("ignores identifiers used in attachments/",
     "        taken |= {name[:15] for name in os.listdir(attachments)}\n", "        pass\n"),
    ("moves on by one second only once",
     "while stamp.strftime(STAMP) in taken:", "if stamp.strftime(STAMP) in taken:"),
    ("moves on by two seconds, skipping a free one",
     "stamp += timedelta(seconds=1)", "stamp += timedelta(seconds=2)"),
    ("reads fourteen characters of a name, not fifteen",
     "taken = {name[:15] for name in os.listdir(notes)}", "taken = {name[:14] for name in os.listdir(notes)}"),
    ("drops the identifier's T separator",
     'STAMP = "%Y%m%dT%H%M%S"', 'STAMP = "%Y%m%d%H%M%S"'),
    ("leaves a hyphen at the cut of a long slug",
     '    return slug[:limit].rstrip("-")', "    return slug[:limit]"),
    ("leaves hyphens at the ends of a slug",
     '.strip("-")\n    return', "\n    return"),
    ("does not spell out the sharp s",
     '"ß": "ss",', ""),
    ("spells letters out before lowercasing, so some capitals are dropped",
     '    text = text.lower()\n    for char, replacement in TRANSLITERATE.items():\n        text = text.replace(char, replacement)\n    text = unicodedata.normalize("NFKD", text)\n',
     '    for char, replacement in TRANSLITERATE.items():\n        text = text.replace(char, replacement)\n    text = unicodedata.normalize("NFKD", text.lower())\n'),
]


def failing(directory):
    env = dict(os.environ, DENOTEFILE_DIR=str(directory), EXAMPLES="150")
    out = subprocess.run([sys.executable, str(HERE / "check_denotefile.py")],
                         env=env, capture_output=True, text=True).stdout
    return set(re.findall(r"^FAIL\s+(\w+)", out, re.M))


def main():
    source = REAL.read_text()
    baseline = failing(REAL.parent)
    print(f"unmodified code fails: {sorted(baseline) or 'nothing'}")
    survivors = 0
    for name, old, new in MUTANTS:
        if source.count(old) < 1:
            print(f"ERROR  mutation text not found in denotefile.py: {name}")
            return 2
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "denotefile.py").write_text(source.replace(old, new, 1))
            caught = failing(tmp) - baseline
        print(f"{'killed  ' if caught else 'SURVIVED'} {name}" + (f"  <- {sorted(caught)[0]}" if caught else ""))
        survivors += not caught
    print(f"{len(MUTANTS) - survivors} of {len(MUTANTS)} mutants killed")
    return 1 if survivors else 0


if __name__ == "__main__":
    sys.exit(main())
