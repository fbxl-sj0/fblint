# Native variable declaration completion

Project: fb-linter upstream audit

File: UPSTREAM-VARIABLE-DECLARATIONS-HANDOFF.md

Purpose: Hand off the native adaptations of Rubberduck
`VariableTypeNotDeclared` and `MultipleDeclarations`, existing FBL-DECL-021/016.
This packet does not install tools, edit inventory or qualify a combined release.

## Status and ownership

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Product inputs under `build/variable-declarations-work` are frozen. Dedicated
integration owns shared adoption, summaries, readers/main/catalogue/version,
combined and installed acceptance, compiler promotion and inventory credit.
Both upstream rows remain partial. Official inventory remains590 open.

Private linter: `846929CCEB63FE915364EFEFB6843F20F18E95D004DD623B0962EB13459E3559`.
Policy: `9D786760FD70AD5F6FFC58C79355FA2EB7F3AE61F69587266851CD7E6A06B9AD`.
Input provider: `8D51526137E936CD815D8A350A7D3568FBFD15D5289AC0AE6C03BEBD570308AF`.
Private compiler: `B5A53740C72DDF9081B7ACEB98BB322E3191B747283EE32666077A58489DC5B9`.
Compiler patch: `BBA72D172F930754120A6B66580F1638D57287427B340F596F07F6039BBBB3FA`.

Earlier packets, including FOR-step and inferred-constant typing, are untouched.
Public .242/B73, the SDK and all shared build inputs remain unchanged.

## Original predicates and native interpretation

Original checkers, tests, abstract typing base and license are retained at
Rubberduck revision `fae50adab188126a5e7d2a1cefc3328cc18af482`.
`original-references.json` records the checker/test Git blobs, URLs and hashes.

The original type rule includes actual declared variables and parameters,
excluding undeclared implicit variables and ParamArray. It is not merely a
DIM-line rule. The grouped-declaration rule counts accepted variable or Const
declarators, not commas in array bounds, initializers or callable types.

FBL-DECL-021 remains explicitly selected. It now covers DIM, STATIC, COMMON,
EXTERN, newly declared REDIM variables, modern VAR inference, named routine
prototypes/definitions and nested callable types. Valid unnamed formals carry
written types and stay quiet; unnamed untyped slots are rejected by FBC rather
than diagnosed as invented source identifiers.
AS and effective suffix annotations stay quiet. Varargs and generated receiver
slots are not source type omissions. Implicit undeclared variables and routine
return types remain separate propositions. Native fields require AS in their
grammar, so no absent field annotation is invented.

VAR is explicitly inferred, not a hidden legacy default. Its diagnostic says
so and suggests typed DIM only when the project requires written types. No
default profile warning or inferred-type/ABI rewrite is introduced. Parameter
advice does not import ANN001 dummy-name or fully-untyped exemptions: this is
the independently selected broader declaration policy.

FBL-DECL-016 retains style-profile or explicit selection. Native variable/Const
lists, VAR lists, grouped fields and newly declared REDIM lists are covered.
The established mixed-DIM FBL-DECL-001 and initialized-DIM FBL104 precedence is
preserved. Multiple resizes of already declared arrays are not multiple
declarations. Group messages identify a declared symbol, so two different lists
emitted at one macro invocation do not collapse into a generic duplicate.

Both policies stage and publication-plan their complete finding set. Direct
declarator names use verified original locations; keywords, field group anchors
and unnamed formals use verified physical anchor ranges. Macros use the shared
physical macro-attempt provider. Includes, continuations, repeated source
occurrences, physical #LINE remaps and decoded Unicode columns are supported.
Missing facts fail atomically; disabled semantics stays quiet. No source fix is
offered.

## Compiler facts and important action boundary

Private capability129, `native-declarator-lists`, adds complete lists for
ordinary cVarDecl storage, REDIM targets and field declarations. Each input
retains the exact symbol, written type choice, source context and actual
declaration-versus-resize decision. Existing VAR/CONST typing groups are reused.

Private capability130, `source-formal-list-closure`, adds each parsed source
parameter list, including nested callable types. Exact formal IDs and closing
counts distinguish source parameters from generated receivers, builtins and
commas inside defaults. Native source ownership replaces a reconstructed
named-header membership test.

| Metadata family | Meaning |
| --- | --- |
| `native-list:<id>` / `native-list-input:<id>:<ordinal>` / `native-list-end:<id>` | Owner, statement, kind, exact targets and accepted list count |
| `source-signature:<id>` / `source-signature-input:<id>:<ordinal>` / `source-signature-end:<id>` | Actual parsed parameter ownership and complete source slot count |
| `native-list-count:<module>` / `source-signature-count:<module>` | Independent per-module closure, including zero domains |

These are additive symbol-owned K/LOC/MR facts. Older declaration-group
meanings, schema27 transport and shared ABI layouts are unchanged. Both
capabilities are unavailable in reduced models. Counters reset at BeginModule
and are published before committed buffers close. No AST pointer is retained.

The QB boundary is deliberate: DIM on a typed COMMON array can be a resize.
The accepted probe initially exposed a false FBL-DECL-021 warning. The parser's
is_redim/semantic_new_symbol decisions now supply the action, rather than
assuming every DIM introduces storage. One mixed resize/declaration list is
not a multiple-declaration finding. Missing AS on the resize does not erase
the existing array's type.

The reader validates counts, ordinals, owner classes, source/module identities,
field coverage and source formal coverage. Ordinary storage lists must also
match the independently retained old typing groups by statement, owner,
symbol, type choice and source. Dropping a whole storage list and adjusting
its module count cannot hide it. Dropped field/formal lists are independently
detected even after count adjustment. The earlier unpublished weaker private
contract is explicitly refused instead of silently reducing scope.

Four private replacement objects are compiled from the guarded overlays:
parser-decl-var, parser-decl-struct, parser-decl-proc-params and semantic-model.
They borrow the frozen inferred-constant semantic-macros.o and the pinned
185-object graph/runtime. No shared object or installed executable is rebuilt
or replaced. Peer capabilities120-128 must be preserved on integration.

## Accepted evidence

- `VARIABLE-DECLARATIONS-QA02.json`: all46 focused CLI controls pass,
  including17 atomic refusals and18 independently accepted model contexts.
  Legacy sites are5 grouped/10 missing types, modern sites6/2, source parameter
  sites0/4, and empty/QB-resize sites0/0. Linux/Win32/Win64, text/binary, all six
  encodings, jobs1/4, macros, physical remaps, defaults, explicit/ignored
  policies, ordinary live generation and nonwriting fix mode are qualified.
  Distinct variable/field lists at one macro invocation remain separate.
- `VARIABLE-DECLARATIONS-EDGES02.json`: all10 edge controls pass. Typed COMMON
  resizing, mixed resize/declaration, included physical sites, stale source,
  initialized-list precedence, three independently detected whole-group losses
  with repaired counts, and legacy producer refusal are covered.
- `DECLARATOR-PRODUCER02.json`: all27 producer controls pass. Linux/Win64/Win32
  GCC and Win64 GAS64, full/text/binary/reduced/off emission and public-B73 off
  output match. Independent readers verify native closure. One real three-module
  request proves reset from12 lists/0 signatures to2/6 to0/0.
- `VARIABLE-DECLARATIONS-FREEZE01.json`: four fresh durable model pairs replay
  with15/8/4/0 total findings. The early weaker private contract refuses before
  reporting; an installed older consumer accepts the additive model. Five
  neighboring declaration IDs have identical diagnostic objects. All14 changed
  product/fixture files lint at0/0/0. Warning-clean BUILD06 has zero source-read
  and current drift across491 conservatively pinned BASIC inputs. Both adoption
  patches pass dry-run.
- `VARIABLE-DECLARATIONS-ANONYMOUS02.json`: the compiler rejects two untyped
  unnamed legacy slots with error59; two explicitly typed unnamed slots are
  accepted by both independent model validation and the new policy with zero
  findings. The frozen product is unchanged. READY02 supersedes READY01 only
  to clarify this grammar boundary and retain the supplementary evidence.

There is an existing global exporter limit, not a completed repair here:
`declarations_query.bas` uses a callback type in a statementless preprocessor
query. Parent and candidate compile normally with identical backend output,
but both fail full semantic export (parent: callback convention input; new:
source signature ownership). EDGES02 retains both actual failures. Do not
claim whole-compiler semantic acceptance or silently treat that source as clean.

Earlier receipts remain unqualified: initial FACTS01 used invalid dynamic-field
empty parentheses; FACTS02 corrected them to ANY ranks. Compiler01/producer01
and QA01 preceded the verified COMMON/DIM action boundary and are checkpoints,
not final contract acceptance. BUILD01 lacked the late original-name provider;
BUILD02/04/05 were superseded as anchor, message and independent-coverage checks
were completed. BUILD03's controller collided with the superseding build's
shared log handle; BUILD03-UNQUALIFIED records that orchestration error, not a
product failure. Final BUILD06 ran without a preceding live build controller.
EDGES01 compared backend outputs under different output module names; EDGES02
uses the same output name and is the accepted comparison. Historical receipts
are not relabeled as passing.
ANONYMOUS01 incorrectly expected the invalid unnamed-untyped grammar to
compile; ANONYMOUS02 records the actual rejection and valid typed controls.

## Integration

1. Merge the four-file compiler patch on its recorded preimages and preserve
   the frozen macro-origin repair plus real peer capabilities. Capabilities129
   and130 are reserved to this packet. Add each capability once in the common
   producer; do not install this private executable directly.
2. Adopt the new input provider and policy module. Include the policy after
   the existing formal-name-contract provider and add its distinct context
   runner. The private harness demonstrates the minimal seams.
3. Merge `declaration-policy-removal.patch`, removing only the old FBL-DECL-016
   and021 arms. Reconcile the independent inferred-constant/ANN001 removals;
   do not replace another worker's declaration module or copy the private main.
4. Update the two existing rule summaries, then qualify the actual combined
   producer/consumer and installed behavior. Only then map these two partial
   inventory rows and their generator overrides, recomputing the shared count.

One private compiler/linter image pair and four intentional build objects are
retained, with bounded replay models and pinned references. Temporary backend
files and obsolete early fact-model pairs were removed. No unrelated broad
test, shared build-input mutation or inventory credit is claimed.

<!-- end of UPSTREAM-VARIABLE-DECLARATIONS-HANDOFF.md -->
