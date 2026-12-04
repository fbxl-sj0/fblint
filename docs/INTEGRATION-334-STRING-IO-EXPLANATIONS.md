# Ruleset .334: string and formatted file-I/O explanations

Ruleset `.334` gives `FBL500`, `FBL510`, `FBL513`, `FBL514`, `FBL516` and
`FBL517` specific summaries and family labels based on their compiler-selected
initializer, string-operation and file-I/O inputs. Finding eligibility, IDs and
upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL500` | A compiler-valued initializer fills or exceeds the character capacity of a fixed ZString buffer, leaving no room for its terminator. Only complete compiler-owned initializer facts are reported; unknown encodings and conversions stay quiet. |
| `FBL510` | A compiler-valued initializer exceeds the capacity of a selected fixed-character copy. The rule compares known copy length with the target character capacity; unknown copy contracts or conversions remain quiet. |
| `FBL513` | A selected built-in LEFT/RIGHT count or MID start value is negative and produces no text. Negative MID length, which requests the remaining text, is a distinct accepted case. |
| `FBL514` | A selected assignment-MID call uses a compiler-valued replacement count that disagrees with the known source length. Only supported copy contracts and known character conversions are checked; unknown conversions remain quiet. |
| `FBL516` | A selected TRIM(ANY) operation removes its character set from both ends. Review whether one-sided trimming better expresses the intended format; the rule reports selected runtime identities only. |
| `FBL517` | A selected file INPUT or file-unit WRITE uses BASIC data formatting. Review whether the record format is intended; console WRITE output is excluded and each statement is reported once. |

The fixed-character rules require known initializer/copy contracts. The slice
rule distinguishes negative LEFT/RIGHT counts and MID start positions from
MID's negative-length remainder form. Assignment-MID checks use known source
lengths, while ANY trimming is a two-sided operation. FBL517 concerns BASIC
formatted file operations, not console output.

VS Code displays the summaries through Explain Inspection, hover and Browse
Inspection Rules. The corrected families, stable IDs and JSONL remain
available through the existing CLI; no extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_334` has SHA-256
`b133cf51b507f48a6850d0d8d54d929907998ff71a83c19899457244463d3c27` and reports ruleset `2026.12.334` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six explanations match the
runtime, generator and rule index; `--list-rules` shows the string/file-I/O
families. The VS Code-style `--engine all --list-rules` and `--engine all
--explain` calls work; JSONL and check listing are available. PowerShell is
unavailable, so the generator `-Check` mode was not run. No behavior fixture,
whole-tree suite or release promotion is claimed. The Linux default remains
`.292`, packaged Windows remains `.280`, and upstream inventory dispositions
are unchanged.
