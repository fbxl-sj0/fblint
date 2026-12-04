# Ruleset .330: legacy source-policy explanations

Ruleset `.330` gives `FBL004`, `FBL005`, `FBL007`, `FBL008` and `FBL012`
specific summaries based on their source checks. It also corrects the rule-list
family labels for portability, correctness, security and debug-output advice.
Finding eligibility, rule IDs and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL004` | The first source byte above ASCII 0x7F in an owned file is reported unless a Unicode BOM or #DEFINE UNICODE source opt-in is present. This asks for encoding agreement review; it does not prove the compiler and editor disagree. |
| `FBL005` | A physical source line, after leading whitespace is skipped, begins with <<<<<<<, ======= or >>>>>>>. This flags likely merge-conflict markers; it does not determine whether the marker was left unresolved. |
| `FBL007` | Under portable rules, a compiler-valued string has an absolute Windows drive prefix (X:\ or X:/). This is a portability review prompt, not proof of filesystem access; recognized search-pattern literals are excluded. |
| `FBL008` | A source line contains PASSWORD, SECRET or API_KEY after string literals are removed. Declaration-only lines, all-uppercase macro-like constant assignments and imported Declare Function comments are quiet. This is a lexical review cue, not proof that a credential value exists or is disclosed. |
| `FBL012` | An executable console-style PRINT/WRITE line contains a quote character and lacks the __FB_DEBUG__ marker or output-ownership cues in its header, path or routine name. This heuristic suggests centralized debug logging; it does not prove the text is debug output. |

The checks are explicit review cues. FBL004 reports the first non-ASCII byte
unless a Unicode BOM or `#DEFINE UNICODE` opt-in is present. FBL005 recognizes
merge marker prefixes after indentation. FBL007 inspects compiler-valued
absolute Windows path strings under portable rules. FBL008 strips string
literals before checking credential vocabulary. FBL012 uses console statement,
quote-character, header, path and routine-name cues; it does not prove output
is diagnostic.

The corrected family labels flow through `--list-rules` and the VS Code rule
browser. Explain Inspection, hover, stable IDs and JSONL remain available to
editor and AI clients; no extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_330` has SHA-256
`0fd27c3b4910ddeec7f129c7dc23dc65d544ab515f8fe754f926fa721a7b6765` and reports ruleset `2026.12.330` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All five explanations match the
runtime, generator and rule index; `--list-rules` shows the corrected family
labels. The VS Code-style `--engine all --list-rules` and `--engine all
--explain` calls work; JSONL and check listing are available. PowerShell is
unavailable, so the generator `-Check` mode was not run. No behavior fixture,
whole-tree suite or release promotion is claimed. The Linux default remains
`.292`, packaged Windows remains `.280`, and upstream inventory dispositions
are unchanged.
