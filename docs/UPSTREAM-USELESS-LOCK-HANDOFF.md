# FBL-THREAD-009 useless-lock handoff

Date: 2026-10-24  
Owner: hard-rule producer  
Integration owner: dedicated integration task

## Outcome

Pylint `W2101` and Ruff `PLW2101`, both named `useless-with-lock`, are
implemented privately for FreeBASIC as explicit analyzer rule
`FBL-THREAD-009`. The shared tree, installed linter, compiler and upstream
inventory remain unchanged.

The FreeBASIC analogue is a compiler-selected runtime `MutexCreate` result
that reaches `MutexLock` while every live alias is still confined to automatic
scalar pointer storage. The analyzer follows assignment aliases through native
control-flow joins. It refuses the proof after publication to Shared or Static
storage, fields, arrays, ByRef outputs, returns, thread-launch arguments,
opaque calls, real address escape, aggregate flow, replacement, destruction,
unknown transfer or incomplete semantic facts.

Compiler-generated address-based zero initialization is treated as a write,
not as publication. This distinction is required for ordinary uninitialized
local aliases and is backed by the existing raw-memory destination query.
Macro-expanded lock sites are excluded instead of fabricating a source site.
No automatic fix is offered.

## Upstream evidence

- Pylint revision: `d77d3778d9e1ec749d49eb53b5813a5f85024cf7`
- Ruff revision: `ea1865842b8443c7ccecd143dfc55384abc1d794`
- Pylint checker SHA-256: `1FF7F2FF24A086309DFB07C6E293CC852F5E17A5FDE7DDF0B430D5EE71A8D35F`
- Pylint functional test SHA-256: `47123D16764105C71DE729D18C981990EA42950213B055A80EC9A49604024203`
- Ruff checker SHA-256: `2D9BBB4BDBD70FB96012BBA8ABFC52CE2414CF5DA53048E2B5C66A5E3AC0B1C3`
- Ruff fixture SHA-256: `027D384E021D6690E927FB6691CF8DF2BA7B90ED326929F70F04BAA2B39F1264`

Pinned source and licence copies are under
`build/useless-lock-work/upstream`. The official rule documentation is
`https://docs.astral.sh/ruff/rules/useless-with-lock/`; Pylint's implementation
is in `pylint/checkers/threading_checker.py` at the pinned revision.

## Qualification

`build/useless-lock-work/USELESS-LOCK-QUALIFICATION.json` has SHA-256
`FC3943BAF8A136398A8AD76F26ED6DF3E73043B782AF9FAD8E65FFF0409D289D`.
The optimized candidate has SHA-256
`15AD74C1519A35D864EB960F809C5830AC0D6AF1246694CD13684769719E746E`.

All 12 focused cases pass:

- Win64, Win32 and Linux semantic models, each in text and binary transport
- exact findings at fixture lines 28, 33, 42 and 55 only
- jobs 4, analyzer routing, combined-engine routing and live compiler mode
- byte-identical source under `--fix`
- atomic refusal when a required capability is removed
- analyzer rule discovery

The installed linter reports zero source-only findings for the new `.bi` and
the fixture. Its SHA-256 remains
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
The semantic producer SHA-256 remains
`DAD121D8A5F0C750E7E5CFDF6C0292E4E984CFE69CB260A4C5E8DD256DB6548A`.
No unrelated broad suite was repeated.

## Adoption

Apply `build/useless-lock-work/useless-lock-adoption.patch`, SHA-256
`973B7D696BFC8B9538F13BAD38C561B1DE9CC05BAE144B8B64FF628BF36A70CC`.
`git apply --check` passes against the pinned current shared preimages. The
patch contains ten paths: the new analyzer, two main semantic registrations,
the reviewed engine policy, generated rule/check registries, the rule
generator description and its two generated documents.

After composing other READY packets, integration owns registry regeneration,
combined build and install acceptance, both upstream inventory rows, and the
final installed hash. The private patch must be rebased if any pinned preimage
has changed; do not overwrite concurrent work.

## Boundaries

The rule does not infer synchronization purpose, ownership transferred through
arbitrary user procedures, aggregate alias equivalence, indirect calls or
interprocedural return values. Those cases stay quiet. Existing lock-balance
and thread-access analyzers remain independent and unchanged.

<!-- end of UPSTREAM-USELESS-LOCK-HANDOFF.md -->
