' Project: fb-linter assignment checks
' File: fb_linter_self_assignment_rules.bi
' Purpose: Compare compiler-owned storage in accepted built-in assignments.
' Responsibilities: Typed pure paths, destination origins and atomic findings.
' This file intentionally does NOT parse assignment spelling or infer aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SELF_ASSIGNMENT_RULES_BI
#Define FB_LINTER_SELF_ASSIGNMENT_RULES_BI

Private Function SelfAssignmentPart(ByRef ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

Private Function SelfAssignmentType(ByVal Dtype As LongInt, ByVal SubtypeId As LongInt, _
    ByVal ModuleOrdinal As LongInt) As String
    Dim As LongInt PointerDepth = (Dtype And &H1E0ll) Shr 5
    Dim As ConversionNumericType NumericType
    ' Width and signedness come from the target's Y table. This permits
    ' INTEGER/LONG aliases only on targets where their actual domains agree.
    If NumericSemanticType(Dtype And 31, SubtypeId, NumericType, ModuleOrdinal) Then
        Return "numeric:" + LTrim(Str(NumericType.BitWidth)) + ":" + LTrim(Str(NumericType.IsSigned)) + _
            ":" + LTrim(Str(NumericType.IsFloating)) + ":" + LTrim(Str(PointerDepth)) + ":" + LTrim(Str(Dtype Shr 9))
    End If
    Return "type:" + LTrim(Str(Dtype)) + ":" + LTrim(Str(SubtypeId))
End Function

Private Function SelfAssignmentKeys(ByRef Storage As AssignmentStorage, NodeRows() As Long, _
    Keys() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal IncludeCompilerTemporaries As Integer = 0) As Integer
    ReDim Keys(0 To Storage.NodeCount)
    Keys(0) = "zero"
    Dim As LongInt ModuleOrdinal = Schema27Rows(Storage.PropertyRow).ModuleOrdinal
    For Identity As LongInt = Storage.NodeCount To 1 Step -1
        Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + Identity), 4)
        WorkLeft -= 1 + Len(Payload): If WorkLeft < 0 Then Return 0
        If FblintTsvField(Payload, 15) <> "complete" Then Continue For
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        Dim As LongInt Dtype = ValLng(FblintTsvField(Payload, 1)), SubtypeId = ValLng(FblintTsvField(Payload, 2))
        Dim As LongInt SymbolId = ValLng(FblintTsvField(Payload, 3))
        Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13)), RightId = ValLng(FblintTsvField(Payload, 14))
        If Len(Keys(LeftId)) = 0 OrElse Len(Keys(RightId)) = 0 Then Continue For
        Dim As String TypeKey = SelfAssignmentType(Dtype, SubtypeId, ModuleOrdinal), SymbolKey = "zero"
        If SymbolId Then
            Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
            If SymbolRow = 0 OrElse SymbolId > UBound(ContractSymbols) OrElse _
               Schema27Number(SymbolRow, 3) <> ContractSymbols(SymbolId).ClassId OrElse _
               ContractSymbols(SymbolId).CanonicalId < 1 Then
                FailureText = "self-assignment canonical storage is incomplete": Return 0
            End If
            If IncludeCompilerTemporaries = 0 AndAlso _
               (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Continue For
            SymbolKey = LTrim(Str(ContractSymbols(SymbolId).CanonicalId))
        End If
        Dim As String LeftKey = Keys(LeftId), RightKey = Keys(RightId)
        Dim As String Code = FblintTsvField(Payload, 4), KeyText
        If ClassId = 5 Then
            Dim As String ChildPayload = Schema27Value(NodeRows(Storage.NodeBase + LeftId), 4)
            Dim As String ChildType = SelfAssignmentType(ValLng(FblintTsvField(ChildPayload, 1)), _
                ValLng(FblintTsvField(ChildPayload, 2)), ModuleOrdinal)
            If TypeKey = ChildType AndAlso FblintTsvField(Payload, 9) = "0" Then
                Keys(Identity) = LeftKey: Continue For
            End If
        End If
        If ClassId = 3 Then
            Dim As ConversionNumericType NumericType
            If NumericSemanticType(Dtype, SubtypeId, NumericType, ModuleOrdinal) AndAlso NumericType.IsFloating = 0 AndAlso _
               Schema20Choice(Code, "|add|multiply|and|or|xor|equivalence|") AndAlso LeftKey > RightKey Then
                Swap LeftKey, RightKey
            End If
        End If
        KeyText = LTrim(Str(ClassId)) + ":" + SelfAssignmentPart(TypeKey) + SelfAssignmentPart(SymbolKey)
        Select Case ClassId
        Case 16
            KeyText += SelfAssignmentPart(FblintTsvField(Payload, 11)) + SelfAssignmentPart(FblintTsvField(Payload, 12))
        Case 17, 18, 20, 23
            KeyText += SelfAssignmentPart(FblintTsvField(Payload, 6))
            If ClassId = 18 Then KeyText += SelfAssignmentPart(FblintTsvField(Payload, 7))
        Case 3, 4, 9
            KeyText += SelfAssignmentPart(Code) + SelfAssignmentPart(FblintTsvField(Payload, 5))
        Case 5
            For FieldIndex As Integer = 8 To 10
                KeyText += SelfAssignmentPart(FblintTsvField(Payload, FieldIndex))
            Next FieldIndex
        Case 6, 19
        Case Else: Continue For
        End Select
        KeyText += SelfAssignmentPart(LeftKey) + SelfAssignmentPart(RightKey)
        WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
        Keys(Identity) = KeyText
    Next Identity
    Return -1
End Function

Private Function SelfAssignmentSite(ByRef Storage As AssignmentStorage, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = Storage.LocationRow
    If Schema27Value(LocationRow, 11) <> "mapped" AndAlso Storage.MacroOriginRow Then
        Dim As String MacroName
        If DeniedApiMacroSite(Schema27Number(Storage.MacroOriginRow, 3), LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "self-assignment has no physical destination origin": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

Sub RunSemanticSelfAssignmentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-ASSIGN-005", "assignment") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "self-assignment checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "assignment-storage-trees"), 3) <> "available" Then
                FailureText = "self-assignment storage observations are unavailable": Exit For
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
        RecordAnalysisFailure "fb-linter: self-assignment storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To StoreCount
        Dim As String Assignment = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        If FblintTsvField(Assignment, 2) <> "copy" OrElse FblintTsvField(Assignment, 4) <> "builtin" Then Continue For
        Dim As String LeftPayload = Schema27Value(Nodes(Stores(Slot).NodeBase + Stores(Slot).LeftRoot), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(LeftPayload, 0))
        If ClassId < 17 OrElse ClassId > 20 Then Continue For
        Dim As String Keys()
        If SelfAssignmentKeys(Stores(Slot), Nodes(), Keys(), WorkLeft, FailureText) = 0 Then Exit For
        If Len(Keys(Stores(Slot).LeftRoot)) = 0 OrElse Keys(Stores(Slot).LeftRoot) <> Keys(Stores(Slot).RightRoot) Then Continue For
        Dim As FormalSpanFinding Site
        If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit For
        WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount) = Site: PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "self-assignment traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-ASSIGN-005"
    Dim As String MessageText = "This built-in assignment repeats the same compiler-bound storage expression; check whether a self-copy is intended."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: self-assignment publication budget exceeded for " + RootPath: Exit Sub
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
' end of fb_linter_self_assignment_rules.bi
