' Project: fb-linter documentation tests
' File: continuation.bas
' Purpose: Exercise native return documentation contracts.
' Responsibilities: One matching or contradictory contract.
' This file intentionally does NOT require external linkage.
#Lang "fb"

' @returns {String} text
Function DocResult( _
    ByVal count As Integer _
) As Integer
Return count
End Function
' end of continuation.bas
