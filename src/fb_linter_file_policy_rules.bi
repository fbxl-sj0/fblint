' Project: fb-linter
' File: fb_linter_file_policy_rules.bi
' Purpose: Review selected filesystem names, text reads and position storage.
' Responsibilities: Decoded immutable paths, actual OPEN modes and typed inputs.
' This file intentionally does NOT trust helper names or certify path validation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_POLICY_RULES_BI
#Define FB_LINTER_FILE_POLICY_RULES_BI

Type FilePolicyContext
    Mode As FileModeContext
    Aliases(Any) As LongInt
    Origins(Any) As LongInt
    NextOrigins(Any) As LongInt
    Unevaluated(Any) As UByte
    LivePositions(Any) As UByte
    Positions(Any) As UByte
    AllowedFiles(Any) As Integer
End Type

' Fixed .tmp/temp. naming is a documentation policy on actual disk OPEN
' filenames. It is not a claim about permissions or whether an exploit exists.
' Mutable/generated paths are unknown, not certified unique by helper spelling.
Private Function FilePolicyTemporaryAllowed(ByRef RootPath As String, ByVal NodeId As LongInt, ByRef Context As FilePolicyContext, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    Dim As Integer CacheIndex = SourceCacheLoad(SitePath) - 1
    If CacheIndex < 0 Then Return 0
    If CacheIndex > UBound(Context.AllowedFiles) Then ReDim Preserve Context.AllowedFiles(0 To CacheIndex)
    If Context.AllowedFiles(CacheIndex) <> 0 Then Return (Context.AllowedFiles(CacheIndex) = 1)
    Dim As LongInt LineCount = SourceCacheFiles(CacheIndex).LineCount
    If SourceCacheFiles(CacheIndex).HasWideEncoding Then LineCount = SourceCacheFiles(CacheIndex).UnicodeLineCount
    For LineIndex As LongInt = 1 To LineCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String SourceLine = BinaryDocumentationLine(SitePath, LineIndex)
        WorkLeft -= Len(SourceLine)
        Dim As String CommentsText = UCase(MaintenanceCommentText(SourceLine))
        If InStr(CommentsText, "FBLINT-ALLOW-FIXED-TEMP-NAMES") Then Context.AllowedFiles(CacheIndex) = 1: Return -1
    Next LineIndex
    If WorkLeft >= 0 Then Context.AllowedFiles(CacheIndex) = -1
    Return 0
End Function

' Inspect compiler character units rather than converting a Unicode filename
' to ASCII. The runtime receives a zero-terminated filename, so a suffix after
' an embedded zero is not part of that filename. No normalization is implied.
Private Function FilePolicyTemporaryValue(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As String Payload = Schema27Value(ValueRow, 4)
    Dim As Integer UnitDigits
    Select Case Schema27Value(ValueRow, 3)
    Case "bytes": UnitDigits = 2
    Case "wide-units": UnitDigits = 8
    Case Else: Return 0
    End Select
    If Len(Payload) > 65536 * UnitDigits Then Return 0
    Dim As String RecentAscii
    For Position As LongInt = 1 To Len(Payload) Step UnitDigits
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As ULongInt CharacterValue = ValULng("&H" + Mid(Payload, Position, UnitDigits))
        If CharacterValue = 0 Then Exit For
        If CharacterValue <= 127 Then
            RecentAscii = Right(RecentAscii + UCase(Chr(CUInt(CharacterValue))), 5)
            If Right(RecentAscii, 4) = ".TMP" OrElse RecentAscii = "TEMP." Then Return -1
        Else
            RecentAscii = ""
        End If
    Next Position
    Return 0
End Function

Private Function FilePolicyTextUnit(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_FileInput", "fb_FileLineInput", "fb_FileLineInputWstr": Return 0
    Case "fb_FileStrInput", "fb_FileWstrInput": Return 1
    End Select
    Return -1
End Function

' Indexes below are needed only for the runtime families these rules inspect.
' FileCallRuntime proves both the call kind and runtime symbol origin, so a
' user procedure with a similar name cannot create or hide a candidate.
Private Function FilePolicyCallsPresent() As Integer
    Dim As Integer CheckTemporary = RuleIsEnabled("FBL760", "file-io")
    Dim As Integer CheckText = RuleIsEnabled("FBL762", "file-io")
    Dim As Integer CheckPosition = RuleIsEnabled("FBL763", "file-io")
    Dim As Integer CheckFormatted = RuleIsEnabled("FBL517", "file-io")
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If CheckTemporary AndAlso (RuntimeText = "fb_FileOpen" OrElse _
           RuntimeText = "fb_FileOpenEncod" OrElse RuntimeText = "fb_FileOpenShort") Then Return -1
        If CheckText AndAlso FilePolicyTextUnit(RuntimeText) >= 0 Then Return -1
        If CheckPosition AndAlso (RuntimeText = "fb_FileSize" OrElse _
           RuntimeText = "fb_FileTell" OrElse RuntimeText = "fb_FileLocation") Then Return -1
        If CheckFormatted AndAlso (RuntimeText = "fb_FileInput" OrElse _
           Left(RuntimeText, 8) = "fb_Write") Then Return -1
    Next NodeId
    Return 0
End Function

' WRITE's console unit is a compiler-inserted zero. Explicit #0 retains an
' original argument receipt; variable file units are captured in native
' temporaries. These facts distinguish file formatting from ordinary WRITE.
Private Function FilePolicyFormatted(ByVal NodeId As LongInt, ByRef RuntimeText As String, ByRef WorkLeft As LongInt) As Integer
    If RuntimeText = "fb_FileInput" Then Return -1
    Dim As Integer Ordinal
    If Left(RuntimeText, 8) <> "fb_Write" OrElse FileModeDirection(NodeId, Ordinal) <> 2 Then Return 0
    Dim As LongInt UnitId = MemorySizeArgument(NodeId, 0, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(UnitId, Magnitude, NegativeValue) AndAlso Magnitude = 0 AndAlso _
       MemorySemanticArgumentExpression(NodeId, 0, WorkLeft) = 0 Then Return 0
    Return -1
End Function

#Include Once "fb_linter_file_position_rules.bi"

Private Sub FilePolicyReport(ByRef RootPath As String, Pending() As UByte, FormattedStatements() As UByte)
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) And 4 Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            If StatementRow > 0 AndAlso FormattedStatements(StatementRow) = 0 Then
                FormattedStatements(StatementRow) = 1
                MemorySemanticReport RootPath, NodeId, "FBL517", "selected file INPUT/WRITE uses BASIC data formatting; review whether that format is intended.", "file-io"
            End If
        End If
        If Pending(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL760", "disk OPEN uses an immutable predictable temporary-style filename; document fixed naming or generate a suitable per-operation name.", "file-io"
        If Pending(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, "FBL762", "selected text input follows a binary disk OPEN request on the same typed unit; review the intended text/binary format.", "file-io"
    Next NodeId
End Sub

Sub RunFilePolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL760", "file-io") = 0 AndAlso RuleIsEnabled("FBL762", "file-io") = 0 AndAlso RuleIsEnabled("FBL763", "file-io") = 0 AndAlso RuleIsEnabled("FBL517", "file-io") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "numeric-assignment-targets"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected file policy inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    ' Keep capability refusal ahead of the empty-domain shortcut. A missing
    ' contract is still an analysis failure under --require-semantic.
    If FilePolicyCallsPresent() = 0 Then Exit Sub
    Dim As FilePolicyContext Context
    Dim As LongInt BlockCount, FlowWork, MaxExpressionId
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Mode.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: file policy " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures(), Pending()
    If ApplyCompilerNoReturnCalls(Context.Mode.Flow.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: file policy reachability is incomplete for " + RootPath: Exit Sub
    FileBufferIndex Context.Mode.Flow, WorkLeft
    FileModeEscapes Context.Mode, WorkLeft
    FileModeTemporaries Context.Mode, WorkLeft
    ReDim Pending(0 To UBound(ContractNodes))
    Dim As UByte FormattedStatements()
    ReDim FormattedStatements(0 To Schema27RowCount)
    ReDim Context.AllowedFiles(0 To 0)
    ReDim Context.Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Context.Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ExpressionProvenanceIndex MaxExpressionId, Context.Unevaluated(), Context.Origins(), Context.NextOrigins(), WorkLeft
    ReDim Context.Positions(0 To MaxExpressionId)
    ReDim Context.LivePositions(0 To MaxExpressionId)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            If RuntimeText = "fb_FileSize" OrElse RuntimeText = "fb_FileTell" OrElse RuntimeText = "fb_FileLocation" Then
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
                If Schema27Number(PhaseRow, 4) = 1 AndAlso Slot > 0 AndAlso UnknownPhases(PhaseRow) = 0 AndAlso Reachable(Slot) Then Context.LivePositions(ExpressionId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    FilePositionIndex Context, WorkLeft
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse UnknownPhases(PhaseRow) OrElse Reachable(Slot) = 0 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If FilePolicyFormatted(NodeId, RuntimeText, WorkLeft) Then Pending(NodeId) Or= 4
        Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
        If Ordinal >= 0 Then
            Dim As Integer PathOrdinal = IIf(RuntimeText = "fb_FileOpenShort", 2, 0)
            If FilePolicyTemporaryValue(MemorySemanticArgumentExpression(NodeId, PathOrdinal, WorkLeft), WorkLeft) AndAlso _
               FilePolicyTemporaryAllowed(RootPath, NodeId, Context, WorkLeft) = 0 Then Pending(NodeId) Or= 1
        End If
        Ordinal = FilePolicyTextUnit(RuntimeText)
        If Ordinal < 0 Then Continue For
        Dim As LongInt OwnerId
        Dim As String UnitKey = FileModeUnit(Context.Mode, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OwnerId, WorkLeft)
        If Len(UnitKey) = 0 OrElse Context.Mode.Flow.Escapes(OwnerId) OrElse FileModeCurrentEffects(Slot, NodeId, OwnerId, Context.Mode, WorkLeft) Then Continue For
        Dim As LongInt OpenId = FileModePreviousOpen(Slot, UnitKey, OwnerId, Context.Mode, WorkLeft)
        If OpenId > 0 Then
            Dim As String OpenRuntime = FileCallRuntime(OpenId)
            Dim As ULongInt ModeValue, AccessValue
            If FileCallModes(OpenId, OpenRuntime, ModeValue, AccessValue, Ordinal, WorkLeft) AndAlso ModeValue = 0 Then Pending(NodeId) Or= 2
        End If
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file policy work budget exhausted for " + RootPath: Exit Sub
    FilePolicyReport RootPath, Pending(), FormattedStatements()
    For ExpressionId As LongInt = 1 To UBound(Context.Positions)
        If Context.Positions(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, "FBL763", "file position or size flows into native Integer/UInteger storage or conversion; select an explicit-width file offset type.", "file-io"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_file_policy_rules.bi
