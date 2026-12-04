<!--
Project: fb-linter shared analysis core
File: ANALYSIS-CAPABILITIES.md
Purpose: Group analyzer development by reusable proof capability.
Responsibilities: Ownership, present limits and evidence required for expansion.
This file intentionally does NOT treat upstream mappings as independent missing tests.
-->

# Analysis capability map

The product split separates source/local semantic policy from stateful
analysis. It does not turn the existing bounded local analyses into a general
interprocedural symbolic executor. Diagnostic IDs and execution ownership are
listed in `CHECK-ENGINES.csv`; reviewed analyzer providers live in
`src/fb_linter_engine_policy.json`.

| Capability | Current owner and supported proof | Remaining shared gap |
| --- | --- | --- |
| Parsing, binding and types | FBC semantic producer; validated source and selected native identities | Keep compilation context explicit; do not infer missing facts from names |
| Model views and identity | Semantic reader, schema validators and core replay | Fixed export/validation cost includes many runtime and compiler declarations |
| Compiler rejection diagnostics | Completed diagnostic transport, physical points and the diagnostic provider input contract | Rejected AST facts remain unavailable; diagnostic readiness is a separate precondition |
| Native call projection | `fb_linter_semantic_call_cache.bi`; immutable bounded projection with model identity and original work charging | Extend common queries after measuring consumers; do not add another per-check call index |
| Graph topology | `fb_linter_semantic_flow_graph.bi` and control-flow index/cache; reachability, predecessors, SCCs and dominators | Unknown control transfers and nested/opaque effects limit proof |
| Finite facts | `fb_linter_semantic_flow_facts.bi`; bounded forward may/must gen/kill equations | Each domain must still prove its native events and conservative unknown effects |
| Initialization and numeric state | Reviewed initialization and divide-zero providers; local state over compiler flow | Aliases, aggregate storage and call effects remain broader gaps |
| Pointer nullness | `fb_linter_pointer_flow_rules.bi`; local/ByVal scalar histories, guards and actual access sites | Arbitrary aliases, fields and interprocedural constraints |
| Heap ownership | `fb_linter_heap_lifetime_rules.bi`; guarded local allocations, release, escapes and joins | Correlated realloc success/failure, memory regions and ownership summaries |
| Resource and API state | Reviewed lock, file, stream and errno providers | Project API models and effect summaries need explicit contracts |
| Taint | `fb_linter_taint_rules.bi`; native input, local scalar/string propagation and validated sinks | Fields, arrays, configurable models, aliases and cross-procedure propagation |

The 586 partial/deferred upstream entries at the start of this investigation
contain repeated requirements for these same capabilities. A new rule wrapper
cannot establish missing call effects, alias identity or feasible paths. Group
future work by those proof dependencies, with several diagnostic consumers of
one qualified query.

The next analyzer expansion should establish a bounded call-summary contract:
which routine and compilation context it describes, inputs read, storage
written or escaped, allocation/release effects, unknown effects, source/model
identity, recursion handling and work/storage limits. General aliases need an
explicit memory-region model. Path-sensitive relationships need a shared
constraint domain and reproducible path explanations. These are engineering
requirements for a future implementation, not capabilities provided by the
current product names.

Every capability change needs positive, quiet, damaged-model and budget
controls. Diagnostic consumers must preserve source coordinates, selection,
suppression and worker/cache behavior. Compare ordered or explicitly unordered
finding contracts as appropriate. A successful source inspection or abstract
solver oracle alone does not qualify a diagnostic provider.

The wide `MID` rejection found in this investigation illustrates why ownership
matters. Two validators independently encoded a narrow-only runtime assumption.
They now share one typed selection helper while retaining their separate graph
and expression-ownership responsibilities. The native controls accept actual
narrow/wide selections and reject swapped runtime aliases and result types.

Use [the architecture report](ANALYSIS-ARCHITECTURE-20261021.md) for current
qualification status and measured costs, and [test routing](TESTING.md) for
execution receipts. Historical .108 flow adoption rows remain snapshots, not
the current capability ledger.

<!-- end of ANALYSIS-CAPABILITIES.md -->
