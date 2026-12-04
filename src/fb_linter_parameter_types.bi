' Project: fb-linter compiler-owned parameter typing
' File: fb_linter_parameter_types.bi
' Purpose: Review omitted written types on actual named routine parameters.
' Responsibilities: Original occurrences, independent exemptions and atomic sites.
' This file intentionally does NOT parse headers, choose types or rewrite an ABI.
#Ifndef FB_LINTER_PARAMETER_TYPES_BI
#Define FB_LINTER_PARAMETER_TYPES_BI

Const PARAMETER_TYPES_WORK_LIMIT As LongInt = 32000000
Const PARAMETER_TYPES_REGEX_BYTES As Integer = 2048
' FB_MAXNAMELEN bounds the compiler's accepted ASCII identifier spelling.
Const PARAMETER_TYPES_NAME_BYTES As Integer = 128

' -------------------------------------------------------------------------
' Independent, case-sensitive dummy-name policy
' -------------------------------------------------------------------------

Private Function ParameterTypesCompileRegex(ByRef ValueText As String, ByRef FailureText As String) As pcre2_code Ptr
    Dim As String PatternText = ValueText
    If Len(PatternText) = 0 Then PatternText = "(?:)"
    Dim As Long ErrorCode
    Dim As UInteger ErrorOffset
    Dim As pcre2_compile_context Ptr Context = pcre2_compile_context_create(0)
    If Context = 0 Then FailureText = "parameter type regex allocation failed": Return 0
    pcre2_set_parens_nest_limit Context, 64
    ' Note/override regexes are deliberately caseless. This policy instead
    ' follows the written spelling and ordinary regex search, like ANN001.
    Dim As pcre2_code Ptr Compiled = pcre2_compile(StrPtr(PatternText), Len(PatternText), _
        PCRE2_UTF Or PCRE2_UCP Or PCRE2_NEVER_BACKSLASH_C, @ErrorCode, @ErrorOffset, Context)
    pcre2_compile_context_free Context
    If Compiled = 0 Then FailureText = "invalid parameter type regex at byte " + LTrim(Str(ErrorOffset + 1))
    Return Compiled
End Function

Function ParameterTypesValidateRegex(ByRef OriginText As String, ByRef ValueText As String) As String
    If Len(ValueText) > PARAMETER_TYPES_REGEX_BYTES OrElse InStr(ValueText, Chr(0)) Then
        Print "fb-linter: "; OriginText; " requires a NUL-free regex of at most "; PARAMETER_TYPES_REGEX_BYTES; " bytes": End 2
    End If
    Dim As String FailureText
    Dim As pcre2_code Ptr Compiled = ParameterTypesCompileRegex(ValueText, FailureText)
    If Compiled = 0 Then Print "fb-linter: "; OriginText; ": "; FailureText: End 2
    pcre2_code_free Compiled
    Return ValueText
End Function

Private Function ParameterTypesOpenRegex(ByRef State As NoteRegexState, ByRef FailureText As String) As Integer
    State.Compiled = ParameterTypesCompileRegex(Options.ParameterTypesDummyNamesRegex, FailureText)
    If State.Compiled = 0 Then Return 0
    State.Matches = pcre2_match_data_create_from_pattern(State.Compiled, 0)
    State.Context = pcre2_match_context_create(0)
    If State.Matches = 0 OrElse State.Context = 0 Then
        FailureText = "parameter type regex allocation failed": NoteRegexClose State: Return 0
    End If
    pcre2_set_match_limit State.Context, 100000
    pcre2_set_recursion_limit State.Context, 256
    Return -1
End Function

Private Function ParameterTypesDummy(ByRef State As NoteRegexState, ByRef NameText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= (CLngInt(Len(NameText)) + 1) * (Len(Options.ParameterTypesDummyNamesRegex) + 1)
    If WorkLeft < 0 Then FailureText = "parameter type dummy-name budget exceeded": Return 0
    Dim As String Subject = NameText
    Dim As Integer SubjectBytes = Len(Subject)
    If SubjectBytes = 0 Then Subject = Chr(0)
    Dim As Long MatchResult = pcre2_match(State.Compiled, StrPtr(Subject), SubjectBytes, 0, 0, _
        State.Matches, State.Context)
    If MatchResult = PCRE2_ERROR_NOMATCH Then Return 0
    If MatchResult < 0 Then FailureText = "parameter type dummy-name matching failed": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact original formal and named-header membership
' -------------------------------------------------------------------------

Private Function ParameterTypesOwnerRow(ByVal SymbolRow As LongInt, Aliases() As Long, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Hops
    Do While SymbolRow > 0
        WorkLeft -= 1: Hops += 1
        If WorkLeft < 0 OrElse Hops > UBound(Aliases) Then Return 0
        If Aliases(SymbolRow) = 0 Then Return SymbolRow
        SymbolRow = Aliases(SymbolRow)
    Loop
    Return 0
End Function

Sub RunParameterTypeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DECL-023", "decl") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        FailureText = "parameter types require a complete current compiler model"
    Else
        Dim As String Features(0 To 3) = {"formal-parameter-spans", "declaration-typing-inputs", _
            "procedure-typing-inputs", "macro-reference-origins"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To 3
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Features(Slot)), 3) <> "available" Then
                    FailureText = "parameter types require complete original formal/header coverage": Exit For
                End If
            Next Slot
            If Len(FailureText) Then Exit For
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 OrElse Schema27ValidateDeclarationTypes() = 0 Then
        RecordAnalysisFailure "fb-linter: original parameter typing inputs are inconsistent for " + RootPath: Exit Sub
    End If
    Dim As Long HeaderSlots(), FormalHeaders(), HeaderCounts(), Aliases()
    Dim As UByte HeaderTyped()
    ReDim HeaderSlots(0 To Schema27RowCount): ReDim FormalHeaders(0 To Schema27RowCount)
    ReDim HeaderCounts(0 To HeaderCount): ReDim HeaderTyped(0 To HeaderCount)
    ReDim Aliases(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = PARAMETER_TYPES_WORK_LIMIT
    ' A definition can be parsed under a temporary routine symbol before
    ' matching an earlier DECLARE. H retains that compiler-owned merge;
    ' parameters still keep their original occurrence identities and names.
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As LongInt CanonicalRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            If OriginalRow = 0 OrElse CanonicalRow = 0 Then
                FailureText = "parameter type canonical owner is missing": Exit Do
            End If
            Aliases(OriginalRow) = CLng(CanonicalRow)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To HeaderCount
        HeaderSlots(Headers(Slot).StatementRow) = CLng(Slot)
        If Headers(Slot).ResultForm = "as" OrElse Headers(Slot).ResultForm = "suffix" Then HeaderTyped(Slot) = 1
    Next Slot
    ' ST/STE order is a native parser ownership receipt, not a reconstructed
    ' source nesting stack. A generated name may have no DCL, but its type
    ' observation is still emitted inside the accepted signature statement.
    Dim As LongInt ActiveStatement
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Select Case Schema27Value(RowIndex, 0)
        Case "M": ActiveStatement = 0
        Case "ST": ActiveStatement = RowIndex
        Case "STE"
            Dim As LongInt EndingStatement = Schema27Find("ST", Schema27Value(RowIndex, 1))
            ActiveStatement = Schema27Find("ST", Schema27Value(EndingStatement, 2))
        Case "K"
            If Schema27Value(RowIndex, 3) <> "formal-written-type" Then Continue For
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String OwnerId = Schema27Value(SymbolRow, 11)
            Dim As LongInt OwnerRow = ParameterTypesOwnerRow(Schema27Find("S", OwnerId), Aliases(), WorkLeft)
            Dim As String KindText = Schema27Value(Schema27Find("F", Schema27Value(OwnerRow, 1)), 2)
            ' An embedded Function/Sub type is an annotation, not another
            ' named routine definition. Do not recurse into callable types.
            If KindText = "procedure-pointer" Then Continue For
            Dim As LongInt Slot = HeaderSlots(ActiveStatement)
            If Slot = 0 OrElse OwnerRow = 0 OrElse Headers(Slot).SymbolRow <> OwnerRow OrElse _
               Schema27Value(Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-role"), 4) <> Headers(Slot).RoleText Then
                FailureText = "parameter type occurrence has no matching original header": Exit For
            End If
            FormalHeaders(RowIndex) = CLng(Slot): HeaderCounts(Slot) += 1
            Dim As String WrittenType = Schema27Value(RowIndex, 4)
            If WrittenType = "as" OrElse WrittenType = "suffix" Then HeaderTyped(Slot) = 1
        End Select
    Next RowIndex
    For Slot As LongInt = 1 To HeaderCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        Dim As LongInt CountRow = Schema27Find("F", Schema27Value(Headers(Slot).SymbolRow, 1))
        ' F counts caller-supplied slots. G ordinal -1 is the generated
        ' receiver and is already excluded from that count by the compiler.
        Dim As LongInt ExpectedCount = Schema27Number(CountRow, 4)
        If CountRow = 0 OrElse ExpectedCount < 0 OrElse HeaderCounts(Slot) <> ExpectedCount Then
            FailureText = "parameter type original formal count is incomplete at statement " + _
                Schema27Value(Headers(Slot).StatementRow, 1): Exit For
        End If
    Next Slot
    If WorkLeft < 0 Then FailureText = "parameter type membership budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OriginalNameFinding Pending()
    ReDim Pending(0 To 31)
    Dim As NoteRegexState RegexState
    If Options.ParameterTypesSuppressDummyArgs Then ParameterTypesOpenRegex RegexState, FailureText
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter type collection budget exceeded": Exit Do
        Dim As LongInt Slot = FormalHeaders(RowIndex)
        If Slot > 0 AndAlso Schema27Value(RowIndex, 4) = "implicit" Then
            If Options.ParameterTypesIgnoreFullyUntyped AndAlso HeaderTyped(Slot) = 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As String SymbolId = Schema27Value(RowIndex, 2)
            Dim As LongInt NameRow = Schema27Find("K", "symbol", SymbolId, "declaration-name")
            If NameRow = 0 Then FailureText = "parameter type original name is missing": Exit Do
            Dim As String NameText = Schema27Value(NameRow, 4)
            If Len(NameText) > PARAMETER_TYPES_NAME_BYTES Then FailureText = "parameter type original name exceeds compiler bounds": Exit Do
            Dim As Integer IsDummy
            If Options.ParameterTypesSuppressDummyArgs Then IsDummy = ParameterTypesDummy(RegexState, NameText, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If IsDummy = 0 Then
                Dim As OriginalNameFact Fact
                ' Shared source verification uses canonical case. Keep the
                ' original spelling above for this policy's regex and message.
                Fact.NameText = UCase(NameText)
                Dim As String DeclarationId = Schema27Value(Schema27Find("K", "symbol", SymbolId, "formal-declaration"), 4)
                If Len(DeclarationId) AndAlso DeclarationId <> "0" Then
                    Fact.LocationRow = Schema27Find("LOC", "declaration", DeclarationId, "range")
                    Fact.MacroId = Schema27Number(Schema27Find("MR", "declaration", DeclarationId, "name"), 3)
                    Dim As LongInt OwnerStatement = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "declaration", DeclarationId), 3))
                    If OwnerStatement <> Headers(Slot).StatementRow Then FailureText = "parameter type declaration owner disagrees with its header": Exit Do
                End If
                If Fact.LocationRow = 0 Then Fact.LocationRow = Schema27Find("LOC", "symbol", SymbolId, "formal-range")
                If Fact.MacroId = 0 AndAlso Schema27Value(Fact.LocationRow, 11) <> "mapped" Then
                    Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolId, "formal-name"), 3)
                    If Fact.MacroId = 0 Then Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolId, "formal-start"), 3)
                End If
                Dim As String MessageText = "Procedure parameter"
                If Len(NameText) Then MessageText += " '" + NameText + "'"
                MessageText += " relies on an omitted type; state the intended AS type or supported suffix."
                If OriginalNameQueue(Fact, "FBL-DECL-023", MessageText, Pending(), PendingCount, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    NoteRegexClose RegexState
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: parameter type publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_types.bi
