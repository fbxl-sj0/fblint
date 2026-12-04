' Project: fb-linter decoded numeric site qualification
' File: unicode_numeric_utf8bom.bas
' Purpose: Preserve numeric locations following non-ASCII literal content.
' Responsibilities: UTF-16 display columns and compiler-owned conversion sites.
' This file intentionally does NOT execute subject arithmetic.
#lang "fb"
Sub Review(ByVal wide As LongInt, ByVal fraction As Double)
    Dim prefix_text As String = "猫😀": Dim extended As Integer<128> = wide * wide ' WIDE: *
    prefix_text = "猫😀": Dim rounded As Long = CLng(fraction + 0.5) ' ROUND: CLng
End Sub
' end of unicode_numeric_utf8bom.bas
