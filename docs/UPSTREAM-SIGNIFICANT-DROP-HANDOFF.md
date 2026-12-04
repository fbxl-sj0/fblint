# Significant-drop lifetime tightening handoff

Packet state: qualified private candidate, ready for dedicated integration.

Upstream rule: `clippy::significant_drop_tightening`

FreeBASIC rule: `FBL-LIFE-005`, explicit-only analyzer, category `lifecycle`.

## Scope and policy

The rule finds a narrow class of source-level lifetime opportunities. A local
automatic scalar object qualifies only when its exact or containing value type
is named by `--significant-drop-types`, the compiler selected a real destructor,
the object has a proved final source read, and reachable later work remains in
the same lexical block before the compiler-owned cleanup boundary.

The configured marker propagates through value fields and base types. It does
not propagate through pointers or references. The implementation requires the
exact implicit destructor receipt and an accepted schema-27 model. It rejects
parameters, results, arrays, temporaries, shared, static, extern and reference
storage. Every written binding access must be a read. An address observation,
write, read-write access, unknown role, macro-generated access without a written
binding, opaque control transfer, inline assembly or unproved incoming jump
makes that local quiet.

The analyzer uses compiler lexical statements and blocks for lifetime
boundaries, and the compiler control-flow graph for reachability. A later bare
path, literal or constant-initialized scalar declaration is treated as cheap.
Calls and other executable work are significant. Work and storage are bounded,
and findings are staged until the model has passed all required capability and
consistency checks.

The recommendation is deliberately FreeBASIC-specific: put the declaration and
all uses in a narrower lexical `Scope`. It never recommends calling a destructor
manually and offers no automatic rewrite.

No compiler change was required. Schema 27 already supplies canonical UDT and
destructor identity, implicit destructor calls, written bindings, access roles,
lexical statements and blocks, source locations and compiler control flow.

## Upstream reference

The pinned Rust Clippy commit is
`cc7cd2775187b6bef8e97737e96eee17432fbb00`.
`build/significant-drop-tightening-work/UPSTREAM-CLIPPY.json`, SHA-256
`14F3C81D5A0DFEB1B8FD7AD2B4B838394B031AB5F66F72F487E72AA808602806`,
records the official checker, focused test, expected stderr and licenses. The
copied files have these SHA-256 values:

- `significant_drop_tightening.rs`: `E7FE31926E049D59BF31557DC21BDB7C29CAD02C3BDF5C3D4941E954615EC143`
- `significant_drop_tightening.test.rs`: `4D8A6B02E9A560E0FE3260BE304518E42F933029508212E006FEDC61FA4120AD`
- `significant_drop_tightening.stderr`: `C8F6E991F44480A7EEA70077589C81E293D23C7B9651414C85C258BF611432CE`
- `LICENSE-APACHE`: `D8B56CD45661BFC7CCF4CE5722388CAB275F9DABB9E471C922CC80E36BBF9CAA`
- `LICENSE-MIT`: `8D07F0C9C9966BE0AAEC4196D7863B56ADE114E9714DBC31EBBA576C0446D2FC`

The adaptation keeps Clippy's explicit significant-drop marker, recursive value
containment, final-use reasoning, later-work requirement and existing narrow
scope exemption. Rust's explicit `drop(local)` suggestion is not valid
FreeBASIC lifetime advice, so this rule recommends lexical scope only.

## Qualified behavior

`build/significant-drop-tightening-work/SIGNIFICANT-DROP-QUALIFICATION01.json`
records a focused PASS. It includes all of the following:

- Win64 jobs 1 and 4 produce the same four ordered findings at physical lines
  36, 42, 76 and 82.
- Linux produces the same four sites.
- Straight-line, nested-use, recursively contained and loop cases report.
- Use after later work, a cheap scalar tail, address escape and an existing
  narrow scope remain quiet for this rule.
- Empty and wrong configured type lists remain quiet.
- The rule remains quiet unless explicitly selected and never appears in the
  lint engine.
- TOML `significant-drop-types` configuration produces the same four sites.
- A macro local without written binding and access-role proof remains quiet.
- An exact physical suppression is honored when `--honor-suppressions` is used.
- Removing the required symbol-identity capability causes one operational
  refusal with zero findings.
- An invalid qualified type spelling exits with configuration status 2.
- The analyzer registry contains 93 rules and the lint registry excludes
  `FBL-LIFE-005`.
- The user-facing explanation names `--significant-drop-types` and states that
  a destructor must not be called manually.
- The module and three FreeBASIC fixtures pass installed strict no-semantic
  source lint with zero errors, warnings and informational findings.

The qualified multithreaded candidate is
`build/significant-drop-tightening-work/fb_linter_significant_drop_candidate.exe`,
SHA-256
`E2978DE4047D559D1669B0731616B236B92F0FBC3F05B3638321EDA4E69BC7BE`.
It reports ruleset `2026.10.268`, built `2026-10-23 10:32:45`.

The private consumer is
`build/significant-drop-tightening-work/fb_linter_significant_drop.bi`, SHA-256
`D3C8FC8B5A8C4F8C5C51569B2294EB53F6A68AD3285E5743C25832D378472877`.

## Adoption inputs

The rebased adoption patch is
`build/significant-drop-tightening-work/significant-drop-linter.patch`, SHA-256
`72A767406782BC60A695BDDC6BFB09A8D5BB52A435FD146215978AB48A73010A`.
`git apply --check` passes without changing shared source. The patch contains
only the new consumer, option wiring, explanations, analyzer and explicit rule
registration, dispatch and semantic-contract retention.

`SIGNIFICANT-DROP-ADOPTION01.json` pins the patch and its exact base. The patch
was rebased after the integration task changed `fb_linter.bas`; it preserves
the current `2026.10.269` version text and other peer edits. Its shared bases
are:

- `fb_linter.bas`: `B028BADDBA5FACED8288139C63C27B3C770574D2F0D81CB2130D5FAA7E185382`
- `fb_linter_rule_catalog.bi`: `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9`
- `fb_linter_check_catalog.bi`: `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25`
- `fb_linter_check_dispatch.bi`: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- `fb_linter_semantic_contracts.bi`: `2CA799F0508E3DECF9F9C2C605D20AC37B1634C666834538D6D36F27D428888E`

The focused qualification also observed integration-owned
`fb_linter_semantic.bi` at
`96F4687FA452D260693828CF7E30C955B37DA414A64470A41D5EBF9539AA76FE`
and did not modify it. If counts or routing move again, merge the bounded
logical additions rather than forcing the patch.

## Integration sequence

1. Confirm no newer `FBL-LIFE-005` packet exists and verify the adoption base.
2. Apply the patch or merge its bounded additions while retaining combined
   counts, ruleset identity and peer changes.
3. Build the shared linter with the production multithreaded options.
4. Run `qualify_significant_drop.py` against the combined executable, or
   reproduce its focused cases with the pinned bundles and fixture sources.
5. Run the dedicated integration task's combined qualification once, then
   update the official inventory and release metadata.

The dedicated integration task owns shared-source application, combined build,
installation, official inventory credit and release qualification. This packet
does not claim any of those actions. Do not run an unrelated broad suite for
this packet alone.

<!-- end of UPSTREAM-SIGNIFICANT-DROP-HANDOFF.md -->
