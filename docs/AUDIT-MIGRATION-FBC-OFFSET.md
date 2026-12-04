<!--
    Project: fb-linter compiler integration
    File: AUDIT-MIGRATION-FBC-OFFSET.md
    Purpose: Record the compiler change needed during audit-tree consolidation.
    Responsibilities: Explain the defect, compatibility boundary and regression.
    This file intentionally does NOT claim an installed compiler update.
-->

# Assignment address metadata correction

The consolidation also corrected generated-include origin metadata in
`src/compiler/tooling/semantic-source.bas`. An include outcome now retains
its compiler-owned macro invocation coordinates with `is_physical = 0`.
The replacement filename still has no editable LOC range. Previously the
logical origin was cleared along with that range, making a macro include
indistinguishable from an unwritten command-line preinclude. The record
layout, schema, include processing and emitted program remain unchanged.
`test_include_events.ps1` exercises its existing independent invocation-site
and damaged-model controls with the migration test compiler.

The current compiler's assignment-storage exporter traversed the executable
child of `AST_NODECLASS_OFFSET`. Both independent schema-27 readers require
this class to be a leaf atom. Assigning a procedure address, as in
`Dim callback As Sub(ByVal As Boolean) = @AddressCallback`, consequently made
an otherwise valid full model fail validation.

`src/compiler/tooling/semantic-expressions.bas`, in `hAssignmentTree()`, now
retains the selected symbol, pointer type and byte offset but clears the two
local traversal pointers for an OFFSET snapshot. It does not clear either
pointer in the executable AST or change generated program behavior. The
wire format, capability name and schema number remain unchanged.

The compiler changelog and semantic-format documentation record the change.
`test_assignment_address_metadata.ps1` checks procedure, scalar and
constant-index array addresses under Windows and Linux profiles. It verifies
leaf payloads, the compiler repository's independent Python reader and the
linter's full semantic acceptance. No fixture is executed.

The test compiler is `bin/fbc-audit-migration.exe` in the compiler repository.
Its exact source and image hashes are recorded in the migration compiler
receipts. Neither `C:\FreeBASIC\fbc.exe` nor `C:\fblint\fb_linter.exe` was
replaced by this consolidation.

<!-- end of AUDIT-MIGRATION-FBC-OFFSET.md -->
