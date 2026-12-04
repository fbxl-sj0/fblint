# Boolean literals: integration handoff

`modernize-use-bool-literals` is implemented as explicit-only lint
`FBL-BOOL-041`. This packet is ready for dedicated integration under
`build/bool-literals-work`; neither patch is applied and no inventory credit
is claimed. Keep the global goal open.

The original LLVM matcher, header, both tests, documentation and license are
pinned at `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in `upstream-sources.json`.
Actual integer-token receipts determine matches. Named constants, folded
arithmetic, floating literals, unary operators and numeric casts remain distinct.
Boolean assignment targets cover declarations, fields, arrays, defaults and
function results. Selected formal identities cover value/reference arguments
without changing overload selection. IF/ELSEIF, loop, IIf and AndAlso/OrElse
inputs supply their actual truth contexts. Conditional result arms are separate
matches only when the completed conditional reaches a Boolean context.

`bool-literals-ignore-macros` defaults to true in CLI/configuration and actual
workers. False reports physical invocation sites. Explicit casts use the cast
operator origin: a written `CBool(MACRO_VALUE)` is reported even with the default
policy, while a wholly generated cast is ignored. There is no automatic rewrite;
FreeBASIC True=-1 and selected conversions/overloads must be preserved.

The compiler gap was typed CONST initializers. The two-unit compiler patch keeps
the original RHS observation identity before conversion and publishes its accepted
destination after successful symbol creation, using existing assignment receipts.
New capability `constant-initializer-targets` distinguishes complete exporters.
The rule refuses older/reduced packets and missing capabilities atomically.
Existing generic readers accept the capability and existing destination properties;
no reader schema or runtime ABI change is needed. Other destination consumers may
now observe constant initializers, so combined acceptance remains owner work.

Qualified identities:

- Consumer: `916AEE020B7969C21FBD23B84D983248C4D980914AEE2E00B8117424712AE830` (BUILD04).
- Producer: `DAD121D8A5F0C750E7E5CFDF6C0292E4E984CFE69CB260A4C5E8DD256DB6548A` (PRODUCER01).
- Consumer adoption patch: `3CC6518D6682CD7F44DCA337DE817A2E5E61A22FBEB170D5319507D0C0D175DA`.
- Compiler adoption patch: `06D8875B0E06AA6A2B9A36B20A3BAB16882F7EBF29176F572FC947D6A9C2D681`.

The final native receipt passes 10 controls, including 24
baseline sites, 26 with macro reporting, Win64/Win32/Linux, GAS64, binary packets,
typed constants and original matcher boundaries. All 18
completeness/refusal controls pass without partial findings. All
16 CLI, engine, profile, include, suppression, remap, config,
fix-preservation and actual two-root jobs1/4 controls pass. Both default and
nondefault macro policies have identical ordered findings at jobs1/4.
Six producer checks preserve generated C and compiler diagnostics across three
targets. Twelve affected BASIC files pass installed strict source lint, 0/0/0.
Both patches pass current nonmutating applicability checks.

Only two compiler objects were rebuilt; one consumer and one producer are retained.
The archived runtime path was retired, so the private producer uses SDK runtime
libraries. Its normalized PE differs from installed .268. Six unchanged-baseline
comparisons with explicit `-semantic-extra-facts all` match code/model/diagnostics;
six final comparisons preserve code/diagnostics after the observation change.
The archived object graph has different optional-fact defaults; explicit requests
pin the comparison scope. This is bounded producer evidence, not installed-pair
or whole-compiler acceptance. Runtime libraries were not rebuilt or installed.

Final receipts are listed in `BOOL-LITERALS-READY01.json`. BUILD01-03,
NATIVE01, CONTRACTS01, PROTOCOL01 and LINT01 are superseded prototypes. The first
runtime crash was a caller buffer-allocation error, corrected before final
qualification. PROTOCOL01's style check disabled facts required by another style
provider; the final control uses a complete supplied packet. No unrelated broad
suite was run. Shared sources, installed images and prior READY packets remain
untouched. Dedicated integration owns application, generated registry, combined
build/qualification, installation and official inventory credit.

<!-- end of UPSTREAM-BOOL-LITERALS-HANDOFF.md -->
