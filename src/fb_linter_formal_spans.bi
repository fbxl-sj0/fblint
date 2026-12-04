' Project: fb-linter declaration presentation policies
' File: fb_linter_formal_spans.bi
' Purpose: Review one compiler-parsed formal spanning physical source lines.
' Responsibilities: Complete receipts, fresh sources and atomic finding publication.
' This file intentionally does NOT split parameter lists or rewrite declarations.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FORMAL_SPANS_BI
#Define FB_LINTER_FORMAL_SPANS_BI

' All state is local to one accepted root. Hash each source once, release its
' temporary bytes immediately, and bound both repeated work and total input.
' The semantic reader already limits a model to SCHEMA27_ROW_LIMIT rows. API
' rules make several verified passes over those rows, so their work allowance
' must scale with an accepted model instead of rejecting ordinary large roots.
Const FORMAL_SPAN_MIN_WORK As LongInt = 1000000
Const FORMAL_SPAN_WORK_PER_ROW As LongInt = 32
Const FORMAL_SPAN_FILE_LIMIT As Integer = 4096
Const FORMAL_SPAN_BYTE_LIMIT As LongInt = 67108864

Function FormalSpanWorkBudget() As LongInt
    If Schema27RowCount < 0 OrElse Schema27RowCount > SCHEMA27_ROW_LIMIT Then Return 0
    If Schema27RowCount <= FORMAL_SPAN_MIN_WORK \ FORMAL_SPAN_WORK_PER_ROW Then _
        Return FORMAL_SPAN_MIN_WORK
    Return Schema27RowCount * FORMAL_SPAN_WORK_PER_ROW
End Function

Type FormalSpanFinding
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    NameText As String
End Type

Function VerifyFormalSpanFile(ByVal FileRow As LongInt, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, ByRef ByteCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For Slot As Integer = 1 To FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal source lookup budget exceeded": Return 0
        If VerifiedFiles(Slot) = FileRow Then Return -1
    Next Slot
    Dim As LongInt FileBytes = Schema27Number(FileRow, 3)
    If FileRow = 0 OrElse FileBytes < 0 OrElse FileBytes > FORMAL_SPAN_BYTE_LIMIT - ByteCount OrElse _
       FileCount >= FORMAL_SPAN_FILE_LIMIT Then
        FailureText = "formal source input budget exceeded": Return 0
    End If
    Dim As String FilePath = Schema27Value(FileRow, 2), RawText
    If FixReadBytes(FilePath, RawText) = 0 OrElse Len(RawText) <> FileBytes Then
        FailureText = "formal source revision is unavailable": Return 0
    End If
    If SourceRevisionDigest(RawText) <> Schema27Value(FileRow, 4) Then
        FailureText = "formal source revision changed": Return 0
    End If
    ByteCount += FileBytes
    FileCount += 1
    VerifiedFiles(FileCount) = FileRow
    Return -1
End Function

Sub RunFormalParameterSpanChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-STYLE-011", "style") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "formal parameter policy requires a complete compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "formal parameter spans are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) > 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic <> 0 Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As LongInt ByteCount, WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal declaration work budget exceeded": Exit Do
        If Schema20Choice(Schema27Value(RowIndex, 3), "|parameter-prototype|parameter-definition|") <> 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "formal")
            ' Generated formals have an explicit different kind. They cannot
            ' prove an editable physical extent, even when the name is written.
            If LocationRow > 0 Then
                If Schema27Value(LocationRow, 11) <> "mapped" Then
                    FailureText = "formal physical coordinates are unverified": Exit Do
                End If
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
                Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As LongInt FirstLine = Schema27Number(LocationRow, 5), LastLine = Schema27Number(LocationRow, 7)
                Dim As LongInt FirstColumn = Schema27Number(LocationRow, 6)
                If FirstLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse LastLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
                   FirstColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
                    FailureText = "formal reporting coordinates exceed the supported range": Exit Do
                End If
                If FirstLine <> LastLine Then
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    With Pending(PendingCount)
                        .Path = Schema27Value(FileRow, 2)
                        .LineNumber = CInt(FirstLine): .ColumnNumber = CInt(FirstColumn + 1)
                        .NameText = Schema27Value(RowIndex, 4)
                    End With
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ' The shared publisher deduplicates findings across independently compiled
    ' roots. Reserve its worst-case comparisons before publishing any warning.
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: formal finding publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-STYLE-011", CategoryText = "style", MessageText
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            MessageText = "One formal parameter spans physical lines; keep its mode, name, type and default together where practical."
            If Len(.NameText) > 0 Then MessageText += " Parameter: " + .NameText + "."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_formal_spans.bi
