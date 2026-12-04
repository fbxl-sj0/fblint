' Project: fb-linter compiler-owned portability policies
' File: fb_linter_assembler_policy.bi
' Purpose: Apply an explicitly selected restriction on inline assembly.
' Responsibilities: Accepted constructs, source ownership and atomic findings.
' This file intentionally does NOT parse instructions, infer safety or rewrite ASM.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ASSEMBLER_POLICY_BI
#Define FB_LINTER_ASSEMBLER_POLICY_BI

Const ASSEMBLER_POLICY_WORK_LIMIT As LongInt = 8000000
Const ASSEMBLER_POLICY_ROW_LIMIT As LongInt = 1000000

' -------------------------------------------------------------------------
' Physical keyword and macro-invocation anchors
' -------------------------------------------------------------------------

Function AssemblerPolicySite(ByVal BlockRow As LongInt, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OriginRow = Schema27Find("MR", "construct", Schema27Value(BlockRow, 1), "start")
    Dim As LongInt LocationRow
    If OriginRow > 0 Then
        If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
            Pending(PendingIndex).NameText, WorkLeft, FailureText) = 0 Then Return 0
    Else
        LocationRow = Schema27Find("LOC", "statement", Schema27Value(BlockRow, 3), "opening-token")
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "assembler source lookup budget exceeded": Return 0
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        ' __ASM is the QB keyword spelling; bare ASM can be a normal variable.
        ' Five keyword characters occupy at most twenty bytes in UTF-32. The
        ' native construct establishes eligibility, not this spelling check.
        If FileSlot > FileCount OrElse Schema27Value(LocationRow, 11) <> "mapped" OrElse _
           Schema27Number(LocationRow, 10) - Schema27Number(LocationRow, 9) > 20 OrElse _
           Schema27Number(LocationRow, 5) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Schema27Number(LocationRow, 6) >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "assembler physical opening is unavailable": Return 0
        End If
        Dim As String KeywordText
        If LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, KeywordText, WorkLeft, FailureText) = 0 Then Return 0
        KeywordText = UCase(KeywordText)
        If KeywordText <> "ASM" AndAlso KeywordText <> "__ASM" Then
            FailureText = "assembler physical opening disagrees with its native construct": Return 0
        End If
        Pending(PendingIndex).NameText = KeywordText
    End If
    Return DeniedNameAtLocation(LocationRow, PendingIndex, Pending(), SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Complete construct coverage and bounded publication
' -------------------------------------------------------------------------

Sub RunAssemblerPolicyChecks(ByRef RootPath As String)
    If SemanticAssemblerPolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: assembler policy requires complete compiler constructs for " + RootPath: Exit Sub
    End If
    If Schema27RowCount > ASSEMBLER_POLICY_ROW_LIMIT Then
        RecordAnalysisFailure "fb-linter: assembler policy row limit exceeded for " + RootPath: Exit Sub
    End If
    ' All scratch belongs to one synchronous root analysis. The opening index
    ' also checks that an accepted assembly dispatch has not lost its BLK.
    Dim As UByte Openings(Any)
    ReDim Openings(0 To Schema27RowCount)
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To Schema27Count("BLK"))
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt WorkLeft = ASSEMBLER_POLICY_WORK_LIMIT
    Dim As Integer FileCount, PendingCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assembler construct budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "assembly" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 3))
            If HeaderRow < 1 OrElse Openings(HeaderRow) <> 0 OrElse _
               Schema27Value(EndingRow, 2) <> "assembly" OrElse Schema27Value(EndingRow, 3) <> "parsed" Then
                FailureText = "assembler native opening coverage is incomplete": Exit Do
            End If
            Openings(HeaderRow) = 1
            If AssemblerPolicySite(RowIndex, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("STE")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assembler dispatch budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "assembly" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            If HeaderRow < 1 OrElse Openings(HeaderRow) = 0 Then
                FailureText = "assembler native construct coverage is incomplete": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: assembler publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PORT-001", "Selected portability policy disallows this compiler-confirmed inline assembly construct. Review a target-specific implementation or document an exception; no automatic rewrite is safe.", "portability"
    Next Slot
End Sub

#EndIf
' end of fb_linter_assembler_policy.bi
