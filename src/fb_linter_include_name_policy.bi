' Project: fb-linter include request portability
' File: fb_linter_include_name_policy.bi
' Purpose: Review non-ASCII paths actually requested by source include directives.
' Responsibilities: Counted request closure, physical origins and atomic findings.
' This file intentionally does NOT judge resolved directories or rename files.
#Ifndef FB_LINTER_INCLUDE_NAME_POLICY_BI
#Define FB_LINTER_INCLUDE_NAME_POLICY_BI

Const INCLUDE_NAME_WORK_LIMIT As LongInt = 134217728
' These analysis limits bound per-context scratch on 32-bit linter hosts.
Const INCLUDE_NAME_SOURCE_LIMIT As Integer = 100000
Const INCLUDE_NAME_FINDING_LIMIT As Integer = 250000
Const INCLUDE_NAME_BUCKETS As Integer = 65536

Type IncludeNameSource
    RowIndex As LongInt
    Identity As LongInt
    CountRow As LongInt
    OwnerIdentity As String
    ExpectedRequests As LongInt
    SeenRequests As LongInt
    NextSlot As Integer
End Type

' -------------------------------------------------------------------------
' Complete source-occurrence and include-request indexing
' -------------------------------------------------------------------------

Private Function IncludeNameFind(Sources() As IncludeNameSource, Heads() As Integer, _
    ByVal Identity As LongInt, ByRef WorkLeft As LongInt) As Integer
    If Identity < 1 Then Return 0
    Dim As Integer Slot = Heads(Identity Mod INCLUDE_NAME_BUCKETS)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Sources(Slot).Identity = Identity Then Return Slot
        Slot = Sources(Slot).NextSlot
    Loop
    Return 0
End Function

Private Function IncludeNameSources(Sources() As IncludeNameSource, Heads() As Integer, _
    ByRef SourceCount As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("SRC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SourceCount >= INCLUDE_NAME_SOURCE_LIMIT Then Return 0
        SourceCount += 1
        With Sources(SourceCount)
            .RowIndex = RowIndex: .Identity = Schema27Number(RowIndex, 1)
            Dim As Integer Bucket = .Identity Mod INCLUDE_NAME_BUCKETS
            .NextSlot = Heads(Bucket): Heads(Bucket) = SourceCount
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 22) = "include-request-count:" Then
            Dim As String IdentityText = Mid(PropertyText, 23)
            If Schema20Decimal(IdentityText, 0) = 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema20Decimal(Schema27Value(RowIndex, 4), 0) = 0 Then Return 0
            Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), ValLng(IdentityText), WorkLeft)
            If Slot = 0 Then Return 0
            With Sources(Slot)
                If .CountRow > 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.RowIndex).ModuleOrdinal Then Return 0
                .CountRow = RowIndex: .OwnerIdentity = Schema27Value(RowIndex, 2)
                .ExpectedRequests = Schema27Number(RowIndex, 4)
                If .ExpectedRequests > 1000000 Then Return 0
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To SourceCount
        If Sources(Slot).CountRow = 0 Then Return 0
    Next Slot
    Return -1
End Function

Private Function IncludeNameHasNonAscii(ByRef RequestedPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Result
    WorkLeft -= Len(RequestedPath)
    If WorkLeft < 0 Then Return 0
    ' ASCII identity is byte-exact in UTF-8 and native legacy encodings alike.
    ' No decoder, basename extraction or resolved-path substitution is needed.
    For Position As Integer = 1 To Len(RequestedPath)
        If Asc(RequestedPath, Position) > 127 Then Result = -1
    Next Position
    Return Result
End Function

' -------------------------------------------------------------------------
' Physical reports, after all quiet and positive requests have been checked
' -------------------------------------------------------------------------

Sub RunIncludeNamePolicyChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-FILE-NAME-002", "filename-policy") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: include-name policy requires complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "counted-include-requests"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: include-name request contract unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = INCLUDE_NAME_WORK_LIMIT, SourceTotal = Schema27Count("SRC")
    If SourceTotal < 1 OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT Then
        RecordAnalysisFailure "fb-linter: include-name source limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As IncludeNameSource Sources(Any)
    ReDim Sources(0 To SourceTotal)
    Dim As Integer Heads(0 To INCLUDE_NAME_BUCKETS - 1), SourceCount, FileCount, PendingCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    If IncludeNameSources(Sources(), Heads(), SourceCount, WorkLeft) = 0 Then FailureText = "include-name source closure unavailable"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To 255)
    Dim As LongInt RowIndex = Schema27First("INC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), Schema27Number(RowIndex, 2), WorkLeft)
        If Slot = 0 Then FailureText = "include-name request has no source occurrence": Exit Do
        With Sources(Slot)
            .SeenRequests += 1
            If .SeenRequests > .ExpectedRequests OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.RowIndex).ModuleOrdinal Then
                FailureText = "include-name request count mismatch": Exit Do
            End If
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-origin:" + IdentityText)
            Dim As String OriginText = Schema27Value(OriginRow, 4)
            If OriginRow = 0 OrElse Schema20Choice(OriginText, "|source|compiler|") = 0 OrElse _
               Schema27Rows(OriginRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "include-name request origin unavailable": Exit Do
            End If
            ' A command-line preinclude has no written source directive. Its
            ' explicit producer origin excludes it, not an absent location.
            If OriginText = "source" Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "include", IdentityText, "directive")
                If Schema27Value(LocationRow, 11) <> "mapped" Then LocationRow = Schema27Find("LOC", "include", IdentityText, "invocation")
                If Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Number(LocationRow, 4) <> .Identity Then
                    FailureText = "include-name physical request origin unavailable": Exit Do
                End If
                Dim As String RequestedPath = Schema27Value(RowIndex, 3)
                If Len(RequestedPath) = 0 Then FailureText = "include-name request spelling unavailable": Exit Do
                If IncludeNameHasNonAscii(RequestedPath, WorkLeft) Then
                    If PendingCount >= INCLUDE_NAME_FINDING_LIMIT Then FailureText = "include-name finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(.RowIndex, 3))
                    Pending(PendingCount).Path = Schema27Value(FileRow, 2)
                    Pending(PendingCount).LineNumber = CInt(Schema27Number(LocationRow, 5))
                    Pending(PendingCount).ColumnNumber = CInt(Schema27Number(LocationRow, 6)) + 1
                    PendingCount += 1
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To SourceCount
        If Sources(Slot).SeenRequests <> Sources(Slot).ExpectedRequests Then FailureText = "include-name request closure incomplete": Exit For
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "include-name work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-FILE-NAME-002"
    Dim As String MessageText = "Include request contains a non-ASCII path character; review toolchain/filesystem portability. Optional naming policy, not an invalid identifier or file."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: include-name publication budget exceeded": Exit Sub
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "filename-policy"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_include_name_policy.bi
