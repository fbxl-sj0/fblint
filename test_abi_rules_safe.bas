'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_abi_rules_safe.bas
'
' Purpose:
'
'     Verify that a fixed-width external declaration with an explicit calling
'     convention does not receive speculative ABI diagnostics.
'
' Responsibilities:
'
'     - declare one external function with visible ABI policy
'     - avoid dynamic strings and inferred callback or UDT claims
'
' This file intentionally does NOT contain:
'
'     - a dynamic FreeBASIC string at the ABI boundary
'     - an implicit calling convention
'

#Lang "fb"

Declare Function FixedCall StdCall Lib "fixture" Alias "fixed_call" _
    (ByVal Count As UInteger) As UInteger

' end of test_abi_rules_safe.bas
