' Project: fb-linter
' File: fb_linter_file_call_rules.bi
' Purpose: Review the selected OPEN and console PRINT runtime contracts.
' Responsibilities: Literal unit provenance, truncation, access modes and newlines.
' This file intentionally does NOT infer file kinds or temporary paths from names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_CALL_RULES_BI
#Define FB_LINTER_FILE_CALL_RULES_BI

' -------------------------------------------------------------------------
' Runtime identities and compiler-valued arguments
' -------------------------------------------------------------------------

Private Function FileCallRuntime(ByVal NodeId As LongInt) As String
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return ""
        If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return ""
        With ContractSymbols(.SymbolId)
            If .OriginText = "runtime" Then Return .AliasText
        End With
    End With
    Return ""
End Function

Private Function FileCallInteger(ByVal CallId As LongInt, ByVal Ordinal As Integer, _
    ByRef ValueOut As ULongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer NegativeValue
    Dim As LongInt ValueId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
    If MemorySizeInteger(ValueId, ValueOut, NegativeValue) = 0 Then Return 0
    Return (NegativeValue = 0)
End Function

' C payloads are decoded compiler values. Retain their full length, including
' embedded zeros: short OPEN validates descriptor length before interpreting
' mode letters. Restrict wide values to ASCII because conversion can change size.
Private Function FileCallAscii(ByVal ExpressionRow As LongInt, ByRef DecodedText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As String KindText = Schema27Value(ValueRow, 3)
    Dim As String Payload = Schema27Value(ValueRow, 4)
    Dim As Integer UnitDigits
    Select Case KindText
    Case "bytes": UnitDigits = 2
    Case "wide-units": UnitDigits = 8
    Case Else: Return 0
    End Select
    ' OPEN's mode/access inputs are tiny. This bound also prevents large
    ' filename constants from creating unnecessary decoded copies.
    If Len(Payload) > 65536 * UnitDigits Then Return 0
    DecodedText = ""
    For Position As LongInt = 1 To Len(Payload) Step UnitDigits
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As ULongInt CharacterValue = ValULng("&H" + Mid(Payload, Position, UnitDigits))
        If CharacterValue > 127 Then Return 0
        DecodedText += Chr(CUInt(CharacterValue))
    Next Position
    Return -1
End Function

' Parser-supplied empty defaults have no original E input. Their selected
' descriptor construction still identifies an immutable empty literal. Accept
' only that exact zero-offset storage and zero-length descriptor contract.
Private Function FileCallAsciiArgument(ByVal CallId As LongInt, ByVal Ordinal As Integer, _
    ByRef DecodedText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(CallId, Ordinal, WorkLeft)
    If ExpressionRow > 0 Then Return FileCallAscii(ExpressionRow, DecodedText, WorkLeft)
    Dim As LongInt DescriptorId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
    If FileCallRuntime(DescriptorId) <> "fb_StrAllocTempDescZEx" Then Return 0
    Dim As ULongInt LengthValue
    If FileCallInteger(DescriptorId, 1, LengthValue, WorkLeft) = 0 OrElse LengthValue <> 0 Then Return 0
    Dim As LongInt StorageId = MemorySemanticUnwrap(MemorySizeArgument(DescriptorId, 0, WorkLeft), WorkLeft)
    If StorageId < 1 OrElse ContractNodes(StorageId).ClassId <> 23 OrElse ContractNodes(StorageId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(StorageId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If (ContractSymbols(SymbolId).Attributes And &H400) = 0 OrElse ContractSymbols(SymbolId).ConstantKey <> "bytes:" Then Return 0
    DecodedText = ""
    Return -1
End Function

' The integer constants are the public FB_FILE_MODE/ACCESS values in fb_file.h.
' Short OPEN passes mode and access as strings; resolve them by the same tables
' used in file_openshort.c instead of assuming long-form argument positions.
Private Function FileCallModes(ByVal CallId As LongInt, ByRef RuntimeText As String, _
    ByRef ModeOut As ULongInt, ByRef AccessOut As ULongInt, _
    ByRef UnitOrdinal As Integer, ByRef WorkLeft As LongInt) As Integer
    UnitOrdinal = 4
    Select Case RuntimeText
    Case "fb_FileOpen", "fb_FileOpenEncod"
        Return (FileCallInteger(CallId, 1, ModeOut, WorkLeft) AndAlso ModeOut <= 4 AndAlso _
            FileCallInteger(CallId, 2, AccessOut, WorkLeft) AndAlso AccessOut <= 3)
    Case "fb_FileOpenShort"
        UnitOrdinal = 1
        Dim As String ModeText, AccessText, LockText
        If FileCallAsciiArgument(CallId, 0, ModeText, WorkLeft) = 0 OrElse _
           FileCallAsciiArgument(CallId, 4, AccessText, WorkLeft) = 0 OrElse _
           FileCallAsciiArgument(CallId, 5, LockText, WorkLeft) = 0 Then Return 0
        Select Case UCase(ModeText)
        Case "B": ModeOut = 0
        Case "R": ModeOut = 1
        Case "I": ModeOut = 2
        Case "O": ModeOut = 3
        Case "A": ModeOut = 4
        Case Else: Return 0
        End Select
        Select Case UCase(AccessText)
        Case "": AccessOut = IIf(ModeOut = 2, 1, IIf(ModeOut = 3 OrElse ModeOut = 4, 2, 0))
        Case "R": AccessOut = 1
        Case "W": AccessOut = 2
        Case "RW": AccessOut = 3
        Case Else: Return 0
        End Select
        Select Case UCase(LockText)
        Case "", "S", "R", "W", "RW": Return -1
        End Select
    End Select
    Return 0
End Function

' This is a documented policy exemption, not a binding or value inference.
' SourceCache supplies decoded lines for every supported source encoding.
Private Function FileCallPlatformReason(ByRef RootPath As String, ByVal CallId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3))
    Dim As String SitePath, RawUpper, HeaderUpper, SourceLine
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    Dim As Integer CacheIndex = SourceCacheLoad(SitePath) - 1
    If CacheIndex < 0 Then Return 0
    Dim As Integer LineCount = SourceCacheFiles(CacheIndex).LineCount
    If SourceCacheFiles(CacheIndex).HasWideEncoding Then LineCount = SourceCacheFiles(CacheIndex).UnicodeLineCount
    For LineIndex As Integer = 1 To LineCount
        If LineIndex > MAX_TEXT_SEARCH_SCAN_LINES Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If SourceCacheFiles(CacheIndex).HasWideEncoding Then
            SourceLine = SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + LineIndex - 1)
        Else
            SourceLine = SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + LineIndex - 1)
        End If
        WorkLeft -= Len(SourceLine)
        If WorkLeft < 0 Then Return 0
        HeaderUpper += UCase(SourceLine) + Chr(10)
        If LineIndex = SiteLine Then RawUpper = UCase(SourceLine)
    Next LineIndex
    If SiteLine > MAX_TEXT_SEARCH_SCAN_LINES AndAlso SiteLine <= LineCount Then
        If SourceCacheFiles(CacheIndex).HasWideEncoding Then
            RawUpper = UCase(SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + SiteLine - 1))
        Else
            RawUpper = UCase(SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + SiteLine - 1))
        End If
        WorkLeft -= Len(RawUpper)
    End If
    Return CompIoLiteralUnitHasPlatformReason(RawUpper, HeaderUpper)
End Function

Private Function FileCallLiteralUnit(ByRef RootPath As String, ByVal CallId As LongInt, _
    ByVal Ordinal As Integer, OriginHeads() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As ULongInt UnitValue
    If FileCallInteger(CallId, Ordinal, UnitValue, WorkLeft) = 0 OrElse UnitValue < 1 OrElse UnitValue > 255 Then Return 0
    Dim As LongInt LiteralRow = NumericLiteralOrigin(MemorySemanticArgumentExpression(CallId, Ordinal, WorkLeft), OriginHeads(), WorkLeft)
    Return (NumericLiteralProperty(LiteralRow, "numeric-literal-kind") = "integer" AndAlso _
        FileCallPlatformReason(RootPath, CallId, WorkLeft) = 0)
End Function

Private Function FileCallEmptyPrint(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As ULongInt UnitValue, MaskValue
    If FileCallInteger(CallId, 0, UnitValue, WorkLeft) = 0 OrElse UnitValue <> 0 OrElse _
       FileCallInteger(CallId, 2, MaskValue, WorkLeft) = 0 OrElse MaskValue <> 1 Then Return 0
    ' FB_PRINT_NEWLINE is one. Other masks retain padding, binary formatting
    ' or suppressed newlines and cannot be replaced by a bare PRINT.
    Dim As String Contents
    Return (FileCallAscii(MemorySemanticArgumentExpression(CallId, 1, WorkLeft), Contents, WorkLeft) AndAlso Len(Contents) = 0)
End Function

' -------------------------------------------------------------------------
' Atomic review of executable selected calls
' -------------------------------------------------------------------------

Sub RunFileCallChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-IO-002", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-005", "io") = 0 AndAlso _
        RuleIsEnabled("FBL-IO-019", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-020", "io") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected file-call inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), PrintCounts()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To UBound(ContractNodes)): ReDim PrintCounts(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If Left(RuntimeText, 8) = "fb_Print" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            PrintCounts(StatementRow) += 1
            If (RuntimeText = "fb_PrintString" OrElse RuntimeText = "fb_PrintWstr") AndAlso _
               FileCallEmptyPrint(NodeId, WorkLeft) Then Pending(NodeId) Or= 4
        Else
            Dim As ULongInt ModeValue, AccessValue
            Dim As Integer UnitOrdinal
            If FileCallModes(NodeId, RuntimeText, ModeValue, AccessValue, UnitOrdinal, WorkLeft) = 0 Then Continue For
            If FileCallLiteralUnit(RootPath, NodeId, UnitOrdinal, OriginHeads(), WorkLeft) Then Pending(NodeId) Or= 1
            ' dev_file_open.c selects "wb" for OUTPUT independently of access
            ' and of path naming. This is a replacement-policy review, not a
            ' claim that the open succeeded or that the file already exists.
            If ModeValue = 3 Then Pending(NodeId) Or= 2
            If (ModeValue = 2 AndAlso AccessValue >= 2) OrElse _
               ((ModeValue = 3 OrElse ModeValue = 4) AndAlso (AccessValue = 1 OrElse AccessValue = 3)) Then Pending(NodeId) Or= 8
        End If
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file-call traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-002", _
            "selected file OPEN uses a literal unit number; use FreeFile unless the platform contract requires that unit.", "io"
        If Pending(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-005", _
            "selected disk OPEN in OUTPUT mode can truncate an existing file; review the file replacement policy.", "io"
        If Pending(NodeId) And 8 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-020", _
            "selected OPEN access conflicts with INPUT, OUTPUT or APPEND text mode; text modes keep their own read/write behavior.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_call_rules.bi
