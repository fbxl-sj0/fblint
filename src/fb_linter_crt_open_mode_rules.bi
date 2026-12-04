' Project: fb-linter CRT stream modes
' File: fb_linter_crt_open_mode_rules.bi
' Purpose: Review constant modes at compiler-selected C stream-opening calls.
' Responsibilities: Actual ABI signatures, decoded mode units and target contracts.
' This file intentionally does NOT infer runtime strings or rewrite file access.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CRT_OPEN_MODE_RULES_BI
#Define FB_LINTER_CRT_OPEN_MODE_RULES_BI
#Include Once "fb_linter_semantic_string_values.bi"

' -------------------------------------------------------------------------
' Selected CRT interface contracts
' -------------------------------------------------------------------------

Private Function CrtOpenModeFormalDepth(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer) As LongInt
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    Dim As String PassingMode = Schema27Value(FormalRow, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return -1
    Return Schema27Number(TypeRow, 6) + IIf(PassingMode = "byref", 1, 0)
End Function

Private Function CrtOpenModeCharacterFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, _
    ByVal WideBytes As Integer) As Integer
    If WideBytes = 0 Then Return SemanticCallFormal(ProcedureId, Ordinal, "char")
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    ' The Windows CRT header defines wchar_t as an unsigned 16-bit integer;
    ' translated headers may instead use FB's equally wide WString pointer.
    Return (CrtOpenModeFormalDepth(ProcedureId, Ordinal) = 1 AndAlso Schema27Number(TypeRow, 5) = 0 AndAlso _
        ((PrimitiveText = "wstring" AndAlso ConstantNumericTypeBytes(7) = WideBytes) OrElse _
         (PrimitiveText = "ushort" AndAlso WideBytes = 2)))
End Function

Private Function CrtOpenModeSignature(ByVal ProcedureId As LongInt, ByVal AliasText As String, _
    ByRef ModeOrdinal As Integer, ByRef WideBytes As Integer) As Integer
    ModeOrdinal = 1: WideBytes = 0
    Dim As Integer Count = 2, SecureCall, DescriptorCall, ReopenCall
    Select Case AliasText
    Case "fopen", "fopen64"
    Case "freopen", "freopen64": Count = 3: ReopenCall = -1
    Case "fdopen", "_fdopen": DescriptorCall = -1
    Case "_wfopen": WideBytes = 2
    Case "_wfreopen": Count = 3: WideBytes = 2: ReopenCall = -1
    Case "_wfdopen": WideBytes = 2: DescriptorCall = -1
    Case "fopen_s": Count = 3: ModeOrdinal = 2: SecureCall = -1
    Case "freopen_s": Count = 4: ModeOrdinal = 2: SecureCall = -1: ReopenCall = -1
    Case "_wfopen_s": Count = 3: ModeOrdinal = 2: WideBytes = 2: SecureCall = -1
    Case "_wfreopen_s": Count = 4: ModeOrdinal = 2: WideBytes = 2: SecureCall = -1: ReopenCall = -1
    Case Else: Return 0
    End Select
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    If Schema27Number(Schema27Find("F", ProcedureText), 4) <> Count Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If SecureCall Then
        If CrtOpenModeFormalDepth(ProcedureId, 0) <> 2 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
           Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 9) <> 4 OrElse _
           Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") = 0 Then Return 0
    Else
        If Schema27Number(TypeRow, 6) <> 1 Then Return 0
    End If
    If DescriptorCall Then
        If SemanticCallFormal(ProcedureId, 0, "int") = 0 Then Return 0
    ElseIf CrtOpenModeCharacterFormal(ProcedureId, ModeOrdinal - 1, WideBytes) = 0 Then
        Return 0
    End If
    If CrtOpenModeCharacterFormal(ProcedureId, ModeOrdinal, WideBytes) = 0 Then Return 0
    If ReopenCall AndAlso CrtOpenModeFormalDepth(ProcedureId, Count - 1) <> 1 Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Documented constant mode grammar
' -------------------------------------------------------------------------

Private Function CrtOpenModeUnits(ByRef Snapshot As SemanticCallIndex, ByVal ArgumentSlot As LongInt, _
    ByRef ArgumentFact As SemanticExpressionFact, ByVal WideBytes As Integer, Units() As ULong, _
    ByRef UnitCount As Integer, ByRef Known As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If ArgumentFact.PointerDepth = 0 Then _
        Return SemanticStringConstantUnits(ArgumentFact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText)
    Known = 0: UnitCount = 0: Erase Units
    Dim As LongInt NodeSlot = Snapshot.Nodes(ArgumentSlot).LeftSlot
    Dim As Integer AddressSeen
    For Depth As Integer = 0 To 63
        If SemanticValueSpendWork(WorkLeft, "CRT literal address budget exceeded", FailureText) = 0 Then Return 0
        If NodeSlot < 1 OrElse NodeSlot > Snapshot.NodeCount Then Return -1
        Dim As LongInt NodeRow = Snapshot.Nodes(NodeSlot).RowIndex
        Dim As String NodeText = Schema27Value(NodeRow, 1)
        Dim As LongInt TypeRow = Schema27Find("NT", "node", NodeText, "value")
        Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
        Dim As Integer CharacterType = Schema20Choice(PrimitiveText, "|zstring|byte|ubyte|")
        If WideBytes Then CharacterType = (PrimitiveText = "wstring" OrElse PrimitiveText = "ushort")
        If CharacterType = 0 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return -1
        Select Case Schema27Number(NodeRow, 4)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, FBLINT_SEMANTIC_NODE_CLASS_OFFSET
            If AddressSeen OrElse Schema27Number(TypeRow, 6) <> 1 Then Return -1
            If Schema27Number(NodeRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_OFFSET AndAlso _
               Schema27Property(NodeText, "byte-offset") <> "0" Then Return -1
            If Schema27Number(NodeRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then AddressSeen = -1
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If AddressSeen = 0 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
               Schema27Property(NodeText, "byte-offset") <> "0" Then Return -1
            Dim As String SymbolText = Schema27Value(NodeRow, 9)
            Dim As LongInt SymbolRow = Schema27Find("S", SymbolText), ValueRow = Schema27Find("C", "symbol", SymbolText)
            If (Schema27Number(SymbolRow, 7) And &h400) = 0 Then Return -1 ' FBC's immutable string-literal storage.
            Dim As String ValueKind = Schema27Value(ValueRow, 3), PayloadText = Schema27Value(ValueRow, 4)
            Dim As Integer HexWidth = 2
            If WideBytes Then HexWidth = 8
            If (WideBytes = 0 AndAlso ValueKind <> "bytes") OrElse _
               (WideBytes <> 0 AndAlso ValueKind <> "wide-units") Then Return -1
            If ValueRow = 0 OrElse Schema20Hex(PayloadText, HexWidth) = 0 Then
                FailureText = "CRT literal storage lacks a valid constant payload": Return 0
            End If
            UnitCount = Len(PayloadText) \ HexWidth
            If UnitCount > SEMANTIC_STRING_UNIT_LIMIT Then FailureText = "CRT literal unit limit exceeded": Return 0
            If UnitCount > 0 Then ReDim Units(0 To UnitCount - 1)
            For UnitSlot As Integer = 0 To UnitCount - 1
                If SemanticValueSpendWork(WorkLeft, "CRT literal payload budget exceeded", FailureText) = 0 Then Return 0
                Units(UnitSlot) = CULng(ValULng("&H" + Mid(PayloadText, UnitSlot * HexWidth + 1, HexWidth)))
            Next UnitSlot
            Known = -1: Return -1
        Case Else: Return -1
        End Select
        NodeSlot = Snapshot.Nodes(NodeSlot).LeftSlot
    Next Depth
    FailureText = "CRT literal address depth exceeded": Return 0
End Function

Private Function CrtOpenModeReason(ByRef ModeText As String, ByVal TargetText As String) As String
    If Len(ModeText) = 0 Then Return "the effective C mode string is empty"
    Dim As String AccessText = Left(ModeText, 1)
    If AccessText <> "r" AndAlso AccessText <> "w" AndAlso AccessText <> "a" Then _
        Return "the first mode character must be lowercase r, w or a"
    Dim As Integer WindowsCrt = (Left(TargetText, 3) = "win")
    Dim As Integer GnuCrt = (Left(TargetText, 5) = "linux")
    Dim As String AllowedText = "b+x"
    If WindowsCrt Then AllowedText += "tcnNSRTD"
    If GnuCrt Then AllowedText += "cem"
    If Left(TargetText, 7) = "android" Then AllowedText += "e"
    Dim As Integer Comma = InStr(ModeText, ","), EndFlags = Len(ModeText)
    If Comma > 0 Then EndFlags = Comma - 1
    Dim As Integer HasBinary, HasText
    For Position As Integer = 2 To EndFlags
        Dim As String FlagText = Mid(ModeText, Position, 1)
        ' Some CRTs accept undocumented trailing characters by ignoring them.
        ' Report the documented contract rather than promising runtime failure.
        If WindowsCrt AndAlso (FlagText = " " OrElse FlagText = Chr(9)) Then Continue For
        If InStr(AllowedText, FlagText) = 0 Then Return "the mode contains a character outside the selected CRT's documented flags"
        If FlagText = "b" Then HasBinary = -1
        If FlagText = "t" Then HasText = -1
        If WindowsCrt AndAlso FlagText = "x" AndAlso AccessText <> "w" Then _
            Return "Windows exclusive creation x requires a write/create mode beginning with w"
    Next Position
    If HasBinary AndAlso HasText Then Return "binary b and text t request conflicting translation modes"
    If Comma > 0 Then
        Dim As String EncodingText = Mid(ModeText, Comma + 1)
        If WindowsCrt Then
            EncodingText = LCase(Trim(EncodingText))
            If Left(EncodingText, 4) <> "ccs=" Then Return "the encoding clause must use ccs= after the comma"
            EncodingText = Trim(Mid(EncodingText, 5))
            If Schema20Choice(EncodingText, "|utf-8|utf-16le|unicode|") = 0 Then _
                Return "the Windows CRT encoding must be UTF-8, UTF-16LE or UNICODE"
        ElseIf GnuCrt Then
            If Left(EncodingText, 4) <> "ccs=" OrElse Len(Mid(EncodingText, 5)) = 0 Then _
                Return "the GNU CRT encoding clause requires ,ccs= followed by a character-set name"
            ' GNU conversion modules and aliases depend on the runtime locale
            ' installation. Do not guess whether a nonempty name is available.
        Else
            Return "the selected CRT has no documented ccs encoding-clause contract"
        End If
    End If
    Return ""
End Function

' -------------------------------------------------------------------------
' Bounded query and atomic publication
' -------------------------------------------------------------------------

Sub RunCrtOpenModeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCrtOpenModesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: CRT modes require complete compiler call facts for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            FailureText = "CRT modes require native linkage, original arguments and reporting origins": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "CRT mode query budget exceeded", FailureText) = 0 Then Exit For
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        Dim As Integer ModeOrdinal, WideBytes
        If CrtOpenModeSignature(ProcedureId, AliasText, ModeOrdinal, WideBytes) = 0 Then Continue For
        Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 2)
        If WideBytes AndAlso Left(TargetText, 3) <> "win" Then Continue For
        If Snapshot.Nodes(Slot).SourceAmbiguous Then FailureText = "selected CRT call has ambiguous source observations": Exit For
        Dim As SemanticExpressionFact ArgumentFact
        Dim As LongInt ArgumentSlot
        If SemanticCallArgument(Snapshot, Slot, ModeOrdinal, ArgumentSlot, ArgumentFact, WorkLeft, FailureText) = 0 Then Exit For
        Dim As ULong Units()
        Dim As Integer UnitCount, Known
        If CrtOpenModeUnits(Snapshot, ArgumentSlot, ArgumentFact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Exit For
        If Known = 0 Then Continue For
        Dim As String ModeText = Space(UnitCount)
        Dim As Integer EffectiveCount
        For UnitSlot As Integer = 0 To UnitCount - 1
            If SemanticValueSpendWork(WorkLeft, "CRT mode character budget exceeded", FailureText) = 0 Then Exit For
            If Units(UnitSlot) = 0 Then Exit For
            EffectiveCount += 1
            ' Mode flags are ASCII. Retain a non-ASCII unit as an invalid flag
            ' marker; a GNU charset name still remains an uninterpreted name.
            Dim As Integer CharacterValue = 1
            If Units(UnitSlot) <= 127 Then CharacterValue = CInt(Units(UnitSlot))
            Mid(ModeText, EffectiveCount, 1) = Chr(CharacterValue)
        Next UnitSlot
        If Len(FailureText) Then Exit For
        If Known = 0 Then Continue For
        ModeText = Left(ModeText, EffectiveCount)
        Dim As String ReasonText = CrtOpenModeReason(ModeText, TargetText)
        If Len(ReasonText) = 0 Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If Snapshot.Nodes(Slot).ExpressionId = 0 OrElse SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "CRT mode reporting origin is unavailable": Exit For
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "CRT mode site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As String AnchorText
        If UnusedRoundingLocation(Origin.LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), _
            VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = "Review `" + AliasText + "` mode: " + ReasonText + _
            ". Some CRTs ignore extra characters; verify the intended file access. No automatic rewrite is applied."
        If Origin.Generated Then Pending(PendingCount).NameText = "Macro expansion at this invocation: " + Pending(PendingCount).NameText
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-IO-022", Pending(Slot).NameText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: CRT mode publication budget exceeded for " + RootPath: Exit Sub
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-IO-022", Pending(Slot).NameText, "io"
    Next Slot
End Sub

#EndIf
' end of fb_linter_crt_open_mode_rules.bi
