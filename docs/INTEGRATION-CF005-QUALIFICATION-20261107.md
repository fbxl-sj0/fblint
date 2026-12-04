FreeBASIC linter integration: FBL-CF-005 external termination

Date: 2026-11-07
Status: shared-source integration and focused qualification complete; candidate not installed.

The released process-termination handoff was integrated into the shared control-symbol checks. FBL-CF-005 now stages compiler-selected direct C calls to exit, _exit, _Exit, and quick_exit when their exact external alias, C ABI, signed 32-bit argument, selected call, procedure owner, evaluation, target, source body and physical or macro origin facts are complete. Module-scope termination, callbacks, incompatible prototypes and source interposition are excluded. Findings are published only after the compiler contracts and source revisions pass validation. No new diagnostic ID, default, rewrite, or compiler change was added.

The official Clippy exit rule warns on exit() calls outside main. The FreeBASIC mapping now covers its procedure-scope termination case with FBL-CF-005, including native END and the qualified C termination imports. The upstream inventory rationale retains the direct-import and scope boundaries. Source: https://rust-lang.github.io/rust-clippy/stable/index.html#exit

Build and candidate:
- Compiler: C:\FreeBASIC\fbc64.exe, SHA256 D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E.
- Build flags: -gen gcc -w all -exx -mt -O 0 -i C:/fblint/src -i C:/FreeBASIC/inc; linked with C:/fblint/build/invalid-regex-work/native.
- Candidate: E:\codex-build-temp\fblint-acceptance-20261106\combined-20261106-281-namespace-order\fb_linter_cf005_current.exe.
- Candidate SHA256: 0CCD62043B7205730DAE5BAA6F609969199C2F1D8460F1299AA75022865A3196.
- Version: fb-linter 1.0.0 (ruleset 2026.11.281, built 11-07-2026 03:14:54).
- Semantic model compiler: E:\codex-build-temp\fblint-acceptance-20261106\fbc-current-source\bin\fbc-semantic.exe, SHA256 37D44B994E27BC2B3E2189964157E1493A76883DEF9899A5F4EEB61D10963B4B.
- Installed link/compiler used by the runtime probe: C:\FreeBASIC\fbc64.exe, SHA256 D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E.
- Installed linter remains ruleset 2026.11.280, SHA256 5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA. The candidate was not installed.
- No full compiler include manifest was retained for this candidate; hashes below identify the four shared source inputs.

Shared source SHA256:
- src/fb_linter.bas: 64977E8CCDE1490FE950DAE823D928F06E9D6B2DEB029EB847B8F940E2681604
- src/fb_linter_control_symbol_rules.bi: FEA02F3349EFEC2D916295B7F8C66DA6E1EF09ABB7B7E8575948310CF9A19696
- src/fb_linter_semantic_contracts.bi: 2179A05CDABF2A278625CBADD44604B40140A7A6B85DBA59A1AD9B3190E072E7
- src/fb_linter_process_termination.bi: C9EC941B28B2507D75F2FBDC4073DEFE72A05BED2B87CBD4C5883E25DAB507AE

Qualification:
- Direct cross-target scan: 4 target modes passed, 42 exact findings.
- Workflow checks: 11 passed.
- Incomplete-fact refusal checks: 8 passed.
- Scope checks: 7 passed.
- Actual native runtime checks: 3 passed; direct process termination skipped the active local destructor as expected.
- Multi-module checks: 3 passed.
- Total focused checks: 36 passed.
- Installed strict source lint: 19 files, 0 errors, 1 inherited FBL002 warning for a 416-character help-text line in fb_linter.bas.

Durable receipts are in E:\codex-build-temp\fblint-acceptance-20261106\combined-20261106-281-namespace-order\PROCESS-TERMINATION-*.json. The inventory entry and audit-progress counts were updated after these receipts passed. Other qualification gates for a .281 release remain outside this focused handoff.
