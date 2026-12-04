' Project: fb-linter integer absolute-value inputs
' File: fb_linter_integer_abs_inputs.bi
' Purpose: Prove manual signed magnitudes using actual compiler promotion domains.
' Responsibilities: Stable inputs, builtin negation, result widths and range advice.
' This file intentionally does NOT evaluate negation or Abs at a signed minimum.
#Ifndef FB_LINTER_INTEGER_ABS_INPUTS_BI
#Define FB_LINTER_INTEGER_ABS_INPUTS_BI

Private Function FloatingIntegerAbsType(ByRef Fact As SemanticExpressionFact, ByRef NumericType As ConversionNumericType) As Integer
    If SemanticExpressionLive(Fact) = 0 OrElse Fact.HasStorageBytes = 0 Then Return 0
    If NumericSemanticType(Fact.Dtype, Fact.SubtypeId, NumericType, Fact.ModuleOrdinal, -1) = 0 Then Return 0
    Return (NumericType.IsFloating = 0 AndAlso NumericType.IsSigned AndAlso _
        NumericType.IsBoolean = 0 AndAlso Fact.StorageBytes = NumericType.BitWidth \ 8)
End Function

Private Function FloatingIntegerAbsComparison(ByRef Operation As SemanticExpressionOperation, ByRef Subject As SemanticExpressionFact, _
    ByRef FailureText As String) As Integer
    If Operation.HasSelectedOperands = 0 Then
        FailureText = "integer absolute-value comparison selection is unavailable": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "integer absolute-value comparison selection disagrees": Return 0
    End If
    If SemanticExpressionSameType(Operation.SelectedLeft, Operation.SelectedRight) = 0 Then Return 0
    ' Integer-to-float comparison preserves sign and zero for these primitive
    ' widths. An unsigned comparison instead reinterprets negative integers.
    If FloatingAccuracyFloat(Operation.SelectedLeft) Then Return -1
    Dim As ConversionNumericType SourceType, SelectedType
    If FloatingIntegerAbsType(Subject, SourceType) = 0 OrElse _
       FloatingIntegerAbsType(Operation.SelectedLeft, SelectedType) = 0 Then Return 0
    Return (SelectedType.BitWidth >= SourceType.BitWidth)
End Function

Private Function FloatingIntegerAbsChoice(ByRef Subject As SemanticExpressionFact, ByVal NegativeOnTrue As Integer, _
    ByRef TrueFact As SemanticExpressionFact, ByRef FalseFact As SemanticExpressionFact, ByRef Domain As SemanticExpressionFact, _
    ByRef Keys As FloatingAccuracyContext, ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal StatementChoice As Integer) As Integer
    Dim As ConversionNumericType InputType, NegationType, DomainType
    If FloatingIntegerAbsType(Subject, InputType) = 0 Then Return 0
    Dim As Integer NegatedArm
    For Arm As Integer = 1 To 2
        Dim As SemanticExpressionFact ArmFact = IIf(Arm = 1, TrueFact, FalseFact), Original
        Dim As SemanticExpressionOperation UnaryOperation
        If FloatingAccuracyOriginal(ArmFact, Keys, Original, WorkLeft) = 0 Then Return 0
        If SemanticExpressionGetOperation(Original, UnaryOperation) AndAlso UnaryOperation.Family = "unary" AndAlso _
           UnaryOperation.OperatorText = "negate" AndAlso _
           (Schema27Value(Original.RowIndex, 11) = "builtin" OrElse Original.ClassId = 16) Then
            If NegatedArm OrElse FloatingAccuracyEqual(Subject, UnaryOperation.OriginalLeft, Keys, WorkLeft) = 0 OrElse _
               FloatingIntegerAbsType(UnaryOperation.Result, NegationType) = 0 OrElse _
               NegationType.BitWidth < InputType.BitWidth Then Return 0
            NegatedArm = Arm
        ElseIf FloatingAccuracyEqual(Subject, Original, Keys, WorkLeft) = 0 Then
            Return 0
        End If
    Next Arm
    If NegatedArm = 0 Then Return 0
    If StatementChoice = 0 Then
        ' IIf has a real common result domain. IF statements instead retain
        ' their separate destination conversions, after each original RHS.
        If FloatingIntegerAbsType(Domain, DomainType) = 0 OrElse DomainType.BitWidth <> NegationType.BitWidth Then Return 0
    End If
    Dim As Integer PositiveMagnitude = ((NegativeOnTrue AndAlso NegatedArm = 1) OrElse (NegativeOnTrue = 0 AndAlso NegatedArm = 2))
    ' Promotion makes every value of a narrower signed input representable.
    ' A same-width domain still needs an explicit signed-minimum contract.
    If NegationType.BitWidth > InputType.BitWidth Then
        Return IIf(PositiveMagnitude, FLOAT_ACCURACY_PROMOTED_ABS, FLOAT_ACCURACY_PROMOTED_NEGATIVE_ABS)
    End If
    Return IIf(PositiveMagnitude, FLOAT_ACCURACY_INTEGER_ABS, FLOAT_ACCURACY_INTEGER_NEGATIVE_ABS)
End Function

#EndIf
' end of fb_linter_integer_abs_inputs.bi
