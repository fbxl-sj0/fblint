' Project: fb-linter regression tests
' File: test_array_wrong_rank.bas
' Purpose: Keep rejected array rank syntax separate from accepted bounds tests.
' Responsibilities: Compiler rejection and absence of speculative range findings.
' This file intentionally does NOT produce a successful compiler model.
#lang "fb"
Dim mixedValues(-1 To 1, 1 To 3) As Integer
Dim As Integer mixedIndex = 1
Print mixedValues(2, mixedIndex, 1)
' end of test_array_wrong_rank.bas
