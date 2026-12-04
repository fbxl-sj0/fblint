''
'' Project: fb-linter dynamic-array bound analysis
'' File: fb_linter_vla_size_rules.bi
'' Purpose: Find executed ReDim operations with impossible or overflowing bounds.
'' Responsibilities: Runtime-call identity, exact integral flow and checked sizes.
'' This file intentionally does NOT parse source bounds, guess unknown values,
'' model allocation success, or rewrite array declarations.
''

#Ifndef FB_LINTER_VLA_SIZE_RULES_BI
#Define FB_LINTER_VLA_SIZE_RULES_BI
#Include Once "fb_linter_integral_value_flow.bi"

Const VLA_SIZE_RULE_ID As String = "FBL-ARR-014"
Const VLA_SIZE_CATEGORY As String = "arrays"
Const VLA_SIZE_FINDING_LIMIT As LongInt = 4096
Const VLA_SIZE_WORK_LIMIT As LongInt = 32 * SCHEMA27_ROW_LIMIT

Type VlaSizeFinding
    Site As FormalSpanFinding
    KindText As String
    Dimension As Integer
End Type

'' -------------------------------------------------------------------------
'' Exact compiler-selected ReDim runtime boundary
'' -------------------------------------------------------------------------

Private Function VlaSizeRuntimeKind(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "runtime" OrElse _
           .CallingConvention <> "cdecl" OrElse .ExplicitCount <> 6 Then Return 0
        Select Case .AliasText
        Case "fb_ArrayRedimEx", "fb_ArrayRedimObj": Return 1
        Case "fb_ArrayRedimPresvEx", "fb_ArrayRedimPresvObj": Return 2
        End Select
    End With
    Return 0
End Function

Private Function VlaSizeSignature(ByVal ProcedureId As LongInt, _
    FormalSymbols() As LongInt, ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    If ProcedureRow = 0 Then FailureText = "VLA-size runtime signature is missing": Return 0
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Value(ProcedureRow, 3) <> "cdecl" OrElse _
       Schema27Number(ProcedureRow, 4) <> 6 Then
        FailureText = "VLA-size runtime signature is inconsistent": Return 0
    End If
    ReDim FormalSymbols(0 To 5)
    For Ordinal As Integer = 0 To 5
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        If FormalRow = 0 Then FailureText = "VLA-size runtime formal is missing": Return 0
        FormalSymbols(Ordinal) = Schema27Number(FormalRow, 2)
        If FormalSymbols(Ordinal) < 1 OrElse FormalSymbols(Ordinal) > UBound(ContractSymbols) Then _
            FailureText = "VLA-size runtime formal identity is invalid": Return 0
        Dim As String ExpectedMode = IIf(Ordinal = 0, "bydesc", IIf(Ordinal = 5, "vararg", "byval"))
        If Schema27Value(FormalRow, 4) <> ExpectedMode Then _
            FailureText = "VLA-size runtime formal mode is inconsistent": Return 0
    Next Ordinal
    Return -1
End Function

Private Function VlaSizeExactWord(ByRef Calls As SemanticCallIndex, _
    ByRef Flow As IntegralValueFlow, ByVal CallSlot As LongInt, _
    ByVal ValueSlot As LongInt, ByRef Value As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IntegralFlowCallArgument(Calls, Flow, CallSlot, ValueSlot, Value, _
       WorkLeft, FailureText) = 0 Then Return 0
    If Value.Bits <> 8 AndAlso Value.Bits <> 16 AndAlso _
       Value.Bits <> 32 AndAlso Value.Bits <> 64 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Value.Bits)
    If (Value.OneBits Or Value.ZeroBits) <> Mask Then Value.Bits = 0
    Return -1
End Function

Private Function VlaSizeArguments(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal Dimensions As Integer, _
    FormalSymbols() As LongInt, Arguments() As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentCount = 5 + 2 * Dimensions
    ReDim Arguments(0 To ArgumentCount - 1)
    Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
    For Position As LongInt = 0 To ArgumentCount - 1
        If ArgumentSlot < 1 OrElse ArgumentSlot > Calls.NodeCount Then _
            FailureText = "VLA-size runtime argument chain is truncated": Return 0
        Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
        Dim As Integer FormalOrdinal
        If Position < 2 * Dimensions Then
            FormalOrdinal = 5
        Else
            '' The native ARG chain is reversed: dimension count, flags,
            '' element length and descriptor follow the bound pairs.
            FormalOrdinal = 4 - CInt(Position - 2 * Dimensions)
        End If
        If Schema27Number(ArgumentRow, 4) <> 22 OrElse _
           Schema27Number(ArgumentRow, 9) <> FormalSymbols(FormalOrdinal) OrElse _
           Schema27Property(Schema27Value(ArgumentRow, 1), "default-argument") <> "0" OrElse _
           Schema27Property(Schema27Value(ArgumentRow, 1), "passing-mode") <> "default" OrElse _
           Calls.Nodes(ArgumentSlot).LeftSlot = 0 Then
            FailureText = "VLA-size runtime argument contract is inconsistent": Return 0
        End If
        Arguments(Position) = ArgumentSlot
        ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
    Next Position
    If ArgumentSlot <> 0 Then FailureText = "VLA-size runtime argument chain has trailing inputs": Return 0
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Overflow-safe mathematical bound handling
'' -------------------------------------------------------------------------

Private Function VlaSizeBound(ByRef Value As SemanticKnownBits, _
    ByRef Bound As IntegralBound) As Integer
    Dim As IntegralBound EmptyBound
    Bound = EmptyBound
    If Value.Bits = 0 OrElse Value.SignedValue = 0 Then Return 0
    Bound = IntegralResidueBound(Value.OneBits, Value.Bits, -1)
    Return IntegralBoundValid(Bound)
End Function

Private Function VlaSizeDimensionCount(ByRef LowerBound As IntegralBound, _
    ByRef UpperBound As IntegralBound, ByRef ElementCount As ULongInt, _
    ByRef CountOverflow As Integer) As Integer
    ElementCount = 0: CountOverflow = 0
    If IntegralBoundCompare(LowerBound, UpperBound) > 0 Then Return 0
    If LowerBound.Negative AndAlso UpperBound.Negative Then
        ElementCount = LowerBound.Magnitude - UpperBound.Magnitude
    ElseIf LowerBound.Negative Then
        If LowerBound.Magnitude > INTEGRAL_BOUND_MAX - UpperBound.Magnitude Then _
            CountOverflow = -1: Return -1
        ElementCount = LowerBound.Magnitude + UpperBound.Magnitude
    Else
        ElementCount = UpperBound.Magnitude - LowerBound.Magnitude
    End If
    If ElementCount = INTEGRAL_BOUND_MAX Then CountOverflow = -1 Else ElementCount += 1ull
    Return -1
End Function

Private Function VlaSizeReachable(ByRef Flow As IntegralValueFlow, _
    ByVal RootIdentity As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticFlowGraphLive(Flow.Graph) = 0 Then _
        FailureText = "VLA-size flow snapshot is stale": Return 0
    For Slot As LongInt = 1 To Flow.Graph.NodeCount
        If SemanticValueSpendWork(WorkLeft, "VLA-size reachability budget exceeded", FailureText) = 0 Then Return 0
        If Flow.Graph.Nodes(Slot).RootIdentity = RootIdentity Then _
            Return IIf(Flow.Graph.Nodes(Slot).Reachable, 1, -1)
    Next Slot
    FailureText = "VLA-size call root is absent from control flow"
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Atomic model transaction and suppression-aware publication
'' -------------------------------------------------------------------------

Sub RunSemanticVlaSizeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(VLA_SIZE_RULE_ID, VLA_SIZE_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        RecordAnalysisFailure "fb-linter: VLA-size native facts are unavailable for " + RootPath: Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 2) = {"lowered-ast", _
            "selected-call-argument-inputs", "bound-expression-symbols"}
        For Requirement As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Requirement)) = 0 Then
                RecordAnalysisFailure "fb-linter: VLA-size analysis requires " + _
                    Required(Requirement) + " for " + RootPath
                Exit Sub
            End If
        Next Requirement
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = VLA_SIZE_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex FlowIndex
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(FlowIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    Dim As VlaSizeFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, CurrentPhase
    Dim As IntegralValueFlow Flow
    For CallSlot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "VLA-size call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 OrElse _
           Schema27Value(CallRow, 3) <> "root" OrElse _
           ContractNodes(Schema27Number(CallRow, 1)).CallKind <> "runtime" Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        If VlaSizeRuntimeKind(ProcedureId) = 0 Then Continue For
        Dim As LongInt FormalSymbols()
        If VlaSizeSignature(ProcedureId, FormalSymbols(), FailureText) = 0 Then Exit For
        If Len(FailureText) Then Exit For

        Dim As LongInt PhaseId = Schema27Number(Schema27Find("NP", _
            Schema27Value(CallRow, 1)), 2)
        If PhaseId <> CurrentPhase Then
            If IntegralFlowBuild(Calls, FlowIndex, PhaseId, Flow, _
               WorkLeft, FailureText) = 0 Then Exit For
            CurrentPhase = PhaseId
        End If
        If Flow.Graph.HasUnknown Then Continue For
        Dim As Integer Reachable = VlaSizeReachable(Flow, _
            ContractNodes(Schema27Number(CallRow, 1)).RootId, WorkLeft, FailureText)
        If Len(FailureText) OrElse Reachable = 0 Then Exit For
        If Reachable < 0 Then Continue For

        '' The fifth fixed argument is the runtime dimension count. It is
        '' four positions from the tail regardless of rank.
        Dim As LongInt RawArguments(), ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
        Dim As SemanticKnownBits DimensionBits
        Dim As LongInt WalkSlot = ArgumentSlot
        '' Rank is required to know the complete chain. Read the compiler's
        '' argument-count first, then derive rank without trusting a value.
        Dim As LongInt CountRow = Schema27Find("K", "node", _
            Schema27Value(CallRow, 1), "argument-count")
        Dim As LongInt ArgumentCount = Schema27Number(CountRow, 4)
        If CountRow = 0 OrElse ArgumentCount < 7 OrElse ArgumentCount > 21 OrElse _
           ((ArgumentCount - 5) Mod 2) <> 0 Then
            FailureText = "VLA-size runtime argument count is invalid": Exit For
        End If
        Dim As Integer Dimensions = CInt((ArgumentCount - 5) \ 2)
        If Dimensions < 1 OrElse Dimensions > 8 Then Continue For
        If VlaSizeArguments(Calls, CallSlot, Dimensions, FormalSymbols(), _
           RawArguments(), FailureText) = 0 Then Exit For
        Dim As LongInt DimensionArgument = RawArguments(2 * Dimensions)
        If VlaSizeExactWord(Calls, Flow, CallSlot, _
           Calls.Nodes(DimensionArgument).LeftSlot, DimensionBits, _
           WorkLeft, FailureText) = 0 Then Exit For
        If DimensionBits.Bits = 0 OrElse DimensionBits.SignedValue OrElse _
           DimensionBits.OneBits <> CULngInt(Dimensions) Then Continue For

        Dim As LongInt ElementArgument = RawArguments(2 * Dimensions + 3)
        Dim As SemanticKnownBits ElementBits
        If VlaSizeExactWord(Calls, Flow, CallSlot, _
           Calls.Nodes(ElementArgument).LeftSlot, ElementBits, _
           WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt TargetRow = Schema27Find("Q", _
            LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal)))
        Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
        If ElementBits.Bits = 0 OrElse ElementBits.SignedValue OrElse _
           ElementBits.OneBits = 0 OrElse PointerBytes < 1 OrElse _
           ElementBits.Bits <> PointerBytes * 8 OrElse _
           DimensionBits.Bits <> PointerBytes * 8 Then Continue For
        Dim As ULongInt MaximumSize = SemanticKnownBitsMask(ElementBits.Bits)
        Dim As ULongInt TotalSize = ElementBits.OneBits
        Dim As Integer FindingDimension, HasReversed, HasOverflow
        Dim As Integer AllCountsKnown = -1

        For ReverseDimension As Integer = 0 To Dimensions - 1
            Dim As LongInt UpperArgument = RawArguments(ReverseDimension * 2)
            Dim As LongInt LowerArgument = RawArguments(ReverseDimension * 2 + 1)
            Dim As SemanticKnownBits LowerBits, UpperBits
            If VlaSizeExactWord(Calls, Flow, CallSlot, _
               Calls.Nodes(LowerArgument).LeftSlot, LowerBits, _
               WorkLeft, FailureText) = 0 OrElse _
               VlaSizeExactWord(Calls, Flow, CallSlot, _
               Calls.Nodes(UpperArgument).LeftSlot, UpperBits, _
               WorkLeft, FailureText) = 0 Then Exit For
            If LowerBits.Bits = 0 OrElse UpperBits.Bits = 0 OrElse _
               LowerBits.Bits <> UpperBits.Bits OrElse _
               LowerBits.Bits <> PointerBytes * 8 Then
                AllCountsKnown = 0: Continue For
            End If
            Dim As IntegralBound LowerBound, UpperBound
            If VlaSizeBound(LowerBits, LowerBound) = 0 OrElse _
               VlaSizeBound(UpperBits, UpperBound) = 0 Then
                AllCountsKnown = 0: Continue For
            End If
            Dim As ULongInt DimensionCount
            Dim As Integer CountOverflow
            If VlaSizeDimensionCount(LowerBound, UpperBound, _
               DimensionCount, CountOverflow) = 0 Then
                HasReversed = -1
                FindingDimension = Dimensions - ReverseDimension
                Exit For
            End If
            If CountOverflow OrElse (AllCountsKnown AndAlso _
               TotalSize > MaximumSize \ DimensionCount) Then
                HasOverflow = -1
                FindingDimension = Dimensions - ReverseDimension
                Exit For
            End If
            If AllCountsKnown Then TotalSize *= DimensionCount
        Next ReverseDimension
        If Len(FailureText) Then Exit For
        If HasReversed = 0 AndAlso HasOverflow = 0 Then Continue For
        If PendingCount >= VLA_SIZE_FINDING_LIMIT Then _
            FailureText = "VLA-size finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
            Schema27Find("OWN", "node", Schema27Value(CallRow, 1)), 3))
        If StatementRow = 0 OrElse _
           Schema27Value(Schema27Find("STE", Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
            FailureText = "VLA-size source statement is unavailable": Exit For
        End If
        With Pending(PendingCount)
            EmptyBodyReportSite RootPath, StatementRow, .Site.Path, _
                .Site.LineNumber, .Site.ColumnNumber
            .Dimension = FindingDimension
            .KindText = IIf(HasReversed, "reversed", "overflow")
            If .Site.LineNumber < 1 Then FailureText = "VLA-size source location is unavailable": Exit For
        End With
        PendingCount += 1
    Next CallSlot
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "VLA-size analysis budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText
        With Pending(Slot)
            If .KindText = "reversed" Then
                MessageText = "Compiler-selected ReDim dimension " + LTrim(Str(.Dimension)) + _
                    " has a proven lower bound greater than its upper bound; the runtime rejects this allocation."
            Else
                MessageText = "Compiler-selected ReDim size is proven to overflow the target allocation width at dimension " + _
                    LTrim(Str(.Dimension)) + "; review the bounds and element count."
            End If
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, _
               .Site.ColumnNumber, VLA_SIZE_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: VLA-size publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText
        With Pending(Slot)
            If .KindText = "reversed" Then
                MessageText = "Compiler-selected ReDim dimension " + LTrim(Str(.Dimension)) + _
                    " has a proven lower bound greater than its upper bound; the runtime rejects this allocation."
            Else
                MessageText = "Compiler-selected ReDim size is proven to overflow the target allocation width at dimension " + _
                    LTrim(Str(.Dimension)) + "; review the bounds and element count."
            End If
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                VLA_SIZE_RULE_ID, MessageText, VLA_SIZE_CATEGORY, SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_vla_size_rules.bi
