' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_iif_boolean_branches_safe.bas
'
' Purpose:
'
'     Verify non-opposite or mutable IIf Boolean branches remain quiet.
'
' Responsibilities:
'
'     - reject non-Boolean result arms
'     - reject identical or mutable result branches
'
' This file intentionally does NOT contain:
'
'     - expected diagnostics
'     - compiler-less rule expectations

#lang "fb"

Sub CheckIifBooleanBranchBoundaries(ByVal Flag As Boolean, _
    ByVal NumericFlag As Integer, ByVal OtherFlag As Boolean)

    Dim As Boolean BooleanResult
    Dim As Integer NumericResult

    BooleanResult = IIf(NumericFlag, OtherFlag, False)
    BooleanResult = IIf(Flag, True, True)
    BooleanResult = IIf(Flag, False, False)
    BooleanResult = IIf(Flag, Not OtherFlag, False)
    BooleanResult = IIf(Flag, True, OtherFlag)
    NumericResult = IIf(Flag, -1, 0)

    If BooleanResult Then NumericResult += 1
End Sub

' end of test_iif_boolean_branches_safe.bas
