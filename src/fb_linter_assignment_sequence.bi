' Project: fb-linter assignment checks
' File: fb_linter_assignment_sequence.bi
' Purpose: Compare adjacent copies using compiler-owned storage and statements.
' Responsibilities: Scalar initializers, pure places and IF arm boundaries.
' This file intentionally does NOT scan tokens or infer execution from lines.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ASSIGNMENT_SEQUENCE_BI
#Define FB_LINTER_ASSIGNMENT_SEQUENCE_BI

Private Function AssignmentSequenceDomain(ByVal StatementRow As LongInt) As String
    Dim As String Owner = Schema27Value(StatementRow, 4), Identity = Schema27Value(StatementRow, 1)
    Dim As String KeyText = LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)) + ":" + Owner + ":" + _
        Schema27Value(StatementRow, 2) + ":" + Schema27Value(StatementRow, 3)
    Dim As LongInt ArmRow = Schema27Find("K", "symbol", Owner, "if-arm-statement:" + Identity)
    If ArmRow Then
        Dim As String Payload = Schema27Value(ArmRow, 4)
        KeyText += ":" + FblintTsvField(Payload, 0) + ":" + FblintTsvField(Payload, 1)
    End If
    Return KeyText
End Function

Sub RunSemanticAssignmentSequenceChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-ASSIGN-001", "assignment") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "reciprocal assignment checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "assignment-initializers"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "if-arm-inputs"), 3) <> "available" Then
                FailureText = "reciprocal assignment observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount, WorkLeft = FormalSpanWorkBudget()
    If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: reciprocal assignment coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Heads(), Tails(), NextStore()
    ReDim Heads(0 To Schema27RowCount), Tails(0 To Schema27RowCount), NextStore(0 To StoreCount)
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Stores(Slot).Input.StatementRow
        If Heads(StatementRow) = 0 Then Heads(StatementRow) = CLng(Slot)
        If Tails(StatementRow) Then NextStore(Tails(StatementRow)) = CLng(Slot)
        Tails(StatementRow) = CLng(Slot)
    Next Slot
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, StatementRow = Schema27First("ST")
    Dim As String PreviousDestination, PreviousSource, PreviousDomain
    ' ST order is parser order. Headers and intervening statements reset the
    ' pair; direct IF membership distinguishes THEN from ELSE on one line.
    Do While StatementRow > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As LongInt Slot = Heads(StatementRow)
        Dim As String Domain = AssignmentSequenceDomain(StatementRow)
        WorkLeft -= Len(Domain)
        If Slot = 0 OrElse Domain <> PreviousDomain Then
            PreviousDestination = "": PreviousSource = ""
        End If
        PreviousDomain = Domain
        Do While Slot > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As String Assignment = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
            Dim As String Kind = FblintTsvField(Assignment, 2), DestinationKey, SourceKey
            If (Kind = "copy" OrElse Kind = "initializer") AndAlso FblintTsvField(Assignment, 4) = "builtin" Then
                Dim As String Payload = Schema27Value(Nodes(Stores(Slot).NodeBase + Stores(Slot).LeftRoot), 4)
                Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
                If ClassId >= FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso ClassId <= FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                    Dim As String Keys()
                    If SelfAssignmentKeys(Stores(Slot), Nodes(), Keys(), WorkLeft, FailureText) = 0 Then Exit Do
                    DestinationKey = Keys(Stores(Slot).LeftRoot): SourceKey = Keys(Stores(Slot).RightRoot)
                End If
            End If
            If Len(DestinationKey) AndAlso Len(SourceKey) AndAlso Len(PreviousDestination) AndAlso _
               PreviousDestination = SourceKey AndAlso PreviousSource = DestinationKey AndAlso DestinationKey <> SourceKey Then
                Dim As FormalSpanFinding Site
                If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit Do
                WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount) = Site: PendingCount += 1
            End If
            PreviousDestination = DestinationKey: PreviousSource = SourceKey
            Slot = NextStore(Slot)
        Loop
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "reciprocal assignment traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-ASSIGN-001"
    Dim As String MessageText = "This built-in copy reverses the adjacent copy and may discard an original value; check whether an exchange was intended."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: reciprocal assignment publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "assignment"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_assignment_sequence.bi
