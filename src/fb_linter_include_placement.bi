' Project: fb-linter optional include placement policy
' File: fb_linter_include_placement.bi
' Purpose: Review textual includes outside native module/namespace scope.
' Responsibilities: Closed request evidence, exact owners and atomic advice.
' This file intentionally does NOT infer scope from text or relocate includes.
#Ifndef FB_LINTER_INCLUDE_PLACEMENT_BI
#Define FB_LINTER_INCLUDE_PLACEMENT_BI
#Include Once "fb_linter_required_includes.bi"

Function ParseNestedIncludeAllowlist(ByRef OriginText As String, ByRef ValueText As String) As String
    Return ParseRequiredIncludes(OriginText, ValueText)
End Function

' The native block can be a SCOPE/FOR/IF within the module procedure. Follow
' its real owner chain to the captured procedure, rather than treating each
' BASIC block as a Python function. A namespace is a module-like container;
' TYPE/UNION owners are not. No flag here means an include can safely move.
Private Function IncludePlacementNested(ByRef Payload As String, ByVal ModuleOrdinal As LongInt, _
    ByVal IsSource As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Len(Payload) > 128 OrElse FblintTsvFieldCount(Payload) <> 4 Then
        FailureText = "include scope payload is invalid": Return 0
    End If
    Dim As LongInt Owners(0 To 2), OwnerRows(0 To 2)
    For Index As Integer = 0 To 2
        Dim As String IdentityText = FblintTsvField(Payload, Index)
        If FblintParseSemanticInteger(IdentityText, Owners(Index)) = 0 OrElse _
           Schema20Decimal(IdentityText, 0) = 0 Then FailureText = "include scope identity is invalid": Return 0
        If Owners(Index) > 0 Then
            OwnerRows(Index) = Schema27Subject("symbol", IdentityText)
            If OwnerRows(Index) = 0 OrElse Schema27Rows(OwnerRows(Index)).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "include scope owner is missing or crosses modules": Return 0
            End If
        ElseIf IsSource Then
            FailureText = "source include has no native scope owner": Return 0
        End If
    Next Index
    Dim As String CompoundText = FblintTsvField(Payload, 3)
    Dim As LongInt CompoundId
    If FblintParseSemanticInteger(CompoundText, CompoundId) = 0 OrElse Schema20Decimal(CompoundText, 0) = 0 Then
        FailureText = "include construct identity is invalid": Return 0
    End If
    If IsSource = 0 Then Return 0 ' Preincludes can precede parser initialization.
    If Schema27Number(OwnerRows(0), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       (Schema27Number(OwnerRows(1), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
        Schema27Number(OwnerRows(1), 3) <> 15) OrElse _
       (Schema27Number(OwnerRows(2), 3) <> 8 AndAlso Schema27Number(OwnerRows(2), 3) <> 9 AndAlso _
        Schema27Number(OwnerRows(2), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT) Then
        FailureText = "include scope owner class is invalid": Return 0
    End If
    Dim As LongInt OwnerId = Owners(1), Visits
    Do While OwnerId <> Owners(0)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > Schema27RowCount Then
            FailureText = "include scope ancestry exceeded its bound": Return 0
        End If
        Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(OwnerId)))
        Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(OwnerId)))
        If Schema27Number(OwnerRow, 3) <> 15 OrElse TypeRow = 0 OrElse _
           Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then
            FailureText = "include block does not belong to its captured procedure": Return 0
        End If
        OwnerId = Schema27Number(TypeRow, 8)
    Loop
    Dim As LongInt ProcedureType = Schema27Find("T", LTrim(Str(Owners(0))))
    If ProcedureType = 0 Then FailureText = "include procedure snapshot is missing": Return 0
    Dim As Integer AggregateScope
    Visits = 0
    Do While CompoundId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > Schema27RowCount Then
            FailureText = "include construct ancestry exceeded its bound": Return 0
        End If
        Dim As LongInt CompoundRow = Schema27Find("BLK", LTrim(Str(CompoundId)))
        If CompoundRow = 0 OrElse Schema27Rows(CompoundRow).ModuleOrdinal <> ModuleOrdinal Then
            FailureText = "include construct owner is missing or crosses modules": Return 0
        End If
        Dim As String KindText = Schema27Value(CompoundRow, 5)
        If KindText = "type" OrElse KindText = "union" Then AggregateScope = -1
        CompoundId = Schema27Number(CompoundRow, 2)
    Loop
    Return ((Schema27Number(ProcedureType, 12) And VARIABLE_NAME_MODULE_PROC) = 0 OrElse _
        (Schema27Number(OwnerRows(2), 3) <> 8 AndAlso Schema27Number(OwnerRows(2), 3) <> 9) OrElse AggregateScope)
End Function

Sub RunIncludePlacementChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-INC-022"
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(RuleId, "include-placement") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: include placement needs complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M"), SourceTotal = Schema27Count("SRC")
    If ModuleCount < 1 OrElse SourceTotal < ModuleCount OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT Then
        RecordAnalysisFailure "fb-linter: include placement source count exceeds its bound for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-include-requests") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "include-request-scopes") = 0 Then
            RecordAnalysisFailure "fb-linter: include placement needs counted native include scopes for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String Entries(0 To REQUIRED_INCLUDE_LIMIT - 1), FailureText
    Dim As Integer EntryCount
    If RequiredIncludeEntries(Options.NestedIncludeAllowlist, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: nested include allowance " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = INCLUDE_NAME_WORK_LIMIT, ByteCount, RequestCount, ScopeCount
    Dim As IncludeNameSource Sources()
    ReDim Sources(0 To SourceTotal)
    Dim As Integer Heads(0 To INCLUDE_NAME_BUCKETS - 1), SourceCount, FileCount
    If IncludeNameSources(Sources(), Heads(), SourceCount, WorkLeft) = 0 Then FailureText = "include placement source closure is unavailable"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, RowIndex = Schema27First("INC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: RequestCount += 1
        If WorkLeft < 0 Then FailureText = "include placement request budget exceeded": Exit Do
        Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), Schema27Number(RowIndex, 2), WorkLeft)
        If Slot = 0 Then FailureText = "include placement request has no source owner": Exit Do
        With Sources(Slot)
            Dim As LongInt ModuleOrdinal = Schema27Rows(.RowIndex).ModuleOrdinal
            .SeenRequests += 1
            Dim As LongInt GlobalOwner = Schema27Find("S", .OwnerIdentity)
            If .SeenRequests > .ExpectedRequests OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(GlobalOwner, 3) <> 8 OrElse Schema27Number(GlobalOwner, 11) <> 0 OrElse _
               Schema27Rows(GlobalOwner).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "include placement request count/owner disagrees": Exit Do
            End If
            Dim As String RequestId = Schema27Value(RowIndex, 1), OutcomeText = Schema27Value(RowIndex, 5)
            If Schema20Choice(OutcomeText, "|opened|include-once|pragma-once|") = 0 Then
                FailureText = "include placement request did not successfully resolve": Exit Do
            End If
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-origin:" + RequestId)
            Dim As LongInt ScopeRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-scope:" + RequestId)
            Dim As String OriginText = Schema27Value(OriginRow, 4), Payload = Schema27Value(ScopeRow, 4)
            If OriginRow = 0 OrElse ScopeRow = 0 OrElse Schema27Rows(OriginRow).AliasIndex <> 0 OrElse _
               Schema27Rows(ScopeRow).AliasIndex <> 0 OrElse _
               Schema27Rows(OriginRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(ScopeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema20Choice(OriginText, "|source|compiler|") = 0 Then
                FailureText = "include placement origin/scope receipt is unavailable": Exit Do
            End If
            Dim As Integer IsNested = IncludePlacementNested(Payload, ModuleOrdinal, OriginText = "source", WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If OriginText = "source" Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "include", RequestId, "directive")
                If Schema27Value(LocationRow, 11) <> "mapped" Then LocationRow = Schema27Find("LOC", "include", RequestId, "invocation")
                If Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Number(LocationRow, 4) <> .Identity OrElse _
                   Schema27Rows(LocationRow).ModuleOrdinal <> ModuleOrdinal OrElse Len(Schema27Value(RowIndex, 3)) = 0 Then
                    FailureText = "include placement physical request origin is unavailable": Exit Do
                End If
                ' Validate quiet and allowed requests before policy. Generated
                ' headers are not exempt by filename: use this exact allowlist
                ' or the ordinary narrow source suppression when intentional.
                Dim As String RequestedPath = Schema27Value(RowIndex, 3)
                RequestedPath = FblintPathUtf8View(RequestedPath)
                For Index As Integer = 0 To EntryCount - 1
                    WorkLeft -= Len(RequestedPath) + Len(Entries(Index)) + 1
                    If RequestedPath = Entries(Index) Then IsNested = 0
                Next Index
                If IsNested Then
                    If PendingCount >= INCLUDE_NAME_FINDING_LIMIT Then FailureText = "include placement finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(.RowIndex, 3))
                    With Pending(PendingCount)
                        .Path = Schema27Value(FileRow, 2)
                        .LineNumber = CInt(Schema27Number(LocationRow, 5))
                        .ColumnNumber = CInt(Schema27Number(LocationRow, 6)) + 1
                    End With
                    PendingCount += 1
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "include placement scope closure budget exceeded": Exit Do
        If Left(Schema27Value(RowIndex, 3), Len("include-request-scope:")) = "include-request-scope:" Then ScopeCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ScopeCount <> RequestCount Then FailureText = "include scope receipt closure is incomplete"
    For Slot As Integer = 1 To SourceCount
        If Sources(Slot).SeenRequests <> Sources(Slot).ExpectedRequests Then FailureText = "include placement request closure is incomplete": Exit For
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "include placement work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Include directive is inside a procedure or TYPE/UNION scope; review whether this textual dependency belongs at module/namespace scope. Moving it can change declarations and macro state. No automatic relocation."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: include placement publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "include-placement"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_include_placement.bi
