' Project: fb-linter regression tests
' File: test_array_random_state_semantics.bas
' Purpose: Keep mutable random state outside the standard generator range proof.
' Responsibilities: Resolve the actual external state API and exclude its module.
' This file intentionally does NOT modify or execute the returned runtime state.
#lang "fb"
Declare Function GetRandomState Alias "fb_RndGetState" () As Any Ptr
Dim stateValue As Any Ptr = GetRandomState()
Dim deck(1 To 52) As Integer
Print deck(Int(Rnd * 52))
' end of test_array_random_state_semantics.bas
