' Project: fb-linter regression fixtures
' -------------------------------------
'
' File: test_shift_count_semantic.bas
'
' Purpose:
'
'     Verify compiler-backed shift-count width and range analysis.
'
' Responsibilities:
'
'     - report FBC-diagnosed negative counts and counts outside operand widths
'     - ignore valid wide-type counts and cases with unknown or dynamic values
'
' This file intentionally does NOT contain:
'
'     - hard-coded assumptions about the width of target-sized Integer
'     - user-defined operator overloads
'
#lang "fb"

Private Sub CheckShiftCounts()
    Dim As Long Signed32Value
    Dim As LongInt Signed64Value
    Dim As ULongInt Unsigned64Value
    Dim As Integer TargetSizedValue
    Dim As Long DynamicCount

    Signed32Value = Signed32Value Shl 32 ' EXPECT: FBL-NUM-006
    Signed32Value = Signed32Value Shr -1 ' EXPECT: FBL-NUM-006
    Unsigned64Value = Unsigned64Value Shl 64 ' EXPECT: FBL-NUM-006

    Signed32Value = Signed32Value Shl 31
    Signed64Value = Signed64Value Shl 40
    Unsigned64Value = Unsigned64Value Shr 63
    Signed32Value = Signed32Value Shl DynamicCount
    Signed64Value = Signed64Value Shl (40 + 0)
    TargetSizedValue = TargetSizedValue Shl 40 ' EXPECT: FBL-NUM-006
End Sub

CheckShiftCounts()

' end of test_shift_count_semantic.bas
