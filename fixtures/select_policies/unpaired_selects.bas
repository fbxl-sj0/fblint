' Project: fb-linter SELECT policy regressions
' File: unpaired_selects.bas
' Purpose: Keep unrelated single-arm SELECTs out of body-key construction.
' Responsibilities: Exercise distinct valid groups without a comparison partner.
' This file intentionally does NOT execute the subject procedure.
#Lang "fb"

Sub UnpairedSelects(ByVal Value As Integer, ByRef Total As Integer)
    Select Case Value
    Case 1
        Total += 1
    End Select
    Select Case Value
    Case 2
        For StepValue As Integer = 1 To 3
            Total += StepValue
        Next StepValue
    End Select
End Sub

' end of unpaired_selects.bas
