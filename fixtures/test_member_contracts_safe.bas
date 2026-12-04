' Project: fb-linter regression fixtures
' File: test_member_contracts_safe.bas
' Purpose: Keep records, static utilities and receiver-using methods quiet.
' Responsibilities: Counterexamples for member contract policies.
' This file intentionally does NOT duplicate the unsafe fixture's findings.

#Lang "fb"

Type PlainRecord
    PublicValue As Integer
End Type

Type StaticUtility
    PublicValue As Integer
    Declare Static Function Twice(ByVal InputValue As Integer) As Integer
End Type
Static Function StaticUtility.Twice(ByVal InputValue As Integer) As Integer
    Return InputValue * 2
End Function

Type Encapsulated
Private:
    StoredValue As Integer
Public:
    Declare Sub Change()
    Declare Function ReadValue() As Integer
    Declare Sub EmptyHook()
    Declare Function EmptyValue() As Integer
End Type
Sub Encapsulated.Change()
    StoredValue += 1
End Sub
Function Encapsulated.ReadValue() As Integer
    Return StoredValue
End Function
Sub Encapsulated.EmptyHook()
End Sub
Function Encapsulated.EmptyValue() As Integer
End Function

Type StableBase Extends Object
Protected:
    Declare Virtual Function Stable() As Integer
End Type
Type StableChild Extends StableBase
Protected:
    Declare Function Stable() As Integer
Public:
    Declare Static Function Stable(ByVal InputValue As Integer) As Integer
End Type
Function StableBase.Stable() As Integer
    Return 1
End Function
Function StableChild.Stable() As Integer
    Return 2
End Function
Static Function StableChild.Stable(ByVal InputValue As Integer) As Integer
    Return InputValue
End Function

' end of test_member_contracts_safe.bas
