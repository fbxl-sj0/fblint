' Project: fb-linter numeric rule qualification
' File: scope_controls.bas
' Purpose: Test scoped branch ownership for inverted subtraction.
' Responsibilities: Positive nested scopes and side-effect barriers.
' This file intentionally does NOT execute its declarations.
Function Nested(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then ' EXPECT
        Scope
            Scope
                Return B - A
            End Scope
        End Scope
    Else
        Scope
            Return 0
        End Scope
    End If
End Function
Function ExtraCall(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Scope
            Print A
            Return B - A
        End Scope
    Else
        Scope
            Return 0
        End Scope
    End If
End Function
Function ExtraDeclaration(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Scope
            Dim C As Long = 1
            Return B - A
        End Scope
    Else
        Scope
            Return 0
        End Scope
    End If
End Function
Function OtherArmExtra(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Scope
            Return B - A
        End Scope
    Else
        Scope
            Print B
            Return 0
        End Scope
    End If
End Function
Function LabelBeforeReturn(ByVal A As ULongInt, ByVal B As ULongInt) As ULongInt
    If A > B Then
        Scope
BeforeReturn:
            Return B - A
        End Scope
    Else
        Scope
            Return 0
        End Scope
    End If
End Function
' end of scope_controls.bas
