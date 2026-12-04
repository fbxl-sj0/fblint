' Project: fblint branch comparison qualification
' File: default-arguments.bas
' Purpose: Compare branch findings when calls use optional defaults.
' This fixture does not test all runtime procedures.

#Lang "fb"

Function PickValue(ByVal value As Integer, ByVal extra As Integer = 2) As Integer
    Return value + extra
End Function

Sub CheckDefaults(ByVal chooseArm As Integer, ByVal sourceText As String)
    If chooseArm Then
        Print PickValue(4)
    Else
        Print PickValue(4)
    End If

    If chooseArm Then
        Print InStr(sourceText, "x")
    Else
        Print InStr(sourceText, "x")
    End If
End Sub

' end of default-arguments.bas
