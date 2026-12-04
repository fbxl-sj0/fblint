' Project: fb-linter regression fixtures
' File: test_indirect_call_semantics.bas
' Purpose: Exercise compiler-owned indirect procedure-pointer value flow.
' Responsibilities: Null, Any, guards, joins, loops and conservative controls.
' This file intentionally does NOT execute its unsafe procedures.

#Lang "fb"

Type IntegerCallback As Function(ByVal Value As Integer) As Integer
Type ActionCallback As Sub(ByVal Value As Integer)

Type CallbackHolder
    Action As ActionCallback
End Type

Private Function AddOne(ByVal Value As Integer) As Integer
    Return Value + 1
End Function

Private Function SubtractOne(ByVal Value As Integer) As Integer
    Return Value - 1
End Function

Private Sub Consume(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub BasicFunctionCalls()
    Dim DefaultCallback As IntegerCallback
    Dim AnyCallback As IntegerCallback = Any
    Dim NullCallback As IntegerCallback = 0
    Dim ValidCallback As IntegerCallback = @AddOne

    Print DefaultCallback(1) ' EXPECT: FBL-PTR-040 null
    Print AnyCallback(2) ' EXPECT: FBL-PTR-040 uninitialized
    Print NullCallback(3) ' EXPECT: FBL-PTR-040 null
    Print ValidCallback(4)

    NullCallback = @SubtractOne
    Print NullCallback(5)
End Sub

Private Sub BasicSubCalls()
    Dim DefaultAction As ActionCallback
    Dim AnyAction As ActionCallback = Any
    Dim NullAction As ActionCallback = 0
    Dim ValidAction As ActionCallback = @Consume

    DefaultAction(1) ' EXPECT: FBL-PTR-040 null
    AnyAction(2) ' EXPECT: FBL-PTR-040 uninitialized
    NullAction(3) ' EXPECT: FBL-PTR-040 null
    ValidAction(4)
End Sub

Private Sub UncheckedParameter(ByVal Action As ActionCallback)
    Action(1) ' EXPECT: FBL-PTR-040 null
End Sub

Private Sub CheckedReturn(ByVal Action As ActionCallback)
    If Action = 0 Then Return
    Action(2)
End Sub

Private Sub CheckedElse(ByVal Action As ActionCallback)
    If Action = 0 Then
        Print "missing"
    Else
        Action(3)
    End If
End Sub

Private Sub NullBranch(ByVal Action As ActionCallback)
    If Action = 0 Then Action(4) ' EXPECT: FBL-PTR-040 null
End Sub

Private Sub UninitializedGuard()
    Dim Action As ActionCallback = Any
    If Action <> 0 Then Action(5) ' EXPECT: FBL-PTR-040 uninitialized
End Sub

Private Sub BranchJoin(ByVal ChooseNull As Integer)
    Dim Action As ActionCallback = @Consume
    If ChooseNull Then Action = 0
    Action(6) ' EXPECT: FBL-PTR-040 null
End Sub

Private Sub MixedJoin(ByVal ChooseNull As Integer)
    Dim Action As ActionCallback = Any
    If ChooseNull Then Action = 0
    Action(61) ' EXPECT: FBL-PTR-040 null-or-uninitialized
End Sub

Private Sub ConstantFalseBranch()
    Dim Action As ActionCallback = @Consume
    If 0 Then Action = 0
    Action(62)
End Sub

Private Sub SafeBranchJoin(ByVal ChooseFirst As Integer)
    Dim Action As ActionCallback = @Consume
    If ChooseFirst Then
        Action = @Consume
    Else
        Action = @Consume
    End If
    Action(7)
End Sub

Private Sub ConditionalValue(ByVal ChooseNull As Integer)
    Dim Action As ActionCallback = IIf(ChooseNull, CPtr(ActionCallback, 0), @Consume)
    Action(71) ' EXPECT: FBL-PTR-040 null
End Sub

Private Sub SafeConditionalValue(ByVal ChooseFirst As Integer)
    Dim Action As ActionCallback = IIf(ChooseFirst, @Consume, @Consume)
    Action(72)
End Sub

Private Sub GuardedLoop(ByVal Action As ActionCallback)
    While Action <> 0
        Action(8)
        Action = 0
    Wend
End Sub

Private Sub LoopBackedge()
    Dim Action As ActionCallback = @Consume
    Dim Iteration As Integer
    Do
        Action(9) ' EXPECT: FBL-PTR-040 null
        Action = 0
        Iteration += 1
    Loop While Iteration < 2
End Sub

Private Sub OpaqueAlias(ByVal SourceAction As ActionCallback)
    Dim Action As ActionCallback = @Consume
    Action = SourceAction
    Action(10)
    If Action = 0 Then Action(11) ' EXPECT: FBL-PTR-040 null
End Sub

Private Sub UnsupportedAggregateTargets()
    Dim Holder As CallbackHolder
    Holder.Action(12)
End Sub

Private Sub UnsupportedStaticTarget()
    Static Action As ActionCallback
    Action(14)
End Sub

' These procedures are compile-only. The unsafe calls must never execute.
If Command(0) = "__fb_linter_never_execute__" Then
    BasicFunctionCalls
    BasicSubCalls
    UncheckedParameter @Consume
    CheckedReturn @Consume
    CheckedElse @Consume
    NullBranch @Consume
    UninitializedGuard
    BranchJoin 0
    MixedJoin 0
    ConstantFalseBranch
    SafeBranchJoin 0
    ConditionalValue 0
    SafeConditionalValue 0
    GuardedLoop @Consume
    LoopBackedge
    OpaqueAlias @Consume
    UnsupportedAggregateTargets
    UnsupportedStaticTarget
End If

' end of test_indirect_call_semantics.bas
