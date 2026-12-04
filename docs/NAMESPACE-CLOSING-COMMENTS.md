<!--
    Project: fb-linter documentation policies
    File: NAMESPACE-CLOSING-COMMENTS.md
    Purpose: Document the qualified native namespace closing-comment policy.
    Responsibilities: Options, ownership, source-manager exclusions and evidence.
    This file intentionally does NOT claim a whole-tree release or install an image.
-->
# Namespace closing comments

Ruleset `.145` adds `FBL-DOC-NS-001`, shared by
[llvm-namespace-comment](https://clang.llvm.org/extra/clang-tidy/checks/llvm/namespace-comment.html)
and its [Google alias](https://clang.llvm.org/extra/clang-tidy/checks/google/readability-namespace-comments.html).
The actual upstream implementation was reviewed in
[NamespaceCommentCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/NamespaceCommentCheck.cpp).
This is a style or explicitly selected documentation policy, not a language error.
Normal strict review does not require namespace comments.

```freebasic
Namespace Drawing.Shapes
    Dim As Integer ItemCount
End Namespace ' namespace Drawing.Shapes
```

The parser's accepted occurrence and selected namespace symbol establish the
scope. Native `BLK`/`BEND` pairs make `Namespace Drawing.Shapes` one dotted
opening and one closer, while separately nested declarations keep their own
comments. Reopening a symbol creates another occurrence; it is not deduplicated
away. Anonymous scopes use an explicit parser flag, not a generated name.

Apostrophe, actual `REM` and complete same-line `/' ... '/` comments are accepted.
Matching supports `namespace X`, `end namespace X` and `end of namespace X`,
with an optional final period. Anonymous comments can use bare `namespace`,
`anonymous namespace` or `unnamed namespace`. Native names compare without case.
A comment after a later colon-separated statement does not belong to the closer.
Unrelated block prose is not interpreted as a namespace marker.

| CLI option / configuration key | Default | Meaning |
| --- | --- | --- |
| `--namespace-short-lines` / `namespace-short-lines` | `1` | Exempt inclusive physical spans at or below this value; zero checks one-line scopes. |
| `--namespace-comment-spaces` / `namespace-comment-spaces` | `1` | Gap in the suggested closing-comment example, from 0 to 64 spaces. Existing correct gaps are not validated against this option. |
| `--allow-omitting-namespace-comments` / `allow-omitting-namespace-comments` | `false` | Permit missing or unrecognized comments, but still report recognized wrong names. |

`--no-allow-omitting-namespace-comments` restores the required-comment policy.
CLI settings override the configuration file; `--show-settings` exposes all three.
The inclusive physical span follows the upstream implementation, rather than
counting only executable or noncomment lines.

Macro-generated openings or closing keyword ranges and scopes split across
physical files follow the upstream source-manager exclusions. Body macros and
namespace-name macros do not create a blanket exemption. Logical `#Line` values
do not replace independently mapped physical locations.

Fresh file hashes and decoded byte/UTF-16 coordinates are checked before any
finding is published. Committed `remkeyword-active` and `escapestr` options
control the shared source lexer, including legacy keyword removal and escape
changes. Invalid or incomplete models refuse analysis atomically; they do not
fall back to a source namespace stack. Header-only inputs need a BAS root.
Real comment/closing-keyword sites retain source suppressions and deduplication.
`--fix` leaves source bytes unchanged.

## Qualification

`UPSTREAM-AUDIT-NAMESPACE-COMMENTS-145-QUALIFICATION.json` records:

- 94 independent policy cases and two Windows/Linux lexical-mode frontend controls;
- 50 anonymous-header, 29 loop, 24 default-call and 51 named-namespace cases;
- the existing product CLI suite plus the new effective-settings check;
- a source-read-qualified native build, installed-image identity and later source drift.

The candidate is `C:\fblint\fb_linter_namespace_candidate.exe`, SHA256
`0AE8A1FD420D1041B6E348CA60865E5F59C6EFE47711FE2CC7BF758B1E85CF42`.
It reuses the namespace compiler pinned by the previous checkpoint, SHA256
`94CE78D2CE0C51FC50A7DFA7496F866CE3CAA806BC28A1EB746E31D46CA5B35F`.
Neither the compiler nor the installed `.099` linter was replaced or rebuilt
for this batch. Linux checks use the real cross-target frontend, not native
Linux execution.

Installed strict lexical review of five changed FreeBASIC inputs found zero
errors and 75 warnings. The new policy has one reviewed routine-complexity
warning for its explicit native ownership and refusal guards. The remaining
warnings concern established integration code or deliberately changed lexical
modes in the fixture. No broad suppression or warning-free claim is made.

Seven unrelated/shared source files changed after the qualified build. Their
hashes are retained in the receipt; the frozen image, not the latest moving
whole tree, is qualified. Existing broader migration/header-import failures
remain outside this scoped gate. All source and test work stays in `C:\fblint`.

The newer `.147` easy candidate re-passes all 94 cases and both lexical-mode
controls. Its scoped gate explicitly isolates `FBL-RET-007` because the frozen
namespace producer lacks the new cleanup-exit capability; normal test defaults
remain full-profile. The `.145` receipt remains historical. The old private
image was checked for retirement, but tool policy blocked its removal. It
remains in the main folder as one 7.4 MB pending cleanup item, not an archive.

Reproduce this current scoped suite with:

```powershell
.\test_namespace_comments.ps1 `
    -LinterPath .\fb_linter_easy_candidate.exe `
    -CompilerPath C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-namespace.exe `
    -ProfileIgnore FBL-RET-007
```

The supplemental `fixtures\namespace_comment_lexical_modes.bas` must report
only `12:1` and `21:1` when selecting this rule under either frontend profile.
It intentionally removes `REM` as a keyword and later enables plain-string
escapes. Its two exact-site receipts are in
`UPSTREAM-AUDIT-NAMESPACE-COMMENTS-145-LEXICAL.json`.

<!-- end of NAMESPACE-CLOSING-COMMENTS.md -->
