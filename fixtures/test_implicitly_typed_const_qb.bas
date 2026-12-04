' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_const_qb.bas
'
' Purpose:
'
'     Keep the inferred-Const style check quiet in QB dialect mode, where the
'     explicit AS spelling suggested by the rule is not available.
'
' Responsibilities:
'
'     - exercise a compiler-accepted inferred Const under QB mode
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond keeping the constant used
'     - compiler or linter implementation logic
'
#lang "qb"
Const qb_inferred_value = 11
Print qb_inferred_value

' end of test_implicitly_typed_const_qb.bas
