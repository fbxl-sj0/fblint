' Project: fb-linter single iteration policy
' File: fb_linter_single_loop.bi
' Purpose: Review native integer FOR loops proved to have at most one pass.
' Responsibilities: Converted bounds, checked NEXT arithmetic and counter effects.
' This file intentionally does NOT remove loops, change counter scope or final
' values, infer custom iterators or predict unknown calls through escaped storage.
#Ifndef FB_LINTER_SINGLE_LOOP_BI
#Define FB_LINTER_SINGLE_LOOP_BI
#Include Once "fb_linter_semantic_integral_domains.bi"
#Include Once "fb_linter_default_call_rules.bi"

Const SINGLE_LOOP_WORK_LIMIT As LongInt = 32000000
Const SINGLE_LOOP_DEPTH_LIMIT As Integer = 128
Const SINGLE_LOOP_SITE_LIMIT As LongInt = 100000

Type SingleLoopFact
    HeaderRow As LongInt
    BlockRow As LongInt
    CounterId As LongInt
    BodyCount As LongInt
    UnsafeBody As Integer
    NonlocalCounter As Integer
End Type

' -------------------------------------------------------------------------
' Native integer inputs and checked mathematical NEXT
' -------------------------------------------------------------------------

Private Function SingleLoopAdd(ByRef LeftValue As IntegralBound, ByRef RightValue As IntegralBound, _
    ByRef Result As IntegralBound) As Integer
    Dim As IntegralBound Sum
    If LeftValue.Negative = RightValue.Negative Then
        If LeftValue.Magnitude > INTEGRAL_BOUND_MAX - RightValue.Magnitude Then Return 0
        Sum.Magnitude = LeftValue.Magnitude + RightValue.Magnitude
        Sum.Negative = LeftValue.Negative
    ElseIf LeftValue.Magnitude >= RightValue.Magnitude Then
        Sum.Magnitude = LeftValue.Magnitude - RightValue.Magnitude: Sum.Negative = LeftValue.Negative
    Else
        Sum.Magnitude = RightValue.Magnitude - LeftValue.Magnitude: Sum.Negative = RightValue.Negative
    End If
    If Sum.Magnitude = 0 Then Sum.Negative = 0
    Result = Sum
    Return -1
End Function

Private Function SingleLoopPoint(ByVal PropertyRow As LongInt, ByVal Bits As Integer, ByVal SignedValue As Integer, _
    ByRef Result As IntegralBound, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Fact
    If PropertyRow = 0 Then FailureText = "single loop input is missing": Return 0
    Dim As LongInt ExpressionId = Schema27Number(PropertyRow, 4)
    ' Zero means a valid nonconstant selected STEP, not an absent receipt.
    If ExpressionId = 0 Then Return 0
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then FailureText = "single loop expression is missing": Return 0
    Dim As IntegralDomain Original, Converted
    If SemanticIntegralDomain(Fact, Original, FailureText) = 0 Then Return 0
    If Original.Count <> 1 OrElse IntegralBoundCompare(Original.Intervals(0).Lower, Original.Intervals(0).Upper) <> 0 Then Return 0
    If IntegralDomainProject(Original, Bits, SignedValue, Converted) = 0 OrElse Converted.Count <> 1 Then
        FailureText = "single loop integer conversion is inconsistent": Return 0
    End If
    If IntegralBoundCompare(Converted.Intervals(0).Lower, Converted.Intervals(0).Upper) <> 0 Then Return 0
    Result = Converted.Intervals(0).Lower
    Return -1
End Function

Private Function SingleLoopHeader(ByVal HeaderRow As LongInt, ByVal CounterId As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String CounterText = LTrim(Str(CounterId)), StatementText = Schema27Value(HeaderRow, 1)
    Dim As LongInt ModuleOrdinal = Schema27Rows(HeaderRow).ModuleOrdinal
    Dim As ConversionNumericType CounterType, StepType
    If ForSemanticCounterType(CounterId, ModuleOrdinal, CounterType) = 0 OrElse CounterType.IsFloating OrElse _
       CounterType.IsBoolean OrElse (ContractSymbols(CounterId).DataTypeId And 511) = 10 Then Return 0
    If Schema27Value(Schema27Find("K", "symbol", CounterText, "for-entry-result:" + StatementText), 4) <> "enter" Then Return 0
    Dim As IntegralBound InitialValue, LimitValue, StepValue, NextValue
    If SingleLoopPoint(Schema27Find("K", "symbol", CounterText, "for-start-expression:" + StatementText), _
        CounterType.BitWidth, CounterType.IsSigned, InitialValue, FailureText) = 0 Then Return 0
    If SingleLoopPoint(Schema27Find("K", "symbol", CounterText, "for-limit-expression:" + StatementText), _
        CounterType.BitWidth, CounterType.IsSigned, LimitValue, FailureText) = 0 Then Return 0
    Dim As LongInt StepProperty = Schema27Find("K", "symbol", CounterText, "for-step-selected-expression:" + StatementText)
    Dim As LongInt StepExpression = Schema27Find("E", Schema27Value(StepProperty, 4))
    If StepExpression = 0 Then Return 0
    If NumericSemanticExpressionType(StepExpression, StepType) = 0 OrElse StepType.IsFloating OrElse StepType.IsBoolean Then Return 0
    If SingleLoopPoint(StepProperty, StepType.BitWidth, StepType.IsSigned, StepValue, FailureText) = 0 OrElse StepValue.Magnitude = 0 Then Return 0
    If SingleLoopAdd(InitialValue, StepValue, NextValue) = 0 Then Return 0
    Dim As IntegralDomain CounterDomain
    If IntegralTypeDomain(CounterType.BitWidth, CounterType.IsSigned, CounterDomain) = 0 Then
        FailureText = "single loop counter domain is unavailable": Return 0
    End If
    ' Never use wrapping host arithmetic to prove termination. Endpoint
    ' increments and unknown native overflow guards remain outside this proof.
    If IntegralBoundCompare(NextValue, CounterDomain.Intervals(0).Lower) < 0 OrElse _
       IntegralBoundCompare(NextValue, CounterDomain.Intervals(0).Upper) > 0 Then Return 0
    If StepValue.Negative Then Return IntegralBoundCompare(NextValue, LimitValue) < 0
    Return IntegralBoundCompare(NextValue, LimitValue) > 0
End Function

' -------------------------------------------------------------------------
' Source body membership and counter storage effects
' -------------------------------------------------------------------------

Private Function SingleLoopDeclarationClear(ByVal AddressId As LongInt, ByVal StorageId As LongInt) As Integer
    Dim As LongInt MemoryId = ContractNodes(AddressId).ParentId
    If MemoryId < 1 OrElse MemoryId > UBound(ContractNodes) Then Return 0
    With ContractNodes(MemoryId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse .MemoryOperation <> "fill" OrElse _
           .FillByte <> 0 OrElse .LeftId <> AddressId Then Return 0
        Dim As LongInt DeclarationId = .ParentId
        If DeclarationId < 1 OrElse DeclarationId > UBound(ContractNodes) Then Return 0
        ' Native AST class 24 is DECL. Scalar DIM zeroing borrows its own
        ' storage for an inline fill; it does not publish a pointer. A user
        ' alias initializer has a different declaration/storage identity.
        Return ContractNodes(DeclarationId).ClassId = 24 AndAlso ContractNodes(DeclarationId).SymbolId = StorageId
    End With
End Function

Private Sub SingleLoopEvent(ByVal StatementRow As LongInt, ByVal EventKind As Integer, ByVal SymbolId As LongInt, _
    Facts() As SingleLoopFact, Slots() As Long, ByRef WorkLeft As LongInt)
    If StatementRow < 1 Then Exit Sub
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 1 To SINGLE_LOOP_DEPTH_LIMIT
        If BlockRow = 0 Then Exit Sub
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt Slot = Slots(BlockRow)
        If Slot > 0 Then
            With Facts(Slot)
                Select Case EventKind
                Case 1: .BodyCount += 1
                Case 2: .UnsafeBody = -1
                Case 3: If .CounterId = SymbolId Then .UnsafeBody = -1
                Case 4: If .NonlocalCounter Then .UnsafeBody = -1
                End Select
            End With
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
End Sub

Sub RunSingleLoopChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-LOOP-022", "loop") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: single loop policy requires complete native facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 6) = {"for-counter-identities", "scalar-for-bound-inputs", "scalar-for-selected-steps", _
        "scalar-for-entry-results", "for-counter-writes", "statement-opening-tokens", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(FeatureIndex)) = 0 Then
                RecordAnalysisFailure "fb-linter: single loop input coverage is unavailable for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    If Schema27ValidateForBoundCoverage() = 0 OrElse Schema27ValidateForEntryCoverage() = 0 Then
        RecordAnalysisFailure "fb-linter: single loop bound coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText, KeywordNames(Any)
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: single loop keyword identities are unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = SINGLE_LOOP_WORK_LIMIT, Count
    Dim As SingleLoopFact Facts()
    ReDim Facts(0 To Schema27Count("BLK"))
    Dim As Long Slots(), Closing(), ForBlocks()
    Dim As UByte CounterSeen()
    ReDim Slots(0 To Schema27RowCount): ReDim Closing(0 To Schema27RowCount)
    ReDim ForBlocks(0 To Schema27RowCount)
    ReDim CounterSeen(0 To Schema27RowCount)
    Dim As UByte Escaped()
    ReDim Escaped(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow > 0 Then ForBlocks(HeaderRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        Dim As LongInt EndStatement = Schema27Find("ST", Schema27Value(RowIndex, 2))
        If EndStatement > 0 AndAlso Schema27Value(BlockRow, 3) <> Schema27Value(RowIndex, 2) Then Closing(EndStatement) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "single loop index budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(KeyText, 12) = "for-counter:" Then
            Dim As LongInt CounterId = Schema27Number(RowIndex, 2)
            Dim As LongInt HeaderRow = Schema27Find("ST", Mid(KeyText, 13))
            If CounterId < 1 OrElse CounterId > UBound(ContractSymbols) OrElse HeaderRow = 0 Then
                FailureText = "single loop counter identity is unavailable": Exit Do
            End If
            If CounterSeen(HeaderRow) Then FailureText = "single loop counter identity is ambiguous": Exit Do
            CounterSeen(HeaderRow) = 1
            If SingleLoopHeader(HeaderRow, CounterId, FailureText) Then
                Dim As LongInt LoopRow = ForBlocks(HeaderRow)
                If WorkLeft < 0 OrElse LoopRow = 0 Then FailureText = "single loop body owner is missing": Exit Do
                If Count >= SINGLE_LOOP_SITE_LIMIT Then FailureText = "single loop candidate limit exceeded": Exit Do
                Count += 1
                Facts(Count).HeaderRow = HeaderRow: Facts(Count).BlockRow = LoopRow: Facts(Count).CounterId = CounterId
                Facts(Count).NonlocalCounter = ContractSymbols(CounterId).StorageText <> "local"
                ' Native REF, BYREF-parameter and descriptor storage can be
                ' modified through caller-owned aliases without a new address.
                If (ContractSymbols(CounterId).Attributes And &H54000) <> 0 Then Facts(Count).UnsafeBody = -1
                Slots(LoopRow) = CLng(Count)
            End If
            If Len(FailureText) Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Checking only existing K rows would accept a lost complete input group.
    ' Every native FOR block must retain its independently indexed counter,
    ' even when its type or bounds do not qualify for this informational rule.
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "single loop coverage budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow = 0 Then FailureText = "single loop header identity is unavailable": Exit Do
            If CounterSeen(HeaderRow) = 0 Then FailureText = "single loop counter coverage is incomplete": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer UnstructuredControl
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "single loop body budget exceeded": Exit Do
        Dim As LongInt TokenId = Schema27Number(RowIndex, 9)
        Dim As String KeywordText = ""
        If TokenId > 0 AndAlso TokenId <= UBound(KeywordNames) Then KeywordText = KeywordNames(TokenId)
        ' QB keeps several extension keywords under compiler-owned __ names.
        ' Normalize only a native keyword-table entry, never source identifiers.
        If Left(KeywordText, 2) = "__" Then KeywordText = Mid(KeywordText, 3)
        If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "assembly" Then UnstructuredControl = -1
        Select Case KeywordText
        Case "GOTO", "GOSUB", "RESUME", "ASM", "ON"
            UnstructuredControl = -1
        End Select
        If Closing(RowIndex) = 0 Then
            If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) = "parsed" Then _
                SingleLoopEvent RowIndex, 1, 0, Facts(), Slots(), WorkLeft
            Select Case KeywordText
            Case "EXIT", "CONTINUE", "RETURN", "END"
                SingleLoopEvent RowIndex, 2, 0, Facts(), Slots(), WorkLeft
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "single loop write budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "write" OrElse Schema27Value(RowIndex, 2) = "read-write" Then
            Dim As LongInt Binding = Schema27Find("B", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", Schema27Value(RowIndex, 1)), 3))
            If StatementRow > 0 AndAlso Schema27Number(StatementRow, 9) <> 283 Then _
                SingleLoopEvent StatementRow, 3, Schema27Number(Binding, 1), Facts(), Slots(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt StorageId = 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                StorageId = PointerLifetimeStorageOwner(.LeftId, WorkLeft)
                If StorageId > 0 AndAlso SingleLoopDeclarationClear(NodeId, StorageId) Then StorageId = 0
            ElseIf (.DataTypeId And 480) <> 0 Then
                StorageId = .SymbolId
            End If
            If StorageId > 0 AndAlso StorageId <= UBound(Escaped) Then Escaped(StorageId) = 1
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then SingleLoopEvent StatementRow, 4, 0, Facts(), Slots(), WorkLeft
            Dim As LongInt TargetId = 0
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
                TargetId = .LeftId
            End If
            If TargetId > 0 AndAlso TargetId <= UBound(ContractNodes) AndAlso StatementRow > 0 Then
                If ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso Schema27Number(StatementRow, 9) <> 283 Then _
                    SingleLoopEvent StatementRow, 3, ContractNodes(TargetId).SymbolId, Facts(), Slots(), WorkLeft
            End If
        End With
    Next NodeId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "single loop effects exceeded their bound"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If UnstructuredControl Then Exit Sub

    ' -------------------------------------------------------------------------
    ' Verified physical publication, without rewriting loop or final counter
    ' -------------------------------------------------------------------------
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To Count)
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Count
        ' Public, shared and static counters are not private iterator state.
        ' Another invocation or callback can change them without a new local
        ' address operation, so a lexical body scan cannot prove their count.
        If Facts(Slot).NonlocalCounter OrElse Facts(Slot).UnsafeBody OrElse Facts(Slot).BodyCount = 0 OrElse _
           Escaped(Facts(Slot).CounterId) Then Continue For
        Dim As LongInt LocationRow = ForBoundLocation(Facts(Slot).HeaderRow, WorkLeft)
        If LocationRow = 0 Then FailureText = "single loop report site is unavailable": Exit For
        Dim As String Coordinates = ""
        For FieldIndex As Integer = 4 To 11
            If FieldIndex > 4 Then Coordinates += Chr(9)
            Coordinates += Schema27Value(LocationRow, FieldIndex)
        Next FieldIndex
        If DeniedApiConstructionSite(Coordinates, Pending(PendingCount), Files(), SourceBytes(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-LOOP-022", CategoryText = "loop"
    Dim As String MessageText = "Native integer FOR bounds and unaliased automatic counter storage prove a single pass. Review whether the loop is intentional; preserve the counter's final value, scope and cleanup. No automatic removal."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: single loop publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, CategoryText, SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_single_loop.bi
