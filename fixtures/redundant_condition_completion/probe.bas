' Project: fb-linter redundant branch qualification
' File: probe.bas
' Purpose: Exercise integer truth facts beyond immediate bare Boolean retests.
' Responsibilities: Logical operands, intervening statements and mutation controls.
' This file intentionally does NOT execute its fixture procedures.
#Lang "fb"
Function SideEffect() As Boolean
    Return True
End Function
Sub ChangeValue(ByRef value As Integer)
    value = 0
End Sub
Sub ReadValue(ByVal value As Integer)
End Sub
Sub StablePaths(ByVal value As Integer, ByVal other As Boolean)
    Dim result As Integer
    If value Then
        result += 1
        If value Then result += 1 ' expected redundant
        If other AndAlso value Then result += 1 ' expected redundant
        If value OrElse SideEffect() Then result += 1 ' expected redundant
        If SideEffect() OrElse value Then result += 1 ' expected redundant
        If other Then
            If value Then result += 1 ' expected redundant
        Else
            If value Then result += 1 ' expected redundant
        End If
        ReadValue(value)
        If value Then result += 1 ' expected redundant
        value = 0
    End If
    If value AndAlso other Then
        If value Then result += 1 ' expected redundant
    End If
    If other AndAlso value Then
        If value AndAlso other Then result += 1 ' expected redundant
    End If
End Sub
Sub BooleanPaths(ByVal value As Boolean, ByVal other As Boolean)
    Dim result As Integer
    If value Then
        If value Then result += 1 ' expected redundant
    End If
    If value And other Then
        If value Or other Then result += 1 ' expected redundant
    End If
End Sub
Sub ChangedBefore(ByVal value As Integer)
    Dim result As Integer
    If value Then
        value = 0
        If value Then result += 1
    End If
End Sub
Sub ChangedLaterInLoop(ByVal value As Integer, ByVal again As Boolean)
    Dim result As Integer
    If value Then
        Do
            If value Then result += 1
            value = 0
        Loop While again
    End If
End Sub
Sub AddressEscaped(ByVal value As Integer)
    Dim aliasValue As Integer Ptr = @value, result As Integer
    If value Then
        If value Then result += 1
    End If
End Sub
Sub ByRefEscaped(ByVal value As Integer)
    Dim result As Integer
    If value Then
        ChangeValue(value)
        If value Then result += 1
    End If
End Sub
Sub NoTrueFact(ByVal value As Integer, ByVal other As Boolean)
    Dim result As Integer
    If value OrElse other Then
        If value Then result += 1
    End If
    If value Then
        result += 1
    Else
        If value Then result += 1
    End If
End Sub
Sub BypassedGuard(ByVal value As Integer)
    Dim result As Integer
    GoTo insideGuard
    If value Then
insideGuard:
        If value Then result += 1
    End If
End Sub
' end of probe.bas
