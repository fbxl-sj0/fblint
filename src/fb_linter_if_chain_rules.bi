' Project: fb-linter
' File: fb_linter_if_chain_rules.bi
' Purpose: Review repeated and unreachable successive IF chain predicates.
' Responsibilities: Compiler construct owners, stable values and selected ranges.
' This file intentionally does NOT parse headers or infer branch nesting.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_IF_CHAIN_RULES_BI
#Define FB_LINTER_IF_CHAIN_RULES_BI

Const IF_CHAIN_HISTORY_MEMORY_LIMIT As LongInt = 32ll * 1024 * 1024

' FNV-1a keeps lookup linear in the key length. The 64-bit intermediate fits
' the product before retaining the low 32 bits, so no signed overflow is used.
Private Function IfChainHistoryHash(ByRef KeyText As String, ByVal Epoch As LongInt, ByRef WorkLeft As LongInt) As ULong
    Dim As String HashText = LTrim(Str(Epoch)) + ":" + KeyText
    Dim As ULongInt Value = 2166136261ull
    For Position As Integer = 1 To Len(HashText)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Value = ((Value Xor CULngInt(Asc(HashText, Position))) * 16777619ull) And &hFFFFFFFFull
    Next Position
    Return CULng(Value)
End Function

Type IfChainFinding
    Site As FormalSpanFinding
    RuleId As String
    NonAdjacent As Integer
End Type

' -------------------------------------------------------------------------
' Stable original expression identities
' -------------------------------------------------------------------------

Private Function IfChainSymbolOwner(ByVal SymbolId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
        If SymbolRow = 0 Then Return 0
        If Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return (SymbolId = OwnerId)
        SymbolId = Schema27Number(SymbolRow, 11)
        If SymbolId = 0 Then Return 0
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function IfChainValueKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef HasBinding As Integer, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As String
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As ConversionNumericType ValueType
    If NumericComparisonType(ExpressionRow, ValueType) = 0 Then Return ""
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
    Dim As LongInt OperandRow = Graph.Entries(Identity).OperandRow
    Dim As String KindText = Schema27Value(OperandRow, 2), KeyText
    If KindText = "group" Then Return IfChainValueKey(Schema27Find("E", Schema27Value(OperandRow, 4)), _
        OwnerId, Graph, HasBinding, WorkLeft, Depth + 1)
    Dim As String TypeKey = Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14)
    If KindText = "unary" OrElse KindText = "binary" OrElse KindText = "cast" Then
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return ""
        Dim As String LeftKey = IfChainValueKey(Schema27Find("E", Schema27Value(OperandRow, 4)), _
            OwnerId, Graph, HasBinding, WorkLeft, Depth + 1)
        If Len(LeftKey) = 0 Then Return ""
        Dim As String RightKey = "zero"
        If KindText = "binary" Then
            RightKey = IfChainValueKey(Schema27Find("E", Schema27Value(OperandRow, 5)), _
                OwnerId, Graph, HasBinding, WorkLeft, Depth + 1)
            If Len(RightKey) = 0 Then Return ""
        End If
        KeyText = KindText + ":" + Schema27Value(OperandRow, 3) + ":" + TypeKey + ":(" + LeftKey + "):(" + RightKey + ")"
        If KindText = "binary" Then
            ' The same original operands can select different comparison or
            ' arithmetic domains. Retain the actual conversions as part of
            ' the operation, rather than choosing a common type ourselves.
            For Side As Integer = 0 To 1
                Dim As LongInt SelectedRow = NumericSelectedOperand(Identity, Side)
                If SelectedRow > 0 Then KeyText += ":selected:" + Schema27Value(SelectedRow, 12) + ":" + Schema27Value(SelectedRow, 14)
            Next Side
        End If
    ElseIf Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
        If BooleanPredicateStableSymbol(SymbolId) = 0 OrElse IfChainSymbolOwner(SymbolId, OwnerId, WorkLeft) = 0 Then Return ""
        HasBinding = -1: KeyText = "variable:" + TypeKey + ":" + LTrim(Str(SymbolId))
    Else
        Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
        If ValueRow = 0 OrElse Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|float64-bits|") = 0 Then Return ""
        KeyText = "constant:" + TypeKey + ":" + Schema27Value(ValueRow, 3) + ":" + Schema27Value(ValueRow, 4)
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function IfChainPredicateKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt) As String
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If BooleanAlgebraBuiltin(ExpressionRow) = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
       NumericComparisonOperator(OperationText) = 0 Then Return ""
    Dim As LongInt SymbolId
    Dim As NumericRangeValue Value
    Dim As ConversionNumericType SelectedType
    If BooleanPredicateAlternative(ExpressionRow, OperationText, SymbolId, Value, SelectedType, WorkLeft, -1) Then
        If IfChainSymbolOwner(SymbolId, OwnerId, WorkLeft) = 0 Then Return ""
        ' Selected constant values make named constants and reversed operands
        ' independent of their spelling, without guessing a conversion domain.
        Return "predicate:" + LTrim(Str(SymbolId)) + ":" + OperationText + ":" + _
            LTrim(Str(SelectedType.BitWidth)) + ":" + LTrim(Str(SelectedType.IsSigned)) + ":" + _
            LTrim(Str(Value.Magnitude)) + ":" + LTrim(Str(Value.NegativeValue))
    End If
    Dim As Integer HasBinding
    Dim As String KeyText = IfChainValueKey(ExpressionRow, OwnerId, Graph, HasBinding, WorkLeft)
    If HasBinding = 0 Then Return ""
    Return KeyText
End Function

Private Function IfChainCovered(ByVal CurrentRow As LongInt, ByVal PreviousRow As LongInt, _
    ByVal OwnerId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt CurrentSymbol, PreviousSymbol
    Dim As String CurrentOperation, PreviousOperation
    Dim As NumericRangeValue CurrentValue, PreviousValue
    Dim As ConversionNumericType CurrentType, PreviousType
    If BooleanPredicateAlternative(CurrentRow, CurrentOperation, CurrentSymbol, CurrentValue, CurrentType, WorkLeft, -1) = 0 OrElse _
       BooleanPredicateAlternative(PreviousRow, PreviousOperation, PreviousSymbol, PreviousValue, PreviousType, WorkLeft, -1) = 0 Then Return 0
    If CurrentSymbol <> PreviousSymbol OrElse CurrentType.BitWidth <> PreviousType.BitWidth OrElse _
       CurrentType.IsSigned <> PreviousType.IsSigned Then Return 0
    If IfChainSymbolOwner(CurrentSymbol, OwnerId, WorkLeft) = 0 Then Return 0
    Dim As BooleanRangeConstraint CurrentSet, PreviousSet
    If BooleanRangeBuild(CurrentOperation, CurrentValue, CurrentType, CurrentSet) = 0 OrElse _
       BooleanRangeBuild(PreviousOperation, PreviousValue, PreviousType, PreviousSet) = 0 Then Return 0
    Return BooleanRangeImplies(CurrentSet, PreviousSet)
End Function

' -------------------------------------------------------------------------
' Accepted construct chains and atomic reporting
' -------------------------------------------------------------------------

#Include Once "fb_linter_if_chain_calls.bi"

Sub RunIfChainChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL-BOOL-008", "bool") = 0 AndAlso _
        RuleIsEnabled("FBL-BOOL-010", "bool") = 0 AndAlso RuleIsEnabled("FBL-BOOL-025", "bool") = 0) Then Exit Sub
    Dim As Integer CheckCalls = RuleIsEnabled("FBL-BOOL-025", "bool")
    Dim As Integer CheckHistory = RuleIsEnabled("FBL-BOOL-008", "bool")
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "IF chains require a complete current compiler model"
    Else
        Dim As String Capabilities(0 To 2) = {"typed-source-expressions", "parsed-expression-origins", "if-condition-inputs"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To 2
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                    FailureText = "original IF chain observations are unavailable": Exit For
                End If
            Next Slot
            If CheckHistory AndAlso ExpressionReceiptCapability(ModuleOrdinal, "statement-control-operations") = 0 Then
                FailureText = "IF history control observations are unavailable": Exit For
            End If
            If CheckCalls Then
                Dim As String CallCapabilities(0 To 3) = {"selected-call-argument-inputs", "bound-expression-symbols", _
                    "pointer-access-origins", "array-storage-inputs"}
                For Slot As Integer = 0 To 3
                    If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), CallCapabilities(Slot)), 3) <> "available" Then
                        FailureText = "original IF call inputs are unavailable": Exit For
                    End If
                Next Slot
            End If
            If Len(FailureText) Then Exit For
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse BooleanComparisonReceiptsComplete(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: IF chain input coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase OriginHeads: Erase NextOrigins
    Dim As PointerGuardGraph Graph
    If PointerGuardIndex(Graph, Unevaluated(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long OpeningRoots(), LastInputs()
    ReDim OpeningRoots(0 To Schema27RowCount): ReDim LastInputs(0 To Schema27RowCount)
    Dim As LongInt BlockRow = Schema27First("BLK")
    Do While BlockRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(BlockRow, 5) = "if" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If HeaderRow = 0 OrElse OpeningRoots(HeaderRow) OrElse _
               Schema27Number(HeaderRow, 9) <> SCHEMA27_IF_CONDITION_TOKEN OrElse _
               Schema27Value(HeaderRow, 4) <> Schema27Value(BlockRow, 4) OrElse _
               Schema27Rows(HeaderRow).ModuleOrdinal <> Schema27Rows(BlockRow).ModuleOrdinal Then
                FailureText = "IF construct ownership is incomplete": Exit Do
            End If
            OpeningRoots(HeaderRow) = CLng(BlockRow)
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    Dim As String HistoryKeys()
    Dim As Long Epochs(), Buckets()
    Dim As UByte UnsafeHistory()
    Dim As LongInt BucketCount = 8, HistoryBytes
    Dim As Integer ErrorHistory
    If CheckHistory Then
        ' Each occupied bucket owns an existing input slot. Capacity stays
        ' below half full; keys and all additional arrays share one byte cap.
        Do While BucketCount < (InputCount + 1) * 2
            BucketCount *= 2
        Loop
        HistoryBytes = (InputCount + 1) * (SizeOf(String) + SizeOf(Long)) + _
            BucketCount * SizeOf(Long) + CLngInt(UBound(ContractSymbols)) + 1
        If HistoryBytes > IF_CHAIN_HISTORY_MEMORY_LIMIT Then
            RecordAnalysisFailure "fb-linter: IF history scratch limit exceeded": Exit Sub
        End If
        ReDim HistoryKeys(0 To InputCount), Epochs(0 To InputCount), Buckets(0 To BucketCount - 1)
        ReDim UnsafeHistory(0 To UBound(ContractSymbols))
        Dim As LongInt ControlRow = Schema27First("SOP")
        Do While ControlRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As String KindText = Schema27Value(ControlRow, 2)
            If KindText = "on-error-set" OrElse KindText = "on-error-clear" Then ErrorHistory = -1
            If Schema20Choice(KindText, "|goto|gosub|gosub-return|gosub-return-label|on-goto|on-gosub|") Then
                Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(ControlRow, 1))
                Dim As LongInt OwnerId = Schema27Number(OwnerRow, 4)
                If OwnerId > 0 AndAlso OwnerId <= UBound(UnsafeHistory) Then UnsafeHistory(OwnerId) = 1
            End If
            ControlRow = Schema27Rows(ControlRow).NextTag
        Loop
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, SourcesLoaded
    Dim As IfChainFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        WorkLeft -= 1
        Dim As LongInt HeaderRow = Inputs(Slot).StatementRow
        Dim As Integer IsElseIf = (Schema27Number(HeaderRow, 9) = SCHEMA27_ELSEIF_CONDITION_TOKEN)
        If IsElseIf Then
            BlockRow = Schema27Find("BLK", Schema27Value(HeaderRow, 3))
        Else
            BlockRow = OpeningRoots(HeaderRow)
        End If
        If BlockRow = 0 OrElse Schema27Value(BlockRow, 5) <> "if" OrElse _
           Schema27Value(HeaderRow, 4) <> Schema27Value(BlockRow, 4) OrElse _
           Schema27Rows(HeaderRow).ModuleOrdinal <> Schema27Rows(BlockRow).ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("BEND", Schema27Value(BlockRow, 1)), 1) <> Schema27Value(BlockRow, 1) Then
            FailureText = "IF chain construct is incomplete": Exit For
        End If
        Dim As LongInt PreviousSlot = LastInputs(BlockRow)
        LastInputs(BlockRow) = CLng(Slot)
        If IsElseIf AndAlso PreviousSlot = 0 Then FailureText = "ELSEIF lacks its preceding condition": Exit For
        Dim As LongInt CurrentRow = Inputs(Slot).ExpressionRow, PreviousRow
        Dim As LongInt OwnerId = Schema27Number(HeaderRow, 4), MatchingSlot
        Dim As String CurrentKey = IfChainPredicateKey(CurrentRow, OwnerId, Graph, WorkLeft)
        If CheckHistory AndAlso ErrorHistory = 0 AndAlso UnsafeHistory(OwnerId) = 0 AndAlso Len(CurrentKey) > 0 Then
            Epochs(Slot) = CLng(Slot)
            If PreviousSlot > 0 Then
                If Epochs(PreviousSlot) > 0 Then Epochs(Slot) = Epochs(PreviousSlot)
            End If
            Dim As LongInt Bucket = IfChainHistoryHash(CurrentKey, Epochs(Slot), WorkLeft) And (BucketCount - 1)
            Dim As LongInt Visits
            Do While Buckets(Bucket) > 0
                WorkLeft -= Len(CurrentKey) + 1: Visits += 1
                If WorkLeft < 0 OrElse Visits >= BucketCount Then Exit Do
                Dim As LongInt Candidate = Buckets(Bucket)
                If Epochs(Candidate) = Epochs(Slot) AndAlso HistoryKeys(Candidate) = CurrentKey Then
                    MatchingSlot = Candidate: Exit Do
                End If
                Bucket = (Bucket + 1) And (BucketCount - 1)
            Loop
            If Visits >= BucketCount Then FailureText = "IF history index is full": Exit For
            If MatchingSlot = 0 Then
                HistoryBytes += Len(CurrentKey)
                If HistoryBytes > IF_CHAIN_HISTORY_MEMORY_LIMIT Then FailureText = "IF history key limit exceeded": Exit For
                HistoryKeys(Slot) = CurrentKey: Buckets(Bucket) = CLng(Slot)
            End If
        End If
        ' Unknown or effectful predicates retain epoch zero. The next stable
        ' predicate starts a fresh run, even if an older key is still indexed.
        If IsElseIf = 0 Then Continue For
        PreviousRow = Inputs(PreviousSlot).ExpressionRow
        Dim As String PreviousKey = IfChainPredicateKey(PreviousRow, OwnerId, Graph, WorkLeft)
        Dim As String RuleId
        If MatchingSlot > 0 OrElse (Len(CurrentKey) > 0 AndAlso CurrentKey = PreviousKey) Then
            RuleId = "FBL-BOOL-008"
        ElseIf IfChainCovered(CurrentRow, PreviousRow, OwnerId, WorkLeft) Then
            RuleId = "FBL-BOOL-010"
        ElseIf CheckCalls Then
            CurrentKey = IfChainCallPredicateKey(CurrentRow, OwnerId, Graph, WorkLeft, FailureText)
            PreviousKey = IfChainCallPredicateKey(PreviousRow, OwnerId, Graph, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If Len(CurrentKey) > 0 AndAlso CurrentKey = PreviousKey Then RuleId = "FBL-BOOL-025"
        End If
        If Len(RuleId) = 0 OrElse RuleIsEnabled(RuleId, "bool") = 0 Then Continue For
        If Schema27Number(HeaderRow, 11) = 1 AndAlso _
           Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token") = 0 Then
            FailureText = "IF chain opening location is missing": Exit For
        End If
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        If SourcesLoaded = 0 Then
            If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit For
            SourcesLoaded = -1
        End If
        Dim As LongInt OpeningRow = Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token")
        If OpeningRow > 0 AndAlso Schema27Value(OpeningRow, 11) = "mapped" Then
            ' ST retains logical #LINE names. LOC owns the verified physical
            ' token, including included and encoded source, for actual reports.
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(OpeningRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            SitePath = Site.Path: SiteLine = Site.LineNumber: SiteColumn = Site.ColumnNumber
        Else
            EmptyBodyReportSite RootPath, HeaderRow, SitePath, SiteLine, SiteColumn
        End If
        If SiteLine < 1 Then FailureText = "IF chain has no reporting source": Exit For
        WorkLeft -= Len(SitePath) + SizeOf(IfChainFinding)
        If WorkLeft < 0 Then Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount).Site.Path = SitePath
        Pending(PendingCount).Site.LineNumber = SiteLine: Pending(PendingCount).Site.ColumnNumber = SiteColumn
        Pending(PendingCount).NonAdjacent = (RuleId = "FBL-BOOL-008" AndAlso MatchingSlot > 0 AndAlso MatchingSlot <> PreviousSlot)
        Pending(PendingCount).RuleId = RuleId: PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "IF chain traversal work budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        FileCount = 0: ByteCount = 0
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then
            FailureText = "IF chain source verification failed"
        End If
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String DuplicateMessage = "The same compiler-owned comparison on stable local numeric values repeats the preceding IF or ELSEIF condition."
    Dim As String HistoryMessage = "The same compiler-owned comparison on stable local numeric values repeats an earlier condition in this uninterrupted IF/ELSEIF run."
    Dim As String CoveredMessage = "The selected integer values accepted by this ELSEIF are already covered by the preceding IF or ELSEIF condition."
    Dim As String CallMessage = "The same compiler-selected function and original inputs repeat in successive IF/ELSEIF conditions; review for a possible copy/paste error."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            Dim As String MessageText = IIf(Pending(Slot).RuleId = "FBL-BOOL-008", DuplicateMessage, CoveredMessage)
            If Pending(Slot).RuleId = "FBL-BOOL-025" Then MessageText = CallMessage
            If Pending(Slot).NonAdjacent Then MessageText = HistoryMessage
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: IF chain publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = IIf(Pending(Slot).RuleId = "FBL-BOOL-008", DuplicateMessage, CoveredMessage)
        If Pending(Slot).RuleId = "FBL-BOOL-025" Then MessageText = CallMessage
        If Pending(Slot).NonAdjacent Then MessageText = HistoryMessage
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "bool"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_if_chain_rules.bi
