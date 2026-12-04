<!--
    Project: fb-linter upstream audit
    File: PROCEDURE-RESULT-AUDIT-129.md
    Purpose: Describe original Function result typing and the method review.
    Responsibilities: Record native evidence, compatibility, verification and counts.
    This file intentionally does NOT claim an installed release or full aggregate run.
-->

# Procedure result type policies

FBL-DECL-020 checks the result type actually written in each compiler-accepted
Function header, rather than the result type of its final merged signature.
The qualified private image passes 62 focused product cases and all fifteen
selected regression suites. Three implemented counterparts and three language
dispositions reduce the verified backlog from 751 to 745. There are 421
deferred, 324 partial, 230 mapped and 2,127 not applicable entries out of 3,102.

## Original headers and native visibility

An implicit legacy Function result is diagnosed at its original header.
Declarations and bodies are independent occurrences, even when they resolve
to the same procedure. An explicitly typed prototype does not prove that its
body wrote a result type, and an explicitly typed body does not repair an
implicit prototype. Native public/private visibility selects the appropriate
policy; an underscore in the name is not a visibility declaration.

The accepted evidence covers namespaces, included files, continued headers,
macro-produced headers and multiple headers from one expansion. Explicit AS
and permitted suffixes are controls. QB receives suffix guidance instead of
an AS recommendation. Inactive source is excluded by compiler ownership.
The effective dialect comes from the compiler, including forced language
options, not from a scan for a particular #lang spelling.

The existing rule remains opt-in. For the private audit image:

```powershell
.\return-types-129\fb_linter.candidate.exe --no-config --require-semantic --select FBL-DECL-020 --compiler .\return-types-129\fbc.producer.exe program.bas
```

Missing or damaged required facts refuse the analysis before findings are
published. Compiler-less input stays quiet; it does not activate the removed
local signature approximation. No result type or ABI is rewritten automatically.
FreeBASIC is not described as having VBA's Variant default.

## Individual upstream decisions

| Upstream entry | Decision | FreeBASIC behavior |
| --- | --- | --- |
| [Rubberduck ImplicitVariantReturnType](https://raw.githubusercontent.com/rubberduck-vba/Rubberduck/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitVariantReturnTypeInspection.cs) | Mapped to FBL-DECL-020 | Omitted written Function results in accepted legacy headers. The counterpart is omission, not a Variant type claim. |
| [Ruff ANN201](https://docs.astral.sh/ruff/rules/missing-return-type-undocumented-public-function/) | Mapped to FBL-DECL-020 | Public Function result omission, using native visibility. |
| [Ruff ANN202](https://docs.astral.sh/ruff/rules/missing-return-type-private-function/) | Mapped to FBL-DECL-020 | Private Function result omission, independently of naming conventions. |
| [Ruff ANN204](https://docs.astral.sh/ruff/rules/missing-return-type-special-method/) | Not applicable | Constructors, destructors, setters and void operators have fixed void signatures. Value operators require explicit results. A Property without AS is a setter, not an implicitly typed getter. |
| [Ruff ANN205](https://docs.astral.sh/ruff/rules/missing-return-type-static-method/) | Not applicable | Static TYPE methods use the modern grammar, which rejects a Function without its result type. Legacy classes are rejected. |
| [Ruff ANN206](https://docs.astral.sh/ruff/rules/missing-return-type-class-method/) | Not applicable | FreeBASIC has instance and static methods, not Python's class-bound receiver category. Modern value-returning methods require explicit results. |

The last three decisions are not three extra implementations. Positive native
method fixtures and negative compiler controls establish the grammar boundary.
The controls observe errors 147 for omitted modern Function/static results,
146 for a legacy method declaration, 68 for an omitted value-operator result
and 191 for a supposed zero-argument getter without AS.

## Receipt and reader changes

The additive schema-27 `procedure-typing-inputs` capability supplies one K
receipt per original header. Its decoded payload has five tab-separated
fields: statement identity, prototype/definition role, routine kind, written
result form and exported flag. Validation checks field bounds, native kind,
module ownership, uniqueness and coverage of accepted named headers.
Source digests and physical or proved macro sites must agree before reporting.
The final ABI result type cannot substitute for the written result form.

Shared reader repairs retain original default parameters after prototype/body
merging. G describes the final callable signature, which can omit a retired
definition's default. Original K/H initializer relationships remain valid.
Their index now belongs to K; H's alias slot remains available to the later
initializer-flow index. Generated unnamed formals use positive parser
role/type/mode receipts without acquiring a fabricated name range.

Numeric assignment receipts are not required for pointer, string or aggregate
defaults. When present they must agree with initialization. Named source
formals still require the exact source-assignment target, and every default
requires its original formal and initializer root. A regression fixture covers
named pointer/string defaults and a generated unnamed pointer. Removing the
named target evidence is a tested refusal, not a reason to guess.

Original IIf input receipts provide exact condition/true/false identities
before folding. Their namespace marker proves builtin occurrence ownership,
not a callable binding. Complete three-field payloads, earlier expression
identities and statement/module ownership are checked. Repeated same-span
observations can inherit proved argument roles from a direct predecessor;
this does not infer value or type equivalence. Older producers retain the
existing conditional observation path.

The reader also accepts the producer's additive procedure-return and legacy
branch statement kinds while retaining refusal of unknown kinds. Precomputed
symbol-class lookups avoid a bootstrap compiler temporary-lifetime defect
exposed by parameter defaults. FBC itself is not changed or rebuilt.

## Verification and resources

The fixed image has SHA256
`F07469118BCE72A452FA3B4E701A54772000E565F07E4A1BF3DA297A0133B52F`.
It is built from 176 frozen production BAS/BI inputs, totaling 4,963,451 bytes,
using the existing link compiler. One private output slot is reused; there is
no executable backup chain. The build succeeds with 22 generated-C advisories.

All 62 product cases pass. The surrounding fifteen-suite gate includes 118
default-declaration cases, 51 parameter-mode cases, 56 formal-span cases,
39 native-security cases and 34 descriptor-policy cases. Both current and
older producer reader checks pass 113 schema cases. Older producers remain
readable, but selected result typing requires the new capability and refuses
unsupported evidence rather than falling back to a local parser.

Installed fblint checks nineteen production/fixture/probe files with zero
errors and 61 reviewed advisories. This is supplementary source advice, not
the fixed private image's product proof. The private include uses caller-side
Include Once; shared table ownership, complexity and isolated endian advice
do not warrant broad suppression or dummy reads.

Cleanup removes 35 owned regenerable outputs, totaling 13,998,670 bytes,
including generated C/assembly/models and temporary reader executables.
Sources, the frozen snapshot, current images and receipts remain. C:\fblint,
C:\FreeBASIC and the compiler source are not written by this batch.

The fifteen selected suites are not a fresh run of all 124 registered suites.
Linux coverage is compiler frontend/model evidence, not native Linux execution.
The private image is not installed. Default/IIf reader repairs and expanded
partial-rule tests do not add whole-entry closures.

See [the fixed-image qualification](UPSTREAM-AUDIT-PROCEDURE-RESULTS-129-QUALIFICATION.json),
[individual mapping decisions](procedure-result-mappings-129.csv),
[conditional receipt behavior](NESTED-CONDITIONAL-CHECKS.md) and the
[authoritative progress ledger](audit-progress.json).

<!-- end of PROCEDURE-RESULT-AUDIT-129.md -->
