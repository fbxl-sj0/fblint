' Project: fb-linter configured required-directive policy
' File: fb_linter_required_includes.bi
' Purpose: Check explicit per-root requirements against native include requests.
' Responsibilities: Closed request evidence, direct source ownership and advice.
' This file intentionally does NOT resolve aliases, insert headers or infer APIs.
#Ifndef FB_LINTER_REQUIRED_INCLUDES_BI
#Define FB_LINTER_REQUIRED_INCLUDES_BI
#Include Once "fb_linter_include_name_policy.bi"

' Configuration follows exact requested spelling. Case, separators, dot segments
' and filename whitespace are significant; compiler search paths are not keys.
' Windows UTF-8/ANSI byte aliases use the compiler's existing native path view.
Const REQUIRED_INCLUDE_LIMIT As Integer = 128
Const REQUIRED_INCLUDE_TEXT_LIMIT As Integer = 16384
Const REQUIRED_INCLUDE_PATH_LIMIT As Integer = 4096

Private Function RequiredIncludeEntries(ByRef ValueText As String, Entries() As String, _
    ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    If Len(ValueText) > REQUIRED_INCLUDE_TEXT_LIMIT Then FailureText = "list exceeds 16384 bytes": Return 0
    If Len(ValueText) = 0 Then Return -1
    Dim As Integer First = 1
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String EntryText = Mid(ValueText, First, Position - First)
        First = Position + 1
        If EntryCount >= REQUIRED_INCLUDE_LIMIT Then FailureText = "list exceeds 128 spellings": Return 0
        If Len(EntryText) = 0 OrElse Len(EntryText) > REQUIRED_INCLUDE_PATH_LIMIT Then
            FailureText = "include spelling must contain 1 to 4096 bytes": Return 0
        End If
        For Index As Integer = 1 To Len(EntryText)
            If Asc(EntryText, Index) < 32 OrElse Asc(EntryText, Index) = 127 Then
                FailureText = "include spelling contains a control character": Return 0
            End If
        Next Index
        EntryText = FblintPathUtf8View(EntryText)
        For Index As Integer = 0 To EntryCount - 1
            If Entries(Index) = EntryText Then FailureText = "duplicate include spelling": Return 0
        Next Index
        Entries(EntryCount) = EntryText: EntryCount += 1
    Next Position
    Return -1
End Function

Function ParseRequiredIncludes(ByRef OriginText As String, ByRef ValueText As String) As String
    Dim As String Entries(0 To REQUIRED_INCLUDE_LIMIT - 1), FailureText
    Dim As Integer EntryCount
    If RequiredIncludeEntries(ValueText, Entries(), EntryCount, FailureText) = 0 Then
        ' Fatal configuration validation must be visible to the caller.
        ' FB-LINTER: DISABLE-NEXT-LINE FBL012
        Print "fb-linter: "; OriginText; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

Sub RunRequiredIncludeChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-INC-021"
    If Len(Options.RequiredIncludes) = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(RuleId, "required-includes") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: required includes need complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M"), SourceTotal = Schema27Count("SRC")
    If ModuleCount < 1 OrElse SourceTotal < ModuleCount OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT Then
        RecordAnalysisFailure "fb-linter: required-include source count exceeds its bound for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-include-requests") = 0 Then
            RecordAnalysisFailure "fb-linter: required includes need counted-include-requests for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String Entries(0 To REQUIRED_INCLUDE_LIMIT - 1), FailureText
    Dim As Integer EntryCount
    If RequiredIncludeEntries(Options.RequiredIncludes, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: required-include configuration " + FailureText: Exit Sub
    End If
    If ModuleCount * EntryCount > INCLUDE_NAME_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: required-include policy table exceeds its bound for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = INCLUDE_NAME_WORK_LIMIT, ByteCount
    Dim As IncludeNameSource Sources()
    ReDim Sources(0 To SourceTotal)
    Dim As Integer Heads(0 To INCLUDE_NAME_BUCKETS - 1), SourceCount, FileCount
    If IncludeNameSources(Sources(), Heads(), SourceCount, WorkLeft) = 0 Then FailureText = "required-include source closure is unavailable"
    Dim As LongInt Roots()
    Dim As UByte Found()
    ReDim Roots(0 To ModuleCount)
    ' Bound both the policy bitmap and worst-case advice before allocating.
    ' Module count comes from retained M rows, not a transport footer total.
    ReDim Found(0 To ModuleCount * EntryCount)
    For Slot As Integer = 1 To SourceCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "required-include owner budget exceeded": Exit For
        Dim As LongInt ModuleOrdinal = Schema27Rows(Sources(Slot).RowIndex).ModuleOrdinal
        Dim As LongInt OwnerRow = Schema27Find("S", Sources(Slot).OwnerIdentity)
        If Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
           Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then
            FailureText = "required-include count has no module-global owner": Exit For
        End If
        If Schema27Number(Sources(Slot).RowIndex, 2) = 0 Then
            If Roots(ModuleOrdinal) <> 0 Then FailureText = "required-include module has multiple source roots": Exit For
            Roots(ModuleOrdinal) = Slot
        End If
    Next Slot
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Roots(ModuleOrdinal) = 0 Then FailureText = "required-include module has no source root": Exit For
    Next ModuleOrdinal
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt RowIndex = Schema27First("INC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "required-include request budget exceeded": Exit Do
        Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), Schema27Number(RowIndex, 2), WorkLeft)
        If Slot = 0 Then FailureText = "required-include request has no source owner": Exit Do
        With Sources(Slot)
            Dim As LongInt ModuleOrdinal = Schema27Rows(.RowIndex).ModuleOrdinal
            .SeenRequests += 1
            If .SeenRequests > .ExpectedRequests OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "required-include request count disagrees with its source": Exit Do
            End If
            Dim As String OutcomeText = Schema27Value(RowIndex, 5)
            If Schema20Choice(OutcomeText, "|opened|include-once|pragma-once|") = 0 Then
                FailureText = "required-include request did not successfully resolve": Exit Do
            End If
            Dim As String RequestId = Schema27Value(RowIndex, 1)
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-origin:" + RequestId)
            Dim As String OriginText = Schema27Value(OriginRow, 4)
            If OriginRow = 0 OrElse Schema27Rows(OriginRow).AliasIndex <> 0 OrElse _
               Schema27Rows(OriginRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema20Choice(OriginText, "|source|compiler|") = 0 Then
                FailureText = "required-include request origin is unavailable or ambiguous": Exit Do
            End If
            If OriginText = "source" Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "include", RequestId, "directive")
                If Schema27Value(LocationRow, 11) <> "mapped" Then LocationRow = Schema27Find("LOC", "include", RequestId, "invocation")
                If Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Number(LocationRow, 4) <> .Identity Then
                    FailureText = "required-include source request has no physical origin": Exit Do
                End If
            End If
            Dim As String Requested = FblintPathUtf8View(Schema27Value(RowIndex, 3))
            If Len(Requested) = 0 Then FailureText = "required-include request spelling is missing": Exit Do
            If OriginText = "source" AndAlso Roots(ModuleOrdinal) = Slot Then
                For Index As Integer = 0 To EntryCount - 1
                    WorkLeft -= Len(Requested) + Len(Entries(Index)) + 1
                    If WorkLeft < 0 Then FailureText = "required-include matching budget exceeded": Exit For
                    If Requested = Entries(Index) Then Found((ModuleOrdinal - 1) * EntryCount + Index) = 1
                Next Index
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then
        For Slot As Integer = 1 To SourceCount
            If Sources(Slot).SeenRequests <> Sources(Slot).ExpectedRequests Then
                FailureText = "required-include request coverage is incomplete": Exit For
            End If
        Next Slot
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Absence has no source token. Report the verified native root's 1:1 module
    ' anchor, not a guessed insertion point or an absent directive's fake range.
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As LongInt PendingCount
    ReDim Pending(0 To ModuleCount * EntryCount): ReDim Messages(0 To ModuleCount * EntryCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As LongInt SourceRow = Sources(Roots(ModuleOrdinal)).RowIndex
        Dim As String FilePath = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        For Index As Integer = 0 To EntryCount - 1
            WorkLeft -= 1
            If Found((ModuleOrdinal - 1) * EntryCount + Index) Then Continue For
            Pending(PendingCount).Path = FilePath: Pending(PendingCount).LineNumber = 1: Pending(PendingCount).ColumnNumber = 1
            Messages(PendingCount) = "Root has no active direct source include requesting configured spelling '" + Entries(Index) + _
                "'. Transitive and command-line includes do not satisfy this policy. No automatic insertion."
            PendingCount += 1
        Next Index
    Next ModuleOrdinal
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, 1, 1, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: required-include publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, 1, 1, RuleId, Messages(Slot), "required-includes"
    Next Slot
End Sub

#EndIf
' end of fb_linter_required_includes.bi
