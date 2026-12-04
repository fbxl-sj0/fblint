' Project: fb-linter SELECT policy regressions
' File: mixed_selects.bas
' Purpose: Compare an eligible pair while excluding unrelated single-arm groups.
' Responsibilities: Preserve a positive body equivalence and candidate-key counts.
' This file intentionally does NOT execute the subject procedure.
#Lang "fb"

Sub MixedSelects(ByVal Value As Integer, ByRef Total As Integer)
    Select Case Value
    Case 1
        Total += 1
    End Select
    Select Case Value
    Case 2
        Total += 2
    End Select
    Select Case Value
    Case 3
        Total += 5
    Case 4 ' SAME: Case
        Total += 5
    End Select
End Sub

' end of mixed_selects.bas
