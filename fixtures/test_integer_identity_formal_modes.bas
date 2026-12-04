' Project: fb-linter integer identity tests
' File: test_integer_identity_formal_modes.bas
' Purpose: Verify selected scalar and variadic parameter contracts.
' Responsibilities: Explicit ByVal, explicit ByRef and accepted default modes.
' This file intentionally does NOT execute fixture calls or infer passing modes.
#lang "fb"
Sub ExplicitValue(ByVal Destination As Integer)
    Destination = 99
End Sub
Sub ExplicitReference(ByRef Destination As Integer)
    Destination = 99
End Sub
Sub DefaultValue(Destination As Integer)
    Destination = 99
End Sub
Sub VariadicValue Cdecl(ByVal CountValue As Integer, ...)
    Print CountValue
End Sub
Dim StoredNumber As Integer = 17
ExplicitValue StoredNumber + 0 ' EXPECT-IDENTITY@28
DefaultValue StoredNumber + 0 ' EXPECT-IDENTITY@27
ExplicitReference StoredNumber + 0
VariadicValue 1, StoredNumber + 0 ' EXPECT-IDENTITY@31
' end of test_integer_identity_formal_modes.bas
