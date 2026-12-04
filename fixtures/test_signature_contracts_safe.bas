' Project: fb-linter regression fixtures
' File: test_signature_contracts_safe.bas
' Purpose: Keep unrelated fields and matching declarations quiet.
' Responsibilities: Cover case-only names, nonvirtual defaults and empty slots.
' This file intentionally does NOT contain positive contract examples.

#Lang "fb"

Declare Sub StableContract(ByVal Amount As Long)
Declare Sub UnnamedContract(ByVal As Long)
Declare Sub DefaultContract(ByVal Amount As Long = 10)

Sub StableContract(ByVal amount As Long)
    Print amount
End Sub

Sub UnnamedContract(ByVal BodyValue As Long)
    Print BodyValue
End Sub

Sub DefaultContract(ByVal Amount As Long)
    Print Amount
End Sub

Type FirstRecord
    SharedValue As Long
End Type

Type SecondRecord
    SharedValue As Long
End Type

Type NoDefaultBase Extends Object
    Declare Virtual Sub ReadValue(ByVal Amount As Long)
End Type

Type NoDefaultChild Extends NoDefaultBase
    Declare Sub ReadValue(ByVal amount As Long) Override
End Type

Sub NoDefaultBase.ReadValue(ByVal Amount As Long)
    Print Amount
End Sub

Sub NoDefaultChild.ReadValue(ByVal amount As Long)
    Print amount
End Sub

StableContract(1)
' end of test_signature_contracts_safe.bas
