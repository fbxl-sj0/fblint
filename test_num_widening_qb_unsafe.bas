' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_widening_qb_unsafe.bas
'
' Purpose:
'
'     Confirm the QuickBASIC dialect keeps narrow integer multiplication
'     narrow before assigning its result to a Long.
'
' Responsibilities:
'
'     - test Integer multiplication assigned to a wider Long
'
' This file intentionally does NOT contain:
'
'     - modern fb integer promotions
'     - arithmetic whose destination has the product type

#lang "qb"

Sub StoreNarrowProduct()
    Dim leftValue As Integer
    Dim rightValue As Integer
    Dim productResult As Long

    productResult = leftValue * rightValue
    Print productResult
End Sub

StoreNarrowProduct

' end of test_num_widening_qb_unsafe.bas
