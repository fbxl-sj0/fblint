'
' Project: fb-linter source repair
' --------------------------------
'
' File: fb_linter_fix_rules.bi
'
' Purpose:
'
'     Apply opt-in, deterministic repairs for diagnostics whose exact source
'     replacement is known without changing FreeBASIC program behavior.
'     This is a private implementation include owned by fb_linter.bas.
'
' Responsibilities:
'
'     - preserve source bytes outside explicitly repaired spans
'     - preserve UTF-8 markers, mixed line endings, and final-newline state
'     - honor narrow line suppressions while collecting repairs
'     - detect overlapping or stale edits before writing
'     - replace repaired files through a recoverable same-directory swap
'     - record exact safe-layout edits for applied and dry-run reports
'     - report repair failures to the command-line caller
'
' Ownership:
'
'     - every binary file number is closed by the routine that opens it
'     - temporary and backup files belong to one repair operation and are
'       removed after success or retained only when needed for recovery
'
' This file intentionally does NOT contain:
'
'     - speculative semantic rewrites
'     - ambiguous tab expansion or line wrapping
'     - diagnostic policy or style block classification
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifdef __FB_WIN32__
#Include Once "crt/process.bi"
#Else
#Include Once "crt/unistd.bi"
#EndIf

Const FIX_INITIAL_EDIT_CAPACITY As Integer = 32
Const FIX_READ_ONLY_ATTRIBUTE As Integer = 1
Const FIX_MAX_SIBLING_PATH_ATTEMPTS As Integer = 1000
Const FIX_MAX_STRING_LENGTH As LongInt = 2147483646LL

Type SourceFixEdit
    LineNumber As Integer
    StartColumn As Integer
    RemoveLength As Integer
    ReplacementText As String
    RuleId As String
End Type

Type SourceFixReport
    Path As String
    LineNumber As Integer
    StartColumn As Integer
    RemoveLength As Integer
    ReplacementText As String
    RuleId As String
    Applicability As String
    FixType As String
    Applied As Integer
End Type

Type FixSourceLine
    Text As String
    Ending As String
End Type

' Module-owned shared state is reset before each single-threaded file repair.
ReDim Shared SourceFixEdits(0 To FIX_INITIAL_EDIT_CAPACITY - 1) As SourceFixEdit
Dim Shared As Integer SourceFixEditCount
Dim Shared As Integer FixedSourceFileCount
Dim Shared As Integer AppliedSourceFixCount
ReDim Shared SourceFixReports(0 To FIX_INITIAL_EDIT_CAPACITY - 1) As SourceFixReport
Dim Shared As Integer SourceFixReportCount
Dim Shared As Integer PlannedSourceFileCount
Dim Shared As Integer PlannedSourceFixCount

' -------------------------------------------------------------------------
' Exact-byte input and physical-line storage
' -------------------------------------------------------------------------

Function FixReadBytes(ByRef FilePath As String, ByRef RawText As String) As Integer
    Dim As Integer FileNumber
    Dim As LongInt FileLength

    RawText = ""
    FileNumber = FreeFile

    If Open(SourceReadPath(FilePath) For Binary Access Read As #FileNumber) <> 0 Then
        Return 0
    End If

    FileLength = LOF(FileNumber)

    If FileLength < 0 OrElse FileLength > FIX_MAX_STRING_LENGTH Then
        Close #FileNumber
        Return 0
    End If

    If FileLength > 0 Then
        RawText = Space(CInt(FileLength))

        If Get(FileNumber, 1, RawText) <> 0 Then
            Close #FileNumber
            RawText = ""
            Return 0
        End If
    End If

    Close #FileNumber
    Return -1
End Function

Function FixSplitPhysicalLines(ByRef RawText As String, _
    Lines() As FixSourceLine, ByRef LineCount As Integer) As Integer

    Dim As Integer I
    Dim As Integer LineStart
    Dim As Integer ScanPosition
    Dim As Integer RawLength

    RawLength = Len(RawText)
    LineCount = 0
    ScanPosition = 1

    /'
        Count physical records before allocating. A terminating newline ends
        the final record and does not invent another empty source line.
    '/
    Do While ScanPosition <= RawLength
        Do While ScanPosition <= RawLength
            If Mid(RawText, ScanPosition, 1) = Chr(13) OrElse _
               Mid(RawText, ScanPosition, 1) = Chr(10) Then
                Exit Do
            End If

            ScanPosition += 1
        Loop

        LineCount += 1

        If ScanPosition <= RawLength Then
            If Mid(RawText, ScanPosition, 1) = Chr(13) AndAlso _
               ScanPosition < RawLength AndAlso _
               Mid(RawText, ScanPosition + 1, 1) = Chr(10) Then
                ScanPosition += 2
            Else
                ScanPosition += 1
            End If
        End If
    Loop

    If LineCount = 0 Then
        ReDim Lines(0 To 0) As FixSourceLine
        Return -1
    End If

    ReDim Lines(0 To LineCount - 1) As FixSourceLine
    ScanPosition = 1
    I = 0

    Do While ScanPosition <= RawLength
        LineStart = ScanPosition

        Do While ScanPosition <= RawLength
            If Mid(RawText, ScanPosition, 1) = Chr(13) OrElse _
               Mid(RawText, ScanPosition, 1) = Chr(10) Then
                Exit Do
            End If

            ScanPosition += 1
        Loop

        Lines(I).Text = Mid(RawText, LineStart, ScanPosition - LineStart)

        If ScanPosition <= RawLength Then
            If Mid(RawText, ScanPosition, 1) = Chr(13) AndAlso _
               ScanPosition < RawLength AndAlso _
               Mid(RawText, ScanPosition + 1, 1) = Chr(10) Then
                Lines(I).Ending = Chr(13) + Chr(10)
                ScanPosition += 2
            Else
                Lines(I).Ending = Mid(RawText, ScanPosition, 1)
                ScanPosition += 1
            End If
        End If

        I += 1
    Loop

    Return -1
End Function

Function FixLineWithoutUtf8Marker(ByRef LineText As String, _
    ByVal LineNumber As Integer) As String

    If LineNumber <> 1 OrElse Len(LineText) < UTF8_BOM_BYTE_COUNT Then
        Return LineText
    End If

    If Asc(Mid(LineText, 1, 1)) = UTF8_BOM_FIRST_BYTE AndAlso _
       Asc(Mid(LineText, 2, 1)) = UTF8_BOM_SECOND_BYTE AndAlso _
       Asc(Mid(LineText, 3, 1)) = UTF8_BOM_THIRD_BYTE Then
        Return Mid(LineText, UTF8_BOM_BYTE_COUNT + 1)
    End If

    Return LineText
End Function

' -------------------------------------------------------------------------
' Repair collection
' -------------------------------------------------------------------------

Sub RecordSourceFix(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal StartColumn As Integer, _
    ByVal RemoveLength As Integer, ByRef ReplacementText As String, _
    ByRef RuleId As String)

    Dim As Integer I

    If LineNumber <= 0 OrElse StartColumn <= 0 OrElse RemoveLength < 0 Then
        Exit Sub
    End If

    If RuleIsEnabled(RuleId, "format") = 0 Then Exit Sub
    If Options.FixType <> "all" AndAlso Options.FixType <> "layout" Then Exit Sub
    If FindingIsSuppressed(FilePath, LineNumber, RuleId) Then Exit Sub

    /'
        Multiple analysis paths may prove the same replacement. Keeping only
        one copy prevents a valid edit from appearing to overlap with itself.
    '/
    For I = 0 To SourceFixEditCount - 1
        If SourceFixEdits(I).LineNumber = LineNumber AndAlso _
           SourceFixEdits(I).StartColumn = StartColumn AndAlso _
           SourceFixEdits(I).RemoveLength = RemoveLength AndAlso _
           SourceFixEdits(I).ReplacementText = ReplacementText Then
            Exit Sub
        End If
    Next I

    If SourceFixEditCount > UBound(SourceFixEdits) Then
        ReDim Preserve SourceFixEdits( _
            0 To (UBound(SourceFixEdits) * 2) + 16) As SourceFixEdit
    End If

    SourceFixEdits(SourceFixEditCount).LineNumber = LineNumber
    SourceFixEdits(SourceFixEditCount).StartColumn = StartColumn
    SourceFixEdits(SourceFixEditCount).RemoveLength = RemoveLength
    SourceFixEdits(SourceFixEditCount).ReplacementText = ReplacementText
    SourceFixEdits(SourceFixEditCount).RuleId = RuleId
    SourceFixEditCount += 1
End Sub

Sub FixRecordReports(ByRef FilePath As String, ByVal Applied As Integer)
    Dim As Integer I

    For I = 0 To SourceFixEditCount - 1
        If SourceFixReportCount > UBound(SourceFixReports) Then
            ' Geometric growth keeps report collection amortized linear. FB-LINTER: DISABLE-NEXT-LINE FBL523
            ReDim Preserve SourceFixReports( _
                0 To (UBound(SourceFixReports) * 2) + 16) As SourceFixReport
        End If

        SourceFixReports(SourceFixReportCount).Path = FilePath
        SourceFixReports(SourceFixReportCount).LineNumber = _
            SourceFixEdits(I).LineNumber
        SourceFixReports(SourceFixReportCount).StartColumn = _
            SourceFixEdits(I).StartColumn
        SourceFixReports(SourceFixReportCount).RemoveLength = _
            SourceFixEdits(I).RemoveLength
        SourceFixReports(SourceFixReportCount).ReplacementText = _
            SourceFixEdits(I).ReplacementText
        SourceFixReports(SourceFixReportCount).RuleId = _
            SourceFixEdits(I).RuleId
        SourceFixReports(SourceFixReportCount).Applicability = "safe"
        SourceFixReports(SourceFixReportCount).FixType = "layout"
        SourceFixReports(SourceFixReportCount).Applied = Applied
        SourceFixReportCount += 1
    Next I
End Sub

Sub FixCollectLineSuppressions(ByRef FilePath As String, _
    Lines() As FixSourceLine, ByVal LineCount As Integer)

    Dim As Integer I
    Dim As Integer BlockCommentDepth
    Dim As String WorkLine

    ResetLintSuppressions FilePath
    BlockCommentDepth = 0

    For I = 0 To LineCount - 1
        WorkLine = FixLineWithoutUtf8Marker(Lines(I).Text, I + 1)
        RecordLintSuppression I + 1, WorkLine, BlockCommentDepth
        WorkLine = StripBlockCommentsWithState(WorkLine, BlockCommentDepth)
    Next I
End Sub

Function FixTrailingWhitespaceBoundaries(Lines() As FixSourceLine, ByVal LineCount As Integer) As Integer
    Dim As Integer BlockDepth, OptionEscapeActive
    Dim As String WorkLine, MaskedLine
    For LineIndex As Integer = 0 To LineCount - 1
        WorkLine = FixLineWithoutUtf8Marker(Lines(LineIndex).Text, LineIndex + 1)
        If SourceMaskLine(WorkLine, BlockDepth, OptionEscapeActive, MaskedLine) = 0 Then Return 0
        If StartsWithText(Trim(MaskedLine), "OPTION NOKEYWORD") Then Return 0
    Next LineIndex
    ' FBC can accept an unterminated literal with a warning. Its apparent
    ' trailing spaces are then string data. Unknown literal or keyword state
    ' declines this repair instead of changing the accepted program's value.
    Return (BlockDepth = 0)
End Function

Sub FixCollectTrailingWhitespace(ByRef FilePath As String, _
    Lines() As FixSourceLine, ByVal LineCount As Integer)

    Dim As Integer I
    Dim As Integer LastContentColumn
    Dim As String RuleId
    Dim As String ReplacementText

    RuleId = "FBL001"
    ReplacementText = ""
    If RuleIsEnabled(RuleId, "format") = 0 Then Exit Sub
    If FixTrailingWhitespaceBoundaries(Lines(), LineCount) = 0 Then Exit Sub

    For I = 0 To LineCount - 1
        LastContentColumn = Len(Lines(I).Text)

        Do While LastContentColumn > 0
            If Mid(Lines(I).Text, LastContentColumn, 1) <> " " AndAlso _
               Mid(Lines(I).Text, LastContentColumn, 1) <> _
                   Chr(ASCII_HORIZONTAL_TAB) Then
                Exit Do
            End If

            LastContentColumn -= 1
        Loop

        If LastContentColumn < Len(Lines(I).Text) Then
            RecordSourceFix FilePath, I + 1, LastContentColumn + 1, _
                Len(Lines(I).Text) - LastContentColumn, ReplacementText, RuleId
        End If
    Next I
End Sub

' -------------------------------------------------------------------------
' Edit validation and reconstruction
' -------------------------------------------------------------------------

Function FixEditSortsBefore(ByRef LeftEdit As SourceFixEdit, _
    ByRef RightEdit As SourceFixEdit) As Integer

    If LeftEdit.LineNumber < RightEdit.LineNumber Then Return -1
    If LeftEdit.LineNumber > RightEdit.LineNumber Then Return 0

    If LeftEdit.StartColumn > RightEdit.StartColumn Then Return -1
    If LeftEdit.StartColumn < RightEdit.StartColumn Then Return 0

    If LeftEdit.RemoveLength > RightEdit.RemoveLength Then Return -1
    Return 0
End Function

Sub FixSortEdits()
    Dim As Integer I
    Dim As Integer J
    Dim As SourceFixEdit PendingEdit

    For I = 1 To SourceFixEditCount - 1
        PendingEdit = SourceFixEdits(I)
        J = I - 1

        Do While J >= 0
            If FixEditSortsBefore(PendingEdit, SourceFixEdits(J)) = 0 Then
                Exit Do
            End If

            SourceFixEdits(J + 1) = SourceFixEdits(J)
            J -= 1
        Loop

        SourceFixEdits(J + 1) = PendingEdit
    Next I
End Sub

Function FixApplyCollectedEdits(ByRef FilePath As String, _
    Lines() As FixSourceLine, ByVal LineCount As Integer, _
    ByRef RepairedText As String) As Integer

    Dim As Integer I
    Dim As Integer CurrentLine
    Dim As Integer OriginalLineLength
    Dim As Integer PreviousEditStart
    Dim As Integer OutputPosition
    Dim As LongInt RepairedLength
    Dim As String WorkLine

    FixSortEdits
    CurrentLine = 0
    OriginalLineLength = 0
    PreviousEditStart = 0

    For I = 0 To SourceFixEditCount - 1
        If SourceFixEdits(I).LineNumber < 1 OrElse _
           SourceFixEdits(I).LineNumber > LineCount Then
            Print "fb-linter: refusing invalid repair line in "; FilePath
            Return 0
        End If

        If SourceFixEdits(I).LineNumber <> CurrentLine Then
            CurrentLine = SourceFixEdits(I).LineNumber
            OriginalLineLength = Len(Lines(CurrentLine - 1).Text)
            PreviousEditStart = OriginalLineLength + 2
        End If

        If SourceFixEdits(I).StartColumn > OriginalLineLength + 1 OrElse _
           SourceFixEdits(I).RemoveLength > _
               OriginalLineLength - SourceFixEdits(I).StartColumn + 1 Then
            Print "fb-linter: refusing out-of-range repair in "; FilePath; _
                " at line "; CurrentLine
            Return 0
        End If

        If SourceFixEdits(I).StartColumn + _
           SourceFixEdits(I).RemoveLength > PreviousEditStart Then
            Print "fb-linter: refusing overlapping repairs in "; FilePath; _
                " at line "; CurrentLine
            Return 0
        End If

        WorkLine = Lines(CurrentLine - 1).Text
        Lines(CurrentLine - 1).Text = _
            Left(WorkLine, SourceFixEdits(I).StartColumn - 1) + _
            SourceFixEdits(I).ReplacementText + _
            Mid(WorkLine, SourceFixEdits(I).StartColumn + _
                SourceFixEdits(I).RemoveLength)
        PreviousEditStart = SourceFixEdits(I).StartColumn
    Next I

    RepairedLength = 0

    For I = 0 To LineCount - 1
        RepairedLength += Len(Lines(I).Text)
        RepairedLength += Len(Lines(I).Ending)

        If RepairedLength > FIX_MAX_STRING_LENGTH Then
            Print "fb-linter: repaired source is too large to write: "; FilePath
            Return 0
        End If
    Next I

    RepairedText = Space(CInt(RepairedLength))
    OutputPosition = 1

    For I = 0 To LineCount - 1
        If Len(Lines(I).Text) <> 0 Then
            ' The destination is pre-sized to the validated exact byte count. FB-LINTER: DISABLE-NEXT-LINE FBL514
            Mid(RepairedText, OutputPosition, Len(Lines(I).Text)) = _
                Lines(I).Text
            OutputPosition += Len(Lines(I).Text)
        End If

        If Len(Lines(I).Ending) <> 0 Then
            ' The destination is pre-sized to the validated exact byte count. FB-LINTER: DISABLE-NEXT-LINE FBL514
            Mid(RepairedText, OutputPosition, Len(Lines(I).Ending)) = _
                Lines(I).Ending
            OutputPosition += Len(Lines(I).Ending)
        End If
    Next I

    Return -1
End Function

' -------------------------------------------------------------------------
' Recoverable file replacement
' -------------------------------------------------------------------------

Function FixUnusedSiblingPath(ByRef FilePath As String, _
    ByRef SuffixText As String) As String

    Dim As Integer I
    Dim As String CandidatePath

    For I = 0 To FIX_MAX_SIBLING_PATH_ATTEMPTS - 1
        ' Each bounded iteration replaces the candidate rather than appending to it. FB-LINTER: DISABLE-NEXT-LINE FBL503
        CandidatePath = FilePath + ".fblint-" + _
            LTrim(Str(GetPid())) + SuffixText

        ' At most one short numeric suffix is appended to the rebuilt candidate. FB-LINTER: DISABLE-NEXT-LINE FBL503
        If I <> 0 Then CandidatePath += "." + LTrim(Str(I))
        If PathExists(CandidatePath) = 0 Then Return CandidatePath
    Next I

    Return ""
End Function

Function FixDeleteKnownFile(ByRef FilePath As String) As Integer
    If PathExists(FilePath) = 0 Then Return -1
    If Kill(FilePath) <> 0 Then Return 0

    Return -1
End Function

Function FixWriteVerifiedTemporaryFile(ByRef TempPath As String, _
    ByRef RepairedText As String) As Integer

    Dim As Integer FileNumber
    Dim As Integer WriteFailed
    Dim As String VerifyText

    FileNumber = FreeFile

    If Open(TempPath For Binary Access Write As #FileNumber) <> 0 Then
        Return 0
    End If

    If Len(RepairedText) <> 0 Then
        If Put(FileNumber, 1, RepairedText) <> 0 Then WriteFailed = -1
    End If

    Close #FileNumber

    If WriteFailed <> 0 Then
        FixDeleteKnownFile TempPath
        Return 0
    End If

    If FixReadBytes(TempPath, VerifyText) = 0 OrElse _
       VerifyText <> RepairedText Then
        FixDeleteKnownFile TempPath
        Return 0
    End If

    Return -1
End Function

Function FixReplaceSourceFile(ByRef FilePath As String, _
    ByRef OriginalText As String, ByRef RepairedText As String) As Integer

    Dim As String BackupPath
    Dim As String CurrentText
    Dim As String TempPath

    TempPath = FixUnusedSiblingPath(FilePath, ".stage")
    BackupPath = FixUnusedSiblingPath(FilePath, ".backup")

    If Len(TempPath) = 0 OrElse Len(BackupPath) = 0 Then
        Print "fb-linter: could not reserve repair paths beside: "; FilePath
        Return 0
    End If

    If FixWriteVerifiedTemporaryFile(TempPath, RepairedText) = 0 Then
        Print "fb-linter: could not write verified repair file for: "; FilePath
        Return 0
    End If

    /'
        Re-read immediately before replacement. This catches an editor or
        build process changing the source while the repair pass was analyzing
        it and prevents stale column offsets from overwriting newer content.
    '/
    If FixReadBytes(FilePath, CurrentText) = 0 OrElse _
       CurrentText <> OriginalText Then
        FixDeleteKnownFile TempPath
        Print "fb-linter: source changed while repairs were prepared: "; FilePath
        Return 0
    End If

    If Name(FilePath, BackupPath) <> 0 Then
        FixDeleteKnownFile TempPath
        Print "fb-linter: could not create repair backup for: "; FilePath
        Return 0
    End If

    If Name(TempPath, FilePath) <> 0 Then
        If Name(BackupPath, FilePath) <> 0 Then
            Print "fb-linter: repair replacement failed; original remains at: "; _
                BackupPath
        Else
            Print "fb-linter: repair replacement failed and was rolled back: "; _
                FilePath
        End If

        FixDeleteKnownFile TempPath
        Return 0
    End If

    If FixDeleteKnownFile(BackupPath) = 0 Then
        Print "fb-linter: repaired source written, but backup remains at: "; _
            BackupPath
        OperationalErrorCount += 1
    End If

    Return -1
End Function

' -------------------------------------------------------------------------
' Public repair pass
' -------------------------------------------------------------------------

Sub ApplySafeSourceFixes(ByRef FilePath As String)
    Dim Lines() As FixSourceLine
    Dim As Integer Attributes
    Dim As Integer LineCount
    Dim As String OriginalText
    Dim As String RepairedText

    If IsFreeBasicSource(FilePath) = 0 Then Exit Sub
    If PathLooksExternalIncludeBinding(FilePath) Then Exit Sub

    Attributes = fbGetAttr(FilePath)

    If Attributes < 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    If Options.FixSources <> 0 AndAlso _
       (Attributes And FIX_READ_ONLY_ATTRIBUTE) <> 0 Then
        Print "fb-linter: refusing to repair read-only source file: "; FilePath
        OperationalErrorCount += 1
        Exit Sub
    End If

    If FixReadBytes(FilePath, OriginalText) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    /'
        Embedded NUL bytes indicate a binary or damaged input. The ordinary
        scanner may still report it, but a text repair must not rewrite it.
    '/
    If InStr(OriginalText, Chr(0)) <> 0 Then
        Print "fb-linter: refusing to repair source containing NUL bytes: "; _
            FilePath
        OperationalErrorCount += 1
        Exit Sub
    End If

    If FixSplitPhysicalLines(OriginalText, Lines(), LineCount) = 0 Then
        Print "fb-linter: could not split source into physical lines: "; FilePath
        OperationalErrorCount += 1
        Exit Sub
    End If

    SourceFixEditCount = 0
    FixCollectionMode = -1
    FixCollectLineSuppressions FilePath, Lines(), LineCount
    FixCollectTrailingWhitespace FilePath, Lines(), LineCount

    If Options.Profile = "style" Then
        RunStyleRuleChecks FilePath
    End If

    FixCollectionMode = 0

    If SourceFixEditCount = 0 Then Exit Sub

    If FixApplyCollectedEdits(FilePath, Lines(), LineCount, RepairedText) = 0 Then
        OperationalErrorCount += 1
        Exit Sub
    End If

    If Options.FixDryRun <> 0 Then
        FixRecordReports FilePath, 0
        PlannedSourceFileCount += 1
        PlannedSourceFixCount += SourceFixEditCount
        Exit Sub
    End If

    If FixReplaceSourceFile(FilePath, OriginalText, RepairedText) = 0 Then
        OperationalErrorCount += 1
        Exit Sub
    End If

    SourceCacheInvalidate FilePath
    FixRecordReports FilePath, -1
    FixedSourceFileCount += 1
    AppliedSourceFixCount += SourceFixEditCount
End Sub

' end of fb_linter_fix_rules.bi
