' Project: fb-linter unnecessary numeric selection
' File: fb_linter_unnecessary_minmax.bi
' Purpose: Prove redundant comparisons in selected C minimum/maximum calls.
' Responsibilities: Exact floating ABI, finite values, ranges and staged advice.
' This file intentionally does NOT infer user Min/Max contracts or rewrite effects.
#Ifndef FB_LINTER_UNNECESSARY_MINMAX_BI
#Define FB_LINTER_UNNECESSARY_MINMAX_BI

Const UNNECESSARY_MINMAX_WORK_LIMIT As LongInt = 32000000
Const UNNECESSARY_MINMAX_SITE_LIMIT As LongInt = 4096

Type UnnecessaryMinmaxRange
    Minimum As Double
    Maximum As Double
    Known As Integer
    IsConstant As Integer
    NegativeZero As Integer
    CanDiscard As Integer
End Type

Private Function UnnecessaryMinmaxFloatType(ByVal RowIndex As LongInt, ByVal FloatWidth As Integer) As Integer
    Return (Schema27Number(RowIndex, 5) = 0 AndAlso Schema27Number(RowIndex, 6) = 0 AndAlso _
        Schema27Number(RowIndex, 9) * 8 = FloatWidth AndAlso _
        Schema27Value(RowIndex, 4) = IIf(FloatWidth = 32, "single", "double"))
End Function

Private Function UnnecessaryMinmaxSignature(ByVal ProcedureId As LongInt, ByVal FloatWidth As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", IdentityText)
    If ProcedureRow = 0 Then FailureText = "min/max selected signature is unavailable": Return 0
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 4) <> 2 OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", IdentityText, "value")
    If TypeRow = 0 Then FailureText = "min/max native result type is unavailable": Return 0
    If UnnecessaryMinmaxFloatType(TypeRow, FloatWidth) = 0 Then Return 0
    For Ordinal As Integer = 0 To 1
        Dim As LongInt FormalRow = Schema27Find("G", IdentityText, LTrim(Str(Ordinal)))
        If FormalRow = 0 Then FailureText = "min/max formal is unavailable": Return 0
        If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
        TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
        If TypeRow = 0 Then FailureText = "min/max native formal type is unavailable": Return 0
        If UnnecessaryMinmaxFloatType(TypeRow, FloatWidth) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function UnnecessaryMinmaxBodies(KnownBodies() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "min/max body identity work limit exceeded": Return 0
        Dim As String SymbolText = Schema27Value(BodyRow, 1)
        Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
        Dim As Integer Api
        Select Case Schema27Value(SymbolRow, 15)
        Case "fmin": Api = 1
        Case "fmax": Api = 2
        Case "fminf": Api = 3
        Case "fmaxf": Api = 4
        End Select
        If Api Then
            Dim As LongInt SignatureRow = Schema27Find("F", SymbolText)
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "procedure-linkage"), 4)
            If SignatureRow = 0 OrElse Len(LinkageText) = 0 Then FailureText = "min/max source body linkage is unavailable": Return 0
            Dim As String ConventionText = Schema27Value(SignatureRow, 3)
            Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(BodyRow).ModuleOrdinal))), 2)
            If (LinkageText = "c" OrElse LinkageText = "basic") AndAlso _
               (ConventionText = "cdecl" OrElse (ConventionText = "stdcall" AndAlso TargetText = "win64")) Then KnownBodies(Api) = 1
        End If
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Return -1
End Function

Private Function UnnecessaryMinmaxPower(ByVal Exponent As Integer) As Double
    ' Every required endpoint is an exact binary power between 2^0 and 2^64.
    ' Construct IEEE binary64 directly instead of overflowing an integer shift.
    Dim As ConversionFloat64 Value
    Value.Bits = CULngInt(Exponent + 1023) Shl 52
    Return Value.Value
End Function

Private Function UnnecessaryMinmaxArgument(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByVal FloatWidth As Integer, ByRef Domain As UnnecessaryMinmaxRange, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    ' Selected ARG/formal identity supplies the actual C input, including a
    ' declaration's default. An omitted default need not have a source E row.
    If SemanticCallSelectedArgument(Calls, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt Slot = Calls.Nodes(ArgumentSlot).LeftSlot
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As ConversionNumericType SelectedType
    If NumericSemanticType(Schema27Number(RowIndex, 8), Schema27Number(RowIndex, 10), SelectedType, ModuleOrdinal) = 0 OrElse _
       SelectedType.IsFloating = 0 OrElse SelectedType.BitWidth <> FloatWidth Then
        FailureText = "min/max selected floating input disagrees with its C formal": Return 0
    End If
    If Schema27Number(RowIndex, 4) = 16 Then
        Dim As LongInt ValueRow = Schema27Find("C", "node", Schema27Value(RowIndex, 1))
        Dim As ConversionFloat64 Value
        If Schema27Value(ValueRow, 3) <> "float64-bits" OrElse _
           ConversionFloatBits(Schema27Value(ValueRow, 4), Value.Bits) = 0 Then
            FailureText = "min/max selected floating constant is unavailable": Return 0
        End If
        ' NaNs and infinities need a different contract. Do not execute host
        ' comparisons on signaling NaNs or erase their floating environment.
        If (Value.Bits And &H7FF0000000000000ULL) = &H7FF0000000000000ULL Then Return -1
        Domain.Known = -1: Domain.IsConstant = -1: Domain.CanDiscard = -1
        Domain.Minimum = Value.Value: Domain.Maximum = Value.Value
        Domain.NegativeZero = (Value.Bits = &H8000000000000000ULL)
        Return -1
    End If
    Dim As Integer Precision = IIf(FloatWidth = 32, 24, 53)
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "min/max conversion work limit exceeded": Return 0
        RowIndex = Calls.Nodes(Slot).RowIndex
        If Schema27Number(RowIndex, 4) <> 5 Then Return -1
        Slot = Calls.Nodes(Slot).LeftSlot
        If Slot < 1 OrElse Slot > Calls.NodeCount Then FailureText = "min/max conversion input is unavailable": Return 0
        RowIndex = Calls.Nodes(Slot).RowIndex
        Dim As ConversionNumericType InputType
        If NumericSemanticType(Schema27Number(RowIndex, 8), Schema27Number(RowIndex, 10), _
           InputType, ModuleOrdinal, 0, -1) = 0 Then Return -1
        If InputType.IsFloating Then
            ' An earlier Single conversion can already have rounded a wide
            ' integer before a later Double argument receives its value.
            If InputType.BitWidth = 32 Then Precision = 24
            Continue For
        End If
        Domain.Known = -1
        If InputType.IsBoolean Then
            Domain.Minimum = -1: Domain.Maximum = 0
        Else
            Dim As Integer ValueBits = InputType.BitWidth - Abs(InputType.IsSigned <> 0)
            Domain.Minimum = 0
            If InputType.IsSigned Then Domain.Minimum = -UnnecessaryMinmaxPower(ValueBits)
            Domain.Maximum = UnnecessaryMinmaxPower(ValueBits)
            ' When every endpoint is exact in the weakest selected floating
            ' domain, retain the exact integer maximum. Otherwise the next
            ' binary power encloses every directed-rounding conversion.
            If ValueBits <= Precision Then Domain.Maximum -= 1
        End If
        If Schema27Number(RowIndex, 4) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt OffsetRow = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "byte-offset")
            If OffsetRow = 0 Then FailureText = "min/max integer storage offset is unavailable": Return 0
            Dim As Integer ExactConversion = InputType.IsBoolean
            If InputType.IsBoolean = 0 Then ExactConversion = (InputType.BitWidth - Abs(InputType.IsSigned <> 0) <= Precision)
            ' An inexact floating conversion may set exception flags even when
            ' the comparison always selects the constant. Keep that evaluation.
            If ExactConversion AndAlso Schema27Number(OffsetRow, 4) = 0 Then _
                Domain.CanDiscard = BooleanPredicateStableSymbol(Schema27Number(RowIndex, 9))
        End If
        Return -1
    Next Depth
    FailureText = "min/max conversion depth limit exceeded": Return 0
End Function

Private Function UnnecessaryMinmaxChoice(ByRef LeftRange As UnnecessaryMinmaxRange, _
    ByRef RightRange As UnnecessaryMinmaxRange, ByVal IsMaximum As Integer) As Integer
    If LeftRange.Known = 0 OrElse RightRange.Known = 0 Then Return 0
    ' C permits implementation differences when opposite signed zeros tie.
    ' Integral-to-floating inputs have positive zero, but a literal may not.
    If LeftRange.NegativeZero AndAlso RightRange.Minimum <= 0 AndAlso RightRange.Maximum >= 0 Then Return 0
    If RightRange.NegativeZero AndAlso LeftRange.Minimum <= 0 AndAlso LeftRange.Maximum >= 0 Then Return 0
    Dim As Integer Choice
    If IsMaximum Then
        If LeftRange.Minimum >= RightRange.Maximum Then Choice = 1
        If RightRange.Minimum >= LeftRange.Maximum Then Choice = 2
    Else
        If LeftRange.Maximum <= RightRange.Minimum Then Choice = 1
        If RightRange.Maximum <= LeftRange.Minimum Then Choice = 2
    End If
    If Choice = 1 AndAlso RightRange.CanDiscard = 0 Then Return 0
    If Choice = 2 AndAlso LeftRange.CanDiscard = 0 Then Return 0
    Return Choice
End Function

Sub RunUnnecessaryMinmaxChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NUM-057"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then RecordAnalysisFailure "fb-linter: min/max needs an accepted model for " + RootPath: Exit Sub
    Dim As String Required(0 To 3) = {"lowered-ast", "selected-call-argument-inputs", "procedure-linkage", "formal-passing-modes"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: min/max needs " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = UNNECESSARY_MINMAX_WORK_LIMIT
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As UByte KnownBodies(0 To 4)
    If UnnecessaryMinmaxBodies(KnownBodies(), WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As FormalSpanFinding Sites(0 To UNNECESSARY_MINMAX_SITE_LIMIT - 1)
    Dim As String Messages(0 To UNNECESSARY_MINMAX_SITE_LIMIT - 1)
    Dim As LongInt SiteCount
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "min/max call work limit exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As Integer FloatWidth, IsMaximum, Api
        Select Case AliasText
        Case "fmin": FloatWidth = 64: Api = 1
        Case "fmax": FloatWidth = 64: IsMaximum = -1: Api = 2
        Case "fminf": FloatWidth = 32: Api = 3
        Case "fmaxf": FloatWidth = 32: IsMaximum = -1: Api = 4
        Case Else: Continue For
        End Select
        ' Different FB prototype IDs can resolve to the same native alias.
        ' Any source body under that alias defeats a standard CRT assumption.
        If KnownBodies(Api) Then Continue For
        If UnnecessaryMinmaxSignature(Schema27Number(CallRow, 9), FloatWidth, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As UnnecessaryMinmaxRange LeftRange, RightRange
        If UnnecessaryMinmaxArgument(Calls, Slot, 0, FloatWidth, LeftRange, WorkLeft, FailureText) = 0 OrElse _
           UnnecessaryMinmaxArgument(Calls, Slot, 1, FloatWidth, RightRange, WorkLeft, FailureText) = 0 Then Exit For
        Dim As Integer Choice = UnnecessaryMinmaxChoice(LeftRange, RightRange, IsMaximum)
        If Choice = 0 Then Continue For
        If SiteCount >= UNNECESSARY_MINMAX_SITE_LIMIT Then FailureText = "min/max finding limit exceeded": Exit For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If NativeSecurityCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "min/max physical call site is unavailable": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Sites(SiteCount).Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        Sites(SiteCount).LineNumber = Schema27Number(LocationRow, 5): Sites(SiteCount).ColumnNumber = Schema27Number(LocationRow, 6) + 1
        Messages(SiteCount) = "ABI-verified C " + AliasText + " always selects its " + IIf(Choice = 1, "first", "second") + _
            " argument in the proved finite domain. Review the unnecessary comparison while preserving input evaluation, selected floating conversions and environment; no automatic rewrite."
        SiteCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index)) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: min/max publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index), "num", SEVERITY_INFO
    Next Index
End Sub

#EndIf
' end of fb_linter_unnecessary_minmax.bi
