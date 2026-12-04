<!--
    Project: fb-linter
    File: DECLARATION-NAME-POLICIES.md
    Purpose: Explain optional native type, procedure and formal naming checks.
    Responsibilities: Policy scope, original facts, exceptions and qualification.
    This file intentionally does NOT prescribe a default FreeBASIC naming style.
-->

# Original declaration naming policies

These three conventions run only when explicitly selected. Strict, portable
and style profiles retain their existing behavior. None offers an automatic
rename: changing public identifiers, aliases, overrides or include consumers
requires project-wide review.

| Selection | Project convention | Original declarations reviewed |
| --- | --- | --- |
| FBL-NAME-014 | CapWords type names | TYPE, UNION, ENUM and type aliases |
| FBL-NAME-015 | lowercase or snake_case procedure names | SUB, FUNCTION and named PROPERTY prototypes and bodies |
| FBL-NAME-016 | lowercase or snake_case formal names | Named original prototype and definition parameters |

For example:

```powershell
C:\fblint\fb_linter_easy_candidate.exe --no-config --require-semantic `
    --select FBL-NAME-014,FBL-NAME-015,FBL-NAME-016 `
    --compiler C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-declaration-names.exe project.bas
```

CapWords follows Ruff N801's actual predicate, not a guessed word splitter:
remove all leading private underscores, require an initial uppercase letter,
and reject later underscores. Acronyms and digits are allowed. The lowercase
checks reject ASCII uppercase letters; underscores and digits are uncased.
Accepted legacy dotted identifiers and BASIC type suffix normalization retain
the compiler's grammar. The compiler's accepted 128-character name is checked,
not a discarded token tail. FreeBASIC's case-insensitive resolution is unchanged.

The adaptation includes nominal enum and alias names because FreeBASIC spells
them through its type-declaration grammar. Enum members, fields, variables,
namespaces, references, result storage and callback-type formal names are not
misclassified as these declarations. Constructors, destructors and operators
have grammar-controlled procedure names; their actual named arguments still
participate in the formal policy. Implicit THIS, unnamed prototypes and the
variadic marker are not user identifiers.

Every overload is a real user-owned declaration, not a Python overload stub.
It is reviewed independently. Actual native override IDs exempt inherited
procedure and argument naming contracts; a name that merely resembles an
override is not an exemption. Source-owned foreign aliases and inherited
foreign ownership are exempt. Public first-party declarations remain advisory
under explicit selection. An EXTERN C block is not by itself evidence that a
TYPE has an externally imposed identifier. Translated naming conventions can
also use exact `--allowed-names` or initial-match POSIX extended
`--allowed-name-patterns`, which are case-insensitive. These are the existing
FreeBASIC configuration interfaces, not Python glob syntax.

## Evidence and publication

Type spelling capability 96 retains each accepted original type occurrence.
Formal capability and raw S/K/DCL/MR identities retain prototype and body names
separately across H canonicalization. A prototype can have no S name while its
K/DCL still preserves the written identifier. The implicit THIS exclusion uses
the native INSTANCEPARAM attribute, not its spelling.

Procedure capability 104 adds `procedure-declaration-spelling:<identity>`
beside every existing `procedure-abi-input:<identity>`. The receipt contains
the accepted case-preserving name, or empty text for grammar-controlled special
members. It reuses that occurrence's source-context LOC and symbol MR; it does
not fabricate an editable macro name. This closes the measured gap where two
wholly generated headers merge but have no DCL and the prototype S name loses
its original case. Older producers refuse this selected procedure policy.
Other selected policies need only their own capabilities.

Collectors require complete header/formal/type coverage and current ownership.
Physical source revisions and original case are checked for quiet and exempt
declarations before allowances or naming predicates. Generated declarations
use native MI/MR invocation anchors. Findings are staged, then published through
the existing suppression-aware bounded plan; incomplete evidence produces one
operational failure without partial findings. Advice and `--fix` do not write
source. Explicit source suppression and normal warning-exit policy remain usable.

The checkpoint receipts qualify the private candidate and independently read
Windows/Linux GCC/gas64 frontend models. Linux frontend evidence is not native
Linux execution. Installed binaries and unrelated shared edits are not qualified
or replaced by this batch. All work is in C:\fblint; no alternate source tree is
created. Controllers remove bounded GUID scratch under resolved prefix guards.

Upstream references: [N801](https://docs.astral.sh/ruff/rules/invalid-class-name/),
[N802](https://docs.astral.sh/ruff/rules/invalid-function-name/),
[N803](https://docs.astral.sh/ruff/rules/invalid-argument-name/).
Their implementation was read at Ruff commit
`874539b0b411239b07743a6bac2092e283227f02` before choosing the predicates.

<!-- end of DECLARATION-NAME-POLICIES.md -->
