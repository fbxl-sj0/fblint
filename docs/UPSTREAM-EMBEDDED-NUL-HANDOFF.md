<!-- Project: fb-linter semantic string policies
File: UPSTREAM-EMBEDDED-NUL-HANDOFF.md
Purpose: Hand decoded embedded-NUL advice to the dedicated integrator.
Responsibilities: Runtime ABI boundary, exact checks and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Embedded NUL literals, 2026-10-15

Ready private implementation of clang-tidy
`bugprone-string-literal-with-embedded-nul`, proposed explicit-only warning
`FBL-STR-029`. The dedicated integration task owns shared compiler, readers,
main, catalogue, version, inventory, combined qualification and installation.

The unchanged licensed [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/StringLiteralWithEmbeddedNulCheck.cpp)
is retained under `build/embedded-nul-work`. Its first predicate detects a
decoded NUL followed by `x` and two decimal digits. Its second detects
embedded-NUL literals consumed by selected C++ basic_string constructors or
operators. This adaptation accepts x/X and two hexadecimal digits for the
suspicious sequence, and uses FreeBASIC's actual selected string runtime ABI
for the truncation predicate. No source escape parser or generic assignment
heuristic participates.

## Semantic predicate and actual language behavior

Parsed string-literal inputs and their complete statement counts identify
the original compiler-decoded literal values. Byte and wide-unit values are
examined on unit boundaries. A suspicious sequence is diagnosed even where
LEN folds away all runtime consumption.

For truncation, the selected CALL must have runtime origin and an exact
recognized runtime alias/prototype. Its actual source argument must resolve
to native literal storage through pointer conversions, address formation or
zero-offset dereference/address cancellation. Mutable values, call results
and pointer arithmetic are excluded. Literal encoding must match the chosen
source formal. Source-size arguments must be actual native integer constants.
The runtime source mode, accepted native phase and owning statement must be
available. The consumer does not infer these from source spelling.

`FB_STRSETUP_FIX` in `src/rtlib/fb_string.h` is the relevant contract:

| Source mode | Runtime meaning | Embedded NUL |
| --- | --- | --- |
| -1 | FBSTRING descriptor and recorded length | Preserved |
| Other negative | Fixed STRING*N with explicit byte count | Preserved |
| 0 | Unknown-capacity ZSTRING | Stops at NUL |
| Positive | Known-capacity ZSTRING, still measured with strlen | Stops at NUL |
| Wide source without size | WSTRING terminator measurement | Stops at NUL |

The positive capacity is not a copy length. The different `FB_STRSETUP_DYN`
macro must not be substituted for this contract. Explicit-count temporary
descriptor construction (`fb_StrAllocTempDescZEx`) is deliberately quiet;
its strlen-based sibling (`fb_StrAllocTempDescZ`) is eligible.

**Correction to the earlier audit rationale:** assigning `!"A\0B"` directly
to a dynamic String produces length1. Both the semantic compiler and SDK
showed this, and the [FreeBASIC escape documentation](https://www.freebasic.net/wiki/tblescapesequences)
describes it. A descriptor built with three bytes, including an interior NUL,
copies with length3. Fixed STRING*3 values and USTRING descriptor conversion
also preserve all three bytes. Direct literal assignment therefore receives
the warning when the native ABI proves truncation. This does not restore the
removed spelling-based FBL-STR-004 rule.

The selected table covers byte/wide/USTRING initialization, assignment,
concatenation, comparison, length and terminated conversion helpers where
their ABI has this behavior. The accepted real fixture exercises fourteen
recognized helper identities, plus explicit-count descriptor construction and
descriptor/fixed-value quiet controls. LEN of literal storage can fold to3;
there is no truncation warning without actual native consumption.

Reasons aggregate once per owning statement. Physical opening-token locations
or compiler macro invocation origins give sites, including nested macros,
includes and #LINE. Source fingerprints and common publication helpers enforce
freshness and suppression; the complete finding plan precedes publication.
There is no automatic rewrite, since intentional terminators and buffer APIs
need application knowledge.

## Private inputs and build

Directory: `C:\fblint\build\embedded-nul-work`.

- `fb_linter_embedded_nul.bi`: decoded values, runtime contracts and publication.
- `embedded_nul.bas`:26 independently marked statement sites and quiet controls.
- `nul_runtime.bas`: executed byte-preservation and literal-truncation probe.
- `embedded_nul.fbcsem` / `.fbcdia`: one retained real Win64 full model.
- `build_nul_candidate.py`: exact include, dispatch, explanation, native retention
  and catalogue hooks. Generated routing snapshots must not replace shared files.
- Four `qualify_*.py` controllers: native, damaged contracts, live policy and
  source/runtime checks, with candidate/compiler/receipt overrides.
- `StringLiteralWithEmbeddedNulCheck.cpp`: unchanged upstream reference.

Existing `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`,
provides every required fact. No compiler change or rebuild was needed.
Bindings-only models cannot qualify the native rule.

Private `fb_linter_embedded_nul_candidate.exe`, SHA-256
`64952C3BBAF2D7CDB3696D53F57C55EB5CA8AECD804223E47045C2BE46926D7C`,
was built O0/-exx/-mt with zero diagnostics and zero build-input drift.
One fixed image and one small runtime image are retained. Controllers reuse
the frozen POSIX helper pool rather than copying it.

## Focused acceptance

All25 final controls pass on unchanged pinned inputs:

- `EMBEDDED-NUL-NATIVE01.json`: nine controls. Exact26-site baseline,
  exact jobs1/4 parity, binary transport, Win32/Win64/Linux, physical remapping,
  includes, automatic live generation and an empty unit.
- `EMBEDDED-NUL-CONTRACTS02.json`: eleven controls. Healthy wire roundtrip
  preserves26 sites. Missing parsed occurrence, count closure, decoded value,
  selected argument count, actual source length, statement location or macro
  origin, unaccepted native phase, unavailable literal capability and reduced
  bindings-only evidence refuse atomically without findings.
- `EMBEDDED-NUL-POLICY01.json`: three live controls without a supplied bundle
  or require-semantic flag. Unhonored suppression yields26 sites; honored
  physical/nested-macro suppression yields the exact24-site set; another
  explicit rule selection produces no policy findings.
- `EMBEDDED-NUL-SOURCE02.json`: two controls. The current compiler builds and
  executes the runtime probe, preserving three bytes through descriptor and
  fixed-value copies, truncating literal byte/wide/USTRING consumption to one,
  and printing all three literal bytes through explicit-count construction.
  Installed strict source lint covers three authored files: no errors, one
  reviewed FBL-PP-001 fixture warning, no other findings. The bare macro is a
  single literal token and has no precedence ambiguity.

Exploratory BASELINE01 (expected-column error), SOURCE01 (review of fixture
advice), and superseded CONTRACTS01 are not counted again. No unrelated broad
suite or full compiler build was repeated.

## Integration gates

Adopt the authored consumer, fixtures and controllers. Apply the structured
hooks in `nul-candidate-build.json` to current shared main and native retention,
and add the ID through the catalogue generator. Include after the assertions
helper surface; dispatch `FblintRunContextRule(RunEmbeddedNulChecks, FilePath)`.
The rule remains explicit-only and uses the normal warning severity.

Qualify the actual combined candidate and installed compiler/tool pair with
these controllers before updating the inventory row and durable generator
override. `EMBEDDED-NUL-READY01.json` pins the frozen private inputs. This worker
claims zero installed closures, whole-source or capacity credit. No shared
source hold is needed.

<!-- end of UPSTREAM-EMBEDDED-NUL-HANDOFF.md -->
