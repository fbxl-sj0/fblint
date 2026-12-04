' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_param_mode_unsafe.bas
'
' Purpose:
'
'     Verify that the compiler-backed API rule finds omitted parameter
'     passing modes without inferring them from source spelling.
'
' Responsibilities:
'
'     - cover scalar, String, and UDT parameters reported by FBC warning 15
'     - keep explicit modes and descriptor arrays out of the findings
'
' This file intentionally does NOT contain:
'
'     - source-only guesses about dialect-dependent parameter defaults
'
#Lang "fb"

Type ParamModeFixtureType
    value As Integer
End Type

Sub ImplicitScalarMode(value As Integer) ' EXPECT: FBL-API-002
    Print value
End Sub

Sub ImplicitStringMode(value As String) ' EXPECT: FBL-API-002
    Print value
End Sub

Sub ImplicitUdtMode(value As ParamModeFixtureType) ' EXPECT: FBL-API-002
    Print value.value
End Sub

Sub ExplicitModes(ByVal value As Integer, ByRef text As String)
    Print value, text
End Sub

Sub DescriptorArray(values() As Integer)
    Print "descriptor array"
End Sub

' end of test_implicit_param_mode_unsafe.bas
