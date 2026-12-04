' Project: fb-linter regression fixtures
' File: test_indirect_call_include_root.bas
' Purpose: Compile the included indirect-call regression declarations.
' Responsibilities: Include ownership and unreachable compile-only dispatch.
' This file intentionally does NOT contain the expected include diagnostics.

#Lang "fb"
#Include Once "test_indirect_call_include.bi"

If Command(0) = "__fb_linter_never_execute__" Then ExerciseIncludedCalls

' end of test_indirect_call_include_root.bas
