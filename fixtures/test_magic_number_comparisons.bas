' Project: fb-linter regression fixtures
' -------------------------------------
'
' File: test_magic_number_comparisons.bas
'
' Purpose:
'
'     Exercise the compiler-backed integer magic-value comparison rule.
'
' Responsibilities:
'
'     - require direct integer literals above four in comparisons
'     - keep named constants and the small-value allowance quiet
'
' This file intentionally does NOT contain:
'
'     - runtime setup
'     - project-specific thresholds
'
#lang "fb"

Private Const NamedMaximum As Integer = 64

Private Function CheckMagicComparison(ByVal Sample As Integer) As Integer
    If Sample > 32 Then Return 1 ' EXPECT: FBL-NUM-009
    If &H20 < Sample Then Return 2 ' EXPECT: FBL-NUM-009
    If Sample = -5 Then Return 3 ' EXPECT: FBL-NUM-009
    If Sample > 4 Then Return 4
    If Sample = NamedMaximum Then Return 5
    If Sample > 31 OrElse Sample < -30 Then Return 6 ' EXPECT: FBL-NUM-009 x2
    If Sample = &H4 Then Return 7
    If &B100000 < Sample Then Return 8 ' EXPECT: FBL-NUM-009
    If Sample = &O40 Then Return 9 ' EXPECT: FBL-NUM-009
    Return 0
End Function

Print CheckMagicComparison(0)

' end of test_magic_number_comparisons.bas
