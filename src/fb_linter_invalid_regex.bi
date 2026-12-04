' Project: fb-linter regex correctness
' File: fb_linter_invalid_regex.bi
' Purpose: Validate compiler-proved constant patterns with their selected engine.
' Responsibilities: Exact ABI arguments, literal storage and atomic physical findings.
' This file intentionally does NOT parse BASIC, infer wrappers or execute regex matches.
#Ifndef FB_LINTER_INVALID_REGEX_BI
#Define FB_LINTER_INVALID_REGEX_BI
#Include Once "fb_linter_regex_backend.bi"

Const INVALID_REGEX_FINDING_LIMIT As LongInt = 4096
Const INVALID_REGEX_STORAGE_LIMIT As LongInt = 262148 ' 65536 32-bit units and one terminator.

Private Function InvalidRegexNumber(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByRef Value As ULongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Calls, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt NodeSlot = Calls.Nodes(ArgumentSlot).LeftSlot
    Dim As String IdentityText = Schema27Value(Calls.Nodes(NodeSlot).RowIndex, 1)
    Dim As LongInt ValueRow = Schema27Find("C", "node", IdentityText)
    If ValueRow = 0 AndAlso Schema27Number(Calls.Nodes(NodeSlot).RowIndex, 4) = 16 Then
        FailureText = "regex selected constant value is unavailable": Return 0
    End If
    Select Case Schema27Value(ValueRow, 3)
    Case "unsigned", "signed"
        Dim As Integer NegativeValue
        If ConversionIntegerMagnitude(Schema27Value(ValueRow, 4), Value, NegativeValue) = 0 Then Return 0
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        Dim As LongInt FormalRow = Schema27Find("G", Schema27Value(CallRow, 9), LTrim(Str(Ordinal)))
        Dim As LongInt TypeRow, WordBytes
        If RawRegexType(Schema27Number(FormalRow, 2), TypeRow, WordBytes, FailureText) = 0 Then Return 0
        If Schema27Number(TypeRow, 6) > 0 OrElse Schema27Value(FormalRow, 4) = "byref" Then _
            WordBytes = Schema27Number(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 6)
        If WordBytes <> 1 AndAlso WordBytes <> 2 AndAlso WordBytes <> 4 AndAlso WordBytes <> 8 Then Return 0
        Dim As ULongInt WordMask = &HFFFFFFFFFFFFFFFFULL Shr (64 - WordBytes * 8)
        ' C ABI words retain their bits when an FB declaration uses an equal-
        ' width signed formal for an unsigned library slot. Interpret the
        ' actual selected integer argument, never its original source number.
        If NegativeValue AndAlso Value > 0 Then Value = Not(Value - 1)
        Value And= WordMask
        Return -1
    End Select
    Return 0
End Function

Private Function InvalidRegexPattern(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByVal ApiUnitBytes As Integer, ByRef PatternMemory As String, _
    ByRef UnitCount As ULongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    If ApiUnitBytes <> 1 AndAlso ApiUnitBytes <> 2 AndAlso ApiUnitBytes <> 4 Then Return 0
    If SemanticCallSelectedArgument(Calls, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt Slot = Calls.Nodes(ArgumentSlot).LeftSlot, ByteOffset, SymbolId
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex storage traversal budget exceeded": Return 0
        If Slot < 1 OrElse Slot > Calls.NodeCount Then Return 0
        Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ClassId = Schema27Number(RowIndex, 4)
        Select Case ClassId
        Case 5 ' A selected pointer-to-pointer cast preserves the address.
            Dim As LongInt Child = Calls.Nodes(Slot).LeftSlot
            If Child = 0 OrElse (Schema27Number(RowIndex, 8) And &H1E0) = 0 OrElse _
               (Schema27Number(Calls.Nodes(Child).RowIndex, 8) And &H1E0) = 0 Then Return 0
        Case 6 ' Address of the selected storage.
        Case 23, 17 ' OFFSET and VAR both retain exact byte offsets.
            Dim As LongInt OffsetRow = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "byte-offset")
            If OffsetRow = 0 Then FailureText = "regex storage offset is unavailable": Return 0
            Dim As LongInt SelectedOffset = Schema27Number(OffsetRow, 4)
            If SelectedOffset < 0 OrElse SelectedOffset > INVALID_REGEX_STORAGE_LIMIT - ByteOffset Then Return 0
            ByteOffset += SelectedOffset
            If ClassId = 17 Then SymbolId = Schema27Number(RowIndex, 9): Exit For
        Case Else
            Return 0
        End Select
        Slot = Calls.Nodes(Slot).LeftSlot
    Next Depth
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        ' FBC's LITERAL flag identifies immutable pool storage. A mutable local
        ' initialized from a literal does not acquire its constant value here.
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "compiler" OrElse _
           (.Attributes And &H400) = 0 OrElse (.DataTypeId And &H1E0) <> 0 Then Return 0
        If (.DataTypeId And 31) <> 4 AndAlso (.DataTypeId And 31) <> 7 Then Return 0
    End With
    Dim As LongInt ValueRow = Schema27Find("C", "symbol", LTrim(Str(SymbolId)))
    If ValueRow = 0 Then FailureText = "regex literal storage bytes are unavailable": Return 0
    Dim As String KindText = Schema27Value(ValueRow, 3), HexText = Schema27Value(ValueRow, 4)
    Dim As Integer SourceUnitBytes, UnitDigits
    Dim As LongInt ModuleOrdinal = Schema27Rows(Calls.Nodes(CallSlot).RowIndex).ModuleOrdinal
    Select Case KindText
    Case "bytes": SourceUnitBytes = 1: UnitDigits = 2
    Case "wide-units"
        SourceUnitBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "7"), 4))
        UnitDigits = 8
    Case Else: Return 0
    End Select
    If SourceUnitBytes <> 1 AndAlso SourceUnitBytes <> 2 AndAlso SourceUnitBytes <> 4 Then Return 0
    If Len(HexText) Mod UnitDigits <> 0 Then FailureText = "regex literal payload is incomplete": Return 0
    Dim As LongInt SourceBytes = (Len(HexText) \ UnitDigits + 1) * SourceUnitBytes
    If SourceBytes > INVALID_REGEX_STORAGE_LIMIT OrElse ByteOffset >= SourceBytes Then Return 0
    Dim As String ByteOrder = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 7)
    If ByteOrder <> "little" AndAlso ByteOrder <> "big" Then FailureText = "regex target byte order is unavailable": Return 0
    Dim As String Storage = String(SourceBytes, Chr(0))
    If Len(Storage) <> SourceBytes Then FailureText = "regex storage allocation failed": Return 0
    Dim As LongInt OutputIndex
    For Position As LongInt = 1 To Len(HexText) Step UnitDigits
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex literal decoding budget exceeded": Return 0
        Dim As ULongInt UnitValue = ValULng("&H" + Mid(HexText, Position, UnitDigits))
        If SourceUnitBytes < 4 AndAlso UnitValue >= (CULngInt(1) Shl (SourceUnitBytes * 8)) Then _
            FailureText = "regex literal exceeds its native code-unit width": Return 0
        For ByteIndex As Integer = 0 To SourceUnitBytes - 1
            Dim As Integer ShiftBytes = IIf(ByteOrder = "little", ByteIndex, SourceUnitBytes - 1 - ByteIndex)
            Storage[OutputIndex] = CByte((UnitValue Shr (ShiftBytes * 8)) And 255)
            OutputIndex += 1
        Next ByteIndex
    Next Position
    UnitCount = CULngInt((SourceBytes - ByteOffset) \ ApiUnitBytes)
    If UnitCount = 0 OrElse UnitCount > 65536 Then Return 0
    ' Reconstruct target memory from observed code units/endianness, then
    ' transport those API units in the host's order. No target wchar_t cast
    ' or source escape decoding is used by the native parser.
    Dim As UShort HostMarker = 1
    Dim As Integer HostLittle = (*CPtr(UByte Ptr, @HostMarker) = 1)
    PatternMemory = String(CLngInt(UnitCount + 1) * ApiUnitBytes, Chr(0))
    If Len(PatternMemory) <> CLngInt(UnitCount + 1) * ApiUnitBytes Then FailureText = "regex unit allocation failed": Return 0
    For UnitIndex As LongInt = 0 To CLngInt(UnitCount) - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex unit transport budget exceeded": Return 0
        Dim As ULongInt UnitValue
        For ByteIndex As Integer = 0 To ApiUnitBytes - 1
            Dim As Integer ShiftBytes = IIf(ByteOrder = "little", ByteIndex, ApiUnitBytes - 1 - ByteIndex)
            UnitValue Or= CULngInt(CUByte(Storage[ByteOffset + UnitIndex * ApiUnitBytes + ByteIndex])) Shl (ShiftBytes * 8)
        Next ByteIndex
        For ByteIndex As Integer = 0 To ApiUnitBytes - 1
            Dim As Integer ShiftBytes = IIf(HostLittle, ByteIndex, ApiUnitBytes - 1 - ByteIndex)
            PatternMemory[UnitIndex * ApiUnitBytes + ByteIndex] = CByte((UnitValue Shr (ShiftBytes * 8)) And 255)
        Next ByteIndex
    Next UnitIndex
    Return -1
End Function

Sub RunInvalidRegexChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-034"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If SizeOf(RegexValidationResult) <> 272 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: invalid regex checks need complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 3) = {"selected-call-argument-inputs", "procedure-linkage", "string-literal-inputs", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: invalid regex checks need " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RAW_REGEX_WORK_LIMIT
    Dim As String FailureText
    Dim As UByte KnownBodies(0 To RAW_REGEX_API_COUNT)
    Dim As SemanticCallIndex Calls
    If RawRegexBodies(KnownBodies(), WorkLeft, FailureText) = 0 OrElse SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: invalid regex call inventory is incomplete for " + RootPath: Exit Sub
    Dim As FormalSpanFinding Sites(0 To INVALID_REGEX_FINDING_LIMIT - 1)
    Dim As String Messages(0 To INVALID_REGEX_FINDING_LIMIT - 1)
    Dim As LongInt SiteCount
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "invalid regex work budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As Integer Api = RawRegexApi(AliasText), PatternOrdinal
        ' The unqualified C name regcomp does not identify its provider.
        ' TRE, libc and PCRE POSIX wrappers are not interchangeable dialects.
        If Api <= 1 OrElse KnownBodies(Api) Then Continue For
        If RawRegexSignature(Schema27Number(CallRow, 9), Api, PatternOrdinal, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As ULongInt Flags
        Dim As Integer FlagOrdinal = IIf(Api <= 4 OrElse Api >= 11, 2, 1)
        If InvalidRegexNumber(Calls, CallSlot, FlagOrdinal, Flags, WorkLeft, FailureText) = 0 OrElse Flags > &HFFFFFFFFULL Then Continue For
        If Api >= 5 Then
            Dim As Integer ContextOrdinal = IIf(Api >= 11, 5, IIf(Api >= 8, 5, 4))
            Dim As ULongInt ContextValue
            If InvalidRegexNumber(Calls, CallSlot, ContextOrdinal, ContextValue, WorkLeft, FailureText) = 0 OrElse ContextValue <> 0 Then Continue For
        End If
        Dim As Integer UnitBytes = 1
        If Api = 3 Then UnitBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal)), "7"), 4))
        If Api = 6 OrElse Api = 9 OrElse Api = 12 Then UnitBytes = 2
        If Api = 7 OrElse Api = 10 OrElse Api = 13 Then UnitBytes = 4
        Dim As String PatternMemory
        Dim As ULongInt Units
        If InvalidRegexPattern(Calls, CallSlot, PatternOrdinal, UnitBytes, PatternMemory, Units, WorkLeft, FailureText) = 0 Then Continue For
        Dim As Integer NeedsTerminator = (Api < 11)
        If Api >= 11 Then
            Dim As ULongInt LengthValue
            If InvalidRegexNumber(Calls, CallSlot, 1, LengthValue, WorkLeft, FailureText) = 0 Then Continue For
            Dim As LongInt PointerBytes = Schema27Number(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 6)
            Dim As ULongInt ZeroTerminated = IIf(PointerBytes = 4, &HFFFFFFFFULL, &HFFFFFFFFFFFFFFFFULL)
            If LengthValue = ZeroTerminated Then
                NeedsTerminator = -1
            Else
                If LengthValue > Units Then Continue For
                Units = LengthValue
            End If
        End If
        If NeedsTerminator Then
            Dim As LongInt Position
            For Position = 0 To CLngInt(Units) - 1
                Dim As Integer IsZero = -1
                For ByteIndex As Integer = 0 To UnitBytes - 1
                    If PatternMemory[Position * UnitBytes + ByteIndex] <> 0 Then IsZero = 0
                Next ByteIndex
                If IsZero Then Exit For
            Next Position
            ' The native parser's spare terminator is not evidence about the
            ' caller's memory. Require a complete NUL unit in proved storage.
            If Position = CLngInt(Units) Then Continue For
            Units = CULngInt(Position)
        End If
        Dim As RegexValidationResult Result
        Dim As Long Status = RegexValidateNative(Api, UnitBytes, StrPtr(PatternMemory), Units, CULng(Flags), @Result)
        If Status <> Result.Status OrElse Status = -2 Then FailureText = "native regex compiler resource or ABI failure": Exit For
        If Status <> 1 Then Continue For
        If SiteCount >= INVALID_REGEX_FINDING_LIMIT Then FailureText = "invalid regex finding limit exceeded": Exit For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If NativeSecurityCallLocation(Calls, CallSlot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "invalid regex physical site is unavailable": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Sites(SiteCount).Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        Sites(SiteCount).LineNumber = Schema27Number(LocationRow, 5)
        Sites(SiteCount).ColumnNumber = Schema27Number(LocationRow, 6) + 1
        Messages(SiteCount) = "Constant pattern is rejected by the selected " + AliasText + " regex engine: " + Result.Message
        If Result.OffsetUnits <> &HFFFFFFFFFFFFFFFFULL Then Messages(SiteCount) += " (pattern code-unit offset " + LTrim(Str(Result.OffsetUnits)) + ")."
        SiteCount += 1
    Next CallSlot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index)) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: invalid regex publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index), "string", SEVERITY_WARNING
    Next Index
End Sub
#EndIf
' end of fb_linter_invalid_regex.bi
