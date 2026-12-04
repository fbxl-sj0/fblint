' Project: fb-linter regex source policies
' File: fb_linter_raw_regex.bi
' Purpose: Review escape-enabled literal parts supplied to resolved regex compilers.
' Responsibilities: C ABI identity, original selected arguments and exact literal modes.
' This file intentionally does NOT parse regex syntax, infer wrappers or rewrite prefixes.
#Ifndef FB_LINTER_RAW_REGEX_BI
#Define FB_LINTER_RAW_REGEX_BI
#Include Once "fb_linter_literal_adjacency_inputs.bi"

Const RAW_REGEX_WORK_LIMIT As LongInt = 32000000
Const RAW_REGEX_API_COUNT As Integer = 13

Private Function RawRegexApi(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "regcomp": Return 1
    Case "tre_regcomp": Return 2
    Case "tre_regwcomp": Return 3
    Case "pcre2_regcomp": Return 4
    Case "pcre_compile": Return 5
    Case "pcre16_compile": Return 6
    Case "pcre32_compile": Return 7
    Case "pcre_compile2": Return 8
    Case "pcre16_compile2": Return 9
    Case "pcre32_compile2": Return 10
    Case "pcre2_compile_8": Return 11
    Case "pcre2_compile_16": Return 12
    Case "pcre2_compile_32": Return 13
    End Select
    Return 0
End Function

' Primitive widths come from Y, not the host INTEGER or a typedef's name.
' Pointer depth includes a source ByRef level; descriptor parameters are not
' C addresses. Signed/unsigned integers of equal width share this C ABI shape.
Private Function RawRegexType(ByVal SymbolId As LongInt, ByRef TypeRow As LongInt, _
    ByRef UnitBytes As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", IdentityText)
    TypeRow = Schema27Find("NT", "symbol", IdentityText, "value")
    If SymbolRow = 0 OrElse TypeRow = 0 Then FailureText = "regex callable type is unavailable": Return 0
    Dim As LongInt Dtype = Schema27Number(SymbolRow, 6)
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If PrimitiveRow = 0 OrElse Schema27Value(TypeRow, 4) <> Schema27Value(PrimitiveRow, 2) OrElse _
       Schema27Number(TypeRow, 5) <> Schema27Number(SymbolRow, 7) OrElse Schema27Number(TypeRow, 6) <> ((Dtype And &H1E0) Shr 5) Then
        FailureText = "regex native type projections disagree": Return 0
    End If
    UnitBytes = Schema27Number(PrimitiveRow, 4)
    Return -1
End Function

Private Function RawRegexIntegral(ByVal TypeRow As LongInt) As Integer
    Return Schema20Choice(Schema27Value(TypeRow, 4), "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|enum|")
End Function

Private Function RawRegexFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, _
    ByVal Kind As Integer, ByVal ExpectedBytes As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If FormalRow = 0 Then FailureText = "regex formal identity is unavailable": Return 0
    Dim As String ModeText = Schema27Value(FormalRow, 4)
    If ModeText <> "byval" AndAlso ModeText <> "byref" Then Return 0
    Dim As LongInt TypeRow, UnitBytes
    If RawRegexType(Schema27Number(FormalRow, 2), TypeRow, UnitBytes, FailureText) = 0 Then Return 0
    Dim As LongInt Depth = Schema27Number(TypeRow, 6)
    If ModeText = "byref" Then Depth += 1
    Select Case Kind
    Case 0 ' Opaque C object/context pointer; its private layout is not inferred.
        Return Depth = 1
    Case 1 ' Integral value transported in an exact-width C argument slot.
        Return ModeText = "byval" AndAlso Depth = 0 AndAlso UnitBytes = ExpectedBytes AndAlso RawRegexIntegral(TypeRow)
    Case 2 ' Integral output pointer, such as int* or PCRE2_SIZE*.
        Return Depth = 1 AndAlso UnitBytes = ExpectedBytes AndAlso RawRegexIntegral(TypeRow)
    Case 3, 4 ' Character pointer / character pointer-to-pointer.
        If Depth <> Kind - 2 OrElse UnitBytes <> ExpectedBytes Then Return 0
        Return Schema20Choice(Schema27Value(TypeRow, 4), "|zstring|wstring|byte|ubyte|short|ushort|long|ulong|integer|uinteger|")
    End Select
    Return 0
End Function

Private Function RawRegexSignature(ByVal ProcedureId As LongInt, ByVal Api As Integer, _
    ByRef PatternOrdinal As Integer, ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), TypeRow, UnitBytes
    If RawRegexType(ProcedureId, TypeRow, UnitBytes, FailureText) = 0 Then Return 0
    PatternOrdinal = 0
    If Api <= 4 Then
        PatternOrdinal = 1
        If Schema27Number(ProcedureRow, 4) <> 3 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
           UnitBytes <> 4 OrElse RawRegexIntegral(TypeRow) = 0 Then Return 0
        Dim As LongInt PatternBytes = 1
        If Api = 3 Then PatternBytes = Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)), "7"), 4)
        Return RawRegexFormal(ProcedureId, 0, 0, 0, FailureText) AndAlso _
            RawRegexFormal(ProcedureId, 1, 3, PatternBytes, FailureText) AndAlso RawRegexFormal(ProcedureId, 2, 1, 4, FailureText)
    End If
    If Schema27Number(TypeRow, 6) <> 1 Then Return 0
    Dim As LongInt PatternBytes = 1
    If Api = 6 OrElse Api = 9 OrElse Api = 12 Then PatternBytes = 2
    If Api = 7 OrElse Api = 10 OrElse Api = 13 Then PatternBytes = 4
    If RawRegexFormal(ProcedureId, 0, 3, PatternBytes, FailureText) = 0 Then Return 0
    If Api >= 11 Then
        If Schema27Number(ProcedureRow, 4) <> 6 Then Return 0
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
        If TargetRow = 0 Then FailureText = "regex target pointer width is unavailable": Return 0
        Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
        Return RawRegexFormal(ProcedureId, 1, 1, PointerBytes, FailureText) AndAlso _
            RawRegexFormal(ProcedureId, 2, 1, 4, FailureText) AndAlso RawRegexFormal(ProcedureId, 3, 2, 4, FailureText) AndAlso _
            RawRegexFormal(ProcedureId, 4, 2, PointerBytes, FailureText) AndAlso RawRegexFormal(ProcedureId, 5, 0, 0, FailureText)
    End If
    Dim As Integer ExtraCode = Abs(Api >= 8)
    If Schema27Number(ProcedureRow, 4) <> 5 + ExtraCode OrElse RawRegexFormal(ProcedureId, 1, 1, 4, FailureText) = 0 Then Return 0
    If ExtraCode AndAlso RawRegexFormal(ProcedureId, 2, 2, 4, FailureText) = 0 Then Return 0
    Return RawRegexFormal(ProcedureId, 2 + ExtraCode, 4, 1, FailureText) AndAlso _
        RawRegexFormal(ProcedureId, 3 + ExtraCode, 2, 4, FailureText) AndAlso RawRegexFormal(ProcedureId, 4 + ExtraCode, 3, 1, FailureText)
End Function

Private Function RawRegexBodies(KnownBodies() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex body alias budget exceeded": Return 0
        Dim As String ProcedureText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Find("S", ProcedureText), TypeRow = Schema27Find("T", ProcedureText)
        If SymbolRow = 0 Then FailureText = "regex source body identity is unavailable": Return 0
        If Schema27Number(SymbolRow, 3) = 3 Then
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4)
            If TypeRow = 0 OrElse ProcedureRow = 0 OrElse Len(Linkage) = 0 Then FailureText = "regex source body linkage is incomplete": Return 0
            Dim As String AliasText = Schema27Value(TypeRow, 15)
            Dim As Integer Api = RawRegexApi(AliasText), CConvention = (Schema27Value(ProcedureRow, 3) = "cdecl")
            If Schema27Value(ProcedureRow, 3) = "stdcall" Then
                Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)))
                CConvention = (Schema27Value(TargetRow, 2) = "win64" AndAlso Schema27Number(TargetRow, 6) = 8)
            End If
            If Api > 0 AndAlso CConvention AndAlso (Linkage = "c" OrElse Linkage = "basic") Then KnownBodies(Api) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunRawRegexChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-033"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: raw regex policy needs complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 6) = {"string-literal-inputs", "string-literal-lexemes", "parsed-macro-expressions", _
        "selected-call-argument-inputs", "procedure-linkage", "string-literal-adjacency-inputs", "parsed-expression-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: raw regex policy needs " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RAW_REGEX_WORK_LIMIT, ByteCount, LiteralCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParsedLiteralInput Literals()
    Dim As LiteralAdjacencyIndex Adjacency
    If IndexParsedLiteralInputs(Literals(), LiteralCount) = 0 Then RecordAnalysisFailure "fb-linter: regex literal inputs are incomplete for " + RootPath: Exit Sub
    If LiteralAdjacencyBuild(Adjacency, Literals(), LiteralCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte KnownBodies(0 To RAW_REGEX_API_COUNT), Selected()
    ReDim Selected(0 To LiteralCount)
    Dim As SemanticCallIndex Calls
    If RawRegexBodies(KnownBodies(), WorkLeft, FailureText) = 0 OrElse SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex call traversal budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As Integer Api = RawRegexApi(AliasText), PatternOrdinal
        If Api = 0 OrElse KnownBodies(Api) Then Continue For
        If RawRegexSignature(Schema27Number(CallRow, 9), Api, PatternOrdinal, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As LongInt ArgumentSlot
        If SemanticCallSelectedArgument(Calls, CallSlot, PatternOrdinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String ArgumentId = Schema27Value(Calls.Nodes(ArgumentSlot).RowIndex, 1)
        Dim As String DefaultText = Schema27Property(ArgumentId, "default-argument")
        If DefaultText <> "0" AndAlso DefaultText <> "1" Then FailureText = "regex argument written/default state is unavailable": Exit For
        If DefaultText = "1" Then
            Dim As LongInt FormalRow = Schema27Find("G", Schema27Value(CallRow, 9), LTrim(Str(PatternOrdinal)))
            If Schema27Value(FormalRow, 5) <> "1" OrElse Len(Schema27Property(ArgumentId, "call-argument-expression")) > 0 Then
                FailureText = "regex omitted argument contradicts its formal/source inputs": Exit For
            End If
            Continue For
        End If
        Dim As SemanticExpressionFact PatternFact
        If SemanticCallArgument(Calls, CallSlot, PatternOrdinal, ArgumentSlot, PatternFact, WorkLeft, FailureText) = 0 Then Exit For
        If LiteralAdjacencySelect(PatternFact, Adjacency, Selected(), WorkLeft, FailureText) = 0 Then Exit For
    Next CallSlot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As FormalSpanFinding Sites()
    ReDim Sites(0 To LiteralCount)
    Dim As LongInt SiteCount
    For Slot As LongInt = 1 To LiteralCount
        If Selected(Slot) = 0 Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Literals(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 OrElse _
           QuoteEscapeSite(Literals(Slot), Unnecessary, Sites(SiteCount), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        ' Ordinary modern literals already have raw semantics. Escaped mode
        ' matters even without a backslash, matching the original prefix rule.
        If Literals(Slot).FormText = "escaped" Then SiteCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Escape-enabled literal spelling in a resolved regex pattern. Prefer raw/no-escape spelling only after preserving the intended pattern value and API code-unit domain. No automatic raw-prefix rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: raw regex publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        With Sites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "string", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#Include Once "fb_linter_invalid_regex.bi"
#Include Once "fb_linter_regex_in_loops.bi"
#Include Once "fb_linter_trivial_regex.bi"

#EndIf
' end of fb_linter_raw_regex.bi
