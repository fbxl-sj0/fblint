' Project: fb-linter native integer comparison policies
' File: fb_linter_unit_comparisons.bi
' Purpose: Review inclusive comparisons containing a proven safe unit adjustment.
' Responsibilities: Original operations, selected conversions and checked bounds.
' This file intentionally does NOT assume integer overflow is harmless, discard
' evaluation, simplify overloaded operations or automatically rewrite source.
#Ifndef FB_LINTER_UNIT_COMPARISONS_BI
#Define FB_LINTER_UNIT_COMPARISONS_BI
#Include Once "fb_linter_semantic_integral_domains.bi"
#Include Once "fb_linter_integral_comparisons.bi"

Const UNIT_COMPARISON_WORK_LIMIT As LongInt = 32000000
Const UNIT_COMPARISON_SITE_LIMIT As LongInt = 100000
' Bound the local cast stack independently of the model's total expression size.
Const UNIT_COMPARISON_CAST_LIMIT As Integer = 64

' -------------------------------------------------------------------------
' Native value domains and checked mathematical unit steps
' -------------------------------------------------------------------------

Private Function UnitComparisonShift(ByRef Value As IntegralBound, ByVal Increment As Integer, _
    ByRef Result As IntegralBound) As Integer
    Result = Value
    If (Increment > 0 AndAlso Value.Negative = 0) OrElse (Increment < 0 AndAlso Value.Negative) Then
        If Value.Magnitude = INTEGRAL_BOUND_MAX Then Return 0
        Result.Magnitude += 1
    ElseIf Value.Magnitude > 0 Then
        Result.Magnitude -= 1
        If Result.Magnitude = 0 Then Result.Negative = 0
    Else
        Result.Magnitude = 1: Result.Negative = -1
    End If
    Return -1
End Function

Private Function UnitComparisonDomain(ByRef Fact As SemanticExpressionFact, ByRef Domain As IntegralDomain, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = Fact, Casts(0 To UNIT_COMPARISON_CAST_LIMIT - 1)
    Dim As Integer Count
    Do
        Dim As SemanticExpressionFact Ungrouped
        If SemanticIntegralUngroup(Current, Ungrouped, WorkLeft, FailureText) = 0 Then Return 0
        Current = Ungrouped
        If Current.OperatorRow = 0 OrElse Schema27Value(Current.OperatorRow, 2) <> "cast" Then Exit Do
        If Count >= UNIT_COMPARISON_CAST_LIMIT Then FailureText = "unit comparison cast budget exceeded": Return 0
        Casts(Count) = Current: Count += 1
        Dim As SemanticExpressionFact Child
        If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
           Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "unit comparison cast input is unavailable": Return 0
        End If
        Current = Child
    Loop
    If SemanticIntegralDomain(Current, Domain, FailureText) = 0 Then Return 0
    For Slot As Integer = Count - 1 To 0 Step -1
        If SemanticValueSpendWork(WorkLeft, "unit comparison cast budget exceeded", FailureText) = 0 Then Return 0
        Dim As IntegralDomain Converted
        If Domain.Count = 0 Then
            ' A primitive integer cast still bounds its output when its input
            ' is floating or otherwise outside the integer-domain contract.
            If SemanticIntegralDomain(Casts(Slot), Converted, FailureText) = 0 Then Return 0
        Else
            If SemanticIntegralCoerce(Domain, Casts(Slot), Converted, FailureText) = 0 Then Return 0
        End If
        Domain = Converted
    Next Slot
    Return -1
End Function

Private Function UnitComparisonOne(ByRef Fact As SemanticExpressionFact, ByVal Negative As Integer, _
    States() As UByte, ByRef Epoch As ULongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticIntegralValueIs(Fact, IIf(Negative, "-1", "1")) = 0 Then Return 0
    Dim As Integer Pure
    If SemanticConstantPure(Fact, States(), Epoch, Pure, WorkLeft, FailureText) = 0 Then Return 0
    Return Pure
End Function

Private Function UnitComparisonAdjustment(ByRef Fact As SemanticExpressionFact, ByVal Increment As Integer, _
    ByRef Operation As SemanticExpressionOperation, ByRef BaseFact As SemanticExpressionFact, _
    ByRef SelectedBase As SemanticExpressionFact, States() As UByte, ByRef Epoch As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original
    If SemanticIntegralUngroup(Fact, Original, WorkLeft, FailureText) = 0 Then Return 0
    If Original.OperatorRow = 0 OrElse Schema27Value(Original.OperatorRow, 2) <> "binary" Then Return 0
    If SemanticExpressionGetOperation(Original, Operation) = 0 Then FailureText = "unit comparison operation is missing": Return 0
    If SemanticNumericBuiltinResult(Operation) = 0 OrElse SemanticNumericOperandsCovered(Operation) = 0 Then Return 0
    If Operation.OperatorText <> "add" AndAlso Operation.OperatorText <> "subtract" Then Return 0
    If SemanticExpressionIsInteger(Operation.OriginalLeft) = 0 OrElse SemanticExpressionIsInteger(Operation.OriginalRight) = 0 OrElse _
       Operation.OriginalLeft.Primitive = "boolean" OrElse Operation.OriginalRight.Primitive = "boolean" Then Return 0
    If Operation.HasSelectedOperands = 0 Then FailureText = "unit comparison selected arithmetic operands are missing": Return 0
    Dim As Integer BaseLeft = -1, Matched
    If Increment > 0 AndAlso Operation.OperatorText = "add" Then
        Matched = UnitComparisonOne(Operation.OriginalRight, 0, States(), Epoch, WorkLeft, FailureText)
        If Matched = 0 AndAlso Len(FailureText) = 0 Then
            Matched = UnitComparisonOne(Operation.OriginalLeft, 0, States(), Epoch, WorkLeft, FailureText): BaseLeft = 0
        End If
    ElseIf Increment < 0 AndAlso Operation.OperatorText = "subtract" Then
        Matched = UnitComparisonOne(Operation.OriginalRight, 0, States(), Epoch, WorkLeft, FailureText)
    ElseIf Increment < 0 AndAlso Operation.OperatorText = "add" Then
        Matched = UnitComparisonOne(Operation.OriginalLeft, -1, States(), Epoch, WorkLeft, FailureText): BaseLeft = 0
        If Matched = 0 AndAlso Len(FailureText) = 0 Then
            Matched = UnitComparisonOne(Operation.OriginalRight, -1, States(), Epoch, WorkLeft, FailureText): BaseLeft = -1
        End If
    End If
    If Matched = 0 OrElse Len(FailureText) Then Return 0
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "unit comparison selected arithmetic values disagree": Return 0
    End If
    If BaseLeft Then
        BaseFact = Operation.OriginalLeft: SelectedBase = Operation.SelectedLeft
    Else
        BaseFact = Operation.OriginalRight: SelectedBase = Operation.SelectedRight
    End If
    Dim As SemanticExpressionFact SelectedUnit = Operation.SelectedRight
    Dim As SemanticExpressionFact OriginalUnit = Operation.OriginalRight
    If BaseLeft = 0 Then SelectedUnit = Operation.SelectedLeft
    If BaseLeft = 0 Then OriginalUnit = Operation.OriginalLeft
    Dim As IntegralDomain OriginalUnitDomain, ConvertedUnitDomain
    If SemanticIntegralDomain(OriginalUnit, OriginalUnitDomain, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalUnitDomain, SelectedUnit, ConvertedUnitDomain, FailureText) = 0 Then Return 0
    If ConvertedUnitDomain.Count = 0 Then Return 0
    ' In unsigned addition, source -1 can become the unsigned maximum. That
    ' spelling relies on wrapping, not a non-wrapping decrement operation.
    Dim As String ExpectedUnit = IIf(Operation.OperatorText = "add" AndAlso Increment < 0, "-1", "1")
    If SemanticIntegralValueIs(SelectedUnit, ExpectedUnit) = 0 Then Return 0
    Return -1
End Function

Private Function UnitComparisonProved(ByRef Comparison As SemanticExpressionOperation, ByVal Side As Integer, _
    States() As UByte, ByRef Epoch As ULongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Adjusted = Comparison.OriginalLeft
    If Side Then Adjusted = Comparison.OriginalRight
    Dim As Integer Increment = IIf(Comparison.OperatorText = "less-or-equal", 1, -1)
    If Side Then Increment = -Increment
    Dim As SemanticExpressionOperation Arithmetic
    Dim As SemanticExpressionFact BaseFact, SelectedBase
    If UnitComparisonAdjustment(Adjusted, Increment, Arithmetic, BaseFact, SelectedBase, _
        States(), Epoch, WorkLeft, FailureText) = 0 Then Return 0
    Dim As IntegralDomain OriginalDomain, BaseDomain, ArithmeticType, ComparisonType
    If UnitComparisonDomain(BaseFact, OriginalDomain, WorkLeft, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalDomain, SelectedBase, BaseDomain, FailureText) = 0 OrElse _
       SemanticIntegralDomain(Arithmetic.Result, ArithmeticType, FailureText, 0) = 0 OrElse _
       SemanticIntegralDomain(Comparison.SelectedLeft, ComparisonType, FailureText, 0) = 0 Then Return 0
    If BaseDomain.Count = 0 OrElse ArithmeticType.Count = 0 OrElse ComparisonType.Count = 0 Then Return 0
    If SemanticExpressionSameType(Arithmetic.SelectedLeft, Arithmetic.SelectedRight) = 0 OrElse _
       SemanticExpressionSameType(SelectedBase, Arithmetic.Result) = 0 OrElse _
       SemanticExpressionSameType(Comparison.SelectedLeft, Comparison.SelectedRight) = 0 Then Return 0
    Dim As IntegralDomain Shifted = BaseDomain
    For Slot As Integer = 0 To BaseDomain.Count - 1
        If UnitComparisonShift(BaseDomain.Intervals(Slot).Lower, Increment, Shifted.Intervals(Slot).Lower) = 0 OrElse _
           UnitComparisonShift(BaseDomain.Intervals(Slot).Upper, Increment, Shifted.Intervals(Slot).Upper) = 0 Then Return 0
        ' Both the base and adjusted values must survive the comparison cast
        ' unchanged mathematically. Signed/unsigned wrap is not order preserving.
        If IntegralBoundCompare(Shifted.Intervals(Slot).Lower, ArithmeticType.Intervals(0).Lower) < 0 OrElse _
           IntegralBoundCompare(Shifted.Intervals(Slot).Upper, ArithmeticType.Intervals(0).Upper) > 0 OrElse _
           IntegralBoundCompare(BaseDomain.Intervals(Slot).Lower, ComparisonType.Intervals(0).Lower) < 0 OrElse _
           IntegralBoundCompare(BaseDomain.Intervals(Slot).Upper, ComparisonType.Intervals(0).Upper) > 0 OrElse _
           IntegralBoundCompare(Shifted.Intervals(Slot).Lower, ComparisonType.Intervals(0).Lower) < 0 OrElse _
           IntegralBoundCompare(Shifted.Intervals(Slot).Upper, ComparisonType.Intervals(0).Upper) > 0 Then Return 0
    Next Slot
    If Arithmetic.Result.ClassId = 16 Then
        Dim As IntegralDomain Known
        If SemanticIntegralDomain(Arithmetic.Result, Known, FailureText) = 0 Then Return 0
        If Shifted.Count <> 1 OrElse IntegralBoundCompare(Shifted.Intervals(0).Lower, Shifted.Intervals(0).Upper) <> 0 OrElse _
           IntegralBoundCompare(Shifted.Intervals(0).Lower, Known.Intervals(0).Lower) <> 0 Then
            FailureText = "unit comparison folded arithmetic disagrees with its inputs": Return 0
        End If
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Verified source publication for the selected native context
' -------------------------------------------------------------------------

Sub RunUnitComparisonChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NUM-051"
    ' Initialize reporting state before validation helpers can leave via error paths.
    Dim As LongInt RowIndex = 0
    Dim As Integer Count = 0
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: unit comparisons require complete native expression facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 4) = {"typed-source-expressions", "parsed-expression-origins", _
        "selected-numeric-operands", "lowered-ast", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: unit comparison native coverage is unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = UNIT_COMPARISON_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As UByte States()
    Dim As ULongInt Epoch
    If SemanticConstantContextInit(States(), Epoch, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "unit comparison expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String OperatorText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso (OperatorText = "less-or-equal" OrElse OperatorText = "greater-or-equal") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Comparison
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Comparison) = 0 Then FailureText = "unit comparison inputs are missing": Exit Do
            If SemanticNumericBuiltinResult(Comparison) AndAlso SemanticNumericOperandsCovered(Comparison) Then
                If SemanticExpressionIsInteger(Comparison.OriginalLeft) AndAlso SemanticExpressionIsInteger(Comparison.OriginalRight) AndAlso _
                   Comparison.OriginalLeft.Primitive <> "boolean" AndAlso Comparison.OriginalRight.Primitive <> "boolean" Then
                    If Comparison.HasSelectedOperands = 0 Then FailureText = "unit comparison selected operands are missing": Exit Do
                    If SemanticNumericSelectionConsistent(Comparison.OriginalLeft, Comparison.SelectedLeft) = 0 OrElse _
                       SemanticNumericSelectionConsistent(Comparison.OriginalRight, Comparison.SelectedRight) = 0 Then
                        FailureText = "unit comparison selected comparison values disagree": Exit Do
                    End If
                    Dim As Integer Proved = UnitComparisonProved(Comparison, 0, States(), Epoch, WorkLeft, FailureText)
                    If Proved = 0 AndAlso Len(FailureText) = 0 Then Proved = UnitComparisonProved(Comparison, 1, States(), Epoch, WorkLeft, FailureText)
                    If Proved Then
                        If Count >= UNIT_COMPARISON_SITE_LIMIT Then FailureText = "unit comparison site limit exceeded": Exit Do
                        If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        Dim As SemanticExpressionOrigin Origin
                        Dim As String AnchorText = ""
                        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then FailureText = "unit comparison origin is missing": Exit Do
                        If UnusedRoundingLocation(Origin.LocationRow, Pending(Count), AnchorText, SourceBytes(), Files(), _
                            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        If Origin.Generated = 0 AndAlso AnchorText <> IntegralComparisonPhysicalOperator(OperatorText) Then
                            FailureText = "unit comparison physical operator disagrees": Exit Do
                        End If
                        Count += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This inclusive integer comparison has a proven non-wrapping unit adjustment. A strict comparison can express the same relation if selected conversions and operand evaluation are preserved. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To Count - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: unit comparison publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To Count - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "num", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_unit_comparisons.bi
