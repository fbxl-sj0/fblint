' Project: fb-linter file documentation policies
' File: fb_linter_file_documentation_rules.bi
' Purpose: Associate file-level documentation with compiler-selected effects.
' Responsibilities: Resource/I/O/thread subjects and accepted header protection.
' This file intentionally does NOT infer effects from words in source code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_DOCUMENTATION_RULES_BI
#Define FB_LINTER_FILE_DOCUMENTATION_RULES_BI

Const FILE_DOCUMENTATION_RESOURCE As UByte = 1
Const FILE_DOCUMENTATION_THREAD As UByte = 2
Const FILE_DOCUMENTATION_IO As UByte = 4
' Retain the existing eighty-line file-header convention. Only decoded
' comments contribute prose; an identifier or string is not a header claim.
Const FILE_DOCUMENTATION_HEADER_LINES As Integer = 80

Private Function FileDocumentationHeader(ByRef FilePath As String, ByRef WorkLeft As LongInt, _
    ByRef HeaderText As String, ByRef FailureText As String) As Integer
    Dim As Integer BlockDepth, EscapeActive, KnownNoEscape
    KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
    If WorkLeft < 0 Then
        FailureText = "file header dialect lookup budget exceeded"
        Return 0
    End If
    For LineNumber As Integer = 1 To FILE_DOCUMENTATION_HEADER_LINES
        Dim As String SourceLine = BinaryDocumentationLine(FilePath, LineNumber), MaskText, CommentTags
        WorkLeft -= Len(SourceLine) + 1: If WorkLeft < 0 Then Return 0
        If SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, -1, KnownNoEscape, @CommentTags) = 0 Then
            FailureText = "file header comment boundaries are unavailable at " + _
                FilePath + ":" + LTrim(Str(LineNumber)): Return 0
        End If
        For Position As Integer = 1 To Len(SourceLine)
            If Asc(CommentTags, Position) > 0 Then HeaderText += UCase(Mid(SourceLine, Position, 1))
        Next Position
        HeaderText += Chr(10)
        ' A modern FB module has no legacy OPTION ESCAPE mode. Establish that
        ' from its accepted directive so a trailing path separator in a
        ' string does not look like an unterminated literal to this scanner.
        If Trim(MaskText) = "#LANG ""FB""" Then KnownNoEscape = -1
    Next LineNumber
    Return -1
End Function

Private Function FileDocumentationRuntime(ByVal NodeId As LongInt, ByRef RuntimeText As String) As UByte
    Dim As UByte Flags
    If MemorySemanticCall(NodeId) > 0 OrElse MemorySizeReallocation(NodeId) Then Flags Or= FILE_DOCUMENTATION_RESOURCE
    If Left(RuntimeText, 11) = "fb_FileOpen" OrElse Schema20Choice(RuntimeText, "|fb_FileClose|fb_FileCloseAll|fb_FileKill|") Then _
        Flags Or= FILE_DOCUMENTATION_RESOURCE
    If Left(RuntimeText, 11) = "fb_FileOpen" Then Flags Or= FILE_DOCUMENTATION_IO
    If Left(RuntimeText, 9) = "fb_Thread" OrElse Left(RuntimeText, 8) = "fb_Mutex" Then Flags Or= FILE_DOCUMENTATION_THREAD
    Return Flags
End Function

Sub RunSemanticFileDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL-DOC-FILE-002", "doc-file") = 0 AndAlso _
        RuleIsEnabled("FBL-DOC-FILE-003", "doc-file") = 0 AndAlso RuleIsEnabled("FBL-DOC-FILE-004", "doc-file") = 0 AndAlso _
        RuleIsEnabled("FBL-DOC-FILE-008", "doc-file") = 0) Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    If ContractFactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: file documentation requires a complete compiler model for " + RootPath: Exit Sub
    End If
    If RuleIsEnabled("FBL-DOC-FILE-008", "doc-file") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-include-once-inputs"), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: file documentation requires caller INCLUDE ONCE facts for " + RootPath: Exit Sub
            End If
        Next ModuleOrdinal
    End If
    Dim As SourceHeaderPolicy Policies()
    Dim As UByte Guarded()
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    If IndexSourceHeaderPolicies(Policies()) = 0 OrElse PublicIncludeGuards(Guarded(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: file documentation header facts are incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long FileSlots()
    ReDim FileSlots(0 To Schema27RowCount)
    Dim As UByte Flags(0 To FORMAL_SPAN_FILE_LIMIT), ProtectedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    For Slot As Integer = 1 To FileCount
        FileSlots(VerifiedFiles(Slot)) = Slot: ProtectedFiles(Slot) = 1
    Next Slot
    Dim As LongInt RowIndex = Schema27First("SRC")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(RowIndex, 3)))
        ' Caller protection is separate from the header's own pragma/guard.
        ' Every entered occurrence must qualify, including repeated loads.
        If Slot > 0 AndAlso Policies(RowIndex).OnceFlag = 0 AndAlso Guarded(RowIndex) = 0 Then ProtectedFiles(Slot) = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As UByte CallFlags = FileDocumentationRuntime(NodeId, RuntimeText)
        If CallFlags = 0 Then Continue For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Calls, CallSlot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(SourceRow, 3)))
        If Slot > 0 Then Flags(Slot) Or= CallFlags
    Next CallSlot
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As Integer = 1 To FileCount
        Dim As String FilePath = Schema27Value(VerifiedFiles(Slot), 2), HeaderText
        If ProjectIndexPathIsSystemInclude(FilePath) Then Continue For
        If FileDocumentationHeader(FilePath, WorkLeft, HeaderText, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Site.Path = FilePath: Site.LineNumber = 1: Site.ColumnNumber = 1
        If (Flags(Slot) And FILE_DOCUMENTATION_RESOURCE) AndAlso ContainsCodeToken(HeaderText, "OWNERSHIP") = 0 AndAlso _
            RuleIsEnabled("FBL-DOC-FILE-002", "doc-file") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-DOC-FILE-002", _
                "File contains selected resource operations; document its ownership policy in the header.", WorkLeft
        If (Flags(Slot) And FILE_DOCUMENTATION_THREAD) AndAlso ContainsCodeToken(HeaderText, "THREAD") = 0 AndAlso _
            InStr(HeaderText, "THREADING") = 0 AndAlso RuleIsEnabled("FBL-DOC-FILE-003", "doc-file") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-DOC-FILE-003", "File contains selected thread or mutex operations; document its threading model.", WorkLeft
        If (Flags(Slot) And FILE_DOCUMENTATION_IO) AndAlso ContainsCodeToken(HeaderText, "PURE") AndAlso _
            RuleIsEnabled("FBL-DOC-FILE-004", "doc-file") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-DOC-FILE-004", _
                "File header claims purity but this file contains a compiler-selected OPEN operation.", WorkLeft
        If FileExtensionLower(FilePath) = ".bi" AndAlso InStr(HeaderText, "DEPENDENCIES:") AndAlso _
            ProtectedFiles(Slot) = 0 AndAlso RuleIsEnabled("FBL-DOC-FILE-008", "doc-file") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-DOC-FILE-008", _
                "Header documents dependencies but an accepted occurrence has no whole-file guard or once protection; review its repeated-include policy.", WorkLeft
    Next Slot
    If WorkLeft < 0 Then FailureText = "file documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: file documentation publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "doc-file"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_file_documentation_rules.bi
