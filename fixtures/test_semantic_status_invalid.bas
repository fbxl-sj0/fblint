' Project: fb-linter regression tests
' File: test_semantic_status_invalid.bas
' Purpose: Prove a required model failure survives source-rule selection.
' Responsibilities: Supply one deliberate compiler-resolved name error.
' This file intentionally does NOT compile successfully.
#Lang "fb"
Print SemanticStatusMissingName
' end of test_semantic_status_invalid.bas
