# fb-linter hard-rule producer handoff

## Rule

- Upstream: clang-tidy `misc-use-internal-linkage`
- FreeBASIC rule: `FBL-LINK-001`
- Product: analyzer only, explicit selection only
- Result: `READY_FOR_DEDICATED_INTEGRATION`
- Private work root: `build/internal-linkage-work`

## Implemented FreeBASIC policy

The rule reviews an ordinary public source `Sub` or `Function` only after every
supplied `.bas` compilation root has produced a complete current schema-27
model. A candidate is reported only when its compiler-owned qualified name and
signature occur in one root, its body and declaration are owned by that root,
and no retained observation establishes a public or uncertain contract.

The implementation deliberately stays quiet for:

- declarations or bodies owned by `.bi` files;
- a matching prototype or selected use in another supplied root;
- `Private`, `Extern`, `Export`, `Alias`, `Lib`, or written calling-convention contracts;
- overloads, methods, constructors, destructors, operators, properties, virtuals, abstracts, and overrides;
- procedure values and callback/address escapes;
- macro references;
- incomplete, stale, unsupported, or missing semantic models;
- bounded-work, source-revision, identity, or publication failures.

No source rewrite is offered. The diagnostic tells the user to confirm that the
supplied roots are the complete build graph before considering `Private`.

This packet implements the procedure portion of the upstream check. Public
module data has different FreeBASIC storage, initialization, `Common`, and ABI
rules and is not claimed by this packet.

## Architecture

`fb_linter_internal_linkage.bi` owns a bounded project-level hash index. The
per-root analyzer records compiler identities and exclusions while each model
is live. Publication occurs only after the root loop proves that every expected
compilation root was accepted. Scan-cache replay is bypassed only while this
explicit project rule is active, because replaying per-file findings cannot
reconstruct cross-root evidence.

The implementation uses existing compiler facts and changes no compiler source
or semantic schema. Required capabilities are `lowered-ast`,
`macro-reference-origins`, and `procedure-abi-policy-inputs`.

## Pinned evidence

- Upstream LLVM revision: `612b8b1661a48ff9db405e3054925837104c10b0`
- Upstream receipt: `build/internal-linkage-work/UPSTREAM-REVISION.json`
  (`6695BC5A89BD44368ADD089F7221161D9BA2112D448464C484D32050A893625D`)
- Frozen 649-file source baseline: `build/internal-linkage-work/BASELINE.json`
  (`0C22F3A7FCD21218303171792E7A3B87F920CF5281EE671525315E50E4A58D18`)
- New module: `build/internal-linkage-work/candidate/src/fb_linter_internal_linkage.bi`
  (`4FDF2FC40FEF261E414088700B6C43016116ADEB86F80C451F2A085C7F346B97`)
- Qualified candidate: `build/internal-linkage-work/compile/fb_linter-internal-linkage-qualified-final.exe`
  (`0F4721DC027CA56CE63EB984DF2A052A60749F63839BCC0674920B682BBBCA3F`)
- Focused receipt: `build/internal-linkage-work/QUALIFICATION.json`
  (`50D2266D114878FF677692A65AA95BC0C3EAEB5B7C5EC2C9D22D557EDD363801`)
- Adoption patch: `build/internal-linkage-work/ADOPTION.patch`
  (`A5FD85C7D0BA51BBA9D71CFA7ABFB641B19FE84731A77F2EB3607C9EAC914207`)
- Exact overlay manifest: `build/internal-linkage-work/ADOPTION-MANIFEST.json`
  (`75C08CE205EC2EB2E9DD994C6E65CC8B0C083DC8DB62FE46CFA3E4DE08477550`)

## Qualification result

All 18 focused cases passed:

- one-root jobs 1 and 4 parity: two exact findings;
- independent two-root declaration/use, both orders and jobs 1/4: zero findings;
- owner alone: one finding, proving the complete-root set changes the result;
- callback address, macro use, method, overload, and existing `Private`: zero findings;
- physical header definition: zero findings;
- suppression enabled/disabled: zero/one finding;
- Linux and Win32 compiler targets: two findings each;
- invalid companion root and `--no-semantic`: exit 2 with zero rule findings;
- lint-engine selection and default analyzer profile: zero findings;
- `--fix-dry-run`: two findings, zero planned fixes, input SHA unchanged;
- private cache first/repeat: zero cross-root findings both times.

Additional focused checks passed:

- generated catalogue check: 808 rules;
- generated check registry: 360 providers, 93 analyzer rules, 52 analyzer providers;
- analyzer discovery: one `FBL-LINK-001`; lint discovery: zero;
- `--explain` reports family `linkage design` and no safe fix;
- installed linter source check: 10 valid authored `.bas`/`.bi` files at 0/0/0;
- `git apply --check --unsafe-paths` accepts the adoption patch;
- all 649 frozen shared source pins still match.

## Dedicated integration instructions

The integration task owns composition, rebuild, combined qualification,
inventory credit, and installation. Verify the base hashes in
`ADOPTION-MANIFEST.json`, then apply either `ADOPTION.patch` or the nine-file
`adoption-overlay`, not both. Regenerate the rule and check catalogues after
composition so concurrent packets remain represented. Run the combined
qualified tool and only the focused neighboring checks needed for conflicts.

Do not replace the installed linter from this producer packet. At sealing time:

- installed `fb_linter.exe` remained
  `6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`;
- installed `fbc-semantic.exe` remained
  `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`;
- no `fbc` source was modified.

<!-- end of UPSTREAM-USE-INTERNAL-LINKAGE-HANDOFF.md -->
