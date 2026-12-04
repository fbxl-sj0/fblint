' Project: fb-linter constructor member-initialization checks
' File: fb_linter_member_initialization_rules.bi
' Purpose: Find explicit = Any fields not definitely written by constructors.
' Responsibilities: Reuse compiler-owned object/field identities and prove
' initialization along every normal constructor exit.
' This file intentionally does NOT prove array element completeness, unions, inheritance,
' nested aggregates, opaque receiver aliases or unknown writable calls.
'
' FreeBASIC normally initializes fields. An explicit = Any initializer is the
' opt-out that makes the corresponding C++ guideline useful here. The existing
' object-initialization engine already owns evaluation order, receiver identity
' and control-flow validation; this rule deliberately reuses those contracts.
#Ifndef FB_LINTER_MEMBER_INITIALIZATION_RULES_BI
#Define FB_LINTER_MEMBER_INITIALIZATION_RULES_BI

' Reuse the constructor flow model so both initialization checks interpret
' procedure phases, blocks and field state through the same contract.
#Include Once "fb_linter_object_initialization_rules.bi"

Const MEMBER_INITIALIZATION_RULE_ID As String = "FBL-INIT-004"
Const MEMBER_INITIALIZATION_RULE_CATEGORY As String = "init"

' -------------------------------------------------------------------------
' Strict per-field path analysis
' -------------------------------------------------------------------------

Function MemberInitializationAnalyzeField(ByVal FieldId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As ObjectInitializationContext, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then
        WorkLeft = -1
        Return 0
    End If

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Context.Incoming(Slot) = 0
        Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop

    ' Unlike the analyzer's non-pedantic object rule, Type.6 requires every
    ' vulnerable member to be initialized even when the object has no other
    ' initialized field. Start in the same relational state so the shared
    ' transfer functions remain authoritative, then accept neither unset bit.
    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    If Context.TypeHasInitializedField(TypeId) Then
        Context.Incoming(EntrySlot) = OBJECT_INITIALIZATION_UNSET_WITH_OTHER
    Else
        Context.Incoming(EntrySlot) = OBJECT_INITIALIZATION_UNSET_ALONE
    End If

    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Dim As UByte ExitStates
    Context.Queue(0) = EntrySlot
    Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1
        Context.Queued(Slot) = 0

        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = ObjectInitializationEvaluate(NodeId, FieldId, _
            ProcedureId, Context.Incoming(Slot), Context, TrueStates, _
            FalseStates, WorkLeft)
        ObjectInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, ExitStates, WorkLeft
    Loop

    If WorkLeft < 0 Then Return 0
    Return ((ExitStates And (OBJECT_INITIALIZATION_UNSET_ALONE Or _
        OBJECT_INITIALIZATION_UNSET_WITH_OTHER)) <> 0)
End Function

Function MemberInitializationAnalyzeConstructor(ByVal ProcedureId As LongInt, _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    Dim As LongInt FieldId = ContractSymbols(TypeId).FirstField
    Dim As LongInt MissingCount, NamedCount, Visits, CandidateCount
    Dim As LongInt CandidateIds(0 To OBJECT_INITIALIZATION_FIELD_LIMIT - 1)
    Dim As String NamesText

    Do While FieldId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse _
           Visits > ContractSymbols(TypeId).DeclaredFieldCount Then Return 0
        If Context.CandidateFields(FieldId) Then
            If CandidateCount >= OBJECT_INITIALIZATION_FIELD_LIMIT Then Return 0
            CandidateIds(CandidateCount) = FieldId
            CandidateCount += 1
        End If
        FieldId = ContractSymbols(FieldId).NextField
    Loop
    If Visits <> ContractSymbols(TypeId).DeclaredFieldCount OrElse _
       CandidateCount <> Context.TypeCandidateCounts(TypeId) Then Return 0

    ' FirstField is stored in reverse insertion order. Diagnostics follow the
    ' physical declaration order so messages stay deterministic for reviewers.
    For CandidateIndex As LongInt = CandidateCount - 1 To 0 Step -1
        FieldId = CandidateIds(CandidateIndex)
        If MemberInitializationAnalyzeField(FieldId, ProcedureId, Context, _
           WorkLeft) Then
            MissingCount += 1
            If NamedCount < 8 Then
                If Len(NamesText) > 0 Then NamesText += ", "
                NamesText += ContractSymbols(FieldId).NameText
                NamedCount += 1
            End If
        End If
    Next CandidateIndex
    If WorkLeft < 0 Then Return 0
    If MissingCount = 0 Then Return -1

    Dim As String MessageText = _
        "constructor can return normally without initializing explicit Any field"
    If MissingCount <> 1 Then MessageText += "s"
    MessageText += " " + NamesText
    If MissingCount > NamedCount Then MessageText += " and " + _
        LTrim(Str(MissingCount - NamedCount)) + " more"
    MessageText += "."
    Return ObjectInitializationAppendPending(ProcedureId, MessageText, Context)
End Function

' -------------------------------------------------------------------------
' Atomic reporting
' -------------------------------------------------------------------------

Sub MemberInitializationReport(ByVal ProcedureId As LongInt, _
    ByRef MessageText As String, ByRef Context As ObjectInitializationContext)

    If ProcedureId < 1 OrElse _
       ProcedureId > UBound(Context.ProcedureDefinitionRows) Then Exit Sub
    Dim As LongInt DeclarationRow = Context.ProcedureDefinitionRows(ProcedureId)
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", _
        Schema27Value(DeclarationRow, 1), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Exit Sub
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    ConstantReportAt Schema27Value(FileRow, 2), CInt(LineValue), _
        CInt(ColumnValue + 1), MEMBER_INITIALIZATION_RULE_ID, MessageText, _
        MEMBER_INITIALIZATION_RULE_CATEGORY
End Sub

Sub RunMemberInitializationChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(MEMBER_INITIALIZATION_RULE_ID, _
           MEMBER_INITIALIZATION_RULE_CATEGORY) = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub

    TraceLog "member-initialization rule started for " + RootPath
    Dim As ObjectInitializationContext Context
    Dim As LongInt WorkLeft
    If ObjectInitializationIndex(Context, RootPath, WorkLeft, -1) = 0 Then Exit Sub

    Dim As Integer AnalysisComplete = -1
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        WorkLeft -= 1
        If WorkLeft < 0 Then AnalysisComplete = 0: Exit For
        If Context.EligibleProcedures(ProcedureId) AndAlso _
           Context.UnsafeProcedures(ProcedureId) = 0 Then
            If MemberInitializationAnalyzeConstructor(ProcedureId, Context, _
               WorkLeft) = 0 Then AnalysisComplete = 0: Exit For
        End If
    Next ProcedureId
    If AnalysisComplete = 0 OrElse WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: member-initialization value-flow is incomplete for " + RootPath
        Exit Sub
    End If

    For PendingIndex As LongInt = 0 To Context.PendingCount - 1
        MemberInitializationReport Context.PendingProcedures(PendingIndex), _
            Context.PendingMessages(PendingIndex), Context
    Next PendingIndex
End Sub

#EndIf
' end of fb_linter_member_initialization_rules.bi
