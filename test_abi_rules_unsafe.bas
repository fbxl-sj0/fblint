'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_abi_rules_unsafe.bas
'
' Purpose:
'
'     Verify the two ABI properties that can be established directly from an
'     external declaration.
'
' Responsibilities:
'
'     - expose a dynamic String through an external declaration
'     - omit an explicit calling convention
'
' This file intentionally does NOT contain:
'
'     - a callback parameter
'     - a public ABI UDT or #Inclib directive
'

#Lang "fb"

Declare Function UnsafeCall Lib "fixture" Alias "unsafe_call" _
    (ByVal Text As String) As Integer

' end of test_abi_rules_unsafe.bas
