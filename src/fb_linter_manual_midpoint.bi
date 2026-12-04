' Project: fb-linter manual midpoint policy
' File: fb_linter_manual_midpoint.bi
' Purpose: Review averaging formulas whose selected addition can overflow.
' Responsibilities: Literal scaling, exact numeric selections and atomic advice.
' This file intentionally does NOT invent a midpoint API or rewrite rounding.
#Ifndef FB_LINTER_MANUAL_MIDPOINT_BI
#Define FB_LINTER_MANUAL_MIDPOINT_BI
#Include Once "fb_linter_midpoint_ranges.bi"

Const MIDPOINT_WORK_LIMIT As LongInt = 64000000
Const MIDPOINT_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const MIDPOINT_FINDING_LIMIT As LongInt = 100000

Private Function MidpointLiteral(ByRef Fact As SemanticExpressionFact, ByVal Wanted As Double, _
    ByVal IntegerOnly As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Ungrouped
    If SemanticExpressionUngroup(Fact, Ungrouped, WorkLeft) = 0 Then Return 0
    If Ungrouped.OperatorRow > 0 Then Return 0
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionFindLiteral(Ungrouped, Literal, WorkLeft) = 0 OrElse Literal.TextComplete = 0 Then Return 0
    If Literal.Kind = "integer" Then
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        Return NumericSemanticInteger(Literal.Expression.RowIndex, Magnitude, NegativeValue) AndAlso NegativeValue = 0 AndAlso CDbl(Magnitude) = Wanted
    End If
    If IntegerOnly OrElse Literal.Kind <> "float" OrElse Literal.Expression.ValueKind <> "float64-bits" Then Return 0
    Dim As ConversionFloat64 Value
    Return ConversionFloatBits(Literal.Expression.ValueText, Value.Bits) AndAlso Value.Value = Wanted
End Function

Private Function MidpointAddition(ByRef Fact As SemanticExpressionFact, ByRef Operation As SemanticExpressionOperation, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Ungrouped
    If SemanticExpressionUngroup(Fact, Ungrouped, WorkLeft) = 0 Then Return 0
    If SemanticExpressionGetOperation(Ungrouped, Operation) = 0 Then Return 0
    Return Operation.Family = "binary" AndAlso Operation.OperatorText = "add"
End Function

Private Function MidpointMatches(ByRef Operation As SemanticExpressionOperation, ByRef Context As MidpointContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Operation.Family <> "binary" OrElse Schema27Value(Operation.Result.RowIndex, 11) = "overloaded" Then Return 0
    Dim As SemanticExpressionFact SumFact
    Dim As Integer UnsignedOnly
    Select Case Operation.OperatorText
    Case "divide", "integer-divide"
        If MidpointLiteral(Operation.OriginalRight, 2, 0, WorkLeft) = 0 Then Return 0
        SumFact = Operation.OriginalLeft
    Case "multiply"
        If MidpointLiteral(Operation.OriginalLeft, 0.5, 0, WorkLeft) Then
            SumFact = Operation.OriginalRight
        ElseIf MidpointLiteral(Operation.OriginalRight, 0.5, 0, WorkLeft) Then
            SumFact = Operation.OriginalLeft
        Else
            Return 0
        End If
    Case "shift-right"
        If MidpointLiteral(Operation.OriginalRight, 1, -1, WorkLeft) = 0 Then Return 0
        SumFact = Operation.OriginalLeft: UnsignedOnly = -1
    Case Else: Return 0
    End Select
    Dim As SemanticExpressionOperation Addition, Nested
    If MidpointAddition(SumFact, Addition, WorkLeft) = 0 Then Return 0
    If Schema27Value(Addition.Result.RowIndex, 11) = "overloaded" Then Return 0
    If MidpointAddition(Addition.OriginalLeft, Nested, WorkLeft) OrElse MidpointAddition(Addition.OriginalRight, Nested, WorkLeft) Then Return 0
    If MidpointLiteral(Addition.OriginalLeft, 1, -1, WorkLeft) OrElse MidpointLiteral(Addition.OriginalRight, 1, -1, WorkLeft) Then Return 0
    If Addition.HasSelectedOperands = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "manual midpoint selected numeric operands are incomplete": Return 0
    End If
    Dim As ConversionNumericType SumType, FirstType, SecondType
    If NumericSemanticExpressionType(Addition.Result.RowIndex, SumType) = 0 OrElse _
       NumericSemanticExpressionType(Addition.SelectedLeft.RowIndex, FirstType) = 0 OrElse _
       NumericSemanticExpressionType(Addition.SelectedRight.RowIndex, SecondType) = 0 Then Return 0
    If FirstType.IsFloating <> SecondType.IsFloating OrElse FirstType.IsSigned <> SecondType.IsSigned OrElse _
       FirstType.BitWidth <> SecondType.BitWidth Then Return 0
    If UnsignedOnly AndAlso (SumType.IsSigned OrElse SumType.IsFloating) Then Return 0
    Dim As SemanticExpressionOrigin FirstOrigin, SecondOrigin
    If SemanticExpressionGetOrigin(Operation.OriginalLeft, FirstOrigin, WorkLeft) = 0 OrElse _
       SemanticExpressionGetOrigin(Operation.OriginalRight, SecondOrigin, WorkLeft) = 0 Then
        FailureText = "manual midpoint operand origins are incomplete": Return 0
    End If
    ' Match the original checker: a macro producing a scaling operand or the
    ' sum is excluded, while macros wholly inside an addition operand remain.
    If FirstOrigin.Generated OrElse SecondOrigin.Generated Then Return 0
    Return MidpointSumCanOverflow(Addition, Context, WorkLeft, FailureText)
End Function

Sub RunManualMidpointChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NUM-055"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: manual midpoint requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"selected-numeric-operands", "parsed-numeric-literals", "parsed-expression-origins", _
            "parsed-macro-expressions", "macro-reference-origins"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: manual midpoint requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    If Schema27RowCount * 64 > MIDPOINT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: manual midpoint scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = MIDPOINT_WORK_LIMIT
    Dim As String FailureText
    Dim As MidpointContext Context
    ReDim Context.ConstantStates(0 To Schema27RowCount)
    Context.Epoch = Schema27Epoch
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount, RowIndex = Schema27First("EX")
    ReDim Pending(0 To 31)
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse SemanticExpressionGetOperation(Fact, Operation) = 0 Then
            FailureText = "manual midpoint expression inventory is incomplete": Exit Do
        End If
        If MidpointMatches(Operation, Context, WorkLeft, FailureText) Then
            Dim As SemanticExpressionOrigin Location
            If SemanticExpressionGetOrigin(Fact, Location, WorkLeft, -1) = 0 Then
                FailureText = "manual midpoint scaling operator has no physical origin": Exit Do
            End If
            If Location.Generated = 0 Then
                If PendingCount >= MIDPOINT_FINDING_LIMIT Then FailureText = "manual midpoint finding limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Location.LocationRow
                If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "manual midpoint work budget exceeded"
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "The selected addition in this averaging formula can overflow before division, multiplication or shift. Review an overflow-safe average while preserving operand evaluation, integer rounding and floating special values. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: manual midpoint publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "num"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_manual_midpoint.bi
