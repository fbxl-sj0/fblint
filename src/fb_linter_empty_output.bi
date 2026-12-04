' Project: fb-linter native empty-output checks
' File: fb_linter_empty_output.bi
' Purpose: Find redundant immutable empty text in native PRINT item lists.
' Responsibilities: Literal pools, runtime arguments, masks and physical sites.
' This file intentionally does NOT infer mutable values or rewrite I/O.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EMPTY_OUTPUT_BI
#Define FB_LINTER_EMPTY_OUTPUT_BI

' -------------------------------------------------------------------------
' Native runtime arguments and literal storage
' -------------------------------------------------------------------------

' Native symbol attributes, from symb.bi. Both flags are required: a CONST
' source variable is not a compiler literal pool, nor is a compiler temporary.
Const EMPTY_OUTPUT_LITERAL_ATTRIBUTES As LongInt = &H00000C01
Const EMPTY_OUTPUT_BYTE_STRING As Integer = 1
Const EMPTY_OUTPUT_WIDE_STRING As Integer = 2
Const EMPTY_OUTPUT_VOID As Integer = 3
Const EMPTY_OUTPUT_OTHER_VALUE As Integer = 4

Function EmptyOutputFamily(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "runtime" Then Return 0
        Select Case .AliasText
        Case "fb_PrintString", "fb_LPrintString": Return EMPTY_OUTPUT_BYTE_STRING
        Case "fb_PrintWstr", "fb_LPrintWstr": Return EMPTY_OUTPUT_WIDE_STRING
        Case "fb_PrintVoid", "fb_LPrintVoid": Return EMPTY_OUTPUT_VOID
        Case "fb_PrintBool", "fb_PrintByte", "fb_PrintUByte", "fb_PrintShort", "fb_PrintUShort", _
             "fb_PrintInt", "fb_PrintUInt", "fb_PrintLongint", "fb_PrintULongint", _
             "fb_PrintSingle", "fb_PrintDouble", "fb_UStrPrint", _
             "fb_LPrintBool", "fb_LPrintByte", "fb_LPrintUByte", "fb_LPrintShort", "fb_LPrintUShort", _
             "fb_LPrintInt", "fb_LPrintUInt", "fb_LPrintLongint", "fb_LPrintULongint", _
             "fb_LPrintSingle", "fb_LPrintDouble": Return EMPTY_OUTPUT_OTHER_VALUE
        Case "fb_PrintUsingInit", "fb_PrintUsingInitUstr", "fb_LPrintUsingInit", "fb_LPrintUsingInitUstr", _
             "fb_PrintUsingEnd", "fb_LPrintUsingEnd": Return -1
        End Select
    End With
    If ConsoleOutputArity(SymbolId) Then Return -1
    Return 0
End Function

Function EmptyOutputArguments(ByVal CallId As LongInt, ByVal Arity As Integer, _
    Values() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt Parameters(0 To 2), Seen(0 To 2), ArgumentCount
    Dim As LongInt SymbolId = ContractNodes(CallId).SymbolId
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    If Arity < 1 OrElse Arity > 3 OrElse ContractSymbols(SymbolId).ExplicitCount <> Arity Then
        FailureText = "empty-output runtime signature is unavailable": Return 0
    End If
    For Ordinal As Integer = 0 To Arity - 1
        WorkLeft -= 1
        Dim As LongInt ParameterIndex = ContractParameterAt(SymbolId, Ordinal)
        If WorkLeft < 0 OrElse ParameterIndex < 0 Then
            FailureText = "empty-output formal ownership is unavailable": Return 0
        End If
        Parameters(Ordinal) = ContractParameters(ParameterIndex).SymbolId
        Values(Ordinal) = 0
    Next Ordinal
    ' ARG order is target-dependent and reversed in ordinary calls. Canonical
    ' formal symbols, not the first visible argument, identify each value.
    Do While ArgumentId > 0
        WorkLeft -= 1: ArgumentCount += 1
        If WorkLeft < 0 OrElse ArgumentCount > Arity OrElse ArgumentId > UBound(ContractNodes) Then
            FailureText = "empty-output argument chain is missing or cyclic": Return 0
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 OrElse .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) Then
                FailureText = "empty-output argument value is unavailable": Return 0
            End If
            Dim As Integer MatchedOrdinal = -1
            For Ordinal As Integer = 0 To Arity - 1
                If .SymbolId = Parameters(Ordinal) Then MatchedOrdinal = Ordinal: Exit For
            Next Ordinal
            If MatchedOrdinal < 0 OrElse Seen(MatchedOrdinal) Then
                FailureText = "empty-output argument ownership conflicts": Return 0
            End If
            Seen(MatchedOrdinal) = -1: Values(MatchedOrdinal) = .LeftId
            ArgumentId = .RightId
        End With
    Loop
    If ArgumentCount <> Arity Then
        FailureText = "empty-output argument is missing": Return 0
    End If
    Return -1
End Function

Function EmptyOutputFormal(ByVal SymbolId As LongInt, ByVal Ordinal As Integer, _
    ByVal DataTypeId As LongInt, ByRef ModeText As String, ByRef FailureText As String) As Integer
    Dim As LongInt ParameterIndex = ContractParameterAt(SymbolId, Ordinal)
    If ParameterIndex >= 0 Then
        Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
        If ContractParameters(ParameterIndex).ModeText = ModeText Then
            Dim As LongInt ActualType = ContractSymbols(ParameterId).DataTypeId And &H1FF
            If DataTypeId = 17 Then
                ' The runtime's String slot changed between compiler ABIs.
                ' The symbol's module table supplies the selected primitive;
                ' retain the original non-pointer and passing-mode checks.
                Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
                If SymbolRow > 0 AndAlso (ActualType And &H1E0) = 0 AndAlso _
                   Schema27PrimitiveName(ActualType And 31, Schema27Rows(SymbolRow).ModuleOrdinal) = "string" Then Return -1
            ElseIf ActualType = DataTypeId Then
                Return -1
            End If
        End If
    End If
    FailureText = "empty-output runtime parameter ABI is unavailable"
    Return 0
End Function

Function EmptyOutputLiteral(ByVal AddressId As LongInt, ByVal DataTypeId As LongInt, _
    ByVal ElementBytes As LongInt, ByRef FailureText As String) As Integer

    ' OFFSET(23) is the compiler's address of a literal VAR(17). An arbitrary
    ' pointer, dereference, temporary or source variable is not a literal.
    If AddressId < 1 OrElse AddressId > UBound(ContractNodes) Then Return 0
    If ContractNodes(AddressId).ClassId <> 23 Then Return 0
    Dim As LongInt ValueId = ContractNodes(AddressId).LeftId
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then
        FailureText = "empty-output literal address is incomplete": Return 0
    End If
    If ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt SymbolId = ContractNodes(ValueId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "compiler" OrElse _
           (.Attributes And &H400) = 0 Then Return 0
        If (.Attributes And EMPTY_OUTPUT_LITERAL_ATTRIBUTES) <> EMPTY_OUTPUT_LITERAL_ATTRIBUTES OrElse _
           (.DataTypeId And &H1FF) <> DataTypeId OrElse .SubTypeId <> 0 OrElse _
           .StorageText <> "shared" OrElse .ElementBytes < ElementBytes OrElse ElementBytes < 1 Then
            FailureText = "empty-output literal storage contract is incomplete": Return 0
        End If
        ' symbAllocStrConst reserves payload bytes plus one terminator;
        ' symbAllocWStrConst uses target wchar units, not the host width.
        ' Exactly one unit proves an empty immutable pool, including macros
        ' with no physical E/C expression receipt. Escaped NUL has two units
        ' and remains a negative control. Pool names are deliberately unused.
        If .ElementBytes <> ElementBytes Then Return 0
    End With
    For Slot As Integer = 0 To 1
        Dim As LongInt NodeId = AddressId
        If Slot Then NodeId = ValueId
        If Schema27Find("K", "node", LTrim(Str(NodeId)), "byte-offset") = 0 OrElse _
           ContractNodes(NodeId).ByteOffset <> 0 Then
            FailureText = "empty-output literal offset is unavailable": Return 0
        End If
    Next Slot
    Return -1
End Function

Function EmptyOutputValue(ByVal ValueId As LongInt, ByVal Family As Integer, _
    ByVal ModuleOrdinal As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If Family = EMPTY_OUTPUT_WIDE_STRING Then
        Dim As LongInt WidthRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "7")
        Dim As LongInt WcharBytes = Schema27Number(WidthRow, 4)
        If WcharBytes <> 2 AndAlso WcharBytes <> 4 Then
            FailureText = "empty-output target wchar width is unavailable": Return 0
        End If
        Return EmptyOutputLiteral(ValueId, 7, WcharBytes, FailureText)
    End If
    If ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       ContractNodes(ValueId).CallKind <> "runtime" Then Return 0
    Dim As LongInt SymbolId = ContractNodes(ValueId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(SymbolId).OriginText <> "runtime" OrElse _
       ContractSymbols(SymbolId).AliasText <> "fb_StrAllocTempDescZEx" Then Return 0
    Dim As LongInt Values(0 To 2)
    If EmptyOutputArguments(ValueId, 2, Values(), WorkLeft, FailureText) = 0 Then Return 0
    If EmptyOutputFormal(SymbolId, 0, 36, "byval", FailureText) = 0 Then Return 0
    Dim As LongInt ParameterIndex = ContractParameterAt(SymbolId, 1)
    Dim As LongInt IntegerType = ContractSymbols(ContractParameters(ParameterIndex).SymbolId).DataTypeId And &H1FF
    If IntegerType <> 8 AndAlso IntegerType <> 11 Then
        FailureText = "empty-output descriptor length ABI is unavailable": Return 0
    End If
    If EmptyOutputFormal(SymbolId, 1, IntegerType, "byval", FailureText) = 0 Then Return 0
    If EmptyOutputLiteral(Values(0), 4, 1, FailureText) = 0 Then Return 0
    If ContractNodes(Values(1)).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       ContractNodes(Values(1)).ConstantKey <> "signed:0" Then
        FailureText = "empty-output descriptor length conflicts with its literal": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Statement-wide output summary and atomic publication
' -------------------------------------------------------------------------

Sub RunEmptyOutputChecks(ByRef RootPath As String)
    If SemanticEmptyOutputRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: empty-output checks require complete compiler facts for " + RootPath
        Exit Sub
    End If
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: empty-output contracts are incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, RowIndex, StatementRow, StatementCount
    Dim As String FailureText
    Dim As LongInt StatementRows(), EmptyCounts(), NewlineCounts()
    Dim As UByte Blocked(), LastNewline(), SeenStatements()
    ReDim StatementRows(0 To Schema27Count("ST"))
    ReDim EmptyCounts(0 To Schema27RowCount): ReDim NewlineCounts(0 To Schema27RowCount)
    ReDim Blocked(0 To Schema27RowCount): ReDim LastNewline(0 To Schema27RowCount)
    ReDim SeenStatements(0 To Schema27RowCount)
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "empty-output call work budget exceeded": Exit For
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Continue For
            Dim As Integer Family = EmptyOutputFamily(.SymbolId)
            If Family = 0 Then Continue For
            RowIndex = Schema27Find("OWN", "node", LTrim(Str(CallId)))
            StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If StatementRow = 0 OrElse Schema27Value(Schema27Find("STE", _
               Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
                FailureText = "empty-output call has no accepted statement owner": Exit For
            End If
            If SeenStatements(StatementRow) = 0 Then
                StatementRows(StatementCount) = StatementRow: StatementCount += 1
                SeenStatements(StatementRow) = 1
            End If
            ' Semicolon-separated values may contain redundant empty items
            ' even when the other values are numeric, mutable or effectful.
            ' Preserve those evaluations. SPC/TAB, USING and WRITE are different
            ' formatting protocols and remain outside this simplification.
            If Family < 0 Then Blocked(StatementRow) = 1: Continue For
            Dim As LongInt Values(0 To 2)
            Dim As Integer Arity = 3, MaskOrdinal = 2
            If Family = EMPTY_OUTPUT_VOID Then Arity = 2: MaskOrdinal = 1
            If EmptyOutputArguments(CallId, Arity, Values(), WorkLeft, FailureText) = 0 Then Exit For
            If EmptyOutputFormal(.SymbolId, 0, 11, "byval", FailureText) = 0 OrElse _
               EmptyOutputFormal(.SymbolId, MaskOrdinal, 11, "byval", FailureText) = 0 Then Exit For
            If Family = EMPTY_OUTPUT_BYTE_STRING Then
                If EmptyOutputFormal(.SymbolId, 1, 17, "byref", FailureText) = 0 Then Exit For
            ElseIf Family = EMPTY_OUTPUT_WIDE_STRING Then
                If EmptyOutputFormal(.SymbolId, 1, 39, "byval", FailureText) = 0 Then Exit For
            End If
            Dim As LongInt MaskId = Values(MaskOrdinal)
            If ContractNodes(MaskId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
               Len(ContractNodes(MaskId).ConstantKey) = 0 Then
                FailureText = "empty-output newline mask is unavailable": Exit For
            End If
            LastNewline(StatementRow) = 0
            Select Case ContractNodes(MaskId).ConstantKey
            Case "signed:0", "unsigned:0", "signed:16", "unsigned:16"
                If Right(ContractNodes(MaskId).ConstantKey, 2) = "16" AndAlso _
                   Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal))), 4) <> "qb" AndAlso _
                    Family <> EMPTY_OUTPUT_OTHER_VALUE Then Blocked(StatementRow) = 1
            Case "signed:1", "unsigned:1", "signed:17", "unsigned:17"
                ' FB_PRINT_NEWLINE is bit 0. Padding and USING masks are not
                ' newline-only output, even when all text values are empty.
                ' QB also sets FB_PRINT_APPEND_SPACE (16) on every PRINT.
                ' io_print.c/io_print_wstr.c ignore that numeric-format flag;
                ' the string and void families still emit only the newline.
                If Right(ContractNodes(MaskId).ConstantKey, 2) = "17" AndAlso _
                   Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal))), 4) <> "qb" AndAlso _
                    Family <> EMPTY_OUTPUT_OTHER_VALUE Then Blocked(StatementRow) = 1
                LastNewline(StatementRow) = 1: NewlineCounts(StatementRow) += 1
            Case Else: Blocked(StatementRow) = 1
            End Select
            If Family = EMPTY_OUTPUT_BYTE_STRING OrElse Family = EMPTY_OUTPUT_WIDE_STRING Then
                If EmptyOutputValue(Values(1), Family, Schema27Rows(StatementRow).ModuleOrdinal, _
                    WorkLeft, FailureText) Then EmptyCounts(StatementRow) += 1
                If Len(FailureText) Then Exit For
            End If
        End With
    Next CallId
    If StatementCount = 0 AndAlso Len(FailureText) = 0 Then Exit Sub
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To StatementCount)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, PendingCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To StatementCount - 1
        If Len(FailureText) Then Exit For
        StatementRow = StatementRows(Slot)
        If Blocked(StatementRow) OrElse EmptyCounts(StatementRow) = 0 OrElse _
           NewlineCounts(StatementRow) > 1 OrElse _
           (NewlineCounts(StatementRow) = 1 AndAlso LastNewline(StatementRow) = 0) Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "empty-output site work budget exceeded": Exit For
        Dim As String IdentityText = Schema27Value(StatementRow, 1)
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", IdentityText, "opening-token")
        Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "statement", IdentityText, "start"), 3)
        If ExpansionId > 0 Then
            Dim As LongInt CapabilityRow = Schema27Find("CAP", _
                LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), "macro-reference-origins")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "empty-output expansion origins are unavailable": Exit For
            End If
            If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 Then Exit For
            If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Else
            Dim As String CoordinateText
            For FieldIndex As Integer = 4 To 11
                If FieldIndex > 4 Then CoordinateText += Chr(9)
                CoordinateText += Schema27Value(LocationRow, FieldIndex)
            Next FieldIndex
            If DeniedApiConstructionSite(CoordinateText, Pending(PendingCount), VerifiedFiles(), SourceBytes(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "An immutable empty text item contributes no characters to this PRINT. Review omitting the empty item while preserving stream and other operand evaluation, separators, newline suppression and narrow/wide output hooks. No automatic I/O rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-IO-019", MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: empty-output publication budget exceeded for " + RootPath: Exit Sub
    End If
    ' Shared suppression state belongs to the synchronous root. Fresh file
    ' hashes and every staged site must pass before any finding is published.
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-IO-019", MessageText, "io"
    Next Slot
End Sub

#EndIf
' end of fb_linter_empty_output.bi
