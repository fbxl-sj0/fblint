' Project: fb-linter regression fixtures
' File: test_budget_implicit.bas
' Purpose: Count accepted implicit bindings in a permissive dialect.
' Responsibilities: Implicit locals, parameter suffixes and static routines.
' This file intentionally does NOT assume FB dialect rules.
#lang "qb"
Sub ImplicitState(seed%) Static
    firstValue = seed%
    secondValue = firstValue
    thirdValue = secondValue
End Sub
' end of test_budget_implicit.bas
