# Owner corrected installed acceptance, 2026-10-15

Installed .236 maps E225 to FBL-FMT-031. Owner review found a missed accepted unnamed descriptor formal with =Any after the passing 46-site private gate. Both producers already emitted complete native DCL/formal facts. The corrected cursor retains its first grammar token when the prototype has no written name; named declarations retain their original behavior. The expanded tight/spaced fixture has 47 sites. All 23 combined cases and 18 independent models pass, as do five candidate policy controls and six installed controls. E225-only fresh Windows compiler generation reports all 47 sites with jobs 4. Installed accepted=4, unavailable=0, skipped=0, operational_errors=0. No fbc change or user-code execution. The inventory now has 366 mapped and 609 open; row/override parity and all three reducer controls pass. The former private image is removed after corrected combined acceptance. Three later shared reader edits remain preserved. See COMBINED-236-COMPLETION01.json and REQUIRED-OPERATORS-OWNER-CORRECTION01.json. The original 46-site worker handoff below is historical.

# Required operator spacing handoff, 2026-10-15

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Target: Ruff E225, proposed explicit-only FBL-FMT-031.
Status: E225 is privately qualified and ready for owner integration.
No inventory closure or installed E225 acceptance is claimed.

## Original reference and native adaptation

The reviewed [Ruff implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/missing_whitespace_around_operator.rs)
separates generic required operators from arithmetic, bitwise/shift and modulo
policies. Preserve the existing FBL-FMT-023/024/025 distinction. E225 owns native
assignment/compound assignment, comparisons, AndAlso/OrElse, RTTI Is and string
concatenation. Unary signs, address/dereference prefixes, type-width delimiters,
operator declaration names and unary Not are not guessed to be binary operators.
Native initialization/default equality is deliberately treated as assignment
presentation; Python keyword arguments and annotated-default syntax do not exist
in the same form in FreeBASIC. There is no automatic rewrite.

Original EX roles establish comparisons, short-circuit, identity and concat
operators before folding or UDT lowering. Source-assignment coordinates and
typed assignment-input ownership establish compound tokens. Original value
boundaries cover scalar initialization, defaults, enums/constants and procedure
results. Native variable/field/constant binding ranges and original formal spans
also frame declaration prefixes, including aggregate/positional initialization,
ANY and descriptor defaults with no original value expression. The shared source
lexer masks quotes, nested comments and continuations; balanced type/bound
parentheses exclude inner '=' from the declaration's equality slot. Actual inner
comparison expressions remain independently checked through EX. Work and span
limits reject incomplete analysis before any publication. Per-root scratch does
not modify native model rows or persist across other rules.
The already qualified E221-E224 physical helpers supply fresh source hashing,
encoding-aware units and exact token spelling; their source is not modified.

The binary concatenation manufactured by &= is excluded using native compound
assignment ownership. A retained RHS can also expose a trailing '=' within a
word compound such as And=. The longest complete native token ending there owns
that punctuation, using the existing bounded end-offset index, not a text-name
guess. True independent RHS operators remain visible. Gaps consisting of real
comments or continuations already separate tokens. Generated macro operators
do not acquire invented physical caller bytes.

## Files and owner hooks

Four authored files remain under build/required-operator-work:

- fb_linter_required_operators.bi, final destination src/;
- test_required_operators.bas, final destination fixtures/;
- qualify-required-operators.py, final destination audit-tools/.
- qualify-required-operator-policy.py, final destination audit-tools/.

Include after fb_linter_operator_gaps.bi and dispatch
FblintRunContextRule(RunRequiredOperatorChecks, FilePath) in the context pass.
Register FBL-FMT-031 as explicit-selection only, format group, info severity.
The native parser facts require parsed-expression-origins, parsed-macro-expressions,
parsed-unary-prefixes, source-assignment-inputs and formal-parameter-spans.
Complete native bindings, statement ranges and committed keyword state are also
required. No fbc or reader change is
required. The helper builder is the unchanged build-operator-gaps.ps1 already
delivered in the E221-E224 handoff. The private candidate combines all five new
IDs so the previous four policies can be checked against the same image.

The integration owner retains source placement, main/catalog/version/inventory
and promotion authority. The prior whole-src nodecap5 job ended; the owner's
.235 source-read window is also released. A later main-root trace is a different
job, not whole-src acceptance. This worker did not interrupt any peer or edit
their inputs. Existing installed images and producer 17C0FE were not replaced
by this worker. The owner is independently completing .235 integration.

## Qualification history

The 36-site fixture compiles cleanly with all warnings after correcting two
fixture grammar assumptions: &= needs separation from an identifier's '&'
suffix, and Is needs an actual base/derived relationship rather than testing
an object against its own static type. No user code is executed by this fixture.

QA01 compiles cleanly but the first CLI case refuses conflicting '&'/ '&='
origins. This is a real consumer defect, not a successful gate. The corrected
consumer recognizes manufactured concatenation and subordinate equality ranges.
QA02 passes 23 cases with 36 baseline sites. A separate accepted declaration
probe then proves aggregate arrays, positional UDTs, ANY and descriptor defaults
were missed; E225 is not complete from that passing subset. The extended native
declaration-prefix consumer addresses these forms without an fbc change.

QA03 builds cleanly with zero source-read/later drift. It correctly reports an
unannotated comparison in an array bound, producing 43 sites versus 42 expected.
The fixture now includes that legitimate operator plus supplementary-comment,
multi-line aggregate, quoted-alias, field-default and generated-declaration
controls. QA04 runs the expanded 46-site fixture against the unchanged QA03
image; only test bytes and expectations changed. Failed receipts remain
historical, not final acceptance. QA04 passes 20 cases before the owner's
identical-hash relocation of the gap dependency invalidates its old path pin.
QA05 reruns with canonical dependency paths and passes all 23 cases. The gap
consumer, builder and original four-rule gate sources retain their exact
accepted hashes; relocation is not a code change.

Final QA06 builds from the current .235 shared source, including its adopted
virtual-target reader. It adds the explicit include dependency, named CONST
symbol-class constant and accurate generic diagnostic wording. The fixture's
intentional supplementary text has a narrow, explained FBL004 suppression.
The existing gap rule descriptions are preserved rather than overwritten by
private harness explanations. No fbc rebuild is involved.

## Final focused and policy acceptance

REQUIRED-OPERATORS-QA06.json passes all 23 CLI cases, 18 independently accepted
native models and 46 exact baseline sites. Cases include jobs 1/4 parity, no
automatic fix, compilerless quiet, Linux/Win64/Win32/FreeBSD/DOS frontend models,
six source encodings, four dialects, renaming, physical #Line maps, suppression,
included declaration ownership and empty input. Unavailable capability and
damaged operand controls refuse atomically without partial findings. All other
semantic cases have accepted=1, unavailable=0, skipped=0 and operational_errors=0.
No subject constructor or procedure was executed; cross-target native runtime
behavior is not claimed.

REQUIRED-OPERATORS-QA06-BUILD.json has exit zero, no diagnostics, one pinned
emitted C and zero source-read or later drift. Only one fixed private image
slot was reused; emitted C is removed with each bounded scratch directory.
The two authored BASIC files pass installed strict static lint with zero errors,
warnings or information findings. This is separate from compiler-backed proof.

REQUIRED-OPERATORS-POLICY03.json passes five controls: exact 685-ID catalog
order, explanation, six exact joint E225/gap/arithmetic findings, style-default
exclusion, and live compiler generation of that joint model. The independently
accepted supplied joint model is separate from the live-compiler run. POLICY01
expected an unsupported explanation label; POLICY02 corrects that expectation
without changing the executable. POLICY03 additionally checks real generation.

REQUIRED-OPERATORS-LIVE01.jsonl proves E225 selected alone invokes the real
compiler with no supplied bundle or semantic cache. It reports the same 46
exact sites as QA06, accepted=1, unavailable=0, skipped=0, operational_errors=0,
and no planned/applied fixes. Its actual process exit is zero. This prevents
the joint selection from hiding a missing E225-only generation prerequisite.

| Qualified input or evidence | SHA-256 |
| --- | --- |
| fb_linter_required_operators.bi | 81B46661C3B159EA2749AC132240AEF007725ED4D24D3E4FEAC62C47F75C5913 |
| test_required_operators.bas | CD49DEAAD2650977A4C82274CFC8B246E3F711E446A1A43A4BC823ACD8960CF1 |
| qualify-required-operators.py | 4CC5A26C43F396388BD52CC18CD0CD53E23C642D92D1D34C0EE85C2DE4BCF0F4 |
| qualify-required-operator-policy.py | 6D569DA9F19F5BEA7AE4CF183CCD9B84331C3CCC682324DC5DB4AE26D32110D3 |
| fb_linter_required_operators_candidate.exe | 2A25D84461168BD357AC076CC726AF3960A94DAC74B983E5D8D76BB368231E7B |
| REQUIRED-OPERATORS-QA06.json | A5FFA6A6A3D09F5761A469590910B05443A80BAF516D91A496C2E25F01CA282E |
| REQUIRED-OPERATORS-QA06-BUILD.json | 6AD10BA66D6F34194EE7B36C3C1D7C14B6F70DCF18A751B4F01282F728D0E9CC |
| REQUIRED-OPERATORS-POLICY03.json | 63BACF835390B93416B10460444089A99798934699970CE36307455F0EAF0243 |
| REQUIRED-OPERATORS-LIVE01.jsonl | 65661A50636D37E27FA9FBEC06721A20107656CD82629E3694526AA76F665B93 |

The QA06 receipt pins the unchanged producer and imported independent readers.
After placement, run qualify-required-operators.py without --draft or --build,
using --linter for the combined image and a fresh --receipt under docs. While
staged, add --draft. Run qualify-required-operator-policy.py with that same
combined image and another fresh receipt. The owner must also repeat the
installed E225-only live generation control. Do not reuse a private build
receipt to assert the identity of a different combined executable.

At the final inventory check, CSV still has 614 open (341 deferred, 273 partial),
361 mapped and 2127 not applicable, from 3102 rows. The owner's installed image
changed during the check while .235 release completion was in progress. The
installed CLI now confirms ruleset 2026.10.235, SHA-256
A2D8B817B0096BBA54E1D58D8D2C0CDB52C3BCA5210A81DDAACC17781EE78913. That
transition is not this worker's inventory authority. The four prior rules can
reduce the total to 610 after owner inventory acceptance; E225 can then reduce
it to 609 after its own combined/installed acceptance. Never count it twice.

Temporary preflight C/sidecar output and the one-use initializer probe are
removed after the final gate: six generated files (1915669 bytes) and the
one-use source probe (689 bytes). The consolidated fixture retains the tested
forms, and all qualification receipts remain. Preserve the fixed candidate
until owner combined acceptance, then remove that private slot.

<!-- end of UPSTREAM-REQUIRED-OPERATORS-HANDOFF.md -->
