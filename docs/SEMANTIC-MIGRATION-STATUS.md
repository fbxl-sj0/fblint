# Semantic migration status

The requested scope is every rule that guesses types, bindings, values or
execution from source text. Lexical formatting, comments and documentation
policies remain lexical where their actual subject is source spelling. This
completes the original heuristic migration; catalog completion remains separate.

The original inventory contains 423 heuristic or mixed rule IDs. Of these,
423 are verified: 387 semantic replacements and 36 complete fallback
retirements. There are 0 remaining IDs, so the migration is 100.0% complete
by rule count. The other catalog entries are 68 existing semantic rules,
72 lexical policies and two entries with no implementation. These disjoint
groups account for all 565 original catalog IDs.

The completed source is in C:\fblint. Compiler additions are in
C:\Nextcloud\games\FreeBASIC_packages\fbc. Final validation uses the private
assignment-linter.exe and fbc_next.exe in the compiler's
out/semantic-lint-migration directory. These binaries have not replaced the
installed linter or compiler. E:\fblint-audit-active remains untouched because
it belongs to the other session.

FBL101 now uses actual GOTO statement identities, native branch targets and
accepted source label nodes in parser order. Source token and target scanners
are removed. All 29 cases passed, including inline/numeric labels, shifted block
comments, actual macro transfers, includes, targets and encodings. FBL112 now
uses structured compiler diagnostics with the new unclosed-procedures capability.
The compiler observes an open procedure at EOF, even beneath an unfinished inner
block; rejected END recovery is retained as the actual parser state. No rejected
AST model becomes authoritative. Its source EOF publisher and counters are
removed. All 24 rule cases, nine producer cases and 159 production/independent
reader mutation cases passed. Compiler console diagnostics and accepted emitted
code are unchanged with the observer enabled. Evidence is in backward-goto-rule-results.json,
unclosed-routine-rule-results.json and unclosed-producer-results.json under
out/semantic-lint-migration. The routine-limit suite was refreshed: all 33 cases passed.

FBL704 and FBL705 now associate selected transfers with a preceding TCP OPEN
request through typed unit identities and native predecessor paths. Actual
writes, escapes, closes, unknown calls and merged flow stop the association.
Timeouts use compiler values and runtime option grammar; PUT examines original
typed scalar, array and inline-record storage before its Any conversion.
All 55 cases passed, including real integer storage without type-name spelling,
reopens, unit separation, macros, includes, targets and encodings. The source
handle sets, timeout-constant scopes, option-expression parsers and publishers
are removed. Evidence is in tcp-transfer-rule-results.json and tcp-source-style.log
under out/semantic-lint-migration.

FBL702 and FBL703 now use selected TCP runtimes and compiler-valued option
strings. Runtime grammar determines host exposure and the final service port,
including duplicate keys, C whitespace, NUL termination and numeric limits.
The source publishers and literal-port scanners are removed. All 44 cases
passed across named/folded values, dynamic controls, macros, includes, targets,
encodings and suppression. Evidence is in tcp-options-rule-results.json under
out/semantic-lint-migration.

FBL110, FBL111 and FBL113 now use accepted statement ranges, actual procedure
owners, compiler block trees and original CASE groups. Their routine counters,
branch scanner and SELECT stacks are removed. The physical code-line unit
retains comment and literal-only fragment handling, while compiler ownership
excludes inactive text and counts macro invocations at their actual sites.
All 33 dedicated cases and 40 existing statement-metric cases passed, including
exact thresholds, sibling ELSEIF arms, inline decisions, complex versus simple
CASE tables, macros, includes, compatibility dialects, targets and encodings.
Source checks passed across four files with zero errors and 43 recorded warnings.
Evidence is in routine-policy-rule-results.json and routine-policy-source-style.log
under out/semantic-lint-migration.

FBL520 and FBL521 now use original implicit-dimension inputs, accepted OPTION
BASE routes, effective dialect contexts and real LBOUND/UBOUND receipts. Their
source flags, bound spelling checks and helper parsers are removed. All 38
cases passed, including mixed dimensions, placeholders, folded static queries,
macros, includes, three compatibility dialects, two targets and six encodings.
Modern FB is excluded from OPTION BASE advice because it rejects that directive.
The bound-query reminder retains its original module convention and does not
claim that an array is traversed. Source checks passed across five files with
zero errors and 437 recorded warnings. Evidence is in
array-module-rule-results.json and array-module-source-style.log under
out/semantic-lint-migration.

FBL701, FBL733, FBL734 and FBL737 now use compiler-selected TCP and graphics
runtimes, actual mode/coordinate values, result edges and routine ownership.
The source publishers, global screen flags and result-name parser are removed.
All 32 dedicated cases and the preceding 31 runtime cases passed. Constant
mode 13 includes names and folding; legacy SCREEN has no status requirement.
Screen state observations affect their actual routine, and visibility/clipping
requests alone do not count as cursor movement. Source checks passed across
four files with zero errors and 436 recorded warnings. Evidence is in
graphics-runtime-rule-results.json and runtime-platform-checkpoint.json under
out/semantic-lint-migration.

FBL102, FBL700, FBL710, FBL720, FBL730, FBL731, FBL740 and FBL750 now
use actual selected runtime aliases and existing target policy. The source
substring publishers are removed. All 31 cases passed, including each selected
ID, nested and discarded calls, source lookalikes, macros, includes, suppressions,
Windows/Linux/abstract embedded policies and six encodings. Compiler-selected
console OPEN is excluded from filesystem advice. No fixture performs actual
I/O or starts a thread. Source checks passed across five files with zero errors
and 436 recorded warnings. Evidence is in runtime-platform-rule-results.json
and runtime-platform-source-style.log under out/semantic-lint-migration.

FBL600 now checks actual compiler-bound selector names and compiler-owned
Case Else membership. Original operands retain the existing STRICT, EXHAUSTIVE
and REQUIRE_CASE_ELSE naming opt-in through folding, arithmetic, conversions
and macros. Quoted text, comments and macro names do not opt in. All 30 cases
passed across variables, parameters, fields, constants, calls, nested fallbacks,
includes, two targets and six encodings. FBL114 uses its existing compiler-owned
block metrics exclusively; the source stack and publisher are removed. Its
34-case suite passed, including thresholds, original fixtures, macros, targets,
encodings, unlocated reporting and the no-semantic control. Evidence is in
strict-select-rule-results.json, construct-native-results.log and
select-nesting-checkpoint.json under out/semantic-lint-migration.

FBL-FMT-004 through FBL-FMT-007 now use actual compiler-selected CRT calls,
constant bytes, promoted ARG trees and target ABI facts. The physical call and
expression parsers are removed. All 41 existing cases and 23 additional cases
passed, covering Win32, Win64, Linux64, BSD and Android ABI, macros, folded
formats, includes, six encodings, dynamic formats, embedded zeros, source
suppressions and unsupported transports. One native output case also passed.
Evidence is in c-format-native-results.log, c-format-input-rule-results.json
and c-format-checkpoint.json under out/semantic-lint-migration.

FBL-METH-001 now uses original routine definitions, accepted body statement
owners and actual procedure-closing statements. Its source tracker, end-keyword
parser and publisher are removed. All 33 cases passed, including the original
eight-kind fixture, three legacy dialects, macros, included bodies, inactive
branches, two targets and six encodings. Preprocessor-only text does not supply
an accepted body statement; local declarations, labels and empty compound
statements do. Source checks completed across five files with zero errors and
466 recorded warnings. Evidence is in empty-routine-rule-results.json and
empty-routine-source-style.log under out/semantic-lint-migration.

FBL-OPT-003, FBL-OPT-005 and FBL-OPT-006 now use original dimension routes
and each directly parsed string token. Fbc preserves statement-local ordinals,
complete counts, effective defaults, typed upper bounds and literal forms before
folding. The three source publishers and the array-bound parser are removed.
All 50 rule cases and 69 compiler/reader steps passed, including three backends,
identical off/full/compact emission, malformed receipts, macros, includes and
six source encodings. Mixed explicit/implicit dimensions are handled independently;
ANY placeholders, scalar expressions and explicit noescape literals stay quiet.
Null advice uses decoded zero units, so nonzero escapes such as backslash 012
do not report. Style checks passed across 11 files with zero errors and 807
recorded warnings. Evidence is in option-literal-rule-results.json,
option-literal-primary-results.json and option-literal-source-style.log under
out/semantic-lint-migration. All original heuristic OPTION IDs are now migrated.

FBL-OPT-001, FBL-OPT-002, FBL-OPT-007 and FBL-OPT-008 now use parser-owned
OPTION routes, statement order, actual dialect contexts and routine definitions.
Fbc retains every accepted directive kind, including unchanged repeats. The
four source publishers are removed. All 36 rule cases and 39 compiler/reader
steps passed across three backends, with identical off/full/compact emission.
The compiler module is the policy scope: included accepted declarations count
as content and included PRIVATE directives configure the same module. QB advice
reports at its first actual routine instead of guessing a #LANG source line.
Style checks completed across 14 files with zero errors and 914 recorded
warnings. Evidence is in option-policy-rule-results.json,
option-route-primary-results.json and option-source-style.log under
out/semantic-lint-migration.

FBL-NAME-005 now uses compiler-owned original parameter declarations and
signature owners exclusively. Its remaining header-parsing fallback and
publisher are removed. All 69 original-name cases and three root cases
passed, including prototypes, definitions, macros, legacy dialects, malformed
receipts and source encodings. Evidence is in name-peer-rule-results.json,
name-peer-results.log and name-peer-roots.log under out/semantic-lint-migration.

The source-assignment-input compiler checkpoint retains both original operands,
the selected operation and complete per-statement counts. Compound arithmetic
selection is captured before a later LET overload can hide it. Nine compiler
and primary-reader methods and 180 native steps passed; the latter include 150
reader cases. Three backends, legacy dialects, macros, includes, six encodings,
malformed groups, earlier producers and immutable indexes are covered. The
shared IF-arm and storage suites are refreshed in the checkpoint receipt.
Style checks completed with zero errors across nine changed files; warnings
remain recorded. This support checkpoint adds no completed rule IDs. All
original heuristic assignment IDs are now migrated by the consumers below.
Evidence is in assignment-input-checkpoint.json under
out/semantic-lint-migration.

FBL-ASSIGN-005 now compares compiler-owned, typed storage trees and reports at
the parser's destination origin. The source heuristic and its publisher have
been removed. All 28 assignment regression cases and 246 storage-reader cases
passed, covering three backends, macros, includes, dialects, encodings and
malformed artifacts. Style checks passed with zero errors across 15 changed
files; warnings remain recorded. Evidence is in self-assignment-rule-results.json,
assignment-storage-native-results.json and self-assignment-source-style.json
under out/semantic-lint-migration. The installed linter remains unchanged.

FBL-ASSIGN-003 and FBL-ASSIGN-004 now use original EX operands, compiler-bound
atoms and selected numeric built-ins. Their source parsers and publishers are
removed. All 23 dedicated cases passed, including the original positive and
negative fixtures, two targets, six encodings, BYREF parameters, shadowing,
macros, included-source deduplication, suppressions and unavailable producers.
Evidence is in numeric-assignment-rule-results.json and the pinned
assignment-consumer-build.json. The latest full CLI and native assignment
reader were built together from 336 source files with no source drift. All
72 assignment rule cases and 246 native storage-reader cases passed after
the scalar-initializer extension. This checkpoint does not install binaries.

FBL-ASSIGN-001 now uses typed storage forests, parser statement order and
direct IF-arm membership. Fbc retains original DIM, VAR and STATIC scalar
initializer operands before type checking and lowering; BYREF aliases, arrays
and aggregate initialization stay distinct. All 21 sequence cases passed,
including inferred numeric, pointer and string initializers. The compiler and
primary-reader initializer suite passed on three backends and verified identical
emission with semantics off, full, bindings and expressions. Both original
source scanners and their storage-identity helpers have been removed.
Evidence is in assignment-rule-regressions.json, assignment-storage-native-results.json
and assignment-initializer-primary-results.json under out/semantic-lint-migration.

FBL-ASSIGN-002 now recognizes compiler-owned copy sequences using canonical
numeric types, direct statement/IF-arm membership and complete temporary use
counts. Its source parser, type guesses, publisher and cross-line name state
are removed. All 23 dedicated cases passed, including both original fixtures,
two targets, six encodings, later uses, address escapes, macros and includes.
Style checks passed with zero errors; 26 warnings remain recorded. Evidence is
in manual-swap-rule-results.json and assignment-consumer-build.json under
out/semantic-lint-migration.

FBL-ASSIGN-007 now uses parser-owned LET field slots, original destination
forests and address-stability checks. The source slot parser and publisher are
removed. All 29 dedicated cases passed, including original field/UDT overload
fixtures, omitted slots, continuations, constant array elements, two targets,
six encodings, macro origins and includes. Mutable indexes, pointers and
ByRef-returning calls stay quiet. The compiler suite passed on three backends
with identical off/full/compact emission; both readers passed 57 native cases,
including 16 malformed receipts per backend. Evidence is in
let-destination-rule-results.json, let-destination-primary-results.json and
let-destination-native-results.json under out/semantic-lint-migration.

FBL-DATA-008 now gets LET writes from original compiler storage receipts,
counts resolved physical/logical source uses and retains compiler scalar
lifetime and complete AST-use guards. The source scanner and name/span write
reconstruction are removed. All 20 cases passed, including numeric/pointer
locals, later and earlier reads, macro/assembly uses, address escapes, aliases,
static/formal exclusions, shadowing, macro writes, two targets and six encodings.
Style checks passed with zero errors and 28 recorded warnings. Evidence is in
let-unused-rule-results.json and let-unused-source-style.log under
out/semantic-lint-migration.

FBL-DESIGN-002, FBL-DESIGN-004 and FBL-DESIGN-005 now use their existing
compiler-owned Boolean operands, field ownership and statement/exit receipts
exclusively. All three source fallbacks and their private helpers are removed.
The native suites passed 42 Boolean, 16 instance-field and 59 statement-metric
cases. The missing-macro-origin control removes routine origins while preserving
mandatory IF-arm origins. Evidence is in design-retirement-results.json and
the three retirement suite logs under out/semantic-lint-migration.

FBL-ABI-002 and FBL-ABI-004 now consume original managed-string boundary and
written calling-convention observations from fbc. These are captured before
prototype merging and remain distinct from target calling-convention defaults.
The source scanner and its cross-line state are removed. All 26 rule cases,
57 native reader steps and the three-backend compiler/primary suite passed,
including unchanged emission, aliases, pointers, repeated declarations, ignored
target conventions, macro/include origins, six encodings and damaged receipts.
Style checks completed with zero errors across four files; 275 warnings remain
recorded. Evidence is in abi-policy-rule-results.json, abi-policy-native-results.json,
abi-policy-primary-results.json and abi-policy-source-style.log under
out/semantic-lint-migration.

FBL-DATA-002, FBL-DATA-003 and FBL-DATA-005 now use namespace ownership,
canonical symbols, complete bound references, selected calls and original
ABI header policy. All three source publishers, header predicates and name
extraction routines are removed. All 47 dedicated cases passed, including
the three original fixtures on two targets in six encodings, folded constant
uses, macro uses and declarations, namespace ownership, interface exclusions,
recursive-only routines, consumed results and unavailable providers. A macro
reference conservatively preserves the referenced procedure's interface.
Style checks completed with zero errors and 21 recorded warnings. Evidence is
in private-use-rule-results.json, private-use-source-style.log and the pinned
assignment-consumer-build.json under out/semantic-lint-migration.

FBL-DATA-006 now uses original copy destinations, statement-owned binding
occurrences and actual formal passing modes. All source-line overwrite state,
name recognition and control-flow guesses are removed. All 28 dedicated cases
passed, including the original fixture on two targets in six encodings,
intervening statements, colons, continuations, real reads, address escapes,
BYREF parameters, macros, control transfers, suppression and unavailable
providers. Declaration zero fill addresses are distinguished from escapes.
Style checks completed with zero errors and 41 recorded warnings. Evidence is
in overwritten-value-rule-results.json, overwritten-value-source-style.log and
assignment-consumer-build.json under out/semantic-lint-migration.

FBL-INC-003, FBL-INC-004 and FBL-INC-011 now use the existing native include
invocation stream exclusively. The remaining compilerless cycle publisher
is removed; project-index recursion bounds remain. The native suite passed
all 80 include/declaration cases, with its receipt confirming completion.
The updated compiler preserves macro include invocation anchors without
claiming editable literal filename ranges. Style checks completed with zero
errors across four files; 754 warnings remain recorded. Evidence is in
include-retirement-results.json, include-retirement-tests.log and
include-retirement-source-style.log under out/semantic-lint-migration.

FBL-INC-002 now uses the compiler's actual resolved include path and accepted
macro definition events. Its text classifier and original publisher are removed.
All 31 dedicated cases passed, including both targets in six encodings, macro
filenames, continued directives, inactive code, explicit composition notes in
four wide encodings, accepted Android configuration, suppression and an earlier
producer which already has sufficient include facts. The compilerless cycle
control also stays quiet. Evidence is in implementation-include-rule-results.json
under out/semantic-lint-migration.

FBL-INC-001 and FBL-INC-005 through FBL-INC-010 now consume accepted
source occurrence policies, conditional/macro events, original library
inputs and actual declaration/statement ownership. Fbc retains the actual
namespace import recipient, including global imports made inside procedures.
All seven original source publishers are removed. All 63 dedicated cases
passed on both targets and six encodings. The compiler/primary suite passed
on three backends with identical off/full/compact emission; both readers
passed 84 native steps including 19 malformed receipts per backend. Style
checks completed with zero errors and 56 recorded warnings across three
files. Evidence is in public-include-rule-results.json, header-policy-native-results.json,
header-policy-primary-results.json and public-include-source-style.log under
out/semantic-lint-migration.

FBL900 now shares the compiler-owned whole-header protection check. Its
first-line source publisher is removed. The refreshed public-include suite
passed all 69 cases, including conventional guards, accepted pragma-once and
compilerless controls for the legacy ID.

FBL-SEC-009 and FBL-SEC-013 now use selected native command processors and
BSD memory APIs exclusively. Their original source-call walkers and publishers
are removed. All 39 native security cases passed, including aliases, constants,
null probes, lookalikes, target/dialect controls, selected-call ambiguity and
malformed ownership/argument/origin facts. Evidence is in security-retirement-results.json
and security-retirement-tests.log under out/semantic-lint-migration.

FBL-SEC-011 and FBL-SEC-012 now use actual native gets, strcpy and strcat
contracts exclusively. Their source-call walker and publishers are removed.
All 49 native unsafe API cases passed, including fixed-capacity controls,
checked GCC builtins, actual CRT declarations, aliases, target/dialect controls,
missing arguments/origins and damaged array capacity facts. Evidence is in
unsafe-retirement-results.json and unsafe-retirement-tests.log under
out/semantic-lint-migration.

FBL-ERR-009, FBL-RET-008 and FBL-PAIR-006 now use selected status-returning
callees and native value-use edges. The line parser and all three original
publishers are removed. Actual GetMouse overloads, GetJoystick, Shell and
functions with the explicit FALLIBLE_ interface policy remain distinct from
lookalikes, SUBs and consumed results. All 40 dedicated cases passed, including
both targets in six encodings, macro/namespace/include origins, continuations,
colon calls, legacy CALL syntax, suppression and an earlier complete producer.
Evidence is in discarded-status-rule-results.json and assignment-consumer-build.json
under out/semantic-lint-migration.

FBL950 now shares actual resolved implementation-include observations and
accepted composition policies. Its text publisher and cross-line exemption
state are removed. All 31 dedicated cases passed, including both targets and
six encodings, macros, inactive directives, accepted Android definitions,
wide composition notes, suppression and an earlier sufficient producer.
Evidence is in legacy-implementation-include-rule-results.json.

FBL-THREAD-001 now uses selected native pthread_kill calls and actual target
signal values exclusively. The SIGTERM text matcher and publisher are removed.
All 43 native thread cases passed, including aliases, shadowed constants,
macros, target ABI differences, legacy dialects, cancellation controls and
missing capability/origin/argument facts. Evidence is in thread-retirement-results.json
and thread-retirement-tests.log under out/semantic-lint-migration.

Style checks completed with zero errors across five affected files; 807
warnings remain recorded in legacy-review-source-style.log. A separate six-file
check recorded zero errors and 478 warnings in status-safety-source-style.log.

FBL-TEST-006 now uses actual builtin assertion invocations and compiler-owned
condition values exclusively. The literal text parser and publisher are removed.
All 38 compiler assertion cases passed, including macro identity, original
argument/condition receipts, query guards, dialect controls and damaged facts.
Evidence is in assertion-retirement-results.json and assertion-retirement-tests.log.
The shared implementation-include suite was also refreshed: all 31 cases passed.

The IF-arm compiler-support checkpoint adds parser-owned arm roles, direct
statement membership, inline/block mode and bare numeric transfers. It passed
16 compiler and primary-reader methods and 180 native steps, including 147
reader cases. The affected nested Boolean, IF-chain, call and storage suites
passed 485 steps plus 35 independent controls. Style checks completed with zero
errors across 22 files; warnings remain in the receipts. The checkpoint pins
257 paired sources and 250 compiler sources/headers and leaves executable
installation pending. It added no rule credit; BOOL-009 was pending at
that checkpoint and its verified replacement is described below.
Evidence is in if-arm-checkpoint.json under
out/semantic-lint-migration.

The October 8 follow-up audit returned FBL-BOOL-007, 017 and 024 to pending
because their shared IIf model still reconstructed operand roles from
source spans. Compiler-owned original operands now replace that dependency,
and the affected native suites pass. STYLE-010 shares the corrected model;
its verified integration earns no credit against the frozen heuristic scope.
Earlier dated counts below describe their checkpoints and are superseded by
this audit and the current per-rule ledger.

ENUM-005 now uses compiler-owned truth inputs, as described in the latest checkpoint below.
FBC now retains original IF and ELSEIF predicates before branch lowering.
Both readers validate complete accepted-header coverage and exact expression,
procedure and module ownership. The new facts passed 99 native reader cases,
including six source encodings and three backends, and three compiler/primary
reader tests. All 85 existing enum and CASE regression cases also passed.
This compiler-support checkpoint adds no completed rule IDs to the ledger.

The verified batches replace 247 numeric, memory, pointer, layout, I/O, loop, array, string, Boolean, CASE, declaration, control-flow and API IDs. The first numeric
batch contains FBL-NUM-001, 002, 003, 005, 013, 014 and 018, and FBL404, 405,
406, 407, 408, 420 and 431. Numeric policies additionally replace FBL-NUM-015,
017, 022, 025, 027, 028, 030, 031, 032, 033, 036 and 039. Comparison and literal
batches replace FBL-NUM-004, 006, 008, 009, 019, 020, 021, 023, 029, 035 and 038.
The source fallback for the existing native FBL-NUM-007 pass is also removed.
Random policies replace FBL-NUM-011, 012 and 034, and FBL403 and FBL432,
using selected runtime calls, actual seed arguments and parsed literal origins.
Memory and pointer batches contain FBL800, 802,
804, 805, 806 and 808; FBL-MEM-003; and FBL-PTR-001 through 016,
plus 017 through 033. FBL-PTR-019 uses allocation element capacities;
FBL-PTR-020 follows pointer-element reads and writes through compiler control
flow; FBL-PTR-021 uses stable raw numeric storage and actual array indexing.
FBL429 follows native byte-count arguments.
FBL421 follows selected comparison promotions. FBL428 reads original SIZEOF
operand identities. FBL425 follows original FOR steps; FBL434 uses bound
Single declarations. FBL430 follows selected widths and observed input flow.
FBL410 reviews arithmetic normalized to Boolean assignment destinations. FBL752
uses actual pointer and selected integer widths. FBL422 and FBL910 through 914
use compiler-defined fields and observed raw GET/PUT inputs; type-name spelling
does not establish a binary boundary. FBL914 retains an explicit flag/mask
declaration naming policy and independently requires signed integer storage.
FBL-IO-006, 007 and 008 review actual raw transfers of pointers, record state
and native encodings. FBL-STR-009 reviews fixed-length String fields in records
actually transferred raw, including inline nested types.
FBL-LOOP-001, 002, 003, 004, 008, 010, 011, 014, 015 and 018 use
compiler-owned FOR statements, original bounds and selected converted steps.
This includes enum counters, aliases, macro writes and direct BYREF bounds.
Indirect callee writes and compound bound dependencies need separate proofs.
The former source-header parsers and counter/bound stacks are removed.
FBL-STR-007 and 016 use original parsed CHR inputs and selected ANY patterns.
FBL-STR-013 uses selected runtime VAL calls and original typed cast operands.
FBL-STR-017 follows original scalar dynamic String LEN queries, grouped
comparisons and compiler-valued zero, including dynamic String call results.
The native string checks passed 20 target, encoding, include and suppression cases.
FBL-STR-003 and FBL-LOOP-005 consume typed compiler rejection diagnostics.
Their independent artifact remains complete when no accepted AST is available.
The compiler passed 75 diagnostic cases, both readers passed 65 artifact cases,
and the native selections passed 20 encoding, include and suppression cases.
FBL-STR-002 uses selected CALLOCATE arguments and the actual ZString pointer
destination. Exact LEN counts are distinguished from added terminator capacity,
array storage queries and user-defined allocators. Its native suite passed 20 cases.
FBL-STR-001 uses accepted fixed-character initializer targets and decoded literal
contents. Shared objects, fields, array elements and macros retain their actual
capacity; embedded nulls stop narrow copies. Compiler and native checks each
passed 20 cases, with byte-identical compiler output. Wide non-ASCII conversion
requires a separate byte-length proof and remains unclassified by this rule.
FBL-STR-006 follows actual raw wide-character GET/PUT storage, including inline
record fields. Pointer values and ordinary SIZEOF calculations do not establish
a wide-character transfer. The expanded native I/O suite passed 19 cases.
FBL-STR-010 uses original typed character dereferences in arithmetic, where FBC
selects the first byte. FBL-STR-012 reviews explicit narrow reinterpretation of
selected wide STRPTR buffers. Ordinary wide STRPTR and explicit byte conversions
remain quiet. Their native suite passed 20 cases.
FBL-STR-011 follows literal-storage addresses supplied to selected memory writers
and direct pointee writes in observed source bodies. Reassigned or escaped
pointer formals do not supply a write proof. Its native suite passed 20 cases.
FBL-STR-008, 015 and FBL503 use selected append operations and accepted loop
ownership. Adjacent unconditional descriptor resets remain quiet. The repeat
recommendation requires one body statement, a decoded ASCII character, original
start and selected step one, and an upper bound whose NEXT increment fits.
Wide concatenation followed by narrow assignment retains the same storage proof
across Unicode encodings. Their native suite passed 25 cases. STR-015 takes
priority, followed by STR-008; FBL503 alone retains one finding per loop.
FBL-STR-014 follows selected character-length APIs contributing to actual
allocation sizes. Compiler identities distinguish aliased CRT contracts and
user procedures; original grouping retains the opt-in intent boundary. Pointer
storage LEN queries and values erased by zero multiplication remain quiet.
Its native suite passed 22 cases. The shared argument reader and added append
runtime effect also passed 20 allocation and 28 borrow regression cases.
FBL-LOOP-016 and 017 use original WHILE and DO/LOOP predicates before branch
folding. Floating inputs retain explicit casts and unevaluated query boundaries.
The immutable local Boolean subset counts physical and generated references
and rejects other native uses, address escapes and opaque bodies. Their native
suite passed 22 cases. Compiler checks passed 20 cases with byte-identical C,
and both readers rejected 18 malformed observation groups with valid totals.
FBL-LOOP-009 and FBL-ARR-008 use selected runtime array resizing, original
upper-bound arguments and accepted loop nesting. Field/object/multidimensional
arrays retain their actual calls; geometric growth remains quiet. Their native
suite passed 20 cases. Unused source loop-depth and header parsers are removed.
FBL317 and FBL-ARR-011 compare compiler-selected constant subscripts against
resolved fixed-array dimensions. Named constants, calculations, fields,
namespaces, macros and assignment destinations retain their actual identities.
Floating indices use FBC's integer conversion result. Dynamic bounds and
unevaluated queries remain unknown or quiet. Their native suite passed 27 cases,
including separate compiler rejection for malformed array rank syntax.
FBL-ARR-013 uses stable scalar FOR counters, original constant bounds and selected
steps. It computes the last reached endpoint and excludes wrapping counters,
body writes, address escapes, opaque bodies and conditional index guards.
Its native suite passed 26 cases. FBL-ARR-012 uses selected built-in Rnd,
parsed floor/truncation, exact offsets and non-escaping local assignments.
A unique native predecessor chain must prove assignment dominance; merges and
guarded uses remain unknown. Observed mutable random-state APIs exclude the
standard-generator range proof. Its native suite passed 28 cases. Declaration
zero-fill addresses are compiler initialization, independently of backend.
The source index-name guesses and recurring random/counter range state are removed.
FBC's original and selected array-subscript API passed 20 compiler cases with
byte-identical C and 26 malformed-group checks by both readers.
FBL-ARR-002, 003 and 009 follow selected local dynamic-array resizes, exact
requested shapes and actual element writes. Erasure, unknown calls and branch
merges stop the predecessor proof. A preceding allocation alone does not imply
population. FBL-ARR-004 and 007 report actual accesses to unallocated or erased
local dynamic storage, while safe bound queries and fixed-array erasure stay
quiet. Conditional accesses require future predicate refinement and remain
unknown. FBL-ARR-005 and 006 compare stable counter origins with resolved lower
bounds and identified upper-bound queries for the accessed dimension; affine
index adjustments and unknown dynamic bounds remain quiet. These three native
suites passed 60 target, encoding, include and suppression cases.
FBL-ARR-010 resolves actual BYDESC arguments and source-body formal variables. It flags fixed descriptors supplied to a selected callee that directly resizes the same formal. Ordinary BYDESC readers, guarded resizes, unknown bodies and forwarding alone remain quiet. Its native suite passed 20 cases, including overloads, macros, fields and multidimensional storage.
FBC retains original and converted bound-query dimensions, resolved arrays and
query kinds before constant folding. The compiler API passed 20 cases with
byte-identical generated C, and both readers rejected 24 malformed groups.
Native checks passed 40 encoding, target, include and suppression cases; the
45 arithmetic regressions also passed with safe observed runtime output.
FBL427 uses compiler-confirmed character
buffers and storage lifetime. The focused migration documents
describe the exact proof limits. An unavailable or failed semantic model does
not revive the removed source heuristics.

FBC additions preserve original numeric assignment destinations, LEN/SIZEOF
inputs, built-in cast operands, parsed address inputs, New/Delete selections
and expression predecessors. GET/PUT retain their original typed input and
selected call before runtime lowering; surviving executable nodes distinguish
actual transfers from unevaluated query operands. Placement construction also retains its original
target expression. Macro expressions use logical invocation anchors and compound
operations retain their selected result before assignment conversion.
Selected numeric operands retain the compiler's converted types and values;
literal observations distinguish actual parsed tokens from equal-valued
named constants and calculations. Dereference receipts retain original pointer
inputs before lowering. Prototype statement links locate allocation operator
declarations that originate wholly inside macro expansions.
The sidecar stays schema 27 with explicit capabilities,
complete property groups and independently validated identity relationships.

FBL-IO-002, 005, 019 and 020 use executable selected OPEN/PRINT calls, original literal provenance and compiler-valued arguments. Short OPEN defaults retain native immutable empty descriptors. Named file-unit constants, devices, unknown mode values, unevaluated opens, file output and additional PRINT items stay quiet. OUTPUT reviews replacement policy independently of temporary-looking names. Their native suite passed 21 cases.

FBL-IO-017 and 018 use selected FreeFile/Dir calls, local result identities,
unique native predecessor chains and search-assignment dominance. Unknown calls,
merges, narrowed Boolean results and ordinary reassignment of a search variable
stop the proof. String cleanup sequences retain their terminal branch through
the compiler's LINK, EV and label observations. The native suite passed 20 cases;
focused source regressions passed 25 reachability and 22 control-transfer cases.
The replaced source directory and FreeFile state is removed.

FBL-IO-012 follows typed built-in String concatenation in actual filesystem arguments. Decoded separator constants, macros, continuations and both rename arguments retain their compiler inputs. Unconsumed display text and mutable separator values remain quiet. The native suite passed 20 cases.

FBL-IO-001 and 014 review native discarded return values and immediate ERR
reads through unique compiler successors. Comparisons, stored results and
automatic error branches retain status. Confirmed unreachable operations stay
quiet; observed legacy handler phases remain conservative. An existence test
does not prove a destructive operation succeeds. The native suite passed 20 cases.

FBL-IO-010 follows actual native file-size contributions to selected String
allocation counts. Zero factors, bounded casts, masks and conditional caps
remain quiet. FBL-IO-011 follows local descriptor zero-fill and exact empty
assignments before GET. Unknown writes, address escape, swaps and merged flow
stop the proof. Their native suite passed 20 cases after descriptor-write review.
FBL-IO-015 compares selected transfers with preceding disk OPEN requests.
Native assignments retain PRINT's compiler-captured unit; conversion layers
prevent equating a narrowed unit with its original variable. Selected GET data
and byte-count outputs can end the association. Unknown calls, close/reset and
merges remain conservative. Its native suite passed 20 cases across encodings.
FBL-IO-016 evaluates original WHILE/DO predicates over EOF's disk result domain,
including selected unsigned and Boolean conversions. A dominating disk OPEN
request and an unchanged native path connect the predicate to an actual read.
Positioned GET, seeks, reopened units, additional reads, guarded reads and
unknown calls remain quiet. Bottom-tested loops are not classified by this
entry-predicate check. Its native suite passed 20 cases; the shared temporary
index also passed the 20 access-mode regressions. Lexical EOF and file-mode
state, including handle-name and loop stacks, is removed.
FBL-IO-013 follows selected command, environment and stream input into actual
filesystem arguments. Local descriptor copies, concatenation, reassignment and
compiler-owned argument receipts preserve provenance across narrow/wide lowering.
Variable names do not establish trust. Unknown transformations and merged or
escaped storage remain unclassified; the rule does not certify sanitizers or
claim a vulnerability. Its native suite passed 20 cases across both targets and
six encodings. The source path-name classifier is removed.

FBL-IO-003, FBL-IO-004 and FBL318 now follow possible successful disk OPEN
paths through the actual native CFG. The compiler's procedure-exit labels
distinguish routine exits from loop exits. Known CLOSE/RESET, stable returned
unit values, failure-status branches, unit writes and external storage affect
the local proof. Unknown calls and aliases stop individual paths. Reused units
and provably unopened/closed predecessor paths use actual selected unit keys;
entry alone never establishes that a caller-owned slot is closed. Its native
suite passed 30 cases, including independent selection and ignore handling.
Source OPEN/CLOSE balance, handle-name matching and failure-guard guesses are
removed. The legacy local-flow entry point delegates to native reachability;
missing compiler observations never enable source termination guesses.

FBL-DOC-BIN-001 through 003 and FBL014 now use actual live raw transfers,
canonical record identities, target storage sizes and typed preceding binary
disk OPEN requests. Associated decoded declaration and access comments remain
documentation policy. Record names and UDT/LEN markers do not establish raw use;
unconsumed/inactive records and unreachable transfers stay quiet. Complete
decimal record-size comments are compared with compiler storage, while malformed,
ambiguous and overflowing comments stay unclassified. One format finding is
reported per observed OPEN, and lock-only use is quiet. The native suite passed
34 cases across both targets and six encodings, with independent selection.
The source type-name boundary classifier, handle-name format state and LEN-based
size mismatch guesses are removed. Native reachability additionally passed 26
source cases after removing its fallback. An older compiler lacking actual
procedure-exit labels failed selected ownership analysis with no findings.

FBL760 through FBL763 now use bound runtime calls, compiler character values,
typed unit associations and original assignment/cast types. Temporary-style
names are reviewed only at actual disk OPENs; Unicode units and zero termination
are respected. Fixed-name comment exemptions remain explicit documentation
policy, and a marker inside a string is not an exemption. FBL761 reviews actual
discarded RmDir status without an immediate ERR observation; a safe-sounding
variable or an existence guard does not establish removal success. FBL762
connects selected text input to a preceding binary disk OPEN request. FBL763
follows live file-size/position calls into native Integer/UInteger destinations
and casts. Source lookalikes, inactive code and unreachable operations stay
quiet. The native suite passed 38 cases, and existing file-status checks passed
all 20 regressions. Source name/Dir-guard certification and file-mode name sets
for these policies are removed.

FBL500 and FBL510 now use accepted initializer destinations and selected
copy contracts. Fixed String payloads retain their counted capacity; ZString
and WString capacities include their terminator and use actual target unit
widths. Static narrow copies preserve embedded zeros, while runtime literals
stop there. Unknown conversions and unselected counted copies remain quiet.
The native suite passed 30 cases, with 20 existing capacity regressions, and
both readers passed 447 model cases. An older compiler lacking copy contracts
failed the selected policy without publishing findings. Source literal-length
and declaration-bound parsers are removed.

FBL513, FBL514, FBL516 and FBL517 now use selected runtime identities,
converted signed values, known literal payloads and actual native flow. MID
read's negative length sentinel remains quiet. Narrow MID replacements use
counted literal descriptors; wide replacements scan terminated units. Their
zero-count contracts differ, and no mutable replacement length is guessed.
UString scalar conversion lengths still require a separate proof. ANY trim is
identified by its selected helper, while explicit file INPUT/WRITE units are
distinguished from the compiler-inserted console unit. Source lookalikes,
inactive code and confirmed unreachable calls stay quiet.
The string/file suite passed 34 cases including both integer widths; MID passed
26 cases. Existing string input passed 20 cases and file policy passed 38.
Native reachability passed 26 source cases, control transfer passed 22 source
and 22 receipt cases, and file ownership passed 30 cases. Both readers passed
459 schema cases. CFG indexing and reporting are split into focused helpers;
installed-linter style checks reported no errors or branch-limit findings.

FBL522 follows actual local dynamic-array ERASE and subsequent selected
element accesses. FBL523 reviews selected PRESERVE resizes within accepted
loop blocks, with observed geometric growth exempted. Native reachability
keeps inactive and confirmed unreachable operations quiet. Their policy
suite passed 26 cases; resize, storage and empty-array suites passed 20 each.

FBL524 and FBL525 use resolved element strides, fixed-array element counts,
automatic storage attributes and actual scope-to-procedure ownership.
Bounds can contain constants, aliases and macro expansion. Module DIM is
counted when FBC places it in a generated constructor's automatic storage.
Static/shared storage, parameters, result variables, temporaries and dynamic
payloads are excluded. Totals saturate safely at the advisory threshold;
they describe declared storage, not backend frame padding or lifetime reuse.
The obsolete pointer-index FBL525 path is removed. Its fixture now checks
that bounded pointer indexing does not produce a stack-size finding.
The stack suite passed 32 cases, including both targets, six encodings,
includes, independent selection/suppression and the existing stack fixtures.
Installed-linter style checks reported no errors or branch-limit findings.

FBL-BOOL-004, 006, 011, 012 and 026 now use accepted operands,
resolved Boolean types, original grouping and selected integer values.
Equality alternatives require the same ordinary local or BYVAL binding
and compatible selected widths/signs. Shared/static/reference values,
calls, indices and floating comparisons do not establish that proof.
The predicate suite passed 38 cases, including the stability exclusions.
The recurring text paths for FBL-BOOL-007, 020, 021, 023 and 024 are
removed. The separate constant-rule FBL-BOOL-007/027 paths, five-line
FBL-BOOL-015/017 branch parsers and FBL-BOOL-014 ASSERT/operand parsers are
also removed. Replay comparisons now read T's actual origin and element-byte
fields. Existing Boolean source, algebra policy and conditional policy
suites passed 23, 17 and 12 cases respectively.

The broader proposed-rule harness is being reconciled with semantic
requirements. Its aggregate fixture has a missing include and cannot
provide an accepted model. Migrated rules are checked in valid dedicated
fixtures. Safe cleanup now consumes filesystem status, and pointer-length
allocation positives explicitly enable compiler semantics. The complete
proposed-rule suite has not passed yet.

FBL-BOOL-016 combines relations over the same two stable scalar bindings.
It uses selected integer widths/signs and the less/equal/greater relation
sets, independently of operand spelling or order. Floating, Boolean,
call-based, indexed and externally mutable subjects remain outside its proof.
FBL-BOOL-018 and 019 use exact selected integer domains, intervals and
excluded points. Strict steps never wrap signed minima or unsigned maxima.
Both signed and unsigned comparisons are supported. Comparisons with
different selected promotions retain their independent meanings and stay
unclassified. The comparison suite passed 26 cases; the range suite passed
30 cases. The earlier predicate suite passed 38 cases again.

The per-ID ledger is `SEMANTIC-RULE-STATUS.csv`, with one row for every one
of the 565 catalog IDs. The current verified and remaining counts are stated
at the start of this document. The original classification and source evidence
are retained in `SEMANTIC-ORIGINAL-RULE-BASIS.csv`; future migrations change
the status ledger, not this denominator. A source-path index counts diagnostic
sites and is not the original rule denominator. Full regression and
installation remain pending.

The final Boolean retirement checks passed 26 source, encoding, selection
and suppression cases, 14 receipt cases, 32 conditional cases and 32
comparison cases. The conditional and comparison policies include their
reviewed native runtime oracles. The receipt test now uses the reader's
shared-pool row accessor instead of its removed LineText field. Broader
recurring regression reconciliation remains pending: its legacy rejected QB
source cannot establish an accepted I/O model, and its BYREF String equality
expectations exceed the current typed integer-alternative proof.

FBL-NUM-024 and 037 now use original EX cast operands, selected E/Y types
and original C values. The physical cast and operand parsers are removed.
FBC advertises explicit cast inputs and retains complete TYPEOF/SIZEOF parser
intervals, including folded casts and nested call arguments. Macro conversions
report at their compiler invocation anchors. The native conversion suite passed
60 cases with two 144-pair target matrices; its independent policy driver
passed 179 cases. Both model readers passed 23 query cases, including partial
groups, invalid ranges, duplicate receipts and unavailable capabilities.
Compiler C/assembly output stayed identical on Win32, Linux and Win64 gas64,
and six compact models correctly excluded the full observations. The three
checked-in query tests passed on GCC/gas64. Installed style lint over nine
changed source files reported zero errors and 230 warnings, chiefly existing
compiler/include-context findings. Final paired regression and installation
remain pending.

Remaining work includes string and I/O operations, resource pairing, security,
loops, return/error flow and the legacy main-source checks. Each source path must
be audited for reachability and dependence on compiler facts. Existing native
semantic implementations should be reused. Missing compiler observations should
be added before replacing a rule that needs them.

The original CASE family is now fully migrated. At the start of this batch,
only FBL-CASE-009 was verified; the other ten original CASE IDs were pending.
FBC now preserves SELECT inputs, selected storage, clause ordinals, original
alternatives/range bounds, last-alternative flags and completion counts before
lowering. Ordinary and AS CONST modes, nesting and macro clauses retain actual
parser ownership. The compiler probe passed three target/backend combinations
with unchanged generated output and six compact-mode exclusions. The existing
CASE fixture corpus passed 32 compiler/observation checks. Four checked-in API
tests passed, including the reference reader's malformed groups and the ordinary
parser's 1024/1025-alternative boundary. The table is now checked before indexing.
Installed style lint over six changed FreeBASIC files reported zero errors and
240 warnings, mainly compiler/include-context and existing style advice. Both
production readers now validate these groups. Their 90-case suite includes
reordered properties, missing/duplicate records, wrong procedure ownership,
unavailable capabilities and all 32 existing target/CASE fixture models.

FBL-CASE-009 follows original built-in OR operations and compiler-recognized
decimal integer literal origins in accepted CASE alternatives. Named constants,
grouped masks, radix literals, floating operands, calls, ranges and IS clauses
remain outside this policy. Macro clauses report at their physical invocation.
An explicit bounded work stack handles long folded chains without recursion.
The source-token dispatcher and unused small-integer parser are removed. Its
native suite passed 22 cases, including six encodings on both targets,
included suppressions, disabled semantics, default selection and 1000 OR inputs.
The existing recurring fixture retained its two expected CASE-009 sites, and
an older compiler reports the missing capability instead of using source guesses.
Installed style lint over 13 changed FreeBASIC files reported zero errors and
463 warnings. The final CASE-009 module check reported zero errors and twelve
warnings, primarily standalone include-context advice and the bounded geometric
stack allocation. No broad suppressions were added.

FBC now exports compiler-selected CASE comparisons and converted AS CONST
bounds under `select-case-lowering-inputs`. Scalar operands are observed after
coercion; narrow, wide and Unicode operands are observed before runtime-call
lowering. Branch disposition preserves the parser's actual last-alternative
and range choices. AS CONST receipts retain unsigned 64-bit converted values,
initial/final biases, selected storage and occupied table slots. Both readers
validate complete bounds, actual procedure ownership, route/type compatibility,
canonical unsigned limits and non-overlapping bounded table slots. Overloaded
or recursively coerced UDT comparisons remain explicitly unclassified.

Generated operand snapshots now preserve separate origins when two casts have
the same visible E shape. This also applies to existing selected numeric inputs.
The final lowering contract passed 61 dual-reader cases; character, bit-field,
enum and UDT fixtures passed three more target/backend checks. The compiler API
suite passed seven tests, including the 1024/1025 ordinary parser boundary.
The original SELECT reader suite also passed its 90 cases. Generated C/assembly
stayed byte-identical on Win32, Linux and Win64 gas64, and six compact models
excluded the new lowering observations. Installed style lint over fifteen
changed FreeBASIC files reported zero errors and 367 warnings, mainly existing
compiler style, standalone include-context and deliberate fixture advice.
The new reader module has no branch-limit finding. No broad suppressions were
added. These observations provide the inputs used by the completed native
CASE policy pass described below.

The final CASE-009 candidate also passed the existing 60-case selection suite,
including its native output oracles, and the 60-case conversion suite with
both 144-pair target matrices and the independent 179-case policy driver.
That CAP-55 compiler and 201-rule linter provided the baseline for this batch.

FBL-CASE-001, 002, 003, 004, 005, 006, 008, 011 and 012 now follow accepted
SELECT groups and clauses, selected comparison types and values, actual
branch dispositions and converted AS CONST table slots. Enum widths come
from Y instead of a guessed native Integer promotion. Unknown comparisons
discard coverage without reviving source parsing. Clause and alternative
ordinals are indexed independently of property order, and findings are
published only after the entire bounded pass succeeds. Runtime calls use
compiler ownership and exclude observed unevaluated queries.

The physical source traversal, SELECT/CASE token parser, promotion guesses,
manual integer-list parser and CASE-011 source stack are removed. The existing
native empty-body pass owns CASE-010; its source fallback is removed. Macro
constants now produce actual duplicates, and macro-closed nested selections
retain their missing-fallback policies. Alternative findings use compiler
expression sites; CASE ELSE uses the accepted CASE header.

FBC also exports target wide-literal prefixes for GAS and GAS64 under
`target-wide-literal-prefixes`, while preserving the older GCC-only capability.
The assembly observations decode the backend's actual octal byte stream.
All emitted prefix bytes matched generated assembly, and old/new emissions
were identical in four target/backend combinations. The shared escape buffer
reserves both UTF-16 units for a supplementary scalar and guards allocation
limits. Invalid 32-bit units with the sign bit set remain outside portable
ordered CASE coverage; mutable narrow-to-wide conversions remain unknown.

The native CASE suite passed 68 cases, including Windows/Linux/QB, runtime
output oracles, macro structure, enum aliases, signed and unsigned limits,
converted AS CONST lists, UTF-8/UTF-16 roots, suppression and semantic loss.
The empty-body source suite passed 28 cases, and the CASE-009 regression
passed 22 cases on the final candidate. Both readers passed 61 selected
CASE contract cases, 43 new target-prefix cases and 33 legacy-prefix cases.
Seven existing CASE API tests and the new four-backend prefix API test passed.
Installed style lint over 17 changed FreeBASIC files reported zero errors and
833 warnings; the final CASE module and boundary fixture check reported zero
errors and 45 warnings. These are chiefly existing compiler style, standalone
include context, grouped declaration advice and deliberate fixture bodies.
There is no CASE branch-limit finding and no broad suppression was added.

The CAP-59 compiler and 222-rule linter are the verified private development pair.
The installed SDK and linter remain unchanged; full paired regression and
installation still require the remaining rule migrations.

FBL104 and FBL-DECL-001, 002, 016, 018, 021 and 023 now consume original
declaration groups, accepted type grammar and original formal identities.
FBC preserves DIM/STATIC/COMMON/EXTERN/CONST group ownership, input ordinals,
AS/suffix/implicit choices and initializer grammar before emission. Parameters
retain the written type on their original definition or prototype, independently
of canonical signature reuse. VAR and instance-field groups remain outside
these policies' original declaration scope. Formal advice reports each actual
implicit definition parameter; prototypes and callback signatures remain quiet.

Continued, grouped, macro and colon-separated inferred constants retain their
actual names. Initialized and array DIM declarations also retain actual implicit
types. The older proposed-rule expectations now cover those accepted inputs
instead of excluding them because their source forms were hard to parse.
FBL104 exempts ANY and actual scalar zero, one or signed minus one after native
initialization selection. Arrays, records and unsigned all-ones values do not
qualify for that scalar exception. Both readers reject forged array/record
exceptions, incomplete groups, sparse ordinals and unavailable capabilities.

The declaration suite passed 26 cases, including the older source fixtures,
exact token sites, both target contexts, includes, suppressions, UTF-8/UTF-16,
independent selection, QB policy and an older compiler lacking the new facts.
Both readers passed 90 declaration contract cases, including reordered
properties and complete legacy models without the new capability. Old/new
compiler output stayed byte-identical on Win32 GAS, Win64 GAS64 and Linux GCC.
Three focused compiler API tests passed, including declaration emission in
full/compact/off modes, target wide prefixes and distinct folded bound IDs.
The latter preserves the concurrent array-bound compiler fix in the current
development build. Compiler objects were reused and all 177 source hashes
matched the final build receipt.
The existing CASE suite also passed all 68 cases on the final compiler/linter
pair, including its native execution oracles.

Installed style lint covered 19 changed or reviewed FreeBASIC sources in two
runs, with zero errors and 651/64 warnings respectively. Two include-fixture
format/guard findings from the first run were fixed; the follow-up header is
quiet. Other advice is chiefly existing compiler/include-context style and
deliberate fixture declarations. The new declaration index has branch complexity
42 because it checks separate group, variable and formal contracts. No broad
suppression was added. Final whole-project regression and installation remain
pending alongside the remaining 201 rule migrations.

FBL-DECL-019 and 020 now consume individual accepted procedure headers. FBC
retains written visibility before OPTION PROC defaults and member attributes,
and AS/suffix/implicit result choices before canonical prototype reuse. Both
policies use the selected lexical owner: qualified namespace definitions remain
eligible, while methods, static members, constructors, destructors, operators,
properties and prototype-only declarations stay quiet. Exported definitions
are outside visibility advice. QB omits that visibility policy and receives
suffix-only result-type advice. Both rules remain explicit opt-in policies.

The procedure suite passed 22 cases with exact sites, includes, macro headers,
continuations, active/inactive conditional code, independent rule selection,
suppression, UTF-8 BOM/UTF-16 sources, legacy dialects and an older compiler
lacking the capability. The accepted inline procedure that the old parser
skipped now reports at its compiler-owned statement. Prototype and definition
result forms remain distinct even when they select one symbol; OPTION PRIVATE
does not imply that a definition wrote PRIVATE.

Both readers passed 80 procedure contract cases, including incomplete and
forged observations, bounded identities, reordered facts and older complete
models. Three old/new emission comparisons passed on Win32 GAS, Win64 GAS64
and Linux GCC. Five compiler API tests passed, including procedure full/compact/
off emission, declaration typing and the concurrent physical array-index,
pointer-index result and folded-bound identity changes. The preceding
declaration suite passed its 25 applicable cases on the final pair; the original
missing-capability declaration case remains covered by its earlier CAP-56 run.
The CASE suite passed all 68 cases, including native execution oracles, and
conversion checks passed 60 cases, two 144-pair target matrices and the
179-case internal policy driver.

Installed style lint covered 22 changed or reviewed FreeBASIC sources in two
runs, with zero errors and 784/18 warnings. The two new procedure modules
have no findings. Remaining advice is chiefly existing compiler style,
standalone include context and deliberate fixture syntax. No broad suppression
was added. All 177 compiler source hashes matched the incremental build receipt.
These results establish the focused private development pair; final whole-
project regression and installation remain pending with the 201 migrations.

FBL-DECL-029 now consumes complete compiler-owned aggregate bodies and ordered
PUBLIC/PRIVATE/PROTECTED sections. Opening statements identify the actual TYPE
or anonymous UNION body; section statements belong to that same compiler BLK.
Every body completes one count with contiguous section ordinals, including
zero-section bodies. The first explicit section documents the initial state;
only later identical sections repeat it. Nested bodies retain separate owners.
Macro-generated and active conditional sections are now covered. The source
visibility stack and its preprocessor resets have been removed entirely.
Both readers reject missing or repeated completion counts, unknown properties,
foreign bodies, incorrect token/visibility pairs and incomplete sequences.

The remaining FBL-DECL-025 source-parser fallback has also been removed. Its
existing semantic policy remains authoritative for direct scalar Boolean
fields, configured thresholds, arrays/pointers, inherited/static members,
unions and packed/foreign layouts. The preceding candidate passed all 238
symbol-policy cases. After the duplicate-count reader fix and the concurrent
coordinate-cache update, the final pair passed all 21 Boolean-field cases,
including both targets, six encodings and included headers.

The final aggregate suite passed 12 cases covering exact sites, protected and
nested sections, anonymous unions, macros, active/inactive branches, selection,
suppression, includes, root deduplication, UTF-8 BOM/UTF-16 and capability loss.
The complete declaration-policy suite passed all 42 cases on the final pair,
including native String/comparison execution and work-limit behavior. Its
legacy repeated-prototype probe still exposes missing compiler identity
metadata and remains an explicit rejection; FBL-DECL-030 is not completed.

Both readers passed 102 aggregate contract cases. Three old/new compiler
emission comparisons remained byte-identical on Win32 GAS, Win64 GAS64 and
Linux GCC. Eight compiler API tests passed, including full/compact/off aggregate
emission, preceding procedure/declaration facts, encoded coordinates and long
lines, repeated includes/remaps, macro operator origins and construct origins.
The final compiler preserves the concurrently added bounded line-offset cache.
All 177 source hashes matched the reused incremental compiler build.

Installed style lint covered 14 changed or reviewed FreeBASIC sources in three
runs, with zero errors and 710/17/49 warnings. The new aggregate input and
policy modules have no findings. Remaining advice is chiefly existing compiler
style, standalone include context and intentional fixture syntax. The retained
source walk for FBL-DECL-030/031 has complexity 41 and remains pending migration;
no broad suppression was added. Final whole-project regression and installation
remain pending with the 201 original heuristic/mixed IDs.

FBL-DECL-031 now consumes compiler-owned scalar dynamic String declaration
and initializer identities. FBC publishes the full-only scalar-string-declarations
capability before descriptor lowering and field-constructor cloning. DIM/STATIC
facts agree with original declaration groups; field facts agree with aggregate
ownership and accepted B declaration history. Default initialization is explicit
in the model. VAR inference, references, arrays, const descriptors, fixed strings,
character buffers and pointer storage remain outside this policy. Empty byte and
wide constants are reviewed by their original RHS identity, while calls retain
their effects and remain quiet. The initializer and storage source scanners are
removed; only FBL-DECL-030 still uses the declaration signature source walk.

The pinned candidate passed 24 dedicated native/linter cases and all 42 existing
declaration cases. This covers macro declarations, conditional selection,
continued and inline declarations, nested fields, aliases, suppression,
selection, missing capability, included/repeated roots, six encodings on Windows
and Linux, and a large source which no longer requires the old byte scan.
The native program confirmed empty defaults and preserved call side effects.
Both production readers passed 123 complete/legacy/malformed cases, including
missing defaults, duplicate facts, wrong storage, foreign expressions, reserved
keys and coverage loss. Three actual old/new GAS/GAS64/GCC emission comparisons
passed. Four public compiler API checks passed, including full/compact/off
String output equivalence and preceding aggregate/procedure/declaration facts.

Installed style lint covered 13 changed FreeBASIC files with zero errors and
713 warnings. The new input and rule modules have no findings; remaining advice
is existing compiler/include context and intentional fixture syntax. The new
suite and preceding aggregate suite are registered with test_all.ps1. Whole
integration validation and installation remain pending with 200 original IDs.

FBL-DECL-005 and 022 now use canonical compiler-owned lexical bindings.
Type/value collisions compare actual declaration owners, including accepted
aliases and separate namespaces. Native MAINPROC/MODLEVELPROC flags connect
module execution storage to its enclosing namespace. Nested shadowing follows
the actual scope-owner chain to a source procedure and compares earlier
procedure-level bindings by statement identity. Original parameter-definition
names survive canonical prototype merging; prototype-only spellings, sibling
scopes, later declarations and module/global shadows remain quiet. Legacy
type-suffix bindings retain their native dtype distinction. Physical source
is used for reporting and suppression, never for owner or order inference.
The global TYPE-name table and the procedure-line-span shadowing classifier
are removed. No new compiler facts were necessary for these two migrations.

The pinned candidate passed 28 dedicated cases, 25 preceding declaration
typing cases and 189 symbol-policy core cases. Checks cover exact
declaration sites, macro expansion, original prototype/definition names,
FOR counters, active branches, same-spelled names in separate namespaces,
suppression, selection, no-semantic behavior, included/repeated roots and
six encodings on Windows and Linux. Include-local and include-target cases
confirm statement order across files. A 1001-finding publication attempt
fails atomically before any declaration findings. Linux coverage is frontend
validation. Test artifacts reuse fixed private directories without provider
copies or recursive cleanup. The dedicated suite is registered in test_all.ps1.

Installed style lint covered seven changed FreeBASIC files with zero errors
and 580 warnings. The new module retains one branch-complexity advisory for
its bounded input/owner checks; other advice is existing include context and
intentional source fixtures. Full integration and installation remain pending
with 197 original rule IDs. The private compiler is unchanged at CAP60.

An earlier release candidate faulted while indexing the retained contract
symbol table during a UTF-16 naming check. Canonical lookup now checks its
resolved destination as well as its input, and every binding checks the
retained table bounds before access. The preserved model passed five direct
production contract retentions under runtime checks; six synthetic canonical
boundary checks passed, as did all 21 signature target/encoding cases under
runtime checks. The final release then passed all 189 symbol core cases,
28 scope cases and 25 declaration typing cases. The original one-off trigger
was not reproduced; its model and event offset are retained for the final
integration audit. This is a verified access guard, not a claimed diagnosis
of the original trigger. A private candidate path remained externally locked
without a Restart Manager application owner, so the verified release uses
the reusable semantic_linter_checked.exe path. No application was stopped.

FBL-DECL-030 now consumes occurrence-specific compiler repetition decisions.
The source signature walker, declaration-role reconstruction and source-volume
work budget are removed. FBC CAP61 advertises complete declaration-repetition
inputs. Bounded K redeclaration-input observations retain their accepted native
statement, declaration kind, repetition decision and source context. EXTERN
array rank refinements and unequal alias extents are not exact repetitions.
Selected type aliases establish equivalence even when the written type names
differ. Distinct occurrence origins retain generated alias declarations that
have no editable B range, including their real macro invocation sites.

Accepted legacy duplicate prototypes already require matching result types,
calling conventions, parameter modes, descriptor ranks and optional defaults.
FBC now retains the discarded header/formal canonical mappings, closing the
previous incomplete-metadata boundary for these accepted prototypes. The
shared callable replacement exporter still serves interned callback headers.
Both readers check typed ownership, complete parser coverage, previous
declarations, macro ancestry and bounds. Older models remain structurally
valid; selecting this rule without its capability fails explicitly with no
source fallback.

The pinned pair passed 24 dedicated native selections, all 42 preceding
declaration policy cases, 63 dual-reader/compiler cases and four production
API tests on GCC/gas64. Six old/new emission comparisons cover FB and fblite
with GAS/Win32, GAS64/Win64 and GCC/Linux and are byte-identical. Linux cases
validate the frontend and emitted code, not native Linux execution. Tests
cover six encodings, included/repeated roots, suppression, no-semantic mode,
missing capability, comment-volume independence and atomic publication failure
at 1500 proposed findings. The new native suite is registered in test_all.ps1.

Installed style lint covered thirteen changed FreeBASIC files with zero errors
and 736 warnings. One mixed-line-ending finding was fixed; the isolated policy
recheck has zero errors and seven include-context warnings. The new bounded
reader retains a branch-complexity advisory of 34 versus the configured 32.
The ledger is now 226/423 addressed with 197 original heuristic IDs remaining.
Full integration and installation remain pending.

FBL-DECL-014 now consumes compiler-owned procedure signature rejection
diagnostics. Its name-only declaration sets, source signature-name extractor
and dispatcher predicate are removed. Native comparison retains selected types,
subtypes, formal modes, descriptor ranks, result contracts, calling conventions,
explicit aliases and optional defaults. Exact duplicates are ordinary compiler
redefinitions; accepted overloads, unrelated namespaces and inactive code stay
quiet. Body signature errors use the same independent diagnostic pipeline.

FBCDIA schema 1 optionally advertises procedure-signature-mismatches for each
module. Both readers require complete capability coverage before proving this
rule available. Older transports remain structurally valid, but selecting the
rule against an older compiler fails explicitly. Parsed name points survive
continued headers and #line; a physical header token anchors generated names.
Unknown types and repaired headers do not establish a conflict. Bounded native
invalid-header tracking releases identities on module and invocation completion;
work exhaustion preserves the previous output destination atomically.

The final pair passed 83 dedicated linter cases, 114 compiler/dual-reader cases,
73 diagnostic reader mutations, all 20 earlier diagnostic cases and all 42
declaration policy cases. Four production API methods include 64 signature
cases on GCC/gas64. The repetition reader regression passed 63 cases and six
backend comparisons. Twenty-one signature emissions and the six repetition
emissions remain byte-identical to the preceding compiler. Console diagnostics
are unchanged in the 114 compiler cases. Separate tests cover invalid-header
array growth, work exhaustion, publication preservation and module restart.
Linux checks prove frontend and emission behavior, not native Linux execution.

Installed style lint covered eight changed canonical FreeBASIC files and 148
generated source fixtures, with zero errors, 842 and 138 warnings respectively.
These include existing complexity and isolated-include advice, and intentional
rejected fixtures. A concurrent lexer change preserving numeric suffixes in
preprocessor output was retained; the compiler was rebuilt and all semantic
matrices rerun against the current tree. The 177-source receipt has no drift.

The global ledger is now 231/423 addressed (54.6%): 217 semantic replacements
and 14 fallback retirements. There are 192 original heuristic IDs remaining.
The remaining declaration ID is 013. Full integration,
platform verification and installation remain outstanding.

FBL-DECL-003 consumes native variable-case-collision diagnostics. Its two
source identifier extractors, global case/name lists and source predicate are
removed. FBC retains the raw name of a live native variable and reports a case
difference only for the actual variable selected by its duplicate checker.
Legal scope reuse, accepted EXTERN/REDIM and legacy suffix-distinct variables
stay quiet. Lowered procedure formals retain the written body parameter names.
Continued headers, generated names and #line use compiler-owned points.

FBCDIA schema 1 advertises variable-case-collisions separately for every module.
Both readers validate capability ownership and complete coverage. Selecting
the rule against an older compiler fails explicitly. Bounded live-name tracking
releases storage on symbol removal, module completion and invocation restart.
The public duplicate-check interface and compiler acceptance remain unchanged.

The pair passed 85 dedicated linter cases, 117 compiler/dual-reader cases,
80 diagnostic reader cases, 82 signature regressions, 42 declaration-policy
cases and 20 preceding diagnostic selections. Five production API methods
include 66 variable and 64 signature cases on GCC/gas64. Thirty-three emitted
outputs remain byte-identical to the preceding compiler, and console diagnostics
are unchanged. Lifetime checks cover 2000 released scope identities, 100001
declarations exceeding the collection bound, prior-destination preservation
and serial module reset. Linux checks are frontend/emission evidence.

Installed style lint covered ten canonical files and 204 generated fixtures:
zero errors, 896 and 2144 warnings respectively. Existing complexity advice,
isolated-include name recovery and deliberately rejected fixtures remain.
The 100001-variable fault fixture did not complete lint review: installed and
candidate passes exceeded one minute of CPU use and were stopped. Its native
compiler limits, publication and reset checks passed. The reusable stage is
about 244 MiB; no executable
backups were added. The current 177-source compiler receipt has no drift.

The original scope remains 423 IDs. Global progress is 228/423 (53.9%): 214
semantic replacements and 14 fallback retirements, with 195 IDs remaining.
Full integration, target-platform verification and installation are pending.

FBL-DECL-012 consumes original compiler callback convention and procedure ABI
inputs. The source callback/convention predicate is removed. The native rule
follows selected result/formal callback types at LIB, ALIAS and external-linkage
prototype boundaries. Each anonymous callback retains active explicitness and
its original occurrence even when another spelling uses the same interned type.
Nested signatures, outer conventions, macros and repeated headers remain
distinct. Named aliases from preceding statements retain their own policy scope.

Full schema-27 models advertise procedure-callback-inputs; compact models mark
it unavailable. Both readers require accepted same-module statement ownership,
unique occurrence IDs, complete original ABI header receipts and callback counts.
Selecting the rule against the preceding compiler produces an analysis error.
Indexing, signature traversal and publication have explicit bounds; pending
findings are collected before publication. Existing parser-thread state resets
at module start and retains no native pointers or AST ownership.

The callback pair passed 87 dedicated native linter cases, 114 compiler cases
with both readers and byte-identical emissions, 51 dual-reader mutations and
five production compiler API methods. The API callback method covers 114 full
models on GAS Win32, GAS64 Win64 and GCC Linux, including disabled conventions;
six compact models prove unavailable coverage; serial modules retain separate
source/header ownership and exact per-header counts. Earlier contracts passed 84
variable-collision cases, 82 signature cases, 42 declaration-policy cases and
20 compiler-diagnostic selections. Linux checks prove frontend/emission behavior.

The matrix also exposed a preceding compiler crash on empty __fastcall headers:
register setup inspected a NULL head parameter. A native NULL guard now handles
empty fastcall/thiscall parameter lists. The retained witness shows the prior
runtime error 12 and candidate success with semantic output both off and on.
Four actual Windows compile-and-run checks cover 32/64-bit empty callbacks and
the earlier nested register-argument regression. Installed style lint covers
the twelve changed canonical sources and bounded ordinary callback fixtures;
both scopes have zero errors (683 canonical and 45 fixture warnings). Warnings retain established style/complexity and
isolated-include advice; no broad suppressions or executable backups were added.

The original scope remains 423 IDs. Current progress is 229/423 (54.1%): 215
semantic replacements and 14 fallback retirements, with 194 IDs remaining.
Full integration, target-platform verification and installation remain pending.

A concurrent callback reader edit was preserved after the initial receipt
detected drift. Consumed indirect SUB casts can retain the dispatcher's unmatched
ending; both readers now require a typed indirect void-call AST, same-statement
ownership and the selected signature closure, including nested callback types.
Named headers retain their parsed-ending requirement. Signature traversal is
shared between native validation and the policy rule. Thirty-six new call-proof
cases passed with both readers on Win32, Win64 and Linux target selections. The
rebuilt linter passed the 87 callback cases and 20 diagnostic cases; the readers
passed 51 original mutations, and four production API methods passed again.
Supplemental installed style lint covered both edited includes and the cast
fixture: zero errors/17 isolated-include and layout warnings. The compiler hash
and earlier emitted-code/runtime evidence remain unchanged. Progress stays
229/423 with 194 remaining IDs; integration and installation remain pending.

FBL-DECL-015 compares actual comment return claims with native procedure typing,
selected F/T/NT results, primitive storage widths and committed option contexts.
The source dispatcher that flagged every @returns occurrence is removed. Only
comment tag spelling and association remain lexical: contiguous leading comment
blocks, prefix comments on the actual opening line, or signature-tail comments.
Native LOC receipts and macro source origins identify accepted headers. Inactive
text follows PPS extents; fresh FILE hashes and six source encodings protect
physical reporting. Prototypes, definitions and special procedures stay distinct.

Tags can describe a value, none/nothing/void, a primitive type, pointer depth,
BYREF or leading CONST. Braces delimit an exact supported type claim; ordinary
unknown names remain descriptive value claims, without invented nominal lookup.
INTEGER follows the header's native dialect policy. Signed integer values with
equal native widths are equivalent; pointer bases and nominal enum identity
remain distinct. Empty/malformed tags and unrelated code/literal tags stay quiet.

FBC adds optional language-policy remkeyword-active in full CTX/OPT snapshots.
The observation follows actual OPTION NOKEYWORD keyword hash removal, invalidates
the otherwise unchanged FBOPTION cache and resets at module start. It retains no
native pointers and never performs a name lookup through lexer scratch chains.
Existing models remain readable; selecting documentation needing an absent
lexical fact fails explicitly. Shared comment masking accepts the native REM
flag while preserving existing callers' defaults. String escapes use committed
entry contexts, including inherited options and macro-based changes.

The pair passed 155 native linter cases, 192 compiler cases with both readers,
192 byte-identical emissions with unchanged console diagnostics, two production
API methods and 86 callback regression cases. The installed compiler now already
supports callback inputs, so its old missing-callback-capability test premise is
inapplicable; documentation still verifies its missing lexical observation.
Installed style lint found zero errors/443 warnings in eight canonical files and
zero errors/44 warnings in 64 ordinary fixtures. Existing complexity/formatting
advice and the installed old documentation predicate's string false positives
remain without broad suppression. Large work-limit fixtures were excluded from
style lint; their native tests prove atomic failure without partial findings.
Linux evidence is frontend/emission validation, not native Linux execution.

FBL-DECL-024 uses explicit native aggregate field order, complete declaration
groups and compiler-owned ordinary constant assignments in pre-load AST order.
Its source TYPE/DIM/field-assignment parsers and dispatcher are removed. Native
procedure origin excludes compiler-generated module procedures. The original
plain scalar-integer record and style/selection policy remains: constructors,
default field initialization, methods, other members, arrays, bits, inheritance,
overlap and non-integer fields are quiet. Calls, variable reads, op= updates,
partial/reordered writes and control boundaries cannot establish the pattern.

FBC adds optional aggregate-field-order coverage and completed declared-field:N
properties from its native member table. Both readers check exact canonical
ordinals, counts, unique source members, ownership, modules and final layout.
Compact exports omit these observations. Older models remain readable, but an
explicitly selected recommendation without the field facts fails operationally.
Aliases, namespaces, folded constants, macro expansions, continuations, colon
statements, inactive code, nested scopes and user routine bodies use native facts.
Declaration LOC and macro origins supply honest sites; publication is atomic.

The final private pair passed 133 native linter cases, 165 compiler cases with
both readers, 165 byte-identical emissions and unchanged console diagnostics,
28 reader mutation cases and five production API methods on GCC and GAS64.
Adjacent regressions passed 25 declaration-typing, 11 aggregate-access and
23 String-declaration cases. Installed style lint reported zero errors and
872 warnings in ten canonical files, plus zero errors and 20 warnings in the
55 ordinary fixtures. A separate review of the final two include modules had
zero errors and 28 undeclared-name advisories: their dependencies are supplied
by the compiled main/reader units. These are not standalone programs, and no
broad suppression or dummy declarations were added. Native Linux execution,
full integration, native CI and installation remain pending.

DECL-013 remains pending after a 22-case native Windows linkage audit. The
original predicate warns on valid EXTERN identifiers and invalid syntax, while
missing genuinely unresolved calls. Complete link inputs are required: a
separate object can satisfy a prototype without LIB/ALIAS. GNU ld's native error
callback provides exact unresolved symbol names. FBC now optionally records
already selected GAS/GAS64 procedure object names without invoking the mangler.
C/LLVM object names remain explicitly unsupported. The private candidate passed
46 unchanged-emission compiler cases, both readers on 44 full models, ten exact
callback matches and two API methods across GCC/GAS64/GAS. The link diagnostic
transport and linter integration are unfinished, so the global count is unchanged.

The private build and evidence directory is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\out\semantic-lint-migration`.
`heuristic-diagnostic-paths.csv` indexes 257 source-based diagnostic paths for
239 IDs requiring reachability and semantic-versus-lexical review. The index
includes unused helpers and source-coordinate consumers of existing semantic
facts; it is not a count of confirmed heuristic rules. It includes the legacy
recurring-rule dispatcher, parser, lexical logic and local-flow modules, and
excludes the new semantic modules and the compiled rule catalog. Dynamically
selected IDs still need review alongside their containing helper routines.

Compiler builds reuse 179 objects and verify source hashes before incremental
linking. The installed SDK and linter have not been replaced. No unrelated
compiler or platform work is reverted. Full regression, final paired builds
and installation remain pending while migration continues.

Native DECL-013 link transport groundwork now has a separately completed
FBCLNK artifact, independent of accepted AST models. It retains verified opened
source revisions, accepted native procedure registrations, pre-response-file
link arguments, typed GNU ld callbacks and exact native exits. Private journal
identity, escape/bounds checks and environment restoration protect publication.
Existing user callbacks are preserved with explicit unavailable coverage.
Generated and remapped headers never acquire invented physical points.

Five production transport API methods passed, including 49 real Win32/Win64
link artifacts, nine frontend cases, nine source/encoding cases, output alias
protection and 2000 procedure registrations interleaved with released locals and
labels. Forty native links retained byte-identical objects and identical native
console/status results against the preceding compiler. Both readers accepted
68 completed API artifacts and passed 83 additional valid/malformed artifact
cases. The new production native reader compiles into the checked full linter.
Object-name regressions again passed 46 compiler cases, 44 dual-reader models,
46 unchanged emissions and two API methods. Focused existing rules passed two
field-initialization and 20 compiler-diagnostic cases. Installed lexical style
review found zero errors/896 warnings across 18 canonical files and zero
errors/eight warnings across 12 bounded ordinary audit fixtures. Compiler build
context is validated by the actual builds; isolated style lint uses
--no-semantic. Existing native formatting, reader complexity and include-only
name-recovery advice remain without added suppressions.

At the preceding transport-only checkpoint, DECL-013 still used its source
heuristic and received no completed-rule credit. That checkpoint remained at
231/423 addressed and 192 pending. The integration described below supersedes
its outstanding rule and C/LLVM object-name work.

FBL-DECL-013 now uses independent native link semantics. FBCLNK schema 2 adds
the selected procedure's native-access flag; C/GCC, C/Clang and LLVM now retain
emission-selected object names. The source EXTERN/LIB/ALIAS predicate and its
dispatcher call are removed. The checked linter accepts explicit SDK prefixes,
objects, archives, libraries and library search paths through --compiler-link
and its repeatable context options. Unused declarations, resolved native
providers and keyword-shaped identifiers remain quiet. Macro/remap declarations
use unlocated findings. Source revisions are verified against opened compiler
FILE records, current disk bytes and the scan's original raw-byte cache.

The production native rule passed 130 cases across GAS/GAS64, GCC and Clang on
Win32/Win64, with separate objects/archives/libraries, overloads, procedure
addresses, shared aliases, includes, suppressions, six source encodings and
source changes between the frontend and link passes. The public scoped runner
also passed both native targets and the disabled-semantics control. Missing
libraries, unavailable providers, parser rejection and missing link context
produce analysis failures rather than guessed unresolved declarations.

Backend observers passed 68 C/Clang native link cases and 68 LLVM object cases
on Windows, ELF and Mach-O targets. LLVM checks use the installed Clang IR
frontend/object emitter because the SDK has no llc driver; they are not native
Linux execution or complete LLVM link-pipeline validation. Tests also verify
byte-identical observation-enabled output, apart from intentional corrections
to existing LLVM calling-convention tokens and procedure-pointer type syntax.
Five transport API methods and 91 valid/malformed dual-reader cases passed.
Installed lexical style review found zero errors/2292 warnings across 25
canonical files and zero errors/eight warnings across 12 audit fixtures. The
larger scope includes the main linter and comprehensive rule module; retained
formatting, complexity and isolated-include name advice is not a clean lint
claim. No broad suppressions were added.

The current compiler receipt covers 179 reused objects with no source drift.
That verified rule advanced the preceding checkpoint to 232/423 addressed,
191 pending.
Provider promotion, installation, final paired regression and native CI remain
outstanding while the full migration continues.

The source fallbacks for FBL-CF-008, 009, 010 and 011 and FBL-LOOP-012 and 013
are now retired. The retained empty-body reader classifies accepted ST token
identities through the compiler's keyword table, rather than recovering roles
from source spelling. Native construct ownership, inline scopes and resolved
targets partition bodies; the control-transfer reader uses observed CFG edges
to prove alternative fallthrough and terminal-target equivalence. These facts
already exist in FBC, so this batch needs no additional compiler interface.
Fifteen obsolete routines, their dispatcher calls and their tracking state are
removed, totaling 760 source lines. The unrelated empty-method scanner remains
pending and keeps its shared lexical statement splitter.

The current checked linter passed all 40 empty-body and 44 control-transfer
cases. They cover selected Windows/Linux compiler models, six encodings,
includes, macros, legacy syntax, overloaded iterators, cleanup and malformed
ownership/edge/keyword receipts with bounded traversal. Five fixture executions
also passed on native Windows; selected Linux models are not Linux execution.
Fourteen disabled-semantics and rejected-source controls produced no guessed
findings. The twelve disabled-semantics inputs previously produced 56 findings
from the retired scanners. A stale control-reader harness now declares the
same detail-identity budget as production and builds with runtime checks.

Installed style lint across the two changed FreeBASIC files reported zero
errors and 847 warnings. Existing formatting, complexity and include-context
advice remains without broad suppressions. Owned test scratch was removed;
the control suite retained 17.8 MiB before cleanup, and no executable backups
were added. The compiler and its 179-object receipt remain unchanged. This
batch advances the migration to 238/423 addressed (56.3%): 218 replacements,
20 complete fallback retirements and 185 pending IDs. Installation, final
paired regressions and native CI remain outstanding.

FBL-CF-002, 005 and 007 now use compiler-owned control-symbol facts. CF-002
reviews actual source-label nodes and counts bound references, macro reference
origins and native branch targets by symbol identity. It recommends reviewing
the label, without claiming that the following body is unreachable. CF-005
selects the native FB_END runtime call and its accepted source-procedure owner;
module END, SYSTEM and STOP retain their distinct compiler identities. CF-007
uses the accepted RETURN dispatch and its immutable statement context, checking
both dialect GOSUB support and OPTION GOSUB state. Their original source-label,
bare-END and prefix-RETURN predicates and obsolete option tracking are removed.
These observations already exist in FBC, so no compiler addition is needed.

The production runtime-checked linter passed 80 focused cases covering bound
labels, separate procedures, numeric labels, RESTORE, ON targets, assembly,
macros, END arguments, inline transfers, RETURN selection, changed options,
disabled semantics, rejection, includes, suppression and five BOM encodings.
An include-only scan with a valid --semantic-root now satisfies --require-semantic;
missing and unrelated roots still fail. A separate runtime-checked consumer
harness passed 42 cases across GAS/GAS64 and GCC native compiler models. It
checks missing keyword, owner and language observations, unavailable semantics,
input/work/queue limits, repeated collection and atomic failure publication.
The harness's reporting and source-revision boundaries are explicit adapters;
the production CLI suite covers the actual interfaces. No terminating fixture
was executed, and selected Linux models are not native Linux execution.

Installed style review across four changed FreeBASIC files reported zero errors
and 1280 warnings. Complexity, existing formatting and isolated-include advice
remains without broad suppressions. Generated fixtures were also reviewed with
zero errors. Owned scratch was removed, and build outputs reuse the existing
candidate paths. The compiler and its 179-object source receipt are unchanged.
This batch advances the migration to 241/423 addressed (57.0%): 221 semantic
replacements, 20 complete fallback retirements and 182 pending IDs. Installation,
final paired regressions and native CI remain outstanding.

FBL-CF-004 and 006 now use accepted control operations, selected label identities
and native procedure graph edges. ON ERROR targets come from their actual label
address operands; direct and computed GOSUB targets come from their actual graph
and table destinations. The handler-name predicate and GOSUB-name substring
predicate are removed. Each finding requires an incoming ordinary fallthrough
edge reached from the procedure entry. Explicit jumps alone do not establish
fallthrough, and GOSUB dispatch edges do not establish ordinary target entry.
Accepted GOSUB returns, opaque assembly and unresolved nested transfers stop
these proofs. Generated continuation and computed default labels retain their
native graph identities. END, SYSTEM and STOP use their selected terminating
runtime identity, without a source-spelling guess.

The production runtime-checked CLI passed 100 cases across selected Windows
and Linux models, including numeric QB labels, macros, repeated label names,
removed keywords, logical remapping, Unicode encodings, includes, suppression,
disabled semantics and compiler rejection. All 43 generated source style
reviews have zero errors. The native consumer passed 48 closure, capability,
budget, source-revision and atomic-publication checks using real GAS, GAS64
and GCC models. Compact or older producers cannot silently revive the removed
heuristics. External procedure calls retain possible return paths; this rule
does not prove that a GOSUB body actually returns or follow exception dispatch.

A complete rebuild of the same 179 compiler objects cleared the earlier
procedure-address observer failure. All six reduced cases and the canonical
fixture now pass with observation off and on; three existing procedure-export
tests pass across GAS, GAS64 and GCC. The incremental build now records compiler
headers and invalidates the whole reused object set when those headers change.
No exact corrupting header is claimed. New catalog IDs added concurrently stay
outside the frozen original migration denominator. This batch advances the
original scope to 243/423 addressed (57.4%): 223 replacements, 20 complete
fallback retirements and 180 pending IDs. Installation, final paired regression
and native CI remain outstanding.

FBL-CF-003 now uses the accepted GOTO operation, its actual native label edge
and resource ownership paths. The source predicate based on any preceding
OPEN/ALLOCATE/CLOSE/KILL token is removed. File ownership reuses the existing
successful disk OPEN and routine-exit proof. Raw ownership follows selected
ALLOCATE, CALLOCATE and REALLOCATE results assigned to an ordinary local
pointer, considering the possible successful non-null result. Native null
guards refine that path; a selected matching DEALLOCATE closes it. Scalar
PRINT entries retain ownership according to their actual runtime contracts.
Reverse graph reachability keeps each finding on the same known resource
path that reaches an unreleased routine exit. One accepted GOTO is reported
once even when more than one raw allocation supplies the finding.

Known cleanup and returned resources stay quiet. Copies, escaped storage
addresses, unknown callees, replacement writes and opaque control flow end
the ownership proof; no source guess resumes it. Compiler-generated pointer
declaration zero-fill is distinguished from a retained pointer-storage address.
Automatic UDT destructor cleanup does not establish a manual resource leak.
Loops without an observed routine exit do not supply an exit-leak finding.
The rule concerns ordinary local manual ownership and direct accepted GOTO,
without claiming arbitrary alias, callee or computed-transfer analysis.

The runtime-checked production CLI passed 142 main cases and 14 additional
reporting/path cases on selected Windows and Linux models. Coverage includes
both allocation and file lifetimes, skipped and completed cleanup, successful
and failed acquisition guards, aliases, reallocation, macros, include sites,
Unicode encodings, remapping, suppression, disabled semantics, compiler
rejection and older capability sets. All 54 generated fixture style reviews
reported zero errors. The production native implementation, compiled with a
separate test entry and no rule adapters, passed 57 gates using real GAS,
GAS64 and GCC exports. Missing control/argument/exit/AST facts, damaged jump
receipts, source changes, bounds and raw-depth exhaustion publish no partial
finding, including when the file domain has already collected evidence.

All 30 existing file-ownership regression cases passed after the shared
collector refactor. Installed style lint across ten changed FreeBASIC files
reported zero errors and 1465 warnings. These include existing complexity and
formatting advice, isolated-include declarations, bounded FOR counter advice
and an intentional no-effect branch for the allocation supplying its owner.
There are no broad suppressions. The isolated linter and reader candidates
reuse one output each, with source receipts, and installed binaries remain
unchanged. This batch advances the original scope to 244/423 addressed
(57.7%): 224 replacements, 20 complete fallback retirements and 179 pending
IDs. Final integration, installation and native CI remain outstanding.

## Canonical parameter API policies

FBL-API-001, 003, 006, 009 and 010 now consume compiler-owned F/G formal slots,
canonical types and body variables. Their former signature parsers and
physical-header predicates are removed. FBL-API-004 and 005 retain their
existing native declaration-budget and Boolean-policy implementations; both
obsolete source-signature fallbacks and their exclusive capture gates are
fully retired. These seven original IDs are counted once each.

API-001 compares adjacent caller-supplied slots with identical resolved types,
passing modes and descriptor ranks. Aliases, callbacks, arrays, defaults,
prototypes and member declarations retain their actual compiler identities.
Implicit receivers and variadic slots are excluded. API-006 reviews Any Ptr
formals and results, including source prototypes and deliberate ABI uses.
API-009 reviews scalar Boolean formals without treating pointer or descriptor
storage as a Boolean argument. API-009 and 010 retain the original compiler
attribute exemptions for Extern, Export, operator, property, virtual and
abstract procedures. C calling convention alone does not establish Extern.

API-010 uses the original formal-default-expression E identity advertised by
formal-default-inputs, before conversion or folding into the retained default
initializer. True assigned to a Long formal remains an originally Boolean
default; numeric zero assigned to Boolean does not become one. Explicit
CBool inputs and typed Boolean constants are supported. CLng(True) retains
its original numeric type and stays quiet. Prototype merging retains the
accepted optional slot without reparsing either physical signature.

API-003 follows actual private numeric BYREF body variables. Its limited proof
requires every observed use to be a dereferenced read within built-in
assignment expressions. Canonical B references and distinct generated MR
symbol-reference receipts must close against observed VAR nodes. This covers
included and macro reads without requiring physical lines on lowered AST
nodes. Writes, addresses, unknown calls, opaque bodies, public/overloaded
interfaces and erased or unevaluated uses without matching read paths remain
unclassified. No arbitrary callee effect is inferred.

All five policies stage findings before fresh source verification and bounded
publication. Declaration locations come from native DCL/LOC records;
unmapped declarations retain an explicit line-zero report. Missing required
facts, invalid formal chains, source changes and exhausted work budgets
publish no partial findings. The native implementation and index include no
signature-text parser or source-based type lookup.

The runtime-checked production CLI passed 223 cases on Windows and Linux
models, including aliases, overloads, receivers, callback signatures,
descriptor ranks, typed defaults, procedures with duplicate parameter names,
macros, includes, remapping, Unicode sources, suppression and disabled
semantics. All 109 generated fixture style reviews reported zero errors.
The production implementation with a separate native test entry passed
72 gates over real GAS, GAS64 and GCC exports. These include missing original
default/AST/macro facts, damaged slots, optional-input closure, body-variable
identities, cyclic parent paths, source changes and publication atomicity.
The existing declaration-budget suite passed all 113 cases and the Boolean
policy regression passed all 70 selected-fixture and boundary cases.

Installed style lint across eight changed FreeBASIC files reported zero
errors and 1733 warnings. New includes retain isolated-include declaration
advice and one branch-complexity recommendation for the bounded collector;
the test entry retains the surrounding colon-separated harness style.
There are no broad suppressions. The isolated consumer and native reader
reuse one candidate output each, with 229/230 source pins. Subsequent shared
schema-reader edits are preserved and recorded separately from the tested
snapshot. Protected compiler and installed linter binaries are unchanged.
The checkpoint advances the original scope to 251/423 resolved (59.3%):
229 semantic replacements, 22 complete fallback retirements and 172 pending
IDs. Final paired integration, installation and native CI remain outstanding.

## Selected call API policies

FBL-API-007 now follows the actual CDECL callee and native variadic formal
marker. FBL-API-008 follows original True/False atom identities supplied to
selected scalar Boolean slots. Named constants, casts, folded operations and
omitted defaults retain distinct meanings. FBC's grouped sole SUB argument
syntax and explicit grouping both preserve literal identity.

FBL-API-011 uses original bound variables, fields and named constants in an
exact permutation of the selected explicit formal names. ARG chains are mapped
by formal identities and ordinals, rather than ABI chain order or caller text.
Virtual calls retain their static source interface separately from the native
pointer signature. Its explicit receiver and copied formals are checked before
mapping back to the source slots. Computed inputs, repeated names, array
elements and incomplete argument lists stay quiet. No automatic rewrite is
provided.

FBC adds full-model parsed constant symbols, original bound symbols and source
call bindings. Both readers validate paired constant kinds, symbol classes,
module ownership, capabilities and direct/virtual selected targets. Native
source ranges and macro invocation ownership anchor findings. Remaps preserve
an explicit unlocated report. The former signature, call-list, literal and
simple-identifier source parsers for these rules are removed.

The paired production build passed 181 Windows/Linux CLI checks and 105 native
reader gates across GAS, GAS64 and GCC. The earlier API policies passed all
223 CLI regressions with the same consumer. The existing order suite passed
19 exact locations on Windows and Linux and compiled both fixtures without
executing their calls. Compiler checks include nine byte-identical full/compact
emission comparisons, 27 rejected original-atom groups and 15 core model cases.
All 89 generated fixture style reviews and 19 changed-source reviews reported
zero errors. The latter retain 2052 warnings, including isolated include
dependencies and existing style advice; there are no broad suppressions.

One temporary 4.9 MB snapshot supplied both runtime-checked candidates and was
removed after compilation. Candidate outputs are reused, installed providers
are unchanged, and the stage remains below its 512 MiB bound. The exact paired
receipt contains 232 consumer/test source pins and 250 compiler source/header
pins, with no subsequent shared source drift at this checkpoint.

This advances the original scope to 254/423 resolved (60.0%): 232 semantic
replacements, 22 complete fallback retirements and 169 pending IDs. Final
paired integration, installation and native CI remain outstanding.

## Enum parser facts for the pending rule replacements

FBC now advertises `enum-declaration-inputs` in full models. Its enum parser
retains each accepted member, a complete native count, the original ordinal,
explicit initializer presence and the constant expression identity captured
before integer conversion consumes the AST. Ordinary CONST aliases do not
become members merely because they share an enum subtype. Non-Explicit enums
inside Extern retain their actual membership independently of namespace
placement. Anonymous, nested, comma-separated, included and macro declarations
retain the same compiler-owned group structure.

Both readers validate complete ordinals, native BLK enum constructs, parsed
header/member routes, original constant expressions and module ownership.
PUBLIC and PRIVATE can precede ENUM in a header, so the first statement token
does not establish its declaration kind. Invalid groups and oversized counts
are rejected before allocating the ordinal tables. Compact models explicitly
mark this capability unavailable and retain no enum input properties.

The compiler tests passed across GAS, GAS64 and GCC, with ten groups and
27 members, nine unchanged full/compact emission comparisons, six legacy
dialect cases and 48 rejected malformed groups. The production native reader
passed 54 gates, including older-producer compatibility and foreign-module
rejection. Existing core models passed 15 cases, and prior original-call
regressions passed. Existing enum policies passed 17 cases with 37 exact
Windows/Linux findings and observed runtime initialization/truth behavior;
the enum naming suite passed all 62 cases. Installed style review of six
changed FreeBASIC sources reported zero errors and 285 retained warnings,
including isolated-include dependencies and existing style advice.

The paired candidates use one temporary 4.9 MB source snapshot, removed after
compilation, and reuse their output paths. Protected binaries are unchanged.
Scratch-heavy regressions used E: after the C: reserve guard refused to run;
the guard was retained and owned scratch was removed. Subsequent shared edits
to fb_linter.bas, fb_linter_context_rule_cache.bi and fb_linter_semantic.bi are
preserved and recorded outside the tested snapshot in
out/semantic-lint-migration/ENUM-INPUT-CHECKPOINT.md in the compiler checkout.
They require paired integration with the completed rule replacements.

This step supplies missing compiler semantics and their consumer validation.
It does not yet replace FBL-ENUM-001 through 005, so it adds no completed rule
IDs. The original scope remains 254/423 resolved (60.0%), with 169 pending.
Final integration, installation and native CI remain outstanding.

## Native enum declaration policies and global audit, October 8

FBL-ENUM-001 and 003 now consume the compiler's accepted enum member groups.
Initializer style uses original explicitness and member order. Duplicate values
use compiler-selected enum widths and native constants, with original ordinal
order identifying the first alias. Ordinary CONST aliases never enter the set,
including non-EXPLICIT enums inside EXTERN. The shared CASE value index uses
the same exact member receipts and requires that compiler capability.

The original enum style parser and the ordinary-CONST source scan are removed.
Declaration bindings locate separate comma-separated members; generated members
use recorded macro invocation sites. Missing facts, changed source and exhausted
budgets reject the whole finding batch before publication. Explicit source
suppressions retain their existing policy.

The paired candidates passed 50 focused cases with 15 independently marked
findings, covering GAS, GAS64, GCC, Windows/Linux, UTF encodings, include-root
ordering, repeated roots, selection and native failure boundaries. Existing
regressions passed 17 enum cases with 37 exact findings and native runtime
checks, 68 CASE cases and 62 enum naming cases. Installed style review found
zero errors and 1494 retained warnings across nine changed FreeBASIC files.

The temporary 4.9 MB source snapshot was removed. Candidate outputs were reused;
installed compiler and linter binaries are unchanged. The build pins 234 source
files, and the compiler receipt retains 250 source/header pins. Final integration,
installation and native CI remain pending. ENUM-002, 004 and 005 remain pending.

The global audit also returns BOOL-007, 017 and 024 to pending because their IIf
paths still recover operand roles from source spans. STYLE-010 shares that helper
and is tracked as an existing-rule integration correction outside the original
423 heuristic IDs. These corrections supersede earlier checkpoint totals.
Current progress is 253/423 resolved (59.8%): 234 semantic replacements,
19 complete fallback retirements and 170 pending original IDs.

## Original IIf operands and conditional integration, October 8

FBC now records the original condition, true arm and false arm before IIf
lowering or folding. Full models advertise `original-iif-inputs` and pair each
operand property with an independent intrinsic-occurrence marker. Both arms
remain available even when the result folds to a constant. Readers reject
missing halves, duplicates, invalid order and foreign statements or modules.

The linter no longer identifies IIf from source spelling or reconstructs its
arguments from nested source ranges. Parentheses and casts follow native
operand links, stopping at a completed IIf before chasing its folded result.
Source bytes verify opened-file revisions. Original and expanded model row
numbers remain separate, with proved statement ordinals mapping replay sites.
Missing physical reporting anchors reject the finding batch. Compiler macro
origin records distinguish generated headers excluded by branch presentation.

The producer and primary-reader tests pass on GAS64, GAS and GCC, including
legacy dialects and ordinary functions named IIf. Code generation is byte
identical with export off, full export and both compact modes. Both production
readers pass 78 checks, including 54 malformed groups, module boundaries,
source freshness and budgets. All six affected native policy suites pass.
Installed style review of 12 changed FreeBASIC files reports zero errors and
379 retained warnings, including isolated-include and existing style advice.

The paired build pins 236 sources in one temporary 4.9 MB snapshot, removed
after compilation. Compiler receipts retain 250 source/header pins. Candidate
output paths are reused and installed binaries are unchanged. Final integration,
installation and native CI remain pending. BOOL-007, 017 and 024 now receive
complete fallback-retirement credit; STYLE-010's integration is verified.
Current progress is 256/423 resolved (60.5%): 234 semantic replacements,
22 complete fallback retirements and 167 pending original IDs.

## Native enum cast membership, October 8

FBL-ENUM-002 now follows the compiler's original EX cast relationship, its
selected enum subtype and its exact C result. Parser-owned member groups
define the target-width value set. The consumer no longer recognizes CAST
from source spelling or compares physical expression spans to infer identity.
All 615 lines of the older declaration/cast parser, its private storage and
its dispatch are removed. Existing flags exemptions and physical-only cast
reporting remain policy decisions. Source bytes verify revisions only.

The focused suite passes 68 cases with 16 exact findings on GAS64, GAS and
GCC, six encodings, includes, suppression and repeated roots. Native gates
reject missing capabilities, missing selected values, foreign operands,
missing physical ranges, stale sources and exhausted publication storage
without partial findings. Two legacy grammar controls keep ordinary functions
named Cast quiet. The existing enum suite passes 17 cases and 37 exact target
findings, and the shared CASE suite passes 68 cases with observed execution.
Installed source style review reports zero errors across seven changed
FreeBASIC files and 1,300 retained warnings, including isolated include names
and existing main/comprehensive style advice. The complete paired source
snapshot compiles with runtime checks enabled.

No compiler fact was missing for this rule. Current FBC matches all 250
compiler source/header pins. The paired build pins 237 linter sources in
one temporary 4.9 MB view, removed after compilation. Installed binaries are
unchanged, and final integration, installation and native CI remain pending.
ENUM-004 and ENUM-005 remain pending. Current progress is 257/423 resolved
(60.8%): 235 semantic replacements, 22 complete fallback retirements and
166 pending original IDs.

## Native enum default storage, October 8

FBL-ENUM-004 now uses the compiler's original declaration initializer choice
instead of scanning text after the declared name for equals signs. An explicit
none observation establishes ordinary static/global default storage; unknown,
ANY and explicit initializer choices do not. Accepted declaration zero-fill
operations establish local storage and omitted fixed-array elements. Native
field layout, initializer and constructor facts define record handling. Union
selection and user constructor effects remain unknown. The two native storage
passes are separate, budgeted and staged before atomic finding publication.

The allocating declaration owns a variable's advice, including definitions
after EXTERN contracts. Generated and remapped declarations retain the original
physical-only reporting policy. A mapped raw byte LOC under #LINE does not
turn a nonphysical binding into source advice. Missing ordinary declaration
ranges reject the batch, while generated identifier MR receipts and nonphysical
statement flags explain intentional absence. Source bytes verify revisions.

The focused suite passes 74 cases with 16 exact findings on GAS64, GAS and
GCC, six encodings, repeated/included roots, suppression and observed native
default/explicit values. Explicit zero arrays, ANY, dynamic arrays, pointers,
unions, user constructors and remapped scalar/array declarations stay quiet.
Native gates reject missing capabilities/ranges, invalid canonical values,
invalid or cyclic target nodes, changed source revisions and publication or
declaration budgets without partial advice. Missing EXTERN ranges remain a
positive control. The existing enum suite passes 17 cases and 37 exact target
findings; the CASE suite passes 68 cases with observed execution. Installed
style review reports zero errors across six changed FreeBASIC files and 556
retained warnings, including isolated include names, existing main advice and
the reader fixture's established inline statement style.

Existing FBC facts cover this rule. Its binary matches all 250 compiler source
and header pins. The paired build pins 238 linter sources in one transient
4.9 MB view, removed after compilation. Candidate paths are reused. This
batch installs no binaries. A separate session replaced the installed linter
during verification; that update is preserved and current source style review
uses its exact bytes. Compiler binaries remain unchanged. Final integration,
installation and native CI remain pending. ENUM-005 is the remaining original enum migration. Current progress
is 258/423 resolved (61.0%): 236 semantic replacements, 22 complete fallback
retirements and 165 pending original IDs.

## Native enum truth inputs, October 8

FBL-ENUM-005 now uses original typed expressions for Boolean assignments,
initializers, explicit casts, IF/ELSEIF, WHILE and DO/LOOP predicates and IIf
conditions. Complete compiler-owned enum member groups establish whether any
declared state is zero. Unnamed enum values remain legal, so the advice describes
the declared state set rather than claiming a closed runtime range. Constant
inputs, comparisons, zero-member enums, pointers, integer operations and
overloaded conversions stay quiet. Physical source locations present the
result; source bytes only verify the compiler's revision receipts.

FBC now preserves original RETURN and function-name assignment inputs before
numeric result conversion. The actual result lvalue supplies the destination
type. BYREF results and generated hidden ABI result parameters never fabricate
named source targets. The primary regression verifies eight accepted numeric
result assignments, nonnumeric controls, compact exclusions, identical backend
emission and unchanged compiler diagnostics on GAS64, GAS and GCC.
The numeric-function-result-inputs capability distinguishes this coverage from
older producers. Remapped root macro invocations now retain their observed
logical expression anchors, fixing IF predicates after #LINE without treating
generated tokens as physical edit sites. All four compiler/primary-reader tests
pass, including complete coverage of 21 IF/ELSEIF conditions.

The shared provenance traversal follows all three original IIf operands inside
unevaluated queries, including folded conditions and arms. The focused suite
passes 101 cases with 29 independently specified sites, three backends, six
encodings, include/repeated roots, profiles, suppression and observed native
execution. Its native gates reject malformed facts, unavailable capabilities,
source revisions and exhausted budgets without partial findings. The previous
enum expression/assignment source indexes and truth parsers are removed.

The existing enum and CASE suites pass 85 cases. Six affected Boolean and
conditional suites pass against the current pair. Style review reports zero
errors across 29 files and 1,455 retained warnings. All eight standalone
reader fixtures compile with shared compiler class codes and profiling state.
A separate session's
shared worker updates are preserved and included in the immutable paired build.
The build view is removed after compilation; candidate paths are reused and
retained staging stays below 512 MiB. Compiler source/header pins match all 250
inputs. This batch installs no binaries. Final integration and native CI remain
pending. Current progress is 259/423 resolved (61.2%): 237 replacements, 22
fallback retirements and 164 pending original IDs.

## Original array initializer inputs, October 8

FBL-STR-018 now requires the compiler-owned original array input at the literal
expression's exact range. FBC retains the source array, innermost dimension and
accepted assignment or constructor path before TYPEINI consumes the input.
Scalar fields and constructor inputs outside arrays cannot inherit that role.
Grouped input ranges preserve their outer parentheses, so the inner literal run
cannot claim an ungrouped array element. The source brace and parenthesis stacks
are removed. Physical literal spelling still supplies adjacency and join columns;
the existing ASCII spelling policy and separately selected style rules remain.
Compiler ranges exclude inactive and generated text without source branch guesses.

Both readers validate complete groups, source arrays, module/statement ownership,
dimensions and the original-array-initializer-inputs capability. Five compiler
tests pass across GAS64, GAS and GCC, covering 18 independently reviewed inputs,
45 malformed groups, compact exclusions and unchanged backend output and
diagnostics. The native consumers pass 55 checks, including six exact physical
sites on each backend and 45 independent native reader rejections. The existing
six-profile literal preference suite and its fixture compilation also pass.
Style review reports zero errors across 11 FreeBASIC files; 697 retained
warnings include standalone scope advice for production-owned class constants.
All 250 compiler input pins match. The temporary paired build view is removed;
candidate paths are reused and retained staging stays below 512 MiB. No binaries
are installed. Final integration and native CI remain pending. Current progress
is 260/423 resolved (61.5%): 238 replacements, 22 fallback retirements and 163
pending original IDs.

## Native comparison chains, October 8

FBL-BOOL-013 now follows original EX operands instead of tokenizing source
expressions. Its owned linear index joins adjacent built-in comparisons and
stops at actual groups, casts, overloads and other operators. Both left and
right children contribute. The first two mapped operator locations establish
the second operator in source order even when mixed precedence associates to
the right. Folded constant comparisons keep their parser receipts. Each maximal
ungrouped component produces one finding; generated components remain quiet.

No compiler extension is needed for this rule. Exact physical O-to-EX coverage
is checked independently because the full operand-graph capability is partial.
Complete current ownership, typed-source-expressions and parsed-expression-origins
are required. Missing locations, missing operands, cross-statement edges, changed
source revisions and exhausted native or publication budgets fail before advice
is published. Shared wire rows, alias identities and another pass's scratch
remain unchanged, including on repeated queries.

All 69 producer and native consumer cases pass across GAS64, GAS and GCC. The
existing logical suite passes 36 cases covering all 36 operator pairs on both
targets, grouped left/right operands, explicit casts, six encodings, UTF-16
producer columns, included sources, suppressions and continuations. The native
pass handles the 1,200-operand chain without the old nested source-work limit;
a long comment no longer creates a parser-budget failure. Native fault tests
independently exercise actual model/work/publication limits and malformed
receipts. The new component fixture compiles with the SDK, and style review
reports zero errors and 45 retained warnings across three FreeBASIC files.
Warnings are standalone scope advice and the existing fixture inline style.

All 243 paired linter inputs and 250 compiler input pins match. Temporary build
and test views are removed, candidates reuse their output paths, and retained
staging remains below 512 MiB. No binaries are installed. Final integration
and native CI remain pending. Current progress is 261/423 resolved (61.7%):
239 semantic replacements, 22 fallback retirements and 162 pending original IDs.

## Original pointer access origins

FBC now advertises `pointer-access-origins` in full models. Independent H
relations retain the original dereference input/count and pointer/index inputs.
Both readers require exact agreement with the typed property groups, backward
identities, accepted statement ownership and module ownership. Origin and
property groups cover each other completely. Compact exports omit the origins
and advertise unavailable coverage. Earlier producers remain readable without
promising the new coverage.

Six primary test methods pass across GAS64, GAS and GCC, including unchanged
emission, invalid groups, earlier-producer compatibility, foreign modules and
nearby IF/IIf input contracts. The actual native reader passes 93 cases. Its
repeat and post-validation fault checks retain every shared row, alias and
another pass's scratch unchanged. The reviewed guard fixture contains 40
pointer/array cases and passes nine native-model/emission qualifications across
the same backends. These fixture checks establish valid input observations;
the eager guard consumers are still pending.

The paired linter build retains 244 exact source inputs and the compiler retains
250 current source/header pins. Style review of six FreeBASIC files reports
zero errors and 384 retained warnings: existing compiler and reader advice,
standalone scope advice and deliberate fixture patterns. Temporary views are
removed and staging remains below 512 MiB. Candidates reuse their output paths;
the installed linter and SDK compiler are unchanged.

This support checkpoint adds no resolved rule IDs. FBL-BOOL-001, 002 and 003
remain pending until their semantic consumers and diagnostic regressions pass.
Current progress remains 261/423 resolved (61.7%): 239 semantic replacements,
22 fallback retirements and 162 pending original IDs. Final integration remains
pending. The current receipts are in
`out/semantic-lint-migration/pointer-origin-checkpoint.json` and its named test
result files in the compiler checkout.

## Native eager pointer guards, October 8

FBL-BOOL-001 and 003 now consume original IF/ELSEIF predicates and compiler
operand receipts. Their original source heuristics and publishers are removed.
Bound pointer storage, record receivers, indexed pointer elements, dereference
counts and original casts determine which check belongs to an actual read.
Pointer reinterpretations and lossless integer widths preserve the dependency;
narrowing conversions remain distinct. Calls with pointer-reading arguments
and overloaded comparisons retain their actual argument reads.

The consumer follows original short-circuit paths under the tested null value.
An unrelated AndAlso/OrElse cannot hide an eager hazard. Inner and outer
protection, unevaluated queries, canceled address loads and different bound
storage remain quiet. Address-of a multiple dereference retains the surviving
input load. Advice requires the correct null polarity and puts the check before
the read; replacing the operator alone can be insufficient.

The graph and traversal scratch are owned by one query. Complete current
producer, contract, capability, origin and ownership receipts are required.
Missing operands, origins, physical sites or source revisions, and exhausted
index, key, traversal, stack or publication budgets fail before publication.
Repeated queries preserve every wire row, alias and another pass's scratch.

All 117 guard producer/native cases pass across GAS64, GAS and GCC. They cover
13 reviewed pointer findings and 10 pointer controls in the original combined
fixture, plus 14 boundary findings and 13 controls. Windows and Linux compiler
targets pass all six source encodings, included sources and suppressions. The
existing logical matrix passes all 36 cases. Both fixtures also compile with
the native SDK. Style review of three FreeBASIC files reports zero errors and
90 retained warnings: one complexity advisory, standalone scope/loop advice,
existing inline fixture style and three fixture declaration/macro advisories.

All 245 paired linter inputs and 250 compiler source/header pins match. Temporary
views are removed, candidate outputs are reused and staging remains below
512 MiB. The installed linter and SDK compiler remain unchanged. FBL-BOOL-002
still needs exact original array storage inputs and its semantic consumer;
that work remains pending. Final integration and broader native CI are pending.
Current progress is 263/423 resolved (62.2%): 241 semantic replacements,
22 fallback retirements and 160 pending original IDs. Evidence is recorded in
`out/semantic-lint-migration/pointer-guard-checkpoint.json` in the compiler tree.

<!-- end of SEMANTIC-MIGRATION-STATUS.md -->

## Original array storage inputs for eager guard migration

FBC now exports `array-storage-inputs` before array indexing and bound-query
folding. Plain arrays retain their canonical storage symbol. Array fields also
retain a read-only snapshot of the original containing record address, so the
same field in two objects remains distinguishable. Unindexed field prefixes
carry the snapshot into LBOUND/UBOUND before their input AST is consumed.

Both readers validate independent storage selections, exact receiver/root
relations, complete subscript/query coverage, accepted statement/module
ownership and the absence of execution phases on snapshot nodes. Missing,
duplicated, foreign or contradictory groups are rejected. The native reader
indexes array records by their actual symbols rather than their wire ordinals.

Eleven compiler/primary-reader methods passed across gas64, gas and gcc.
Original receiver identities are checked for fixed/dynamic fields, different
objects, pointers, nested fields, indexed records, function-returned receivers,
macros, unindexed arguments, addresses and unevaluated queries. Compiler output
is byte-identical and diagnostics are unchanged with observation disabled, full
and compact.
The native suite passed 78 reader cases, including 57 malformed/foreign cases,
six source encodings on Windows and Linux targets, two included-source cases
and an earlier producer. Existing pointer sites passed on three backends and
the 36-case logical matrix passed. The suite recorded 106 successful steps.

The paired candidates share 246 exact source inputs; all 250 compiler source
and header pins are current. Source style checks have zero errors and 402
retained warnings across eleven files. Temporary build/test storage was removed,
fixed output paths were reused, and staging remains below the 512 MiB cap.
The installed compiler and linter were preserved.

This compiler-support checkpoint earns no completed rule IDs. FBL-BOOL-002
still needs its semantic consumer and diagnostic tests. Global progress remains
263/423 resolved (62.2%): 241 replacements, 22 fallback retirements and 160
pending original IDs. Final integration and installation remain pending.
Evidence is recorded in `array-storage-primary-results.json`,
`array-storage-native-results.json`, `array-storage-paired-build-receipt.json`
and `array-storage-checkpoint.json` under `out/semantic-lint-migration`.

## Eager array guards from original storage and read paths

FBL-BOOL-002 now consumes the compiler's original IF and ELSEIF predicates,
array storage owners, dimensions and index inputs. Fixed and dynamic fields
retain their containing object addresses; different objects and dimensions do
not match. Emitted native lvalues establish an actual element or record-member
read. Addresses and unevaluated SIZEOF inputs remain quiet. Matching bound
tests, their polarity and original short-circuit paths determine whether the
eager read can execute while the selected dimension is outside its bound.
Grouped bounds and value-preserving integer widening are supported. Opaque
receiver calls and unsupported index conversions do not establish identity.
Signed-to-unsigned comparison promotions cannot supply a safe-path proof when
they may wrap a negative bound. The recommendation explains the required
AndAlso replacement and the need to correct the guard's polarity and order.
The original CompBoolArrayAnd heuristic and its publisher are removed.

The consumer revalidates complete storage, bound and subscript groups before
building its private graph. Work and key limits are bounded. Missing facts,
ownership, reporting locations, changed source bytes and publication capacity
fail before findings are published. Repeated runs preserve every shared row,
alias and pooled source byte. The native consumer suite passed 140 steps,
including 111 native reader modes across gas64, gas and gcc, exact sites for
eight original positives and 25 expanded positives, six source encodings on
Windows and Linux targets, included sources and suppressions. The expanded
fixture contains 46 cases, including 21 quiet controls. Both fixtures compile
with the SDK compiler using gcc and runtime checks.

The unchanged compiler and storage contract also passed their 106-step native
foundation suite again, including 78 reader cases, the pointer guard site
regressions on three backends and the 36-case logical matrix. The existing
11-method compiler/primary-reader evidence remains current. All 248 paired
linter input pins and 250 compiler input pins match. Source style review reports
zero errors and 1583 retained warnings across eight files. Temporary snapshots
and test scratch were removed; fixed candidate paths were reused and staging
remains below 512 MiB. The installed linter and SDK compiler were preserved.

Global progress is 264/423 resolved (62.4%): 242 semantic replacements, 22
fallback retirements and 159 pending original IDs. Final integration and
installation remain pending. Evidence is in array-guard-native-results.json,
array-guard-source-style.json, array-storage-native-results.json and
array-guard-checkpoint.json under out/semantic-lint-migration.

## Successive IF chain predicates from original inputs

FBL-BOOL-008 compares compiler-owned original predicates in successive arms
of the same accepted IF construct. Canonical local numeric bindings, original
operators and types, compiler constant values and selected conversion domains
establish identity. Grouping, arithmetic, explicit casts, named constants,
reversed comparisons, continuations and macro operands are supported. Calls,
globals, reference parameters, record fields, indexing and overloaded operators
do not establish stable numeric identity. FBL-BOOL-010 compares selected integer
ranges and reports a later arm wholly covered by its predecessor. Distinct
floating predicates and partially overlapping ranges remain quiet. Exact
duplicates belong to 008 even when only 010 is selected.

BLK, ST and BEND ownership establishes the chain independently of source line
layout and nested bodies. The consumer uses private bounded indexes, requires
complete condition and comparison observations, validates procedure owners,
checks current source hashes and reserves publication before emitting findings.
Missing facts, locations, ownership and exhausted budgets fail without partial
findings. Repeated runs preserve shared rows, aliases and pooled bytes. The two
source heuristic publishers and the hard-coded overlapping-range helper are
removed. Existing source helpers remain only for the pending call-condition rule.

The native consumer suite passed 116 steps, including 87 reader cases across
gas64, gas and gcc, exact sites for the original positive and 13 expanded
positives, six source encodings on Windows and Linux targets, included sources,
suppressions and SDK fixture compilation. Sixteen additional controls passed:
independent selections on all three backends, distinct and repeated continued
conditions, deprecated/fblite/qb dialects and whole macro headers. The 106-step
shared reader foundation passed again, including 78 reader cases, pointer guard
site regressions and the 36-case logical matrix. Existing 11-method compiler and
primary-reader evidence remains current. Every paired build source pin and all
250 compiler pins match. Source style review reports zero errors across eight
files. Temporary snapshots and test scratch were removed, fixed candidate paths
were reused and staging remains below 512 MiB. This batch did not install binaries.
The installed linter changed during concurrent worker activity before the paired
build; its new hash is pinned in the completed style receipt and this checkpoint.
The installed SDK compiler and previous staged producer retain their original hashes.

Global progress is 266/423 resolved (62.9%): 244 semantic replacements, 22
fallback retirements and 157 pending original IDs. Final integration and
installation remain pending. Evidence is in if-chain-native-results.json,
if-chain-controls-results.json, if-chain-source-style.json,
array-storage-native-results.json and if-chain-checkpoint.json under
out/semantic-lint-migration.

## Original successive call predicates

FBL-BOOL-025 now compares successive accepted arms of one compiler-owned IF
construct. Original typed operators, canonical bindings, compiler values,
selected callees and original ARG input receipts establish the whole condition.
Formal slots, actual passing conversions, defaults and hidden receivers remain
part of the identity. Virtual pointer signatures map to the selected source
method's own interface. Field and array inputs retain their object receiver,
so equal declarations on different records do not become equal inputs.
Decoded strings use length-prefixed, case-sensitive value keys. Numeric leaf
constants use the compiler's selected conversion observations. Calls with
reference or shared arguments remain reviewable without claiming equal runtime
values, purity or redundancy. Multiple and nested calls, opaque operations and
changed conditions remain quiet. Continuations, macro operands and headers,
strings, pointers, defaults, method calls, virtual calls and reference results are covered.

The source text publisher, its resolved-call scanner and the unused source
numeric-purity helper are removed. The consumer requires complete current
original-input capabilities, validates target and procedure ownership, uses
bounded private indexes and atomically reserves findings. Missing inputs,
call observations, defaults, owners, source revisions and exhausted work or
publication budgets fail without partial findings. Shared row, alias and
pooled-byte immutability is checked across repeated native runs.

The call suite passed 140 steps, including 111 native reader cases across
three backends, one original positive and 19 expanded positives with exact
sites, six encodings on Windows and Linux targets, included sources,
suppressions and SDK compilation. Four additional whole-macro-header and
legacy-dialect controls passed. The existing 116-step IF chain suite,
16 independent chain controls and 106-step shared foundation passed again.
The foundation includes 78 reader cases, pointer guard sites and the 36-case
logical matrix. The existing 11-method compiler and primary-reader proof
remains current. Source style review reports zero errors across ten files.
All 253 paired source pins and 250 compiler source/header pins match. This
batch reuses fixed candidate paths, removes scratch, stays below 512 MiB
and does not install executables.

Global progress is 267/423 resolved (63.1%): 245 semantic replacements,
22 fallback retirements and 156 pending original IDs. Final integration
and installation remain pending. Evidence is in if-chain-call-native-results.json,
if-call-controls-results.json, if-chain-call-source-style.json and
if-chain-call-checkpoint.json under out/semantic-lint-migration.

## Direct nested Boolean predicates

FBL-BOOL-022 now uses original compiler predicates and accepted block ownership.
It reports the same stable local Boolean retested by the first statement in
its true block. Grouping, continuations, macro operands and macro headers retain
their actual binding and reporting site. ByVal parameters are stable storage;
reads elsewhere in the procedure do not invalidate this immediate block proof.
Shared, static, reference, field, array and numeric storage remain quiet, as do
intervening statements and distinct bindings. Inline arm ownership needs its
own compiler facts, so this block rule does not reconstruct it from source text.

The source publisher, condition-span helpers and nesting trackers are removed.
The consumer validates complete input and construct coverage, canonical bindings,
procedure and module owners, exact locations and current source hashes. Private
bounded indexes and atomic publication prevent missing facts or exhausted budgets
from publishing a partial result. Native runs preserve shared rows, aliases and
pooled source bytes, including repeated execution.

The suite passed 123 steps, including 90 native reader cases across three
backends, three original positives, seven expanded positives and the stable
ByVal control. It covers six source encodings on Windows and Linux targets,
included sources, suppressions and SDK compilation. Fifteen additional positive
encoding and include controls passed. The existing 116-step IF chain suite,
140-step call suite, 20 independent controls and 106-step shared foundation
passed against this paired build. The 11-method compiler and primary reader
proof remains current. Source style review reports zero errors across 14 files;
its warnings remain in the receipt. All 255 paired source pins and 250 compiler
source/header pins match. Fixed candidate paths and removed scratch keep the
batch below 512 MiB. Executables have not been installed by this batch.

Global progress is 268/423 resolved (63.4%): 246 semantic replacements,
22 fallback retirements and 155 pending original IDs. Final integration and
installation remain pending. Evidence is in nested-boolean-native-results.json,
nested-boolean-controls-results.json, nested-boolean-source-style.json and
nested-boolean-checkpoint.json under out/semantic-lint-migration.

## Equivalent inline branch statements

FBL-BOOL-009 now uses accepted compiler arm membership and selected atomic
statement trees. It preserves the single-statement inline policy and all four
original positives. Thirteen expanded sites cover bound names, folded values,
PRINT literals, selected calls, omitted defaults, effectful conditions, fields,
array elements, conversions, macros and continuations. Different targets,
receivers, inputs, literals and indexes stay quiet, as do multiple statements
and unsupported or temporary operations. The message preserves condition
evaluation when simplifying; it makes no purity claim or automatic edit.

The original source publisher and its three scanning helpers are removed.
Complete arm input, canonical bindings, actual operator/conversion flags and
call argument receipts replace them. Native scope owners are reconciled with
the statement's procedure, and cloned default inputs require their formal's
initializer provenance. Live receipts are checked against captured contracts.
Fresh source verification and bounded atomic publication prevent stale models,
missing facts or exhausted budgets from publishing partial findings.

The consumer passed 89 steps, including 60 native reader cases across gas64,
gas and gcc. The CLI checks both fixtures on all three backends, six encodings
on Windows and Linux, includes, suppressions and compiler-less silence. Repeated
execution leaves shared rows, aliases and source pools intact. SDK fixture
compilation passed. Style review completed with zero errors across nine files;
warnings remain in the receipt. The 16-method compiler/primary-reader proof
remains current. Shared arm and storage checks passed 180 and 106 steps before
final consumer hardening and CLI activation; their pinned base build is retained.
All 259 current paired sources and 250 compiler sources/headers match their
receipts. Binaries use fixed candidate paths and are not installed by this batch.

The original Boolean family has no remaining heuristic IDs. Global progress is
269/423 resolved (63.6%): 247 semantic replacements, 22 fallback retirements and
154 pending original IDs. Final integration and installation remain pending.
Evidence is in equivalent-branch-native-results.json,
equivalent-branch-source-style.json and equivalent-branch-checkpoint.json under
out/semantic-lint-migration.

FBL-RET-001/002/005/006/009 now consume accepted function-result inputs,
resolved routine identities and compiler control flow. Missing result bodies,
partial result paths, mixed return styles, selected self recursion and Const
ByRef parameter escapes no longer depend on expression or header scanners.
The initial default-result idiom remains quiet. Complete IF arms avoid the
former conditional-result false positive. All 37 result-rule cases passed.
FBL-RET-010 uses original assignments, exact local scalar types and actual
binding counts while retaining its physical adjacency and comment policy.
Its source expression scanner is removed; all 27 copy-rule cases passed.
The function-result-inputs and procedure-exit-inputs compiler facts passed
72 combined producer/reader checks across GAS, GAS64 and GCC, including
21 malformed-input cases per backend and compact-mode rejection. Emitted
code is identical with metadata disabled, full, bindings and expressions.
Style checks reported zero errors across nine files, with 206 warnings.
Evidence is in result-rule-results.json, return-copy-rule-results.json,
result-input-primary-results.json and result-source-style.log under
out/semantic-lint-migration. These binaries remain private candidates.

FBL-RET-007 now pairs accepted explicit routine exits with the compiler's
actual source label nodes. This covers Sub and Function bodies, macros and
continued/colon statements without mistaking RETURN, GOTO or a loop exit
for Exit Sub/Function. The cleanup/exit label naming policy remains explicit.
Its source publisher is retired and all 24 dedicated cases passed. Evidence
is in cleanup-exit-rule-results.json under out/semantic-lint-migration. The
original return family now has no remaining heuristic IDs.

FBL754, FBL780, FBL781 and FBL790 now use compiler-selected runtime identities and accepted source library receipts. The old source publishers were removed. The runtime policy suite passed 36 cases, including generated-exit controls, file versus console input, inactive directives, macros, includes, suppressions, target policy and six source encodings. Foreign target policy was tested with Windows compiler facts, not foreign code generation. Evidence: `runtime-policy-rule-results.json` in the compiler migration stage.

FBL103 and FBL603 now share native status and typed guard analysis, with the specific I/O or Boolean IDs taking precedence when both are selected. Original output/append modes, immediate native ERR observations and matching pointer/array bindings replace source proximity and spelling. FBL770, FBL791 and FBL007 use parsed string values and selected path arguments, including named and folded values. FBL771 uses accepted storage declarations and selected ScreenRes calls. The source publishers and their private scanners were removed. The target review suite passed 56 cases; the error syntax and Windows path suite passed 25.

FBL601 and FBL-ERR-011 use the compiler error-resume-next-syntax context and its completed diagnostic capability. The compiler identifies the actual rejected ON ERROR RESUME NEXT grammar, including local forms and continuations. Eleven producer cases and 80 two-reader mutation checks passed, with normal compiler diagnostics and accepted emitted code unchanged. Evidence: `target-review-rule-results.json`, `error-resume-path-rule-results.json` and `error-resume-producer-results.json` in the compiler migration stage.

FBL-ERR-004/005 now use accepted ON ERROR installation operations and the actual compiler errorcheck option. Reset operations and generated local handler restoration do not select installation. FBL-ERR-007 uses the selected Resume Next runtime, and FBL-ERR-008 requires an actual ERR opening token for ErrorSetNum so GOSUB recovery remains excluded. Old publishers are removed. All 29 native error policy cases passed, including real compiler bundles with -e, -ex and -exx. Evidence: `error-policy-rule-results.json` in the compiler migration stage.

FBL602, FBL713 and FBL-PAIR-007 now use selected Sleep/SleepQB/SleepEx
calls, native loop ancestry and original typed loop predicates. FOR and
Timer-comparison policy exemptions come from actual constructs; named
poll/yield intervals use their bound variable, constant or formal identity.
Shared polling uses the actual referenced SHARED variable, including shadowing;
it remains a review policy and does not claim that a concurrent writer exists.
All 39 cases passed, including macros, native includes, targets, five encoded
source forms, suppression and semantic-disabled controls. Their source
publishers, loop stacks and private text scanners are removed. Evidence is
in sleep-policy-rule-results.json under out/semantic-lint-migration.

FBL-ERR-006 now shares the existing native handler-fallthrough pass. Only
a compiler-selected ON ERROR target with a reachable normal fallthrough
selects the rule. FBL-CF-004 takes precedence when both IDs are enabled.
All nine alias cases passed, including renamed labels, ordinary error-named
labels, conditional fallthrough and explicit jumps over the handler. Its
source publisher is removed. Evidence is in handler-alias-rule-results.json.

FBL613, FBL-ERR-003 and FBL-ERR-010 now use native handler targets and
procedure CFG paths. Active ON ERROR installations and clear operations
control error-read scope; selected filesystem calls establish the immediate
ERR window. Handler paths track actual source-variable stores of ERR before
selected output or CLOSE. Branch unions preserve unsaved paths, and a store
after output cannot recover the earlier error. DIM declaration/store sequences
are handled without variable-name inference. This is a snapshot-before-effects
policy, not proof that subsequent code uses the captured value. All 36 cases
passed, including local ownership, branch merges, fake saved-error names,
macros, includes, targets, five encodings and semantic-disabled controls.
Source state machines and publishers are removed. Evidence is in
error-flow-rule-results.json; the five-file source check had zero errors and
87 recorded warnings before the declaration-sequence refinement.

FBL-DOC-FILE-002/003/004 now choose file documentation subjects through
selected resource, thread/mutex and OPEN calls. Only decoded comments in
the existing eighty-line header window establish documentation or purity
claims; identifiers and literal strings do not. FBL-DOC-FILE-008 uses
actual source occurrence protection, including complete native guards and
caller-side INCLUDE ONCE. fbc now records the caller's accepted once request
on the entered source's header-policy receipt, with the new
source-include-once-inputs capability. This leaves ordinary compiler code
and diagnostics unchanged. All 37 consumer cases and 18 producer cases
passed; producer checks covered GAS64, GAS32 and GCC, repeated loads, inactive
requests, actual skip outcomes, emitted-code parity and both model readers.
Old source publishers and private threading scanners are removed. Evidence is
in file-documentation-rule-results.json and include-once-producer-results.json.

FBL311, FBL312 and FBL316 now use native declaration identities, access roles, definite-initialization control flow and heap/local pointer lifetime facts. The source publishers and released-pointer/name-based state were removed. The dedicated 49-case suite passed for unused and write-only locals, constants, strings, actual shadowed bindings, address and ByRef uses, loop counters, partial/complete writes, pointer replacement, branch-dependent release, local/static/caller returns, alias precedence, macros, includes, targets, encodings, suppression and semantic-disabled controls. Receipt: `local-dataflow-alias-results.json` in the compiler migration output directory. FBL312 deliberately leaves ordinary zero-initialized FreeBASIC locals quiet; its warning requires explicitly uninitialized Any storage.

FBL313 now compares canonical native declarations in their actual lexical owner chains. Shared globals and constants must precede the local or defining procedure header; unrelated sibling namespaces and nonshared module execution storage stay quiet. Original defining formal names are retained after prototype merging. Its source name-table publisher was removed. All 25 dedicated global-shadow cases passed, including renamed parameters, nested scopes, loop locals, declaration order, macros, includes, target/encoding variants and semantic-disabled controls. Receipt: `global-shadow-rule-results.json`.

FBL301 now identifies mutable Shared storage from accepted native declarations and its actual namespace owner. Const storage, unrelated local/module storage and inactive declarations stay quiet. Documentation remains a comment policy; quoted strings cannot supply ownership prose. The source Shared scanner and its boundary/name-table state were removed. All 23 dedicated cases passed across namespaces, macros, mutable arrays, includes, target/encoding variants, suppression and semantic-disabled controls. Receipt: `shared-state-rule-results.json`. The review is once per native namespace; mutable literal-initialized arrays are no longer treated as immutable solely because of initializer formatting. The defining-formal/global-shadow migration also preserved all 28 existing binding-scope cases.

FBL310, FBL314 and FBL321 now consume completed structured compiler diagnostics, including rejected modules. Native error identities distinguish a failed variable lookup from a calling-convention mismatch, and fbc exports the parsed suffix/AS conflict explicitly. Source undeclared-name publishers, console name extraction, text convention comparison and suffix scanning were removed. fbc now retains the actual failed identifier point and can anchor generated diagnostics at observed macro invocations when the full model retains their lineage. All 39 linter cases, 24 producer cases across GAS64/GAS/GCC, and 110 production/independent transport-reader cases passed. Compiler stdout, stderr, exit status and accepted emitted code were unchanged by observation. Receipts: `declaration-diagnostic-alias-results.json` and `declaration-diagnostic-producer-results.json`. FBL321 also reports a matching suffix/AS pair because the compiler rejects specifying both; accepted suffix-only and AS-only declarations stay quiet.

FBL-PAIR-005 now checks compiler-selected ImageCreate calls and actual result-use
edges. Retained, returned, transferred and immediately destroyed images stay
quiet. Its source call scanner is removed. All 25 cases passed, including
macros, includes, compatibility dialects, targets, encodings and suppressions.
Evidence is in discarded-image-rule-results.json under
out/semantic-lint-migration.

FBL320, FBL930, FBL931, FBL932, FBL970 and FBL971 now use accepted library
requests, original ABI headers, typed parameters/results and selected C linkage
names. Fixed-width Long and arbitrary parameter names no longer trigger native
width or pointee-Const advice. Compiler-adjacent and configured SDK headers are
excluded. All 37 cases passed; the existing ABI policy suite also passed 25
cases. FBL951 uses accepted macro lifecycle receipts rather than directive text;
all 27 cases passed. Evidence is in native-abi-boundary-rule-results.json,
abi-policy-checkpoint.json and macro-boundary-rule-results.json under
out/semantic-lint-migration.

FBL-SEC-008 now uses its existing native descriptor implementation exclusively.
The source close-on-exec publisher is removed. All 34 native product cases
passed, including selected signatures, target flags, macro sites, encodings,
reader capability refusals and source suppression. Evidence is in
close-on-exec-checkpoint.json under out/semantic-lint-migration.

FBL-TEST-001 and FBL-TEST-002 now use selected assertion argument trees, native
call-cloning flags and actual resource/input-policy bindings. Disabled assertions
use the existing compiler query with source-binding and program-parity guards.
FBL-TEST-003 uses original explicit public visibility, typed opaque results and
actual output formals; its advice does not claim that tests are absent. Their
source parsers and publishers are removed. All 41 dedicated cases and 38 existing
assertion product cases passed. Focused source checks across seven files recorded
zero errors and one warning. Evidence is in assertion-boundary-rule-results.json,
assertion-checkpoint.json and abi-assertion-source-style.log under
out/semantic-lint-migration.


The security/build boundary checkpoint replaced FBL-SEC-001/002/003/005/006/007
and FBL-BUILD-001/002/003/004/005. Their source publishers and rule-specific
heuristic helpers were removed. Selected Shell calls use original typed input
facts and compiler string units, including folded constants, macros and NUL
termination. The command-value grammar distinguishes Windows cmd, POSIX sh and
explicit PowerShell bodies; substitution and incomplete syntax remain unknown.

Temporary-file review follows selected writable OPEN modes, fixed shared-root
paths and selected temporary-environment queries with constant leaves. Output
review follows actual credential-policy bindings into native print/write calls
and directly forwarding routine bodies. Parameter replacement, unknown
transformations and redaction calls do not establish forwarded output. Wildcard
socket review requires the actual C ABI inet_addr alias, signature, constant
address and bound socket-address field; a BASIC lookalike is quiet.

Build review follows actual compiler/package executable words, output path
arguments, command-local staging cleanup, packaging inputs and native result
use. Explicit command source vectors are compared when finite and unexpanded.
The original CI_LINT_TARGET convention is retained as a resolved String-binding
coverage-review policy; that declaration alone does not claim an actual mismatch
or execution of an external CI job. Archive listing, quoted command prose,
inactive code and literal credential prose remain quiet.

The private candidate passed test_security_boundary_semantics.py: 90 cases,
including four dialects, five BOM encodings plus ordinary UTF-8, two target
policies, aliases, macros, includes, source remapping, suppressions and disabled
semantics. The compiler facts already existed. The linter now retains native
numeric type widths for this family so wide string values use the producer's
character width. Focused source lint reported six files, zero errors and 16
warnings. Evidence is security-boundary-rule-results.json, the immutable
assignment-consumer-build.json and security-boundary-source-style.log under the
compiler's existing out/semantic-lint-migration directory. That checkpoint
addressed 410/423 IDs: 374 replacements and 36 fallback retirements. The final
13 replacements are recorded below.

The security/build follow-up added seven command-language controls: POSIX
environment prefixes, descriptor redirection, unsupported here-document input,
case-sensitive fallback commands, detached compilation and quoted source globs.
The updated 90-case suite passed on the immutable candidate built from 392 source
files and 6,685,698 bytes. New lock migrations in that candidate remain uncredited
until their dedicated suite finishes. No installed binary was replaced.

PAIR-001, PAIR-002, PAIR-004, FBL319, FBL712 and FBL732 now use actual selected runtime operations and native control-flow paths. Nested depth, branch exits, pointer reassignment and unknown call effects replace whole-file counters. All 48 lock cases passed, including QB prefixed builtins, five BOM encodings, macros, includes, indirect callbacks, unknown callback arguments and unreachable helper effects. Selected body summaries include reachable native roots only. Evidence is in lock-balance-rule-results.json. The focused source check found no errors; standalone include-scope warnings are not complete-project binding evidence.

PAIR-003 and FBL711 now follow actual ThreadCreate callback addresses and reachable direct calls into mutable Shared storage. Native path states distinguish held and unheld entry contexts. Addresses, mutex handle arguments, inactive launches and unknown function pointers do not become guessed accesses. Documentation uses decoded header comments. All 34 thread cases passed; thread-access-rule-results.json records the candidate and compiler hashes.

PP-002, PP-003, FBL751, FBL953 and FBL972 are now compiler fact consumers. New producer capabilities retain expression start offsets within actual macro replacements and actual preprocessing identifier lookups, including unresolved identifiers. Selected call effects and substitution segments replace call-spelling guesses; accepted IF arm membership establishes actual macro statement escape. Endian review uses compiler string values and bound predicate inputs. Native assembly uses observed conditional ancestry; an ordinary variable named __attribute__ is not a compiler extension. All 55 rule cases, 12 independent producer cases with exact emitted-code parity, and 11 production reader cases passed. Evidence is in preprocessor-policy-rule-results.json, preprocessor-input-producer-results.json and preprocessor-input-reader-results.json.

Final integration passed on the same pinned consumer and compiler: 48 lock,
34 thread, 90 security/build and 55 preprocessor policy cases, plus 12 independent
producer and 11 production reader cases. The complete CLI dispatch accepted the
native model with zero operational errors. Serial and four-lane runs produced
identical ordered findings. All 250 compiler source/header pins match the build;
owned consumer sources and dispatch match its 397-file snapshot. The shared
fb_linter_semantic_schema27.bi changed in the other catalog session after that
snapshot and was preserved. This validation does not qualify those later edits.

The installed linter checked the final 19 changed source files: zero errors and
842 recorded warnings. Existing layout/size debt and review complexity remain.
Loop-counter and post-deallocation warnings were checked against actual bounded
FOR control and returning failure paths; endian recognition is intentional policy
input. No warning established a new correctness defect. The completion receipt
is out/semantic-lint-migration/semantic-migration-completion.json in fbc. The
working installed binaries remain unchanged; this completion covers the requested
source migration and tested private candidates.
