' Project: FBLint regression tests
' --------------------------------
'
' File: test_integer_division_unsafe.bas
'
' Purpose:
'
'     Cover FreeBASIC integer-division expressions and compound assignment.
'
' Responsibilities:
'
'     - test variable, constant, compound, and decimal-operand division
'
' This file intentionally does NOT contain:
'
'     - a recommended automatic rewrite

#lang "fb"

' Same-type operands retain an exact compiler BOP range.
' FB-LINTER: DISABLE-NEXT-LINE FBL-API-001
Sub CheckIntegerDivision(ByVal dividend As Long, ByVal divisor As Long)
    Dim As Long quotient = dividend \ divisor
    Dim As Long constantQuotient = 7 \ 2
    ' The decimal operand intentionally covers the older heuristic.
    ' FB-LINTER: DISABLE-NEXT-LINE FBL405
    Dim As Long decimalQuotient = dividend \ 2.5
    dividend \= divisor
    Print quotient, constantQuotient, decimalQuotient, dividend
End Sub

' end of test_integer_division_unsafe.bas
