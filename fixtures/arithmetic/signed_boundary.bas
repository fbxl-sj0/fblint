' Project: fb-linter arithmetic qualification
' File: signed_boundary.bas
' Purpose: Show selected unsigned subtraction and signed conversion.
' Responsibilities: Exercise small and wide negative differences.
' This file intentionally does NOT depend on linter diagnostics.
Function Difference(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    If A > B Then
        Return B - A
    Else
        Return 0
    End If
End Function
Assert(Difference(9, 4) = -5)
Assert(Difference(&HFFFFFFFFFFFFFFFFULL, 0) = 1)
Print "SIGNED_UNSIGNED_INTERMEDIATE_PASS"
' end of signed_boundary.bas
