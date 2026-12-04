' Project: fb-linter misnamed getter policy
' File: fb_linter_misnamed_getters.bi
' Purpose: Review a trivial instance getter returning a different same-typed field.
' Responsibilities: Native method/body/result/field identities and atomic advice.
' This file intentionally does NOT guess getter prefixes or replace field accesses.
#Ifndef FB_LINTER_MISNAMED_GETTERS_BI
#Define FB_LINTER_MISNAMED_GETTERS_BI
#Include Once "fb_linter_getter_inputs.bi"

Const GETTER_WORK_LIMIT As LongInt = 64000000

Type GetterProcedureFacts
    HeaderSlot As LongInt
    NameSlot As LongInt
    ResultSlot As LongInt
    ResultCount As LongInt
    StatementCount As LongInt
End Type

Sub RunMisnamedGetterChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-RET-013"
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "ret") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: getter policy requires complete native contracts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "member-receiver-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-member-roles") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "function-result-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, DECLARATION_NAME_FEATURE) = 0 OrElse AggregateFieldOrderAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: getter result/name/field contracts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = GETTER_WORK_LIMIT, HeaderCount, NameCount, ByteCount
    Dim As String FailureText
    Dim As FunctionResultInput Results()
    Dim As ProcedureTypeInput Headers()
    If IndexFunctionResultInputs(Results()) = 0 OrElse IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: getter body/result coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt Aliases()
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "getter canonical identity exceeds its bound": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationNameInput Names()
    ReDim Names(0 To 31)
    If Len(FailureText) = 0 Then
        If DeclarationNameProcedures(Names(), NameCount, Aliases(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "getter original procedure names are incomplete"
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As GetterProcedureFacts Facts()
    Dim As LongInt HeaderOwners(), ClosingProcedures(), NameSlots(), ReceiverCount
    Dim As LongInt MemberHeads(), NextMemberRows()
    Dim As MemberReceiverInput ReceiverInputs()
    ReDim Facts(0 To UBound(ContractSymbols)), HeaderOwners(0 To Schema27RowCount)
    ReDim ClosingProcedures(0 To Schema27RowCount), NameSlots(0 To Schema27RowCount)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(Slot)
            Dim As LongInt ProcedureId = Schema27Number(.SymbolRow, 1)
            If .RoleText = "definition" Then Facts(ProcedureId).HeaderSlot = Slot: HeaderOwners(.StatementRow) = ProcedureId
        End With
    Next Slot
    For Slot As LongInt = 1 To NameCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As FormalSpanFinding Site(0 To 0)
        If GlobalNameSite(Names(Slot).Spelling, Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt StatementRow = Names(Slot).Spelling.StatementRow
        If NameSlots(StatementRow) Then FailureText = "getter original header name is ambiguous": Exit For
        NameSlots(StatementRow) = Slot
    Next Slot
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 5) = "procedure" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If StatementRow > 0 Then ClosingProcedures(StatementRow) = Schema27Number(BlockRow, 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 4)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(Facts) AndAlso HeaderOwners(RowIndex) <> ProcedureId AndAlso ClosingProcedures(RowIndex) <> ProcedureId Then _
            Facts(ProcedureId).StatementCount += 1
        If Results(RowIndex).PropertyRow Then
            Facts(Results(RowIndex).ProcedureId).ResultCount += 1
            Facts(Results(RowIndex).ProcedureId).ResultSlot = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then
        If IndexMemberReceiverInputs(ReceiverInputs(), ReceiverCount, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "getter receiver coverage is incomplete"
        End If
        If GetterIndexMembers(MemberHeads(), NextMemberRows(), WorkLeft) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "getter member index exceeded its bound"
    End If
    Dim As OriginalNameFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To HeaderCount)
    For ProcedureId As LongInt = 1 To UBound(Facts)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With ContractSymbols(ProcedureId)
            If Facts(ProcedureId).HeaderSlot = 0 OrElse .OriginText <> "source" OrElse _
               ( .ProcedureKind <> "function" AndAlso .ProcedureKind <> "property-get" ) OrElse _
               (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse .ReceiverParameterId < 1 OrElse .ExplicitCount <> 0 Then Continue For
            If Facts(ProcedureId).StatementCount <> 1 OrElse Facts(ProcedureId).ResultCount <> 1 Then Continue For
            Dim As LongInt Slot = Facts(ProcedureId).ResultSlot
            Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Results(Slot).ExpressionId)))
            If ExpressionRow = 0 Then FailureText = "getter source result expression is unavailable": Exit For
            If Schema27ParsedExpressionInputs(Slot) = 0 Then FailureText = "getter parsed expression coverage is unavailable": Exit For
            Dim As LongInt FieldId, ReceiverId
            If GetterSourceField(Results(Slot).ExpressionId, ReceiverInputs(), ReceiverCount, FieldId, ReceiverId, WorkLeft, FailureText) = 0 Then Exit For
            Dim As LongInt AlternativeId = GetterAlternative(FieldId, ReceiverId, .NameText, MemberHeads(), NextMemberRows(), WorkLeft, FailureText)
            If AlternativeId = 0 Then Continue For
            Dim As LongInt HeaderSlot = Facts(ProcedureId).HeaderSlot
            Dim As LongInt NameSlot = NameSlots(Headers(HeaderSlot).StatementRow)
            If NameSlot = 0 OrElse Names(NameSlot).SymbolId <> ProcedureId Then FailureText = "getter definition name is unavailable": Exit For
            Dim As FormalSpanFinding Site(0 To 0)
            If GlobalNameSite(Names(NameSlot).Spelling, Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            ' Review the whole method contract, using its verified physical
            ' opening token or macro expansion site rather than the name alone.
            Dim As AssignmentStorage HeaderOrigin
            HeaderOrigin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(Headers(HeaderSlot).StatementRow, 1), "opening-token")
            HeaderOrigin.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(Headers(HeaderSlot).StatementRow, 1), "start")
            If SelfAssignmentSite(HeaderOrigin, Site(0), WorkLeft, FailureText) = 0 Then Exit For
            Pending(PendingCount).Site = Site(0): Pending(PendingCount).RuleId = RuleId
            Pending(PendingCount).MessageText = "Getter '" + Names(NameSlot).Spelling.WrittenName + "' returns field '" + ContractSymbols(FieldId).NameText + _
                "', but the actual receiver type also exposes a different same-typed field '" + ContractSymbols(AlternativeId).NameText + _
                "'. Review whether the getter returns the intended member. No automatic replacement."
            PendingCount += 1
        End With
    Next ProcedureId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "getter traversal exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: getter publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "ret"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_misnamed_getters.bi
