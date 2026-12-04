' Project: fblint branch comparison qualification
' File: default-byref.bas
' Purpose: Compare omitted BYREF defaults in equivalent branches.
' This fixture does not qualify other parameter forms.

#Lang "fb"
Function ReadValue(ByRef value As Integer = 2) As Integer
    Return value
End Function
Sub CheckDefaults(ByVal chooseArm As Integer)
    If chooseArm Then
        Print ReadValue()
    Else
        Print ReadValue()
    End If
End Sub
' end of default-byref.bas
