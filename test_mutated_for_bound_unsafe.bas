' Project: fb-linter regression tests
' File: test_mutated_for_bound_unsafe.bas
' Purpose: Exercise semantic detection of writes to active FOR end bounds.
' Responsibilities: Cover direct assignments to outer and nested FOR bounds.
' This file intentionally does NOT test indirect writes or control-flow analysis.
#lang "fb"

Dim As Integer outerLimit = 3
Dim As Integer innerLimit = 4

For outerIndex As Integer = 1 To outerLimit
    outerLimit = outerLimit - 1 ' EXPECT: FBL-LOOP-018

    For innerIndex As Integer = 1 To innerLimit
        innerLimit += 1 ' EXPECT: FBL-LOOP-018
    Next innerIndex
Next outerIndex

' end of test_mutated_for_bound_unsafe.bas
