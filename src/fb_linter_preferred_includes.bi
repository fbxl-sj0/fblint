' Project: fb-linter preferred include policy
' File: fb_linter_preferred_includes.bi
' Purpose: Apply project replacement advice to compiler-observed include requests.
' Responsibilities: Explicit maps, complete request closure and physical origins.
' This file intentionally does NOT resolve replacement files or rewrite directives.
#Ifndef FB_LINTER_PREFERRED_INCLUDES_BI
#Define FB_LINTER_PREFERRED_INCLUDES_BI

Const PREFERRED_INCLUDE_MAP_LIMIT As Integer = 128
Const PREFERRED_INCLUDE_PATH_LIMIT As Integer = 4096

Type PreferredIncludeEntry
    RequestedPath As String
    ReplacementPath As String
End Type

Type PreferredIncludeFinding
    Site As FormalSpanFinding
    PolicySlot As Integer
End Type

' -------------------------------------------------------------------------
' Explicit project configuration
' -------------------------------------------------------------------------

Private Function PreferredIncludeParse(ByRef ValueText As String, Entries() As PreferredIncludeEntry, _
    ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    ReDim Entries(0 To PREFERRED_INCLUDE_MAP_LIMIT - 1): EntryCount = 0
    If Len(ValueText) > 32768 Then FailureText = "preferred include map exceeds its input limit": Return 0
    For Position As Integer = 1 To Len(ValueText)
        If Asc(ValueText, Position) < 32 OrElse Asc(ValueText, Position) = 127 Then
            FailureText = "preferred include map contains a control character": Return 0
        End If
    Next Position
    Dim As Integer First = 1
    Do While First <= Len(ValueText)
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String Piece = Trim(Mid(ValueText, First, Last - First))
        First = Last + 1
        If Len(Piece) = 0 Then Continue Do
        Dim As Integer Separator = InStr(Piece, "|")
        If Separator < 2 OrElse Separator = Len(Piece) OrElse InStr(Separator + 1, Piece, "|") Then
            FailureText = "expected requested-path|replacement-path": Return 0
        End If
        Dim As String RequestedPath = Trim(Left(Piece, Separator - 1)), ReplacementPath = Trim(Mid(Piece, Separator + 1))
        If Len(RequestedPath) = 0 OrElse Len(ReplacementPath) = 0 OrElse _
           Len(RequestedPath) > PREFERRED_INCLUDE_PATH_LIMIT OrElse Len(ReplacementPath) > PREFERRED_INCLUDE_PATH_LIMIT OrElse _
           EntryCount >= PREFERRED_INCLUDE_MAP_LIMIT Then
            FailureText = "preferred include map count or path length is invalid": Return 0
        End If
        If RequestedPath = ReplacementPath Then FailureText = "preferred include replacement is identical to its request": Return 0
        For Previous As Integer = 0 To EntryCount - 1
            If Entries(Previous).RequestedPath = RequestedPath Then FailureText = "duplicate preferred include request": Return 0
        Next Previous
        Entries(EntryCount).RequestedPath = RequestedPath
        Entries(EntryCount).ReplacementPath = ReplacementPath
        EntryCount += 1
    Loop
    Return -1
End Function

Function ParsePreferredIncludes(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As PreferredIncludeEntry Entries()
    Dim As Integer EntryCount
    Dim As String FailureText
    If PreferredIncludeParse(ValueText, Entries(), EntryCount, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

' -------------------------------------------------------------------------
' Physical source anchors for both literal and macro-expanded requests
' -------------------------------------------------------------------------

Private Function PreferredIncludeSite(ByVal EventRow As LongInt, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = Schema27Value(EventRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "include", IdentityText, "directive")
    If Schema27Value(LocationRow, 11) <> "mapped" Then LocationRow = Schema27Find("LOC", "include", IdentityText, "invocation")
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse _
       Schema27Value(LocationRow, 4) <> Schema27Value(EventRow, 2) OrElse _
       Schema27Rows(LocationRow).ModuleOrdinal <> Schema27Rows(EventRow).ModuleOrdinal Then
        FailureText = "preferred include physical request origin unavailable": Return 0
    End If
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    If EndByte <= Cursor.Offset OrElse EndByte > Cursor.Limit OrElse _
       Cursor.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Cursor.ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "preferred include physical request range invalid": Return 0
    End If
    Site.Path = Schema27Value(Cursor.FileRow, 2)
    Site.LineNumber = Cursor.LineNumber: Site.ColumnNumber = Cursor.ColumnNumber + 1
    Cursor.Limit = EndByte
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(LocationRow, 7) OrElse Cursor.ColumnNumber <> Schema27Number(LocationRow, 8) Then
        FailureText = "preferred include bytes disagree with physical coordinates": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete counted request proof, followed by atomic advice
' -------------------------------------------------------------------------

Sub RunPreferredIncludeChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse Len(Options.PreferredIncludes) = 0 OrElse _
       RuleIsEnabled("FBL-INC-025", "include-policy") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: preferred includes require complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-include-requests") = 0 Then
            RecordAnalysisFailure "fb-linter: preferred include request contract unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = INCLUDE_NAME_WORK_LIMIT, SourceTotal = Schema27Count("SRC")
    If SourceTotal < 1 OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT OrElse Schema27Count("INC") > INCLUDE_NAME_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: preferred include input limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As PreferredIncludeEntry Entries()
    Dim As Integer EntryCount
    Dim As String FailureText
    If PreferredIncludeParse(Options.PreferredIncludes, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    Dim As IncludeNameSource Sources()
    ReDim Sources(0 To SourceTotal)
    Dim As Integer Heads(0 To INCLUDE_NAME_BUCKETS - 1), SourceCount, FileCount, PendingCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    If IncludeNameSources(Sources(), Heads(), SourceCount, WorkLeft) = 0 Then FailureText = "preferred include source closure unavailable"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As PreferredIncludeFinding Pending()
    ReDim Pending(0 To Schema27Count("INC"))
    Dim As LongInt RowIndex = Schema27First("INC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), Schema27Number(RowIndex, 2), WorkLeft)
        If Slot = 0 Then FailureText = "preferred include request has no source occurrence": Exit Do
        With Sources(Slot)
            .SeenRequests += 1
            If .SeenRequests > .ExpectedRequests OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.RowIndex).ModuleOrdinal Then
                FailureText = "preferred include request count mismatch": Exit Do
            End If
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-origin:" + IdentityText)
            Dim As String OriginText = Schema27Value(OriginRow, 4)
            If OriginRow = 0 OrElse Schema20Choice(OriginText, "|source|compiler|") = 0 OrElse _
               Schema27Rows(OriginRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "preferred include request origin unavailable": Exit Do
            End If
            Dim As String OutcomeText = Schema27Value(RowIndex, 5)
            If Schema20Choice(OutcomeText, "|opened|include-once|pragma-once|") = 0 Then
                FailureText = "preferred include request was not accepted": Exit Do
            End If
            ' A true compiler preinclude has no directive token or source
            ' coordinates. Relabeling a written request must not hide it.
            If OriginText = "compiler" Then
                If Schema27Number(RowIndex, 6) <> 0 OrElse Len(Schema27Value(RowIndex, 7)) OrElse _
                   Schema27Number(RowIndex, 8) <> 0 OrElse Schema27Number(RowIndex, 9) <> 0 OrElse _
                   Schema27Number(RowIndex, 10) <> 0 OrElse Schema27Number(RowIndex, 11) <> 0 OrElse _
                   Schema27Find("LOC", "include", IdentityText, "directive") > 0 OrElse _
                   Schema27Find("LOC", "include", IdentityText, "invocation") > 0 Then
                    FailureText = "preferred include compiler origin contradicts its source receipt": Exit Do
                End If
            End If
            If OriginText = "source" Then
                Dim As FormalSpanFinding Site
                ' Quiet requests also require healthy physical source anchors.
                ' A macro invocation establishes a report site, not editability.
                If PreferredIncludeSite(RowIndex, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As String RequestedPath = Schema27Value(RowIndex, 3)
                For PolicySlot As Integer = 0 To EntryCount - 1
                    WorkLeft -= Len(RequestedPath) + Len(Entries(PolicySlot).RequestedPath) + 1
                    If WorkLeft < 0 Then Exit For
                    ' The accepted request is the policy identity. Do not guess
                    ' from a resolved basename, host case folding or source text.
                    If RequestedPath <> Entries(PolicySlot).RequestedPath Then Continue For
                    Pending(PendingCount).Site = Site
                    Pending(PendingCount).PolicySlot = PolicySlot
                    PendingCount += 1: Exit For
                Next PolicySlot
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To SourceCount
        If Sources(Slot).SeenRequests <> Sources(Slot).ExpectedRequests Then FailureText = "preferred include request closure incomplete": Exit For
    Next Slot
    If WorkLeft < 0 Then FailureText = "preferred include work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    FileCount = 0: ByteCount = 0
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String RuleId = "FBL-INC-025"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        Dim As Integer PolicySlot = Pending(Slot).PolicySlot
        Dim As String MessageText = "Project policy prefers include '" + Entries(PolicySlot).ReplacementPath + _
            "' instead of '" + Entries(PolicySlot).RequestedPath + "'. Review API compatibility; no automatic rewrite."
        With Pending(Slot).Site
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: preferred include publication budget exceeded": Exit Sub
    For Slot As Integer = 0 To PendingCount - 1
        Dim As Integer PolicySlot = Pending(Slot).PolicySlot
        Dim As String MessageText = "Project policy prefers include '" + Entries(PolicySlot).ReplacementPath + _
            "' instead of '" + Entries(PolicySlot).RequestedPath + "'. Review API compatibility; no automatic rewrite."
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "include-policy"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_preferred_includes.bi
