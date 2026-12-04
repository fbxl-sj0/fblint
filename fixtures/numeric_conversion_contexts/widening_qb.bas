' Project: fb-linter QB pointer width probe
' File: widening_qb.bas
' Purpose: Inspect integer promotion in a legacy arithmetic dialect.
' Responsibilities: Native array offsets and explicit widening controls.
' This file intentionally does NOT execute pointer arithmetic.
#lang "qb"
Sub Review(ByVal first As Integer, ByVal second As Integer)
    Dim extended As Long
    extended = first * second ' WIDE: *
    Dim value As Long
    Dim values(0 To 1) As Long
    value = values(first * second) ' WIDE: *
    extended = CLng(first) * second
    value = values(CLng(first) * second)
    extended = CLng(first * second)
    value = values(CLng(first * second))
End Sub
' end of widening_qb.bas
