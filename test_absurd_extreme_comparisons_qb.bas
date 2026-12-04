' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_absurd_extreme_comparisons_qb.bas
'
' Purpose:
'
'     Verify the QB dialect's 16-bit INTEGER boundaries.
'
' Responsibilities:
'
'     - test comparisons against the QB INTEGER minimum and maximum
'
' This file intentionally does NOT contain:
'
'     - modern dialect target-sized integer assumptions

' QB mode is the subject of this probe. FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-008
#lang "qb"

Sub CheckQbIntegerBoundaries(ByVal qbInteger As Integer)
    If qbInteger < -32768 Then Print "QB minimum"
    If qbInteger >= -32768 Then Print "QB minimum"
    If qbInteger > 32767 Then Print "QB maximum"
    If qbInteger <= 32767 Then Print "QB maximum"
End Sub

' end of test_absurd_extreme_comparisons_qb.bas
