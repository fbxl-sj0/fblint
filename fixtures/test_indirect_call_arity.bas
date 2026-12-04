' Project: fb-linter regression fixtures
' File: test_indirect_call_arity.bas
' Purpose: Exercise incompatible procedure-pointer call arity flow.
' Responsibilities: Cast provenance, overwrites, joins, guards and defaults.
' This file intentionally does NOT execute its incompatible indirect calls.

#Lang "fb"

Type ZeroCallback As Function() As Integer
Type TwoCallback As Function(ByVal LeftValue As Integer, _
    ByVal RightValue As Integer) As Integer
Type OptionalOneCallback As Function(ByVal Value As Integer = 7) As Integer
Type ZeroAction As Sub()

Private Function ReturnsZero() As Integer
    Return 0
End Function

Private Function NeedsOne(ByVal Value As Integer) As Integer
    Return Value
End Function

Private Function NeedsTwo(ByVal LeftValue As Integer, _
    ByVal RightValue As Integer) As Integer
    Return LeftValue + RightValue
End Function

Private Function OptionalTwo(ByVal LeftValue As Integer = 1, _
    ByVal RightValue As Integer = 2) As Integer
    Return LeftValue + RightValue
End Function

Private Sub NeedsOneAction(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub DirectArityCases()
    Dim BadFunction As ZeroCallback = CPtr(ZeroCallback, @NeedsTwo)
    Dim GoodFunction As TwoCallback = @NeedsTwo
    Dim DefaultedCaller As OptionalOneCallback = _
        CPtr(OptionalOneCallback, @NeedsOne)
    Dim OptionalTarget As ZeroCallback = CPtr(ZeroCallback, @OptionalTwo)
    Dim BadAction As ZeroAction = CPtr(ZeroAction, @NeedsOneAction)

    Print BadFunction() ' EXPECT: FBL-PTR-040 arity
    Print GoodFunction(1, 2)
    Print DefaultedCaller()
    Print OptionalTarget() ' EXPECT: FBL-PTR-040 arity
    BadAction() ' EXPECT: FBL-PTR-040 arity
End Sub

Private Sub OverwriteCases()
    Dim BecomesSafe As ZeroCallback = CPtr(ZeroCallback, @NeedsTwo)
    BecomesSafe = @ReturnsZero
    Print BecomesSafe()

    Dim BecomesBad As ZeroCallback = @ReturnsZero
    BecomesBad = CPtr(ZeroCallback, @NeedsTwo)
    Print BecomesBad() ' EXPECT: FBL-PTR-040 arity
End Sub

Private Sub BranchCases(ByVal ChooseBad As Integer)
    Dim Joined As ZeroCallback = @ReturnsZero
    If ChooseBad Then Joined = CPtr(ZeroCallback, @NeedsTwo)
    Print Joined() ' EXPECT: FBL-PTR-040 arity

    Dim DeadAssignment As ZeroCallback = @ReturnsZero
    If 0 Then DeadAssignment = CPtr(ZeroCallback, @NeedsTwo)
    Print DeadAssignment()

    Dim GuardedBad As ZeroCallback = CPtr(ZeroCallback, @NeedsTwo)
    If GuardedBad = 0 Then Print GuardedBad()
    If GuardedBad <> 0 Then Print GuardedBad() ' EXPECT: FBL-PTR-040 arity
End Sub

Private Sub ConditionalCases(ByVal ChooseBad As Integer)
    Dim ConditionalTarget As ZeroCallback = IIf(ChooseBad, _
        CPtr(ZeroCallback, @NeedsTwo), @ReturnsZero)
    Print ConditionalTarget() ' EXPECT: FBL-PTR-040 arity

    Dim SafeTarget As ZeroCallback = IIf(ChooseBad, _
        @ReturnsZero, @ReturnsZero)
    Print SafeTarget()
End Sub

Private Sub CombinedNullAndArity(ByVal ChooseNull As Integer)
    Dim Target As ZeroCallback = CPtr(ZeroCallback, @NeedsTwo)
    If ChooseNull Then Target = 0
    Print Target() ' EXPECT: FBL-PTR-040 null-or-arity
End Sub

Private Sub OpaqueAlias(ByVal SourceTarget As ZeroCallback)
    Dim Target As ZeroCallback = CPtr(ZeroCallback, @NeedsTwo)
    Target = SourceTarget
    Print Target()
End Sub

Private Sub LoopBackedge()
    Dim Target As ZeroCallback = @ReturnsZero
    Dim Iteration As Integer
    Do
        Print Target() ' EXPECT: FBL-PTR-040 arity
        Target = CPtr(ZeroCallback, @NeedsTwo)
        Iteration += 1
    Loop While Iteration < 2
End Sub

' These procedures are compile-only. The incompatible calls must never run.
If Command(0) = "__fb_linter_never_execute__" Then
    DirectArityCases
    OverwriteCases
    BranchCases 0
    ConditionalCases 0
    CombinedNullAndArity 0
    OpaqueAlias @ReturnsZero
    LoopBackedge
End If

' end of test_indirect_call_arity.bas
