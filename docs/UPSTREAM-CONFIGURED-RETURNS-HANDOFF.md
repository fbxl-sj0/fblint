# Configured checked returns

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\configured-returns-work`.
Parent POSIX READY:
`BD764B67A273554C1BAE92BF0E7B70AD50E1B1AFD3DF43F325C82B45E1A85322`.

FBL-RET-008 now accepts explicit project contracts through
`--checked-return-functions` and `--checked-return-types`. The corresponding
configuration keys have the same names and are visible through
`--show-settings`. Empty values add no contracts. Existing status policies
and the parent's 62 C/POSIX default names remain active independently.

Each value is a semicolon-separated list of case-insensitive PCRE expressions.
The union of function and return-type matches selects the policy. Patterns
are bounded to 2048 input bytes and 128 nonempty entries, compiled with the
existing UTF/UCP regex helper, and matched under per-match and root work
limits. Invalid patterns fail before source analysis. Regex handles are
released on both successful and refused root analysis.

Examples:

    checked-return-functions="^API\\.FETCH$;^DATABASE\\.COMMIT$"
    checked-return-types="^API\\.STATUSVALUE$;^API\\.STATUSVALUE PTR$"

The configuration reader preserves these backslashes. The examples match
compiler-qualified names with dots between namespace/type/procedure owners.
A function-name match selects all overloads with that name. Methods use their
actual owner type; external aliases do not replace the declared FreeBASIC
name for this explicit project policy. Return types use the logical declared
type, including String results before cleanup lowering and ByRef results
before wrapper lowering. Type aliases resolve to their canonical nominal
target. Const and ByRef return qualifiers do not create another type name.
Each pointer level appends ` PTR`, so a status value and its address can be
selected separately. Operators use `OPERATOR.` plus the compiler operator
text. Primitive names use the compiler's canonical primitive type spelling.

Original compiler discard decisions and selected bindings establish each
finding. Written call text is not searched for a guessed target or type.
Consumed calls, Sub calls and unresolved indirect targets stay quiet. Missing
required type, ownership, discard observations or capability records refuse
publication atomically. Fresh source is required even for clean roots.
An explicit policy and a default library policy produce one RET-008 finding
for a matching call. FBL-ERR-009 remains an independent status policy.
Arguments and callbacks may have effects; there is no deletion or rewrite.

Three logical consumer changes:

- src/fb_linter_checked_returns.bi: bounded policies and canonical names/types.
- src/fb_linter_discarded_status_rules.bi: original call policy and deduplication.
- src/fb_linter.bas: options, configuration, help, settings and explanation.

Patch: `configured-returns-consumer-adoption.patch`, SHA256
`5D1D65A18D50576DC5E6C6B17886B88D39176785540C48BAB9124343AE9DAB3A`.
The adoption receipt retains exact preimages and byte-exact replay. Compose
after the sealed POSIX parent and reconcile intervening shared edits. This
worker has not applied shared implementation changes.

Consumer: `C:\fblint\build\configured-returns-work\fb_linter.exe`
SHA256 `E330FB9E56937A628275E2D6C02EC4920D69F5A1308BDF8224803E6D838C6495`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The runtime-checked streamed build passes with 820 source graph files,
878 actual includes and zero source drift. Existing compiler facts suffice;
no compiler rebuild, format, registry or default-policy change is needed.

All 58 focused checks pass: direct 15, controls 10, workflows 23, neighbors 6,
native 1, project 2 and adoption 1. Exact sites agree on Win64/Win32 text
models and a Linux stable-v1 binary model. These are compiler-model checks,
not native Win32/Linux execution. Coverage includes qualified names,
overloads, aliases, ByRef/String results, methods, pointer distinctions,
macros, consumed results and duplicate-policy suppression. Nine atomic
refusals cover absent capabilities/types/owners/discard records, invalid
pointer depth and stale source. CLI/configuration, uppercase value routing
during discovery, settings, suppression, no-semantic, ignore, stable fixes,
eight malformed policies and three source encodings pass. Two actual roots
with jobs 1/2 retain three findings with shared-header deduplication. Default
28 C and 34 POSIX contracts and the original status/process/image findings
match their exact sealed parent inputs. Configured policies do not activate
ERR-009 for an unrelated function.

The native String-returning function runs for both the discarded and consumed
calls and prints:

    CHECKED_RETURN_NATIVE 2 failure

Strict installed source lint covers all 17 changed/fixture BASIC files:
zero errors and four inherited main-file warnings, identical by rule/message
to the parent. Generated consumer/fixture C and object files were removed,
freeing 112364099 bytes. One current consumer and one small native executable
remain. No source-tree or executable archives were created.

The parent retains the original clang-tidy implementation used as reference.
This FreeBASIC policy is additive, uses FreeBASIC-qualified/type names and
does not claim identical C++ regular-expression/type spelling. C++ standard
library defaults and whole-upstream equivalence remain unclaimed.

Dedicated integration owns shared composition, combined acceptance,
installation and official inventory decisions. Shared application 0,
combined/current-source acceptance 0, installed 0 and inventory credit 0.
Preserve peer reservations and sealed parents. The full campaign remains active.
