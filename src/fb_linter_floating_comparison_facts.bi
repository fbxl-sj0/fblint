' Project: fb-linter native floating comparison policy
' File: fb_linter_floating_comparison_facts.bi
' Purpose: Identify built-in floating EQ/NE from actual compiler operands.
' Responsibilities: Constant classes, comparison owners and separate review policies.
' This file intentionally does NOT choose a tolerance or rewrite operand evaluation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOATING_COMPARISON_FACTS_BI
#Define FB_LINTER_FLOATING_COMPARISON_FACTS_BI
#Include Once "fb_linter_semantic_native_comparisons.bi"

Const FLOATING_COMPARISON_ORDINARY As Integer = 1
Const FLOATING_COMPARISON_REVIEW As Integer = 2
Const FLOATING_COMPARISON_WRAPPER_LIMIT As Integer = 128

' -------------------------------------------------------------------------
' Native convention exceptions, not source-name approximations
' -------------------------------------------------------------------------

Function FloatingComparisonOwnerException(ByRef Parent As SemanticExpressionFact, _
    ByRef IsException As Integer, ByRef FailureText As String) As Integer
    IsException = 0
    If SemanticExpressionLive(Parent) = 0 OrElse Parent.StatementRow = 0 Then
        FailureText = "floating comparison statement owner is unavailable": Return 0
    End If
    Dim As String OwnerId = Schema27Value(Parent.StatementRow, 4)
    Dim As LongInt OwnerRow = Schema27Find("S", OwnerId)
    If OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 3 OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> Parent.ModuleOrdinal Then
        FailureText = "floating comparison procedure owner is unavailable": Return 0
    End If
    Dim As String OwnerName = UCase(Schema27Value(OwnerRow, 2))
    IsException = (OwnerName = "EQ" OrElse OwnerName = "NE" OrElse OwnerName = "IS_NAN" OrElse _
        Left(OwnerName, 3) = "EQ_" OrElse Right(OwnerName, 3) = "_EQ")
    Return -1
End Function

Function FloatingComparisonSignResult(ByRef Value As SemanticExpressionFact, ByRef IsSign As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    IsSign = 0
    If SemanticExpressionLive(Value) = 0 Then FailureText = "floating sign expression is stale": Return 0
    Dim As SemanticExpressionFact Current = Value
    For Depth As Integer = 0 To FLOATING_COMPARISON_WRAPPER_LIMIT
        If SemanticValueSpendWork(WorkLeft, "floating sign query budget exceeded", FailureText) = 0 Then Return 0
        If Current.OperatorRow = 0 Then Return -1
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) = 0 Then
            FailureText = "floating sign operands are unavailable": Return 0
        End If
        Dim As String BindingText = Schema27Value(Current.RowIndex, 11)
        If BindingText <> "builtin" AndAlso Current.ClassId <> 16 Then Return -1
        If Operation.Family = "intrinsic-unary" AndAlso Operation.OperatorText = "sign" Then
            ' SGN has backend-selected result types. Direct floating SGN has
            ' the signum convention; integral -1/0/1 results stay exact through
            ' these checked conversions. A user function named SGN is not this
            ' native intrinsic receipt.
            IsSign = -1: Return -1
        End If
        Dim As Integer Follow
        Select Case Operation.Family
        Case "group": Follow = -1
        Case "unary"
            Follow = (Operation.OperatorText = "negate" OrElse Operation.OperatorText = "unary-plus")
        Case "cast"
            Dim As Integer SignedValue
            Follow = (Current.Primitive = "single" OrElse Current.Primitive = "double")
            If Follow = 0 AndAlso SemanticIntegralSigned(Current, SignedValue) Then Follow = SignedValue
        End Select
        If Follow = 0 Then Return -1
        If Depth = FLOATING_COMPARISON_WRAPPER_LIMIT Then FailureText = "floating sign wrapper limit exceeded": Return 0
        If SemanticExpressionLive(Operation.OriginalLeft) = 0 OrElse _
           Operation.OriginalLeft.Identity >= Current.Identity OrElse _
           Operation.OriginalLeft.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "floating sign wrapper ownership is invalid": Return 0
        End If
        Current = Operation.OriginalLeft
    Next Depth
    FailureText = "floating sign traversal is incomplete"
    Return 0
End Function

' -------------------------------------------------------------------------
' Primitive snapshots and lowered enum/UDT operand views
' -------------------------------------------------------------------------

Function FloatingComparisonConstantSelection(ByRef Original As SemanticExpressionFact, _
    ByRef Selected As SemanticScalarView, ByRef FailureText As String) As Integer
    If Original.ClassId <> 16 OrElse SemanticScalarFloating(Selected) = 0 Then Return -1
    Dim As Integer SelectedClass
    If Selected.ClassId <> 16 OrElse SemanticScalarFloatingClass(Selected, SelectedClass, FailureText) = 0 Then
        FailureText = "floating selected constant payload is unavailable": Return 0
    End If
    If Original.Primitive = "single" OrElse Original.Primitive = "double" Then
        ' A built-in comparison widens Single to Double when necessary; it
        ' does not narrow a floating operand. C already stores the widened
        ' binary64 image of the original Single, including signed zero.
        If Original.ValueKind <> "float64-bits" OrElse UCase(Original.ValueText) <> UCase(Selected.ValueText) Then
            FailureText = "floating comparison changed an original floating constant": Return 0
        End If
    Else
        ' Every primitive integral value fits in the finite range of Single
        ' and Double. Rounding can change precision, but cannot turn nonzero
        ' into zero or infinity. This is a class check, not a numeric evaluator.
        If Original.ValueKind <> "signed" AndAlso Original.ValueKind <> "unsigned" Then
            FailureText = "floating comparison original integral payload is invalid": Return 0
        End If
        Dim As Integer ExpectedClass = IIf(Original.ValueText = "0", SEMANTIC_FLOAT_ZERO, SEMANTIC_FLOAT_FINITE)
        If SelectedClass <> ExpectedClass Then
            FailureText = "floating comparison integral conversion changed its value class": Return 0
        End If
    End If
    Return -1
End Function

Function FloatingComparisonOperands(ByRef Operation As SemanticExpressionOperation, _
    ByRef Index As SemanticNativeComparisonIndex, ByRef LeftValue As SemanticScalarView, _
    ByRef RightValue As SemanticScalarView, ByRef Found As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Found = 0
    If SemanticNumericOperandsCovered(Operation) Then
        If SemanticExpressionHasCapability(Operation.Result, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
            FailureText = "floating comparisons require selected numeric operands": Return 0
        End If
        If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
           SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
            FailureText = "floating selected constants disagree with their originals": Return 0
        End If
        If SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.SelectedLeft.Identity, LeftValue, FailureText) = 0 OrElse _
           SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.SelectedRight.Identity, RightValue, FailureText) = 0 Then Return 0
        If FloatingComparisonConstantSelection(Operation.OriginalLeft, LeftValue, FailureText) = 0 OrElse _
           FloatingComparisonConstantSelection(Operation.OriginalRight, RightValue, FailureText) = 0 Then Return 0
        Found = -1: Return -1
    End If
    If SemanticNativeComparisonOperands(Index, Operation.Result, LeftValue, RightValue, Found, WorkLeft, FailureText) = 0 Then Return 0
    If Found Then Return -1
    ' Folding removes the lowered BOP entirely. A CONST result with an original
    ' enum CONST and a primitive floating CONST still records a built-in numeric
    ' comparison. These original scalar payloads suffice for this advisory and
    ' its zero/infinity exceptions; they are not fabricated selected snapshots.
    If Operation.Result.ClassId <> 16 OrElse Operation.OriginalLeft.ClassId <> 16 OrElse _
       Operation.OriginalRight.ClassId <> 16 Then Return -1
    Dim As Integer LeftEnum = (Operation.OriginalLeft.Primitive = "enum" AndAlso Operation.OriginalLeft.PointerDepth = 0)
    Dim As Integer RightEnum = (Operation.OriginalRight.Primitive = "enum" AndAlso Operation.OriginalRight.PointerDepth = 0)
    If LeftEnum = 0 AndAlso RightEnum = 0 Then Return -1
    If SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.OriginalLeft.Identity, LeftValue, FailureText) = 0 OrElse _
       SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.OriginalRight.Identity, RightValue, FailureText) = 0 Then Return 0
    If (LeftEnum AndAlso SemanticScalarFloating(RightValue)) OrElse (RightEnum AndAlso SemanticScalarFloating(LeftValue)) Then Found = 2
    Return -1
End Function

Function FloatingComparisonFacts(ByVal RowIndex As LongInt, ByRef Index As SemanticNativeComparisonIndex, _
    ByRef MessageMask As Integer, ByRef HasNaN As Integer, ByRef Parent As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact EmptyFact
    Dim As SemanticExpressionOperation Operation
    Dim As SemanticScalarView LeftValue, RightValue
    Dim As Integer Found, LeftFloat, RightFloat, LeftClass, RightClass
    Dim As Integer OwnerException, LeftSign, RightSign, OriginalFloat
    Dim As String OperatorText
    MessageMask = 0: HasNaN = 0: Parent = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "floating comparison query budget exceeded", FailureText) = 0 Then Return 0
    If SemanticNativeComparisonsLive(Index) = 0 Then FailureText = "floating comparison index is stale": Return 0
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "floating comparison operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "binary" Then Return -1
    OperatorText = Schema27Value(RowIndex, 3)
    If OperatorText <> "equal" AndAlso OperatorText <> "not-equal" Then Return -1
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Parent) = 0 OrElse _
       SemanticExpressionGetOperation(Parent, Operation) = 0 Then
        FailureText = "floating comparison original operands are unavailable": GoTo FloatingComparisonFailed
    End If
    If SemanticNumericBuiltinResult(Operation) = 0 Then Return -1
    If FloatingComparisonOperands(Operation, Index, LeftValue, RightValue, Found, WorkLeft, FailureText) = 0 Then GoTo FloatingComparisonFailed
    If Found = 0 Then
        ' Unknown numeric selection is not proof that an implicit conversion
        ' produced an integral comparison. Refuse missing floating coverage.
        If (Operation.OriginalLeft.PointerDepth = 0 AndAlso Operation.OriginalLeft.SubtypeId = 0 AndAlso _
            (Operation.OriginalLeft.Primitive = "single" OrElse Operation.OriginalLeft.Primitive = "double")) OrElse _
           (Operation.OriginalRight.PointerDepth = 0 AndAlso Operation.OriginalRight.SubtypeId = 0 AndAlso _
            (Operation.OriginalRight.Primitive = "single" OrElse Operation.OriginalRight.Primitive = "double")) Then
            FailureText = "floating comparison implicit operands are unavailable": GoTo FloatingComparisonFailed
        End If
        Return -1
    End If
    LeftFloat = SemanticScalarFloating(LeftValue): RightFloat = SemanticScalarFloating(RightValue)
    If SemanticNumericOperandsCovered(Operation) Then
        OriginalFloat = (Operation.OriginalLeft.Primitive = "single" OrElse Operation.OriginalLeft.Primitive = "double" OrElse _
            Operation.OriginalRight.Primitive = "single" OrElse Operation.OriginalRight.Primitive = "double")
        If (OriginalFloat <> 0) <> ((LeftFloat Or RightFloat) <> 0) Then
            FailureText = "floating comparison selection changed its numeric category": GoTo FloatingComparisonFailed
        End If
    End If
    If LeftFloat = 0 AndAlso RightFloat = 0 Then Return -1
    If Found <> 2 AndAlso (LeftFloat = 0 OrElse RightFloat = 0 OrElse _
       (LeftValue.Dtype And &h1ff) <> (RightValue.Dtype And &h1ff) OrElse LeftValue.StorageBytes <> RightValue.StorageBytes) Then
        FailureText = "floating comparison selected types disagree": GoTo FloatingComparisonFailed
    End If
    If LeftFloat Then
        If SemanticScalarFloatingClass(LeftValue, LeftClass, FailureText) = 0 Then GoTo FloatingComparisonFailed
    ElseIf LeftValue.ValueKind = "signed" AndAlso LeftValue.ValueText = "0" Then
        LeftClass = SEMANTIC_FLOAT_ZERO
    End If
    If RightFloat Then
        If SemanticScalarFloatingClass(RightValue, RightClass, FailureText) = 0 Then GoTo FloatingComparisonFailed
    ElseIf RightValue.ValueKind = "signed" AndAlso RightValue.ValueText = "0" Then
        RightClass = SEMANTIC_FLOAT_ZERO
    End If
    HasNaN = (LeftClass = SEMANTIC_FLOAT_NAN OrElse RightClass = SEMANTIC_FLOAT_NAN)
    ' The broader review rule deliberately has no zero/infinity or naming
    ' exception. It must not quietly inherit the ordinary rule's conventions.
    MessageMask = FLOATING_COMPARISON_REVIEW
    If LeftClass = SEMANTIC_FLOAT_ZERO OrElse RightClass = SEMANTIC_FLOAT_ZERO OrElse _
       LeftClass = SEMANTIC_FLOAT_INFINITY OrElse RightClass = SEMANTIC_FLOAT_INFINITY Then Return -1
    If FloatingComparisonOwnerException(Parent, OwnerException, FailureText) = 0 Then GoTo FloatingComparisonFailed
    If OwnerException Then Return -1
    If FloatingComparisonSignResult(Operation.OriginalLeft, LeftSign, WorkLeft, FailureText) = 0 OrElse _
       FloatingComparisonSignResult(Operation.OriginalRight, RightSign, WorkLeft, FailureText) = 0 Then GoTo FloatingComparisonFailed
    If LeftSign AndAlso RightSign Then Return -1
    MessageMask Or= FLOATING_COMPARISON_ORDINARY
    Return -1
FloatingComparisonFailed:
    MessageMask = 0: HasNaN = 0: Parent = EmptyFact
    Return 0
End Function

#EndIf
' end of fb_linter_floating_comparison_facts.bi
