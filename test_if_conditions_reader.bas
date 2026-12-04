' Project: fb-linter regression tests
' File: test_if_conditions_reader.bas
' Purpose: Exercise original IF conditions through the production native reader.
' Responsibilities: Complete indexing, grammar coverage and malformed artifacts.
' This file intentionally does NOT implement an alternate condition analyzer.

Dim As String IfModelPath = Command(1), IfMode = Command(2), IfTypes()
Dim As LongInt IfIds(), IfCount, IfExpected = ValLng(Command(3))
Dim As IfConditionInput IfInputs()
InitializeOptions
If FblintValidateSchema27Metadata(IfModelPath, IfTypes(), IfIds()) = 0 Then
    If IfMode = "reject-model" Then
        Print "Original IF reject-model passed"
        End 0
    End If
    Print "Original IF model rejected: "; Schema27Failure
    End 2
End If
If IfMode = "reject-model" Then
    Print "Original IF malformed model accepted"
    End 1
End If
If IndexIfConditionInputs(IfInputs(), IfCount) = 0 Then End 2
If IfCount <> IfExpected Then
    Print "Original IF unexpected count: "; IfCount
    End 1
End If
Print "Original IF "; IfMode; " passed; inputs="; IfCount
End 0
' end of test_if_conditions_reader.bas
