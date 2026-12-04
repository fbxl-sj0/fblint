' Project: fb-linter numeric rule qualification
' File: signed_controls.bas
' Purpose: Distinguish unsigned underflow from signed promotions.
' Responsibilities: Check return, result assignment, IIf and harmless cases.
' This file intentionally does NOT run the tested functions.
Function WrappedReturn(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    If A > B Then ' EXPECT
        Return B - A
    Else
        Return 0
    End If
End Function
Function WrappedAssign(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    If A > B Then ' EXPECT
        Function = B - A
    Else
        Function = 0
    End If
End Function
Function WrappedIIf(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    Return IIf(A > B, B - A, 0) ' EXPECT
End Function
Function PromotedBytes(ByVal A As UByte, ByVal B As UByte) As LongInt
    If A > B Then
        Return B - A
    Else
        Return 0
    End If
End Function
Function CorrectUnsigned(ByVal A As ULongInt, ByVal B As ULongInt) As LongInt
    If A > B Then
        Return A - B
    Else
        Return 0
    End If
End Function
Function NativeSigned(ByVal A As LongInt, ByVal B As LongInt) As LongInt
    If A > B Then
        Return B - A
    Else
        Return 0
    End If
End Function
' end of signed_controls.bas
