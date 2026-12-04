' Project: fb-linter target policies
' File: fb_linter_target_path_rules.bi
' Purpose: Review compiler-valued paths on embedded and console targets.
' Responsibilities: Parsed literals, selected path arguments and fresh source sites.
' This file intentionally does NOT parse quotes or infer values from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TARGET_PATH_RULES_BI
#Define FB_LINTER_TARGET_PATH_RULES_BI

' The wire preserves bytes or Unicode units, including embedded nulls. Only
' ASCII separators and the TMP component affect this policy. Other units
' remain opaque, so a non-ASCII filename does not lose its absolute prefix.
Private Function TargetPathValue(ByVal ExpressionRow As LongInt, ByRef AbsolutePath As Integer, _
    ByRef TemporaryPath As Integer, ByRef WindowsPath As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As String Payload = Schema27Value(ValueRow, 4), PrefixText, TailText
    Dim As Integer UnitDigits
    Select Case Schema27Value(ValueRow, 3)
    Case "bytes": UnitDigits = 2
    Case "wide-units": UnitDigits = 8
    Case Else: Return 0
    End Select
    AbsolutePath = 0: TemporaryPath = 0: WindowsPath = 0
    For Position As LongInt = 1 To Len(Payload) Step UnitDigits
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ULongInt CharacterValue = ValULng("&H" + Mid(Payload, Position, UnitDigits))
        If CharacterValue = 0 Then Exit For
        Dim As String CharacterText = "?"
        If CharacterValue <= 127 Then CharacterText = UCase(Chr(CUInt(CharacterValue)))
        If Len(PrefixText) = 0 AndAlso (CharacterValue = 32 OrElse CharacterValue = 9) Then Continue For
        If Len(PrefixText) < 3 Then PrefixText += CharacterText
        TailText = Right(TailText + CharacterText, 4)
        If TailText = "/TMP" OrElse TailText = Chr(92) + "TMP" Then TemporaryPath = -1
        Dim As String DriveText = Right(TailText, 3)
        If Len(DriveText) = 3 AndAlso Left(DriveText, 1) >= "A" AndAlso Left(DriveText, 1) <= "Z" AndAlso _
           Mid(DriveText, 2, 1) = ":" AndAlso (Right(DriveText, 1) = Chr(92) OrElse Right(DriveText, 1) = "/") Then WindowsPath = -1
    Next Position
    If Left(PrefixText, 1) = "/" OrElse Left(PrefixText, 1) = Chr(92) Then AbsolutePath = -1
    If Len(PrefixText) = 3 AndAlso Mid(PrefixText, 2, 1) = ":" AndAlso _
       (Right(PrefixText, 1) = "/" OrElse Right(PrefixText, 1) = Chr(92)) Then AbsolutePath = -1
    Return -1
End Function

Private Function TargetPathLocation(ByVal ExpressionRow As LongInt, ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
    If Schema27Value(LocationRow, 11) = "mapped" Then Return -1
    Dim As LongInt OriginRow = Schema27Find("MR", "expression", IdentityText, "start")
    Dim As String MacroText
    Return DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1)
End Function

Private Function TargetPathStage(ByVal ExpressionRow As LongInt, ByVal CheckTemporary As Integer, ByVal CheckRetro As Integer, ByVal CheckWindows As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer AbsolutePath, TemporaryPath, WindowsPath
    If TargetPathValue(ExpressionRow, AbsolutePath, TemporaryPath, WindowsPath, WorkLeft) = 0 Then Return WorkLeft >= 0
    If (CheckWindows = 0 OrElse WindowsPath = 0) AndAlso _
       (AbsolutePath = 0 OrElse (CheckRetro = 0 AndAlso (CheckTemporary = 0 OrElse TemporaryPath = 0))) Then Return -1
    Dim As LongInt LocationRow
    If TargetPathLocation(ExpressionRow, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
    Dim As FormalSpanFinding Site
    Dim As String AnchorText
    If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If ProjectIndexPathIsSystemInclude(Site.Path) Then Return -1
    If CheckTemporary AndAlso AbsolutePath AndAlso TemporaryPath Then PrivateUseAppend Pending(), PendingCount, Site, "FBL770", _
        "Compiler-valued absolute temporary path requires a writable filesystem on this embedded target.", WorkLeft
    If CheckRetro AndAlso AbsolutePath Then PrivateUseAppend Pending(), PendingCount, Site, "FBL791", _
        "Compiler-valued absolute asset path should be package-relative on this console or retro target.", WorkLeft
    If CheckWindows AndAlso WindowsPath Then PrivateUseAppend Pending(), PendingCount, Site, "FBL007", _
        "Compiler-valued absolute Windows path should be reviewed for portability.", WorkLeft
    Return WorkLeft >= 0
End Function

Sub RunSemanticTargetPathChecks(ByRef RootPath As String)
    Dim As Integer CheckTemporary = TargetInList("embedded,nuttx") AndAlso RuleIsEnabled("FBL770", "embedded")
    Dim As Integer CheckRetro = TargetInList("dos,wii,xbox") AndAlso RuleIsEnabled("FBL791", "retro-target")
    Dim As Integer CheckWindows = PortableRulesEnabled() AndAlso RuleIsEnabled("FBL007", "portability")
    If Options.SemanticAnalysis = 0 OrElse (CheckTemporary = 0 AndAlso CheckRetro = 0 AndAlso CheckWindows = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: target path policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "string-literal-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original string inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: target path input coverage is incomplete for " + RootPath: Exit Sub
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    Dim As UByte SearchPatterns()
    ReDim SearchPatterns(0 To Schema27RowCount)
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As Integer PatternOrdinal = -1
        Select Case RuntimeText
        Case "fb_StrInstr", "fb_WstrInstr", "fb_StrInstrAny", "fb_WstrInstrAny": PatternOrdinal = 2
        Case "fb_StrInstrRev", "fb_WstrInstrRev", "fb_StrInstrRevAny", "fb_WstrInstrRevAny": PatternOrdinal = 1
        End Select
        If PatternOrdinal >= 0 Then
            Dim As LongInt PatternRow = MemorySemanticArgumentExpression(NodeId, PatternOrdinal, WorkLeft)
            PatternRow = ExpressionParsedResult(PatternRow, OriginHeads(), NextOrigins(), WorkLeft)
            PatternRow = NumericUngroup(PatternRow, WorkLeft)
            If PatternRow > 0 Then SearchPatterns(PatternRow) = 1
        End If
        ' Selected path arguments also retain folded values and named Const
        ' uses. This covers a path assembled from individually relative pieces.
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        For PathIndex As Integer = 0 To 1
            Dim As Integer Ordinal = FilePathArgument(RuntimeText, PathIndex)
            If Ordinal < 0 Then Exit For
            Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(NodeId, Ordinal, WorkLeft)
            If TargetPathStage(ExpressionRow, CheckTemporary, CheckRetro, CheckWindows, SourceBytes(), VerifiedFiles(), FileCount, _
                Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        Next PathIndex
        If Len(FailureText) Then Exit For
    Next NodeId
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Inputs(Slot).ExpressionId)))
        If SearchPatterns(ExpressionRow) Then Continue For
        If TargetPathStage(ExpressionRow, CheckTemporary, CheckRetro, CheckWindows, SourceBytes(), VerifiedFiles(), FileCount, _
            Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If WorkLeft < 0 Then FailureText = "target path traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: target path publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = IIf(.RuleId = "FBL770", "embedded", "retro-target")
            If .RuleId = "FBL007" Then CategoryText = "portability"
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_target_path_rules.bi
