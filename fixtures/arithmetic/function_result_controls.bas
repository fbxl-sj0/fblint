' Project: fb-linter numeric rule qualification
' File: function_result_controls.bas
' Purpose: Check function-result subtraction matching and refusal boundaries.
' Responsibilities: Compare selected unsigned and signed result branches.
' This file intentionally does NOT execute its declarations.
Function Reversed(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Function = B - A
    Else
        Function = 0
    End If
End Function
Function Correct(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Function = A - B
    Else
        Function = 0
    End If
End Function
Function SignedResult(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    If A > B Then
        Function = B - A
    Else
        Function = 0
    End If
End Function
Function AdditionalWrite(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Print A
        Function = B - A
    Else
        Function = 0
    End If
End Function
' end of function_result_controls.bas
