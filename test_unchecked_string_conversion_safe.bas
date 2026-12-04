' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unchecked_string_conversion_safe.bas
'
' Purpose:
'
'     Protect ordinary numeric casts, member calls, and non-code text from
'     unchecked string conversion findings.
'
' Responsibilities:
'
'     - cover numeric cast operands and member names matching Val functions
'     - confirm comments and string literals are ignored
'
' This file intentionally does NOT contain:
'
'     - unsafe global VAL-family calls
'     - production conversion policy
'

#Lang "fb"

Type ConversionProbe
    Value As Long
    Declare Function ValInt() As Long
End Type

Function ConversionProbe.ValInt() As Long
    Return Value
End Function

Sub ExerciseSafeConversions(ByRef Probe As ConversionProbe)
    Dim As Long SafeInteger = CInt(42)
    Dim As Double SafeDouble = CDbl(3.5)
    Dim As Long MemberResult = Probe . ValInt()
    Dim As String DocumentationText = "ValInt(inputText)"

    ' Val(inputText) is discussed here, not called.
    If SafeInteger + CInt(SafeDouble) + MemberResult + _
       Len(DocumentationText) = -1 Then End
End Sub

' end of test_unchecked_string_conversion_safe.bas
