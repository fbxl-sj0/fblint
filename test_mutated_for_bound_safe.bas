' Project: fb-linter regression tests
' File: test_mutated_for_bound_safe.bas
' Purpose: Verify unrelated, out-of-loop, and shadowed values are not confused.
' Responsibilities: Test exact compiler bindings around direct FOR-bound writes.
' This file intentionally does NOT test writes through aliases or procedure calls.
#lang "fb"

Dim As Integer limit = 3
Dim As Integer other = 0

For index As Integer = 1 To limit
    other = other + 1
    Scope
        Dim As Integer limit = 5
        limit = limit + 1
    End Scope
Next index

limit = limit + 1

Dim As Integer compactLimit = 1
For compactOuter As Integer = 1 To compactLimit
    For compactInner As Integer = 1 To compactLimit: Print compactInner:Next compactInner
Next compactOuter
compactLimit = compactLimit + 1

' end of test_mutated_for_bound_safe.bas
