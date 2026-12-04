' Project: fb-linter regression fixtures
' File: test_semantic_schema27.bas
' Purpose: Exercise declarations, macros, conditionals and procedure flow.
' Responsibilities: Supply valid compiler observations for reader mutation tests.
' This file intentionally does NOT implement semantic validation.
#Lang "fb"
#Define TWICE(value) ((value) + (value))
#If Defined(TWICE)
Declare Function Combine(ByVal unused_value As Integer, ByVal value As Integer) As Integer
Function Combine(ByVal unused_value As Integer, ByVal value As Integer) As Integer
    Dim result As Integer = TWICE(value)
    If result > 4 Then result = result - 1
    Return result
End Function
Dim answer As Integer = Combine(1, 3)
Print SizeOf(Any Ptr), Len(answer), 2 * SizeOf(Any Ptr)
#EndIf
Dim text As String = "value"
Dim descriptor As Any Ptr = VarPtr(text)
Dim buffer As ZString Ptr = StrPtr(text)
Dim address As String Ptr = @text
Dim scalar As Integer Ptr = New Integer
Dim vector As Integer Ptr = New Integer[3]
Delete scalar
Delete[] vector
Sub ReviewSequenceTail(ByRef value As String)
    If Mid(value, 1, 2) = WStr("AB") Then Print value
End Sub
' end of test_semantic_schema27.bas
