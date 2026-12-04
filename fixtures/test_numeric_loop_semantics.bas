' Project: fb-linter regression tests
' File: test_numeric_loop_semantics.bas
' Purpose: Verify selected counter types and original signed STEP values.
' Responsibilities: Aliases, constants, macros, names and inactive declarations.
' This file intentionally does NOT execute loops or read process input.
#lang "fb"

Type CounterAlias As UInteger
Type RealAlias As Single
Const DescendingStep = -2
#define DOWN_STEP -1

Sub SelectedLoops(ByVal unknownStep As LongInt)
    Dim counter As CounterAlias
    For counter = 4 To 0 Step -1 ' EXPECT: FBL425
    Next
    For counter = 4 To 0 Step DescendingStep ' EXPECT: FBL425
    Next
    For wideCounter As ULongInt = 4 To 0 Step DOWN_STEP ' EXPECT: FBL425
    Next
    For counter = 0 To 4
    Next
    For counter = 0 To 4 Step 1
    Next
    For counter = 0 To 4 Step unknownStep
    Next
    For signedCounter As LongInt = 4 To 0 Step -1
    Next
    Dim As RealAlias byteCount ' EXPECT: FBL434
    Dim As Single opacity
    Dim As Double pixelCoordinate
    Dim As Single Ptr counterAddress
    Print byteCount, opacity, pixelCoordinate, counterAddress
#if 0
    Dim As Single inactiveCount
    For counter = 4 To 0 Step -1
    Next
#endif
End Sub

' end of test_numeric_loop_semantics.bas
