' Project: fb-linter late initialization fixtures
' File: late_init.bas
' Purpose: Mark initialization that has a native declaration initializer form.
' Responsibilities: First use, scopes, branch coverage and primitive values.
' This file intentionally does NOT execute subjects or apply source rewrites.
#lang "fb"
Function DirectValue(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    ResultValue = Seed + 5
    Return ResultValue
End Function
Function InterveningWork(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    Dim OtherValue As Integer = Seed * 2
    ResultValue = OtherValue + 3
    Return ResultValue
End Function
Function ConditionalValue(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If FlagValue Then
        ResultValue = 7
    Else
        ResultValue = 9
    End If
    Return ResultValue
End Function
Function ChainedValue(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If FlagValue < 0 Then
        ResultValue = 7
    ElseIf FlagValue = 0 Then
        ResultValue = 9
    Else
        ResultValue = 11
    End If
    Return ResultValue
End Function
Function PointerValue(ByRef Seed As Integer) As Integer Ptr
    Dim ResultValue As Integer Ptr ' LATE: ResultValue
    ResultValue = @Seed
    Return ResultValue
End Function
Function StringValue(ByVal Seed As String) As String
    Dim ResultValue As String ' LATE: ResultValue
    ResultValue = Seed + "!"
    Return ResultValue
End Function
Function AlreadyInitialized(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer = 0
    ResultValue = Seed
    Return ResultValue
End Function
Function ReadsZero(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    ResultValue = ResultValue + Seed
    Return ResultValue
End Function
Function PartialBranch(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer
    If FlagValue Then ResultValue = 5
    Return ResultValue
End Function
Function EscapedValue(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    Dim AddressValue As Integer Ptr = @ResultValue
    ResultValue = Seed
    Return *AddressValue
End Function
' end of late_init.bas
