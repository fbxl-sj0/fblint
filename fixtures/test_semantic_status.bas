' Project: fb-linter regression tests
' File: test_semantic_status.bas
' Purpose: Supply a valid, small root for compiler availability tests.
' Responsibilities: Exercise included declarations and physical expressions.
' This file intentionally does NOT contain a deliberate source defect.
#Lang "fb"
#Include Once "test_semantic_status.bi"
Dim As Integer Value = SemanticStatusSeed
Value += 1
Print Value
' end of test_semantic_status.bas
