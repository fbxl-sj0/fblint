' Project: fb-linter late initialization boundaries
' File: late_init_boundaries.bas
' Purpose: Distinguish native value initialization from required staged work.
' Responsibilities: Lifetimes, aliases, complete paths and nested scope visibility.
' This file intentionally does NOT execute subjects or move declarations.
#lang "fb"
Type PlainPair
    FirstValue As Integer
    SecondValue As Integer
End Type
Type CleanupGuard
    Value As Integer
    Declare Destructor()
End Type
Destructor CleanupGuard()
End Destructor
Sub TouchValue(ByRef Value As Integer)
    Value += 1
End Sub
Function AnyValue(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer = Any ' LATE: ResultValue
    ResultValue = Seed
    Return ResultValue
End Function
Function InlineBranches(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If FlagValue Then ResultValue = 5 Else ResultValue = 9
    Return ResultValue
End Function
Function PlainAggregate(ByVal Seed As Integer) As PlainPair
    Dim ResultValue As PlainPair ' LATE: ResultValue
    ResultValue = Type<PlainPair>(Seed, Seed + 1)
    Return ResultValue
End Function
Function ConditionalAggregate(ByVal FlagValue As Integer) As PlainPair
    Dim ResultValue As PlainPair ' LATE: ResultValue
    If FlagValue Then
        ResultValue = Type<PlainPair>(1, 2)
    Else
        ResultValue = Type<PlainPair>(3, 4)
    End If
    Return ResultValue
End Function
Function FixedString(ByVal Seed As String) As String
    Dim ResultValue As String * 16 ' LATE: ResultValue
    ResultValue = Seed
    Return ResultValue
End Function
Function ScopedArms(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If FlagValue Then
        Scope
            ResultValue = 7
        End Scope
    Else
        Scope
            ResultValue = 9
        End Scope
    End If
    Return ResultValue
End Function
Function BranchReads(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer
    If FlagValue Then
        ResultValue = 7
    Else
        ResultValue = ResultValue + 1
    End If
    Return ResultValue
End Function
Function LaterConditionReads(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer
    If FlagValue Then
        ResultValue = 7
    ElseIf ResultValue = 0 Then
        ResultValue = 9
    Else
        ResultValue = 11
    End If
    Return ResultValue
End Function
Function InlinePartial(ByVal FlagValue As Integer) As Integer
    Dim ResultValue As Integer
    If FlagValue Then ResultValue = 7
    Return ResultValue
End Function
Function NestedScope(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    Scope
        ResultValue = Seed
    End Scope
    Return ResultValue
End Function
Function LoopWrite(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    For Counter As Integer = 1 To Seed
        ResultValue = Counter
    Next Counter
    Return ResultValue
End Function
Function SelectedValue(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    Select Case Seed
    Case 1
        ResultValue = 5
    Case Else
        ResultValue = 7
    End Select
    Return ResultValue
End Function
Function LaterEscape(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    ResultValue = Seed
    TouchValue(ResultValue)
    Return ResultValue
End Function
Function ManagedBarrier(ByVal Seed As String) As String
    Dim ResultValue As String
    Dim GuardValue As CleanupGuard
    ResultValue = Seed
    Return ResultValue
End Function
Function ScalarAcrossLifetime(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    Dim GuardValue As CleanupGuard
    ResultValue = Seed
    Return ResultValue
End Function
Function StaticStorage(ByVal Seed As Integer) As Integer
    Static ResultValue As Integer
    ResultValue = Seed
    Return ResultValue
End Function
Function OpaqueBody(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    Asm
        nop
    End Asm
    ResultValue = Seed
    Return ResultValue
End Function
#Define DECLARE_VALUE Dim ResultValue As Integer
Function GeneratedDeclaration(ByVal Seed As Integer) As Integer
    DECLARE_VALUE
    ResultValue = Seed
    Return ResultValue
End Function
#Define SET_VALUE(x,v) x = v
Function GeneratedAssignment(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    SET_VALUE(ResultValue, Seed)
    Return ResultValue
End Function
Function NestedLocal(ByVal Seed As Integer) As Integer
    Dim OutputValue As Integer = 0
    Scope
        Dim ResultValue As Integer ' LATE: ResultValue
        ResultValue = Seed
        OutputValue = ResultValue
    End Scope
    Return OutputValue
End Function
Function LoopLocal(ByVal Seed As Integer) As Integer
    Dim OutputValue As Integer = 0
    For Counter As Integer = 1 To 2
        Dim ResultValue As Integer ' LATE: ResultValue
        ResultValue = Seed + Counter
        OutputValue += ResultValue
    Next Counter
    Return OutputValue
End Function
Function ConstantBranches() As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If -1 Then
        ResultValue = 5
    Else
        ResultValue = 7
    End If
    Return ResultValue
End Function
Function MultipleNames(ByVal Seed As Integer) As Integer
    Dim As Integer FirstValue, SecondValue ' LATE: FirstValue|SecondValue
    FirstValue = Seed
    SecondValue = Seed + 1
    Return FirstValue + SecondValue
End Function
Function JumpBypass(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    If Seed = 0 Then Goto AfterWrite
    ResultValue = Seed
AfterWrite:
    Return ResultValue
End Function
Type MethodValue
    Value As Integer
    Declare Sub On()
    Declare Function ReadValue(ByVal Seed As Integer) As Integer
End Type
Sub MethodValue.On()
    This.Value += 1
End Sub
Function MethodValue.ReadValue(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    On()
    ResultValue = Seed
    Return ResultValue
End Function
Function MakeCondition(ByVal Seed As Integer) As CleanupGuard
    Return Type<CleanupGuard>(Seed)
End Function
Function TemporaryCondition(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer
    If MakeCondition(Seed).Value Then
        ResultValue = 7
    Else
        ResultValue = 9
    End If
    Return ResultValue
End Function
Function NumericFlag(ByVal Seed As Integer) As Integer
    Return Seed <> 0
End Function
Function NumericCondition(ByVal Seed As Integer) As Integer
    Dim ResultValue As Integer ' LATE: ResultValue
    If NumericFlag(Seed) Then
        ResultValue = 7
    Else
        ResultValue = 9
    End If
    Return ResultValue
End Function
' end of late_init_boundaries.bas
