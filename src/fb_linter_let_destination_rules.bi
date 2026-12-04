' Project: fb-linter assignment checks
' File: fb_linter_let_destination_rules.bi
' Purpose: Review repeated LET destinations from parser-owned field slots.
' Responsibilities: Stable storage identity, slot order and physical origins.
' This file intentionally does NOT split LET text or infer pointer aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LET_DESTINATION_RULES_BI
#Define FB_LINTER_LET_DESTINATION_RULES_BI

Type LetDestinationFinding
    Site As FormalSpanFinding
    EarlierSlot As LongInt
End Type

Private Function LetDestinationStable(ByRef Storage As AssignmentStorage, Nodes() As Long, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As UByte Places(), Values()
    ReDim Places(0 To Storage.NodeCount), Values(0 To Storage.NodeCount)
    Places(0) = 1: Values(0) = 1
    ' LET evaluates destinations between writes. An index or dereference
    ' which loads a mutable value does not identify invariant storage, even
    ' when its compiler tree matches a later destination exactly.
    For Identity As LongInt = Storage.NodeCount To 1 Step -1
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Identity), 4)
        WorkLeft -= 1 + Len(Payload): If WorkLeft < 0 Then Return 0
        If FblintTsvField(Payload, 15) <> "complete" Then Continue For
        Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13)), RightId = ValLng(FblintTsvField(Payload, 14))
        Select Case ValLng(FblintTsvField(Payload, 0))
        Case 16, 23
            Values(Identity) = 1
        Case 17
            Places(Identity) = 1
            Dim As LongInt SymbolId = ValLng(FblintTsvField(Payload, 3))
            ' A BYREF parameter's hidden pointer is fixed for this call. A
            ' LET write updates its referent, never that hidden pointer slot.
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                If ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Then Values(Identity) = 1
            End If
        Case 5
            Places(Identity) = Places(LeftId): Values(Identity) = Values(LeftId)
        Case 6
            Values(Identity) = Places(LeftId)
        Case 19
            Places(Identity) = Places(LeftId)
        Case 18
            Dim As LongInt SymbolId = ValLng(FblintTsvField(Payload, 3))
            ' IDX's right child denotes the array place, rather than an
            ' element value. Fixed array storage stays at the same address;
            ' runtime descriptors and BYDESC formals have no such contract.
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                With ContractSymbols(SymbolId)
                    If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .ArrayRank > 0 AndAlso _
                       .ArrayIsRuntime = 0 AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC) = 0 Then
                        Places(Identity) = Values(LeftId) And Places(RightId)
                    End If
                End With
            End If
        Case 20
            Places(Identity) = Values(LeftId)
        Case 3, 4
            Values(Identity) = Values(LeftId) And Values(RightId)
        End Select
    Next Identity
    Return Places(Storage.LeftRoot) <> 0
End Function

Sub RunSemanticLetDestinationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-ASSIGN-007", "assignment") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "LET destination checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "let-destination-inputs"), 3) <> "available" Then
                FailureText = "LET destination observations are unavailable": Exit For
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
        RecordAnalysisFailure "fb-linter: LET destination coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Heads(), NextStore()
    Dim As String DestinationKeys()
    ReDim Heads(0 To Schema27RowCount), NextStore(0 To StoreCount), DestinationKeys(0 To StoreCount)
    Dim As LetDestinationFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If FblintTsvField(Schema27Value(Stores(Slot).Input.PropertyRow, 4), 2) <> "let" Then Continue For
        If LetDestinationStable(Stores(Slot), Nodes(), WorkLeft) = 0 Then Continue For
        Dim As String Keys()
        If SelfAssignmentKeys(Stores(Slot), Nodes(), Keys(), WorkLeft, FailureText) = 0 Then Exit For
        DestinationKeys(Slot) = Keys(Stores(Slot).LeftRoot)
        If Len(DestinationKeys(Slot)) = 0 Then Continue For
        WorkLeft -= Len(DestinationKeys(Slot)): If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Stores(Slot).Input.StatementRow, Earlier = Heads(StatementRow), FirstMatch
        Do While Earlier > 0
            WorkLeft -= 1 + Len(DestinationKeys(Earlier)): If WorkLeft < 0 Then Exit Do
            If DestinationKeys(Earlier) = DestinationKeys(Slot) Then FirstMatch = Earlier
            Earlier = NextStore(Earlier)
        Loop
        If WorkLeft < 0 Then Exit For
        If FirstMatch Then
            Dim As FormalSpanFinding Site
            If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit For
            WorkLeft -= Len(Site.Path) + SizeOf(LetDestinationFinding): If WorkLeft < 0 Then Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Site = Site
            Pending(PendingCount).EarlierSlot = Stores(FirstMatch).Input.LetFieldSlot
            PendingCount += 1
        End If
        NextStore(Slot) = Heads(StatementRow): Heads(StatementRow) = CLng(Slot)
    Next Slot
    If WorkLeft < 0 Then FailureText = "LET destination traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-ASSIGN-007", Messages()
    ReDim Messages(0 To PendingCount)
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            Messages(Slot) = "LET destination repeats the compiler-bound storage path from field slot " + _
                LTrim(Str(Pending(Slot).EarlierSlot)) + "; selected fields are assigned in declaration order."
            With Pending(Slot).Site
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: LET destination publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "assignment", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_let_destination_rules.bi
