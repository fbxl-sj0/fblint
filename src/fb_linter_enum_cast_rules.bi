' Project: fb-linter
' File: fb_linter_enum_cast_rules.bi
' Purpose: Review unnamed enum values produced by accepted explicit casts.
' Responsibilities: Native cast inputs, exact member values and atomic advice.
' This file intentionally does NOT parse casts or assume closed enum ranges.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_CAST_RULES_BI
#Define FB_LINTER_ENUM_CAST_RULES_BI

' EX identifies an accepted cast even when conversion folds its result to a
' constant. E and C describe that selected result, while the parser's enum
' member receipts define membership. An ordinary enum constant is not a cast.
' The existing policy reviews physical casts only; generated and remapped
' expressions do not acquire an editable location from another expression.
Private Function EnumCastReview(ByVal OperandRow As LongInt, ByRef EnumId As LongInt, _
    ByRef ValueText As String, ByRef FailureText As String) As LongInt
    If Schema27Value(OperandRow, 2) <> "cast" Then Return 0
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If ExpressionRow = 0 OrElse InputRow = 0 OrElse _
       Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(InputRow).ModuleOrdinal Then
        FailureText = "enum cast has an incomplete native operand": Return 0
    End If
    If Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       EnumIsScalarType(Schema27Number(ExpressionRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) = 0 OrElse _
       Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    EnumId = EnumCanonicalSymbolId(Schema27Number(ExpressionRow, 14))
    If EnumId = 0 OrElse EnumId > UBound(EnumSummaries) OrElse EnumSummaries(EnumId).Complete = 0 Then
        FailureText = "enum cast member values are incomplete": Return 0
    End If
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
    Dim As String ValueKey = Schema27Value(ValueRow, 3) + ":" + Schema27Value(ValueRow, 4)
    ValueText = EnumTargetValue(ValueKey)
    If Len(ValueText) = 0 Then FailureText = "enum cast selected value is unavailable": Return 0
    If EnumSummaries(EnumId).IsFlagLike OrElse EnumContainsValue(EnumId, ValueText) Then Return 0
    Return ExpressionRow
End Function

' -------------------------------------------------------------------------
' One complete member index and a bounded finding batch per accepted root
' -------------------------------------------------------------------------

Sub RunEnumCastChecks(ByRef RootPath As String)
    ' Rejected or unsupported models already have a semantic availability
    ' outcome. Ownership checks apply only to an accepted native model.
    If FblintCompilerIsAuthoritative() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-ENUM-002", "enum") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "enum casts require complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "explicit-cast-inputs"), 3) <> "available" Then
                FailureText = "enum cast inputs are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount, WorkLeft = FormalSpanWorkBudget(), PendingCount
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: enum cast declaration groups are incomplete for " + RootPath: Exit Sub
    End If
    If EnumBuildValueIndex(Groups(), GroupCount, Inputs(), InputCount, WorkLeft) = 0 Then
        FailureText = "enum cast member values are incomplete or exceed work budget"
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum cast review exceeds work budget": Exit Do
        Dim As LongInt EnumId, ExpressionRow
        Dim As String ValueText
        ExpressionRow = EnumCastReview(RowIndex, EnumId, ValueText, FailureText)
        If ExpressionRow > 0 AndAlso Schema27Number(ExpressionRow, 2) = 1 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
            If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "enum cast physical reporting range is unavailable": Exit Do
            End If
            Dim As FormalSpanFinding Site
            BooleanExpressionSite RootPath, ExpressionRow, 0, Site.Path, Site.LineNumber, Site.ColumnNumber
            If Site.LineNumber < 1 Then FailureText = "enum cast reporting coordinates are invalid": Exit Do
            Dim As String MessageText = "Compiler-resolved cast to enum " + EnumQualifiedName(EnumId) + " produces " + ValueText + _
                ", which has no declared enumerator; verify that an unnamed value is intentional."
            WorkLeft -= Len(MessageText) + Len(Site.Path) + 1
            If WorkLeft < 0 Then FailureText = "enum cast finding storage exceeds work budget": Exit Do
            If PendingCount > UBound(Pending) Then
                Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
                ReDim Preserve Pending(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
            End If
            Pending(PendingCount) = Site: Messages(PendingCount) = MessageText: PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    EnumValueCount = 0: Erase EnumValues: Erase EnumSummaries: Erase EnumValueOrder
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-ENUM-002", Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: enum cast finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-ENUM-002", Messages(Slot), "enum"
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_cast_rules.bi
