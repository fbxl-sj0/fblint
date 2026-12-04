' Project: fb-linter comment presentation policies
' File: fb_linter_empty_comment_rules.bi
' Purpose: Review empty compiler-accepted physical line comments.
' Responsibilities: Verified text, separate group policies and atomic advice.
' This file intentionally does NOT parse REM, expand macros or delete comments.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EMPTY_COMMENT_RULES_BI
#Define FB_LINTER_EMPTY_COMMENT_RULES_BI

' One synchronous model epoch owns all scratch. The hash indexes source
' occurrences, not paths: repeated includes must not join different contexts.
Const EMPTY_COMMENT_SITE_LIMIT As LongInt = 100000
Const EMPTY_COMMENT_HASH_BUCKETS As Integer = 65536

Type EmptyCommentSite
    Site As FormalSpanFinding
    SourceRow As LongInt
    FirstByte As LongInt
    NextHash As LongInt
    GroupId As LongInt
    OwnLine As Integer
    IsEmpty As Integer
End Type

Function EmptyCommentBucket(ByVal SourceRow As LongInt, ByVal LineNumber As Integer) As Integer
    Return ((SourceRow Mod EMPTY_COMMENT_HASH_BUCKETS) * 31 + _
        (LineNumber Mod EMPTY_COMMENT_HASH_BUCKETS)) Mod EMPTY_COMMENT_HASH_BUCKETS
End Function

Function EmptyCommentNeighbor(Pending() As EmptyCommentSite, Heads() As LongInt, _
    ByVal SourceRow As LongInt, ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If LineNumber < 1 Then Return -1
    Dim As LongInt Slot = Heads(EmptyCommentBucket(SourceRow, LineNumber)) - 1
    Do While Slot >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comment group lookup budget exceeded": Return -1
        If Pending(Slot).SourceRow = SourceRow AndAlso Pending(Slot).OwnLine AndAlso _
           Pending(Slot).Site.LineNumber = LineNumber AndAlso Pending(Slot).Site.ColumnNumber = ColumnNumber Then Return Slot
        Slot = Pending(Slot).NextHash - 1
    Loop
    Return -1
End Function

Function EmptyCommentText(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByVal MarkerEnd As LongInt, ByRef OwnLine As Integer, ByRef IsEmpty As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt PrefixOffset = Cursor.Offset
    Dim As Integer UnitBytes = IIf(Cursor.UnitBytes = 0, 1, Cursor.UnitBytes)
    Dim As Integer BOMBytes = IIf(Cursor.UnitBytes > 0, Cursor.UnitBytes, IIf(Cursor.DeclaredUtf8, 3, 0))
    OwnLine = -1
    ' Native own-line indentation is spaces and tabs. No keyword or string
    ' parsing is needed: the compiler already accepted this exact marker.
    Do While PrefixOffset > BOMBytes
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comment prefix budget exceeded": Return 0
        If PrefixOffset < UnitBytes Then FailureText = "comment prefix unit is incomplete": Return 0
        PrefixOffset -= UnitBytes
        Dim As UInteger CodePoint = SourceUnicodeUnit(RawText, CInt(PrefixOffset + 1), UnitBytes, Cursor.BigEndian)
        If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
        If CodePoint <> 9 AndAlso CodePoint <> 32 Then OwnLine = 0: Exit Do
    Loop
    Cursor.Offset = MarkerEnd
    IsEmpty = -1
    Do While Cursor.Offset < Cursor.Limit
        Dim As UInteger CodePoint
        Dim As Integer ByteLength
        If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
        If SourceEndingWhitespaceCodePoint(CodePoint) = 0 Then IsEmpty = 0: Exit Do
        Cursor.Offset += ByteLength
    Loop
    Return -1
End Function

Function EmptyCommentStart(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef VerifiedCursor As KeywordContinuationCursor, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' Marker-only decoding validates the width, not the absolute start. Walk
    ' the original revision from a trusted BOM/line origin; reuse one cursor
    ' per verified file so normal comment-heavy input is scanned only once.
    If VerifiedCursor.LineNumber = 0 OrElse VerifiedCursor.Offset > Cursor.Offset Then
        Dim As KeywordContinuationCursor FreshCursor
        KeywordContinuationEncoding Cursor.FileRow, FreshCursor
        FreshCursor.LineNumber = 1: FreshCursor.Limit = Len(RawText)
        VerifiedCursor = FreshCursor
    End If
    Do While VerifiedCursor.Offset < Cursor.Offset
        If KeywordContinuationAdvance(RawText, VerifiedCursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If VerifiedCursor.Offset <> Cursor.Offset OrElse VerifiedCursor.LineNumber <> Cursor.LineNumber OrElse _
       VerifiedCursor.ColumnNumber <> Cursor.ColumnNumber Then
        FailureText = "comment marker bytes disagree with physical start coordinates": Return 0
    End If
    Return -1
End Function

Function EmptyCommentGroups(Pending() As EmptyCommentSite, Heads() As LongInt, _
    GroupHasText() As Integer, ByVal PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' Each physical own-line marker is visited once. Includes have separate
    ' source identities; column changes and intervening code split a group.
    ReDim GroupHasText(0 To PendingCount)
    Dim As LongInt GroupCount
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        If Pending(Slot).OwnLine = 0 OrElse Pending(Slot).GroupId > 0 Then Continue For
        GroupCount += 1
        Pending(Slot).GroupId = GroupCount
        GroupHasText(GroupCount) = (Pending(Slot).IsEmpty = 0)
        For Direction As Integer = -1 To 1 Step 2
            Dim As LongInt CurrentSlot = Slot
            Do
                Dim As LongInt OtherSlot = EmptyCommentNeighbor(Pending(), Heads(), Pending(Slot).SourceRow, _
                    Pending(CurrentSlot).Site.LineNumber + Direction, Pending(Slot).Site.ColumnNumber, WorkLeft, FailureText)
                If OtherSlot < 0 Then Exit Do
                If Pending(OtherSlot).GroupId > 0 Then FailureText = "comment group ownership is contradictory": Exit Do
                Pending(OtherSlot).GroupId = GroupCount
                GroupHasText(GroupCount) Or= (Pending(OtherSlot).IsEmpty = 0)
                CurrentSlot = OtherSlot
            Loop
        Next Direction
    Next Slot
    Return (Len(FailureText) = 0)
End Function

Function EmptyCommentModelReady(ByRef FailureText As String) As Integer
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "empty-comment policies require a complete native model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "accepted-line-comment-markers"), 3) <> "available" Then _
                FailureText = "accepted-comment marker capability is unavailable": Exit For
        Next ModuleOrdinal
    End If
    Return (Len(FailureText) = 0)
End Function

Function EmptyCommentPublish(Pending() As EmptyCommentSite, GroupHasText() As Integer, _
    ByVal PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer AllEmpty = RuleIsEnabled("FBL-DOC-EMPTY-001", "empty-comment-policy")
    Dim As Integer StandaloneEmpty = RuleIsEnabled("FBL-DOC-EMPTY-002", "empty-comment-policy")
    Dim As String MessageText = "Empty line comment; add useful text or review whether this separator is needed. No automatic deletion is safe."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If Pending(Slot).IsEmpty = 0 Then Continue For
        With Pending(Slot)
            If AllEmpty Then
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-DOC-EMPTY-001", MessageText) = 0 Then Exit For
            End If
            If StandaloneEmpty AndAlso GroupHasText(.GroupId) = 0 Then
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-DOC-EMPTY-002", MessageText) = 0 Then Exit For
            End If
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then FailureText = "comment publication budget exceeded": Return 0
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        If Pending(Slot).IsEmpty = 0 Then Continue For
        With Pending(Slot)
            If AllEmpty Then ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-DOC-EMPTY-001", MessageText, "empty-comment-policy"
            If StandaloneEmpty AndAlso GroupHasText(.GroupId) = 0 Then _
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-DOC-EMPTY-002", MessageText, "empty-comment-policy"
        End With
    Next Slot
    Return -1
End Function

Sub RunEmptyCommentChecks(ByRef RootPath As String)
    If SemanticEmptyCommentPoliciesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    EmptyCommentModelReady FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As Integer FileCount
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Comments can be much longer than their native marker records. Reserve
    ' four scalar/prefix visits per bounded verified source byte, rather than
    ' sizing text verification only from the sidecar's row count.
    WorkLeft += ByteCount * 4
    Dim As EmptyCommentSite Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt Heads(0 To EMPTY_COMMENT_HASH_BUCKETS - 1), PendingCount
    Dim As LongInt RowIndex = Schema27First("COM")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If PendingCount >= EMPTY_COMMENT_SITE_LIMIT Then FailureText = "comment site limit exceeded": Exit Do
        If PendingCount > UBound(Pending) Then
            Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
            If Capacity > EMPTY_COMMENT_SITE_LIMIT Then Capacity = EMPTY_COMMENT_SITE_LIMIT
            ReDim Preserve Pending(0 To Capacity - 1)
        End If
        Dim As LongInt LocationRow = Schema27Find("LOC", "comment", Schema27Value(RowIndex, 1), "marker")
        Dim As String MarkerText
        If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, MarkerText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
        Dim As String ExpectedMarker = IIf(Schema27Value(RowIndex, 3) = "rem", "rem", "'")
        If LCase(MarkerText) <> ExpectedMarker Then FailureText = "accepted comment marker disagrees with original bytes": Exit Do
        Dim As KeywordContinuationCursor Cursor
        If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
        If EmptyCommentStart(SourceBytes(Cursor.FileSlot), Cursor, VerifiedCursors(Cursor.FileSlot), WorkLeft, FailureText) = 0 Then Exit Do
        With Pending(PendingCount)
            .SourceRow = Cursor.SourceRow: .FirstByte = Cursor.Offset
            If EmptyCommentText(SourceBytes(Cursor.FileSlot), Cursor, Schema27Number(LocationRow, 10), _
                .OwnLine, .IsEmpty, WorkLeft, FailureText) = 0 Then Exit Do
        End With
        Dim As Integer Bucket = EmptyCommentBucket(Cursor.SourceRow, Pending(PendingCount).Site.LineNumber)
        Dim As LongInt OldSlot = Heads(Bucket) - 1
        Dim As Integer Duplicate
        Do While OldSlot >= 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "comment duplicate budget exceeded": Exit Do
            If Pending(OldSlot).SourceRow = Cursor.SourceRow AndAlso Pending(OldSlot).FirstByte = Pending(PendingCount).FirstByte Then
                Duplicate = -1: Exit Do
            End If
            OldSlot = Pending(OldSlot).NextHash - 1
        Loop
        If Len(FailureText) Then Exit Do
        If Duplicate = 0 Then
            Pending(PendingCount).NextHash = Heads(Bucket): Heads(Bucket) = PendingCount + 1
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer GroupHasText()
    If Len(FailureText) = 0 Then EmptyCommentGroups Pending(), Heads(), GroupHasText(), PendingCount, WorkLeft, FailureText
    If WorkLeft < 0 Then FailureText = "empty-comment work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If EmptyCommentPublish(Pending(), GroupHasText(), PendingCount, WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
End Sub

#EndIf
' end of fb_linter_empty_comment_rules.bi
