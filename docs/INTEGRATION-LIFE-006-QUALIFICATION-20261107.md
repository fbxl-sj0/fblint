# Clippy significant-drop disposition review (2026-11-07)

Clippy significant_drop_in_scrutinee is recorded as not applicable to native FreeBASIC SELECT CASE selector temporary lifetimes. The sealed packet pins seven Win64/GCC runtime cases: six expression temporaries were destroyed before branch work, while the named-local control lived until its scope ended. Current parser-compound-select.bas still matches the source digest in the packet, and the current lowering notes show selector evaluation is appended before branch dispatch.

The producer tests cover field access, method calls, SELECT CASE AS CONST, temporary arguments, string-returning helpers, and EXTENDS ZSTRING conversion. This is a bounded language-scope result for the pinned producer, not a claim about all compiler versions or other lifetime behavior.

The packet explicitly records that the parent linter rejected the exported semantic model (model-invalid, exit 2), with zero findings and one operational error. No linter implementation or accepted-model result is claimed. The installed source-lint check on the fixture passed with zero errors, warnings, and info.

This disposition reduces the refreshed partial/deferred count from 442 to 441. See the JSON receipt and the sealed packet at C:\fblint\build\select-temporary-lifetime-work\.