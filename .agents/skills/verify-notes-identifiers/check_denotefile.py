"""Property checks for notes/.local/bin/denotefile.py.

Run with the pinned tool (see SKILL.md):

    uv run --no-project --python 3.9 --with hypothesis==6.141.1 \
        python .agents/skills/verify-notes-identifiers/check_denotefile.py

The module under test is imported from the directory named by the environment
variable DENOTEFILE_DIR, which defaults to the real one; mutants.py points it
at a deliberately broken copy.  Exit status is 0 only if every property holds.
"""

import contextlib
import io
import os
import sys
import tempfile

# Keep Hypothesis's cache out of the repository.
os.environ.setdefault("HYPOTHESIS_STORAGE_DIRECTORY",
                      os.path.join(tempfile.gettempdir(), "hypothesis-verify-notes-identifiers"))
from datetime import datetime, timedelta
from pathlib import Path

from hypothesis import HealthCheck, given, settings, strategies as st

REPO = Path(__file__).resolve().parents[3]
SOURCE = Path(os.environ.get("DENOTEFILE_DIR", REPO / "notes/.local/bin"))
sys.path.insert(0, str(SOURCE))
import denotefile as dn  # noqa: E402

# One setting for every property: reproducible, no example database on disk.
CONFIG = settings(max_examples=int(os.environ.get("EXAMPLES", "400")),
                  derandomize=True, database=None, deadline=None,
                  suppress_health_check=list(HealthCheck))

# ---- free_identifier: a note's identifier is never one already in use -----

STAMPS = st.datetimes(min_value=datetime(2000, 1, 1),
                      max_value=datetime(2099, 12, 31, 23, 58, 0))
# Which seconds after the requested one are already taken, in each place the
# function is documented to look.
OFFSETS = st.sets(st.integers(0, 14), max_size=15)
# Other names that sit in a notes directory and carry no identifier.
FILLER = st.sets(st.text(alphabet="abcdefghijklmnopqrstuvwxyz0123456789-_.",
                         min_size=1, max_size=24).filter(lambda n: n != "attachments"),
                 max_size=6)


def second(stamp, offset=0):
    return (stamp.replace(microsecond=0) + timedelta(seconds=offset)).strftime(dn.STAMP)


@given(STAMPS, OFFSETS, OFFSETS, OFFSETS, FILLER)
@CONFIG
def identifier_is_free_and_earliest(stamp, in_notes, in_attachments, reserved, filler):
    """The result is not in use anywhere, and no earlier free second was skipped."""
    with tempfile.TemporaryDirectory() as tmp:
        notes = Path(tmp)
        for name in filler:
            (notes / name).touch()
        for k in in_notes:
            (notes / f"{second(stamp, k)}--title__tag.org").touch()
        if in_attachments:
            (notes / "attachments").mkdir()
            for k in in_attachments:
                (notes / "attachments" / f"{second(stamp, k)}--file__tag.pdf").touch()
        reserved_ids = {second(stamp, k) for k in reserved}
        before = sorted(os.listdir(notes))

        got = dn.free_identifier(notes, stamp, reserved=reserved_ids)

        taken = {n[:15] for n in os.listdir(notes)} | reserved_ids
        if (notes / "attachments").is_dir():
            taken |= {n[:15] for n in os.listdir(notes / "attachments")}
        assert got >= stamp, f"{got} is earlier than the requested {stamp}"
        assert got.strftime(dn.STAMP) not in taken, f"{got.strftime(dn.STAMP)} is already in use"
        gap = stamp.replace(microsecond=0)
        while gap < got.replace(microsecond=0):
            assert gap.strftime(dn.STAMP) in taken, f"skipped the free second {gap.strftime(dn.STAMP)}"
            gap += timedelta(seconds=1)
        assert sorted(os.listdir(notes)) == before, "the call changed the directory"


# ---- file names: the identifier is the first fifteen characters -----------

SLUGS = st.from_regex(r"[a-z0-9]+(-[a-z0-9]+)*", fullmatch=True)
KEYWORDS = st.lists(SLUGS, min_size=1, max_size=4)


@given(STAMPS, SLUGS, KEYWORDS)
@CONFIG
def name_carries_its_identifier(stamp, slug, keywords):
    """free_identifier reads name[:15]; note_name and stamp_from_name must agree."""
    name = dn.note_name(stamp, slug, keywords)
    assert name[:15] == stamp.strftime(dn.STAMP), name
    assert dn.stamp_from_name(name) == stamp.replace(microsecond=0)
    assert dn.IDENTIFIER.fullmatch(name[:15])


@given(STAMPS, st.text(max_size=40), KEYWORDS)
@CONFIG
def front_matter_matches_the_name(stamp, title, keywords):
    """The identifier line of the front matter is the one in the file name."""
    lines = dn.front_matter(title, stamp, keywords)
    ident = [l for l in lines if l.startswith("#+identifier:")]
    assert len(ident) == 1
    assert ident[0].split()[-1] == dn.note_name(stamp, "x", keywords)[:15]
    assert lines[2] == "#+filetags:   :" + ":".join(keywords) + ":"


# ---- slugify: what ends up in a file name ---------------------------------

SPELLED_OUT = "ÄÖÜäöüßẞÆØÅÞÐŒæøåþðœ"
TEXT = st.text(alphabet=st.one_of(st.characters(), st.sampled_from(SPELLED_OUT)), max_size=60)
# Titles past the slug limit, made of short words so that the cut can land on a
# hyphen; without these the code that trims a long slug is never reached.
LONG = st.lists(st.text(alphabet="abcdefghij", min_size=1, max_size=9),
                min_size=12, max_size=40).map(" ".join)


@given(st.one_of(TEXT, LONG))
@CONFIG
def slug_is_a_clean_file_name_part(text):
    slug = dn.slugify(text)
    assert slug == "" or dn.re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", slug), repr(slug)
    assert len(slug) <= dn.SLUG_LIMIT, len(slug)


@given(st.one_of(TEXT, LONG))
@CONFIG
def slug_is_stable(text):
    once = dn.slugify(text)
    assert dn.slugify(once) == once, f"{once!r} -> {dn.slugify(once)!r}"


@given(TEXT)
@CONFIG
def slug_ignores_case(text):
    """A title and its lowercase form name the same note."""
    assert dn.slugify(text) == dn.slugify(text.lower()), \
        f"{dn.slugify(text)!r} != {dn.slugify(text.lower())!r}"


def slug_ignores_case_for_every_character():
    """Exhaustive over single characters: every code point below U+30000."""
    bad = [c for c in map(chr, range(0x20, 0x30000)) if dn.slugify(c) != dn.slugify(c.lower())]
    assert not bad, f"{len(bad)} characters differ, for example {bad[0]!r}"


def german_letters_are_spelled_out():
    """The README promises that these are spelled out, not stripped."""
    expected = {"ä": "ae", "ö": "oe", "ü": "ue", "ß": "ss",
                "Ä": "ae", "Ö": "oe", "Ü": "ue"}
    for letter, spelled in expected.items():
        assert dn.slugify(letter) == spelled, f"{letter!r} -> {dn.slugify(letter)!r}, not {spelled!r}"
    assert dn.slugify("Größe für Ärzte") == "groesse-fuer-aerzte"


@given(st.text(max_size=60))
@CONFIG
def keywords_are_never_empty_and_clean(spec):
    keywords = dn.keywords_from(spec)
    assert keywords, "no keyword at all"
    for word in keywords:
        assert dn.re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", word), repr(word)


PROPERTIES = [identifier_is_free_and_earliest, name_carries_its_identifier,
              front_matter_matches_the_name, slug_is_a_clean_file_name_part,
              slug_is_stable, slug_ignores_case, slug_ignores_case_for_every_character,
              german_letters_are_spelled_out,
              keywords_are_never_empty_and_clean]


def main():
    failed = []
    for prop in PROPERTIES:
        try:
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                prop()
            print(f"ok    {prop.__name__}")
        except Exception as error:  # hypothesis raises the failing assertion
            failed.append(prop.__name__)
            print(f"FAIL  {prop.__name__}: {str(error).splitlines()[0][:100] if str(error) else type(error).__name__}")
            for note in getattr(error, "__notes__", []):
                if note.startswith("Falsifying example"):
                    print("        counterexample: " + " ".join(note.split())[len("Falsifying example: "):][:150])
    print(f"{len(PROPERTIES) - len(failed)} of {len(PROPERTIES)} properties hold"
          f" ({CONFIG.max_examples} examples each, derandomized)")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
