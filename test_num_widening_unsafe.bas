' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_widening_unsafe.bas
'
' Purpose:
'
'     Cover a narrow multiplication-before-widening warning.
'
' Responsibilities:
'
'     - test spaced and compact Long products assigned to LongInt results
'
' This file intentionally does NOT contain:
'
'     - multiplication already evaluated in LongInt
'     - pointer-offset or function-return cases

#lang "fb"

Sub StoreWiderProduct(ByVal leftValue As Long, ByVal rightValue As Long)
    Dim As LongInt productResult = leftValue * rightValue
    Dim As LongInt compactProduct = leftValue*rightValue
    Print productResult
    Print compactProduct
End Sub

' end of test_num_widening_unsafe.bas
