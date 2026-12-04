' Project: fb-linter receiver policy fixtures
' File: exported.bas
' Purpose: Separate a public method from a native exported interface.
' Responsibilities: Original EXPORT facts and independent receiver checks.
' This file intentionally does NOT change binary interfaces.

#Lang "fb"
Type ExportPolicy
    StateValue As Long
    Declare Function Ordinary(ByVal InputValue As Long) As Long
    Declare Function WireMethod(ByVal InputValue As Long) As Long
End Type
Function ExportPolicy.Ordinary(ByVal InputValue As Long) As Long ' EXPECT: Ordinary
    Return InputValue + 1
End Function
Function ExportPolicy.WireMethod(ByVal InputValue As Long) As Long Export ' EXPORTED: WireMethod
    Return InputValue + 2
End Function

' end of exported.bas
