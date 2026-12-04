' Project: fb-linter declaration policy
' File: fb_linter_inferred_constant_rules.bi
' Purpose: Review compiler-confirmed constants without a written type.
' Responsibilities: Complete native declarations and atomic physical-site reporting.
' This file intentionally does NOT parse constant headers or guess their types.
#Ifndef FB_LINTER_INFERRED_CONSTANT_RULES_BI
#Define FB_LINTER_INFERRED_CONSTANT_RULES_BI

Type InferredConstantFinding
    Path As String
    NameText As String
    LineNumber As Integer
    ColumnNumber As Integer
    MessageText As String
End Type

Private Function InferredConstantQbDialect(ByVal StatementRow As LongInt) As Integer
    Dim As String ContextId = Schema27Value(StatementRow, 6)
    Return Schema27Value(Schema27Find("OPT", ContextId, "compiler", "lang"), 4) = "3"
End Function

Private Function InferredConstantSite(ByRef ConstantInput As DeclarationTypeInput, ByRef Finding As InferredConstantFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "inferred-constant origin budget exceeded": Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(ConstantInput.SourceId)), _
        Schema27Value(ConstantInput.PropertyRow, 3))
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(ConstantInput.PropertyRow, 2), _
            Schema27Value(ConstantInput.PropertyRow, 3))
        Dim As String MacroName
        If OriginRow = 0 OrElse DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
            MacroName, WorkLeft, FailureText, 0) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "inferred constant has no physical declaration origin"
            Return 0
        End If
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
       LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "inferred constant has invalid physical coordinates": Return 0
    End If
    Finding.Path = Schema27Value(FileRow, 2)
    Finding.LineNumber = CInt(LineValue): Finding.ColumnNumber = CInt(ColumnValue + 1)
    Finding.NameText = Schema27Value(ConstantInput.SymbolRow, 2)
    If Len(Finding.NameText) = 0 Then FailureText = "inferred constant has no compiler identity": Return 0
    ' Names distinguish multiple declarations emitted at one macro invocation.
    ' A generic message would make publication deduplicate separate constants.
    Finding.MessageText = "compiler-resolved Const " + Finding.NameText + _
        " infers its type from the initializer; state an AS type or an accepted type suffix where the dialect permits it."
    Return -1
End Function

Sub RunInferredConstantChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DECL-018", "decl") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: inferred constants require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "declaration-typing-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-expansions"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: declaration typing or macro-origin inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: inferred-constant declaration groups are incomplete for " + RootPath: Exit Sub
    End If
    Dim As InferredConstantFinding Findings()
    ReDim Findings(0 To 31)
    Dim As Integer FindingCount
    Dim As LongInt WorkLeft = DECLARATION_INPUT_WORK_LIMIT
    Dim As String FailureText
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "inferred-constant collection budget exceeded": Exit For
        With Inputs(Slot)
            If Groups(.GroupSlot).KindText <> "const" OrElse .WrittenType <> "inferred" Then Continue For
            If InferredConstantQbDialect(Groups(.GroupSlot).StatementRow) Then Continue For
        End With
        If FindingCount >= EMPTY_BODY_STATEMENT_LIMIT Then FailureText = "inferred-constant finding limit exceeded": Exit For
        If FindingCount > UBound(Findings) Then ReDim Preserve Findings(0 To (UBound(Findings) + 1) * 2 - 1)
        If InferredConstantSite(Inputs(Slot), Findings(FindingCount), WorkLeft, FailureText) = 0 Then Exit For
        FindingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If FindingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To FindingCount - 1
            With Findings(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL-DECL-018", .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: inferred-constant publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    For Slot As Integer = 0 To FindingCount - 1
        With Findings(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-DECL-018", .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_inferred_constant_rules.bi
