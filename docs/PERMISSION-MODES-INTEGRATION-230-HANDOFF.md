# Permission-mode integration .230

Historical completed .230 handoff: the installed pair is now combined .231.
The permission policy is retained and requalified; .230 is the fixed rollback.
See COMBINED-231-COMPLETION01.json for current installed status.

The qualified .230 snapshot is installed as fb_linter.exe, SHA-256
678EA81E4D6E80178B71109E3A9895D0025D0B65700C740498154FD10C487210.
Four installed smokes pass with three accepted native models and zero
operational errors. The Android32 positive/negative prototypes are included.
Clippy non_octal_unix_permissions is mapped in both CSV and durable generator;
623 upstream entries remain open. Three fresh/stale reducer controls pass.
The previous .229 image is the fixed rollback. The immutable candidate remains
preserved at fb_linter_integration_pending_candidate.exe.
It integrates opt-in FBL-STYLE-013 for Clippy non_octal_unix_permissions.
Native C linkage, prototype/argument identity, original literal radix and
macro provenance establish the advice; adding an octal prefix is not an
automatic safe edit. [Upstream implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/non_octal_unix_permissions.rs).

The combined image passes 48 cases with 42 independently read native models,
eight registration/profile/prior-rule controls, and seven actual CRT-header
ABI controls. The eight added architecture cases distinguish Android ARM/x86
LP32 mode_t from LP64. Existing compiler Q records already provide CPU family
and pointer bytes; no compiler executable was rebuilt or replaced.

The compiler source headers now expose 16-bit public mode_t for Android
ARM/x86 LP32. creat and creat64 use that public type; the internal 32-bit
Linux layout type is preserved. Tests import the actual fbc source headers
and confirm declaration widths on Android x86/ARM/x86-64/AArch64 and Linux
x86/x86-64. The installed C:\FreeBASIC SDK remains unchanged; it retains its
old Android32 typedef. Use the corrected source include directory to consume
this CRT fix until SDK packaging/promotion is separately performed.
[LP32 ABI](https://raw.githubusercontent.com/rust-lang/libc/main/src/unix/linux_like/android/b32/mod.rs),
[LP64 ABI](https://raw.githubusercontent.com/rust-lang/libc/main/src/unix/linux_like/android/b64/mod.rs).

Catalog generation now follows literal project includes, excluding unlinked
worker drafts. It advertises 671 linked IDs. FBL-SEC-027 is not registered yet;
two older VA-list catalog-only IDs are also excluded. Their source is retained,
and the upstream VA-list lifetime target remains deferred. No implementation
or task scope was deleted. CATALOG01 records the exact catalog difference.

The changed main/catalog lint clean with suppressions honored. ABI static
lint has zero errors: 34 existing generated C flag macros and the intentional
octal fixture retain FBL-PP-001 advice; the permission module and types header
are clean. Preserve those correct macro values rather than distort them.

This is an immutable compiled-snapshot qualification. Main and semantic-reader
edits made after the observed frontend boundary are preserved in the working
tree and listed in QUALIFICATION01; they are not part of this image. Do not
rebuild merely to chase those unhanded edits. No dense timing, full-default
matrix or native Unix execution is claimed. Qualification holds are released.

The prior job 30704 and its parent 5476 finished before promotion. Installation
and inventory receipts: PERMISSION-MODES-INTEGRATION-230-INSTALL01.json,
PERMISSION-MODES-INTEGRATION-230-INSTALLED-SMOKES01.json,
PERMISSION-MODES-INTEGRATION-230-INVENTORY01.json and
PERMISSION-MODES-INTEGRATION-230-REDUCER01.json. The owner is qualifying the
completed spacing and unsafe-permission handoffs together as .231. No new
target is reserved; no whole-audit completion is claimed.

Evidence: PERMISSION-MODES-INTEGRATION-230-QUALIFICATION01.json,
PERMISSION-MODES-INTEGRATION-230-FOCUSED02.json,
PERMISSION-MODES-INTEGRATION-230-POLICY01.json and
PERMISSION-MODES-ANDROID-CRT-QUALIFICATION02.json.

<!-- end of PERMISSION-MODES-INTEGRATION-230-HANDOFF.md -->
