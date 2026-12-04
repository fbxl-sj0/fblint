' Project: fb-linter native console-output checks
' File: fb_linter_console_output.bi
' Purpose: Review confirmed console output and output inside string casts.
' Responsibilities: Runtime identities, streams, actual Cast owners and sites.
' This file intentionally does NOT infer formatting from names or rewrite I/O.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONSOLE_OUTPUT_BI
#Define FB_LINTER_CONSOLE_OUTPUT_BI

' Statement flags keep independent policies in one bounded staging pass.
Const CONSOLE_OUTPUT_POLICY_ALL As UByte = 1
Const CONSOLE_OUTPUT_POLICY_STRING_CAST As UByte = 2

' -------------------------------------------------------------------------
' Native runtime contract
' -------------------------------------------------------------------------

' rtl-print and rtl-ustring lower these output families with a Long file
' number in formal slot zero. FB_FILE_TO_HANDLE(0) selects the screen;
' -1 selects the printer and other values select file handles or fail.
' USING initialization is deliberately absent: it owns a format, not a stream.
' The exact alias list and runtime origin prevent similarly named user APIs
' from becoming evidence. New runtime families need a reviewed ABI entry.
Function ConsoleOutputArity(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "runtime" Then Return 0
        Select Case .AliasText
        Case "fb_PrintVoid", "fb_WriteVoid", "fb_PrintSPC", "fb_PrintTab": Return 2
        Case "fb_PrintUsingEnd": Return 1
        Case "fb_PrintBool", "fb_PrintByte", "fb_PrintUByte", "fb_PrintShort", "fb_PrintUShort", _
             "fb_PrintInt", "fb_PrintUInt", "fb_PrintLongint", "fb_PrintULongint", _
             "fb_PrintSingle", "fb_PrintDouble", "fb_PrintString", "fb_PrintWstr", "fb_UStrPrint", _
             "fb_WriteBool", "fb_WriteByte", "fb_WriteUByte", "fb_WriteShort", "fb_WriteUShort", _
             "fb_WriteInt", "fb_WriteUInt", "fb_WriteLongint", "fb_WriteULongint", _
             "fb_WriteSingle", "fb_WriteDouble", "fb_WriteString", "fb_WriteWstr", "fb_UStrWrite", _
             "fb_PrintUsingStr", "fb_PrintUsingWstr", "fb_PrintUsingUstr", _
             "fb_PrintUsingSingle", "fb_PrintUsingDouble", "fb_PrintUsingLongint", _
             "fb_PrintUsingULongint", "fb_PrintUsingBoolean": Return 3
        End Select
    End With
    Return 0
End Function

Function ConsoleOutputStreamIsZero(ByVal CallId As LongInt, ByVal Arity As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SymbolId = ContractNodes(CallId).SymbolId, ArgumentId = ContractNodes(CallId).RightId
    Dim As LongInt Parameters(0 To 2), Seen(0 To 2), ArgumentCount, StreamId
    If ContractSymbols(SymbolId).ExplicitCount <> Arity Then
        FailureText = "console runtime signature is unavailable": Return 0
    End If
    For Ordinal As Integer = 0 To Arity - 1
        WorkLeft -= 1
        Dim As LongInt ParameterIndex = ContractParameterAt(SymbolId, Ordinal)
        If WorkLeft < 0 OrElse ParameterIndex < 0 Then
            FailureText = "console runtime formal ownership is unavailable": Return 0
        End If
        Parameters(Ordinal) = ContractParameters(ParameterIndex).SymbolId
        If Ordinal = 0 AndAlso (ContractParameters(ParameterIndex).ModeText <> "byval" OrElse _
           (ContractSymbols(Parameters(Ordinal)).DataTypeId And &H1FF) <> 11) Then
            ' FBC Long is the fixed signed 32-bit C int stream ABI, not the
            ' target-sized BASIC Integer used by several printed values.
            FailureText = "console runtime stream has an unknown ABI": Return 0
        End If
    Next Ordinal
    ' ARG lists are reversed and may use target-specific calling conventions.
    ' Match canonical formal symbols, then validate the complete small chain
    ' before accepting zero. A missing argument is not an unknown stream.
    Do While ArgumentId > 0
        WorkLeft -= 1: ArgumentCount += 1
        If WorkLeft < 0 OrElse ArgumentCount > Arity OrElse ArgumentId > UBound(ContractNodes) Then
            FailureText = "console runtime argument chain is missing or cyclic": Return 0
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 OrElse .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) Then
                FailureText = "console runtime argument value is unavailable": Return 0
            End If
            Dim As Integer MatchedOrdinal = -1
            For Ordinal As Integer = 0 To Arity - 1
                If Parameters(Ordinal) = .SymbolId Then MatchedOrdinal = Ordinal: Exit For
            Next Ordinal
            If MatchedOrdinal < 0 OrElse Seen(MatchedOrdinal) Then
                FailureText = "console runtime argument has conflicting formal ownership": Return 0
            End If
            Seen(MatchedOrdinal) = -1
            If MatchedOrdinal = 0 Then StreamId = .LeftId
            ArgumentId = .RightId
        End With
    Loop
    If ArgumentCount <> Arity OrElse StreamId = 0 Then
        FailureText = "console runtime stream argument is missing": Return 0
    End If
    With ContractNodes(StreamId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return 0
        If Left(.ConstantKey, 7) <> "signed:" AndAlso Left(.ConstantKey, 9) <> "unsigned:" Then
            FailureText = "console runtime stream constant is unavailable": Return 0
        End If
        Return (.ConstantKey = "signed:0" OrElse .ConstantKey = "unsigned:0")
    End With
End Function

' -------------------------------------------------------------------------
' Native string-conversion bodies
' -------------------------------------------------------------------------

Function ConsoleOutputStringCastOwner(ByVal OwnerId As LongInt, ByRef FailureText As String) As Integer
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then
        FailureText = "console output procedure owner is unavailable": Return 0
    End If
    With ContractSymbols(OwnerId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse Len(.ProcedureKind) = 0 OrElse _
           Len(.BodySourcePath) = 0 Then
            FailureText = "console output body contract is unavailable": Return 0
        End If
        If .OriginText <> "source" Then Return 0
        If .ProcedureKind <> "operator" Then
            If Len(.OperatorText) Then FailureText = "console output procedure kind conflicts with its operator contract"
            Return 0
        End If
        If Len(.OperatorText) = 0 Then
            FailureText = "console output operator contract is unavailable": Return 0
        End If
        If .OperatorText <> "cast" Then Return 0
        If .DataTypeId = 0 OrElse .DataTypeId = &H80000000 Then
            FailureText = "Cast result type is unavailable": Return 0
        End If
        ' These are native FBC dtype codes, not the linter's abstract type enum.
        ' PRINT accepts UDT conversions to dynamic String (17) and UString (26).
        ' Numeric and ZString/WString pointer casts are not this text contract.
        Dim As LongInt ResultType = .DataTypeId And &H1FF
        If (.TypeText = "string" AndAlso ResultType <> 17) OrElse _
           (.TypeText = "ustring" AndAlso ResultType <> 26) Then
            FailureText = "Cast result type has conflicting evidence": Return 0
        End If
        If ResultType <> 17 AndAlso ResultType <> 26 Then Return 0
        If (ResultType = 17 AndAlso .TypeText <> "string") OrElse _
           (ResultType = 26 AndAlso .TypeText <> "ustring") OrElse .SubTypeId <> 0 Then
            FailureText = "Cast result type has conflicting evidence": Return 0
        End If
        Dim As LongInt TypeId = .OwnerId, ReceiverId = .ReceiverParameterId
        If .ExplicitCount <> 0 OrElse (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
           TypeId < 1 OrElse TypeId > UBound(ContractSymbols) OrElse _
           ReceiverId < 1 OrElse ReceiverId > UBound(ContractSymbols) Then
            FailureText = "string Cast member contract is unavailable": Return 0
        End If
        If ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           ContractSymbols(ReceiverId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           ContractSymbols(ReceiverId).OwnerId <> OwnerId OrElse _
           ContractSymbols(ReceiverId).SubTypeId <> TypeId OrElse _
           (ContractSymbols(ReceiverId).DataTypeId And &H1FF) <> 20 Then
            FailureText = "string Cast receiver ownership is unavailable": Return 0
        End If
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete evidence before publication
' -------------------------------------------------------------------------

Function ConsoleOutputFactsAvailable(ByRef RootPath As String) As Integer
    If CompilerConstructMetricsAvailable() = 0 Then
        ' Optional default-profile analysis follows the established semantic
        ' fallback. Explicit policies and required semantics cannot do so.
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: console checks require complete compiler call ownership for " + RootPath
        Return 0
    End If
    If ContractFactsComplete = 0 Then
        ' An accepted native model is different from an unavailable compiler.
        ' Lost contracts must not turn into an apparently clean result.
        RecordAnalysisFailure "fb-linter: console output contracts are incomplete for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub RunConsoleOutputChecks(ByRef RootPath As String)
    If SemanticConsoleOutputRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If ConsoleOutputFactsAvailable(RootPath) = 0 Then Exit Sub
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, StatementRow, RowIndex, CallCount
    Dim As Integer ConsolePolicy = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-021", "io"))
    Dim As Integer CastPolicy = SemanticStringCastOutputRulesEnabled()
    Dim As String FailureText
    Dim As LongInt StatementRows()
    Dim As UByte StatementPolicies()
    ReDim StatementRows(0 To Schema27Count("ST")): ReDim StatementPolicies(0 To Schema27RowCount)
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "console call work budget exceeded": Exit For
        Dim As UByte Policies
        If ConsolePolicy Then Policies = CONSOLE_OUTPUT_POLICY_ALL
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Continue For
            Dim As Integer Arity = ConsoleOutputArity(.SymbolId)
            If Arity = 0 Then Continue For
            If ConsoleOutputStreamIsZero(CallId, Arity, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If CastPolicy AndAlso ConsoleOutputStringCastOwner(.OwnerId, FailureText) Then Policies Or= CONSOLE_OUTPUT_POLICY_STRING_CAST
            If Len(FailureText) Then Exit For
        End With
        If Policies = 0 Then Continue For
        RowIndex = Schema27Find("OWN", "node", LTrim(Str(CallId)))
        StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        If StatementRow = 0 OrElse Schema27Value(Schema27Find("STE", _
           Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
            FailureText = "console call has no accepted statement owner": Exit For
        End If
        If StatementPolicies(StatementRow) = 0 Then
            StatementRows(CallCount) = StatementRow: CallCount += 1
        End If
        StatementPolicies(StatementRow) Or= Policies
    Next CallId
    If CallCount = 0 AndAlso Len(FailureText) = 0 Then Exit Sub
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To CallCount)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As Integer = 0 To CallCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "console site work budget exceeded": Exit For
        StatementRow = StatementRows(Slot)
        Dim As String IdentityText = Schema27Value(StatementRow, 1)
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", IdentityText, "opening-token")
        Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "statement", IdentityText, "start"), 3)
        If ExpansionId > 0 Then
            Dim As LongInt CapabilityRow = Schema27Find("CAP", _
                LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), "macro-reference-origins")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "console expansion origins are unavailable": Exit For
            End If
            If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(Slot).NameText, WorkLeft, FailureText) = 0 Then Exit For
            If DeniedNameAtLocation(LocationRow, Slot, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Else
            ' The parser opening token is a statement review site, including ?.
            ' Runtime helpers often have no source callee binding. Do not turn
            ' their generated names or native columns into fabricated edits.
            Dim As String CoordinateText
            For FieldIndex As Integer = 4 To 11
                If FieldIndex > 4 Then CoordinateText += Chr(9)
                CoordinateText += Schema27Value(LocationRow, FieldIndex)
            Next FieldIndex
            If DeniedApiConstructionSite(CoordinateText, Pending(Slot), VerifiedFiles(), SourceBytes(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt PublicationCount = CallCount
    If ConsolePolicy AndAlso CastPolicy Then PublicationCount *= 2
    If PublicationCount > 0 AndAlso PublicationCount > WorkLeft \ (CLngInt(FindingCount) + PublicationCount) Then
        RecordAnalysisFailure "fb-linter: console publication budget exceeded for " + RootPath: Exit Sub
    End If
    ' The synchronous root owns staging and the suppression cache. No finding
    ' escapes if a later call, source revision or physical anchor is uncertain.
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To CallCount - 1
        StatementRow = StatementRows(Slot)
        If (StatementPolicies(StatementRow) And CONSOLE_OUTPUT_POLICY_ALL) Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-IO-021", "Compiler-confirmed output to logical console stream 0; review this statement under the selected console-output policy.", "io"
        End If
        If (StatementPolicies(StatementRow) And CONSOLE_OUTPUT_POLICY_STRING_CAST) Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-METH-007", "Console output inside a compiler-confirmed string Cast body; return the converted text without printing it, unless this side effect is intentional.", "method"
        End If
    Next Slot
End Sub

#EndIf
' end of fb_linter_console_output.bi
