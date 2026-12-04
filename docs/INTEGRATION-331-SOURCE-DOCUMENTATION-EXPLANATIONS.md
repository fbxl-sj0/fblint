# Ruleset .331: source documentation rule explanations

Ruleset `.331` gives `FBL020` through `FBL026`, `FBL030`, `FBL031` and
`FBL032` specific summaries of the file-header, footer and section-structure
checks. It also corrects their rule-list family from generic core analysis to
documentation. Finding eligibility, IDs and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL020` | Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain PROJECT:. Strict-header mode always checks it. The test checks marker presence only and does not validate the project name. |
| `FBL021` | Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain FILE:. Strict-header mode always checks it. The test checks marker presence only and does not validate the written filename. |
| `FBL022` | Unless relaxed header policy accepts a useful opening comment, the current basename must appear case-insensitively somewhere in the first 60 lines. This substring check is separate from the FILE: marker and does not validate a field value. |
| `FBL023` | Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain PURPOSE:. The test checks marker presence only, not whether the following prose explains the file purpose. |
| `FBL024` | Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain RESPONSIBILITIES:. The test checks marker presence only, not the listed responsibilities. |
| `FBL025` | Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain THIS FILE INTENTIONALLY DOES NOT CONTAIN:. The test checks the phrase only, not whether the exclusions are complete. |
| `FBL026` | The first nonblank source line must begin with an apostrophe comment or a FreeBASIC block-comment opener. This check does not validate the header fields or require the block comment to close there. |
| `FBL030` | Strict-header mode requires the last nonblank line to contain END OF followed by the current basename, or a path ending in that basename. C/BASIC closing comment delimiters are stripped when present; comment syntax itself is not required. |
| `FBL031` | A recognized apostrophe-style three-line section banner with a comment title must use exactly 73 dashes on both divider lines. C-style block-comment dividers are normalized; compiler-style double-apostrophe banners are handled separately. |
| `FBL032` | Files longer than 500 lines need at least one recognized section banner or three simple double-apostrophe headings. Generated headers and external include bindings are excluded; simple headings are short and omit colon, parentheses, TODO and FIXME text. |

The first six header checks use the first 60 lines and, outside strict-header
mode, can be skipped when an existing useful opening comment is recognized.
They check marker presence and filename text, not prose quality. FBL030 is
strict-header-only. FBL031 checks the exact three-line apostrophe banner form;
FBL032 applies the large-file threshold and accepts recognized banners or
simple headings.

VS Code uses the corrected documentation family in Browse Inspection Rules;
the summaries are available through Explain Inspection and hover. Stable rule
IDs and JSONL remain available to editor and AI clients; no extension source
change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_331` has SHA-256
`a20a421cef87e7ea3266f20a7d4b872b1f8084d0d7bc0a570e78579ab7b67ded` and reports ruleset `2026.12.331` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All ten explanations match the
runtime, generator and rule index; `--list-rules` groups them under documentation.
The VS Code-style `--engine all --list-rules` and `--engine all --explain` calls
work; JSONL and check listing are available. PowerShell is unavailable, so the
generator `-Check` mode was not run. No behavior fixture, whole-tree suite or
release promotion is claimed. The Linux default remains `.292`, packaged
Windows remains `.280`, and upstream inventory dispositions are unchanged.
