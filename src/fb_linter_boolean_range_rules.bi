' Project: fb-linter
' File: fb_linter_boolean_range_rules.bi
' Purpose: Review contradictory, redundant and cyclic selected comparisons.
' Responsibilities: Stable bindings, typed truth sets and bounded graph proofs.
' This file intentionally does NOT infer bounds from source spelling or calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_RANGE_RULES_BI
#Define FB_LINTER_BOOLEAN_RANGE_RULES_BI
#Include Once "fb_linter_boolean_range_sets.bi"

' -------------------------------------------------------------------------
' Original subjects and selected comparison domains
' -------------------------------------------------------------------------

#Include Once "fb_linter_boolean_range_facts.bi"
#Include Once "fb_linter_boolean_range_graph.bi"

Private Function BooleanRangeReview(ByVal OperandRow As LongInt, Slots() As Long, Relations() As BooleanRangeRelation, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As UByte
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If OperationText <> "and" AndAlso OperationText <> "logical-and" AndAlso _
       OperationText <> "or" AndAlso OperationText <> "logical-or" Then Return 0
    Dim As BooleanRangeFrame LeftFrame, RightFrame
    If BooleanRangeGetFrame(Schema27Find("E", Schema27Value(OperandRow, 4)), Slots(), Relations(), _
        OriginHeads(), NextOrigins(), LeftFrame, WorkLeft) = 0 OrElse _
       BooleanRangeGetFrame(Schema27Find("E", Schema27Value(OperandRow, 5)), Slots(), Relations(), _
        OriginHeads(), NextOrigins(), RightFrame, WorkLeft) = 0 Then Return 0
    If LeftFrame.SubjectKey <> RightFrame.SubjectKey OrElse LeftFrame.Domain <> RightFrame.Domain Then Return 0
    If LeftFrame.ValueKind = "bytes" OrElse LeftFrame.ValueKind = "wide-units" Then _
        BooleanRangeStringRanks LeftFrame, RightFrame
    Dim As BooleanRangeConstraint LeftSet, RightSet
    If BooleanRangeBuild(LeftFrame.OperationText, LeftFrame.Value, LeftFrame.SelectedType, LeftSet) = 0 OrElse _
       BooleanRangeBuild(RightFrame.OperationText, RightFrame.Value, RightFrame.SelectedType, RightSet) = 0 Then Return 0
    If (OperationText = "and" OrElse OperationText = "logical-and") AndAlso BooleanRangeIntersectionEmpty(LeftSet, RightSet) Then Return 1
    If BooleanRangeImplies(LeftSet, RightSet) OrElse BooleanRangeImplies(RightSet, LeftSet) Then Return 2
    Return 0
End Function

Sub RunBooleanRangeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If RuleIsEnabled("FBL-BOOL-018", "bool") = 0 AndAlso RuleIsEnabled("FBL-BOOL-019", "bool") = 0 AndAlso _
       RuleIsEnabled("FBL-BOOL-016", "bool") = 0 Then Exit Sub
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: range canonical storage is unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte ManagedStrings(0 To UBound(ContractSymbols))
    Dim As LongInt ParameterRow = Schema27First("G")
    Do While ParameterRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt VariableId = Schema27Number(ParameterRow, 7)
        If VariableId > 0 AndAlso VariableId <= UBound(ManagedStrings) AndAlso _
           Schema27Value(ParameterRow, 4) = "byval" Then ManagedStrings(VariableId) = 1
        ParameterRow = Schema27Rows(ParameterRow).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-comparison-storage-trees"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original range comparison storage is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount
    If IndexComparisonStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots()) = 0 Then
        RecordAnalysisFailure "fb-linter: range comparison storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As BooleanRangeRelation Relations(0 To StoreCount)
    Dim As String FailureText
    For Slot As LongInt = 1 To StoreCount
        If BooleanRangeGetRelation(Stores(Slot).ExpressionRow, Stores(Slot).InputStorage, NodeRows(), _
            ManagedStrings(), Relations(Slot), WorkLeft, FailureText) = 0 Then Relations(Slot).Domain = ""
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As UByte Pending()
    Dim As LongInt Parents(0 To Schema27RowCount)
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
        If Unevaluated(Schema27Number(OperandRow, 1)) = 0 AndAlso _
           Schema27Value(OperandRow, 2) = "binary" AndAlso BooleanAlgebraBuiltin(ExpressionRow) Then
            Pending(ExpressionRow) = BooleanRangeReview(OperandRow, Slots(), Relations(), OriginHeads(), NextOrigins(), WorkLeft)
            Dim As String OperationText = Schema27Value(OperandRow, 3)
            If OperationText = "and" OrElse OperationText = "logical-and" Then
                Pending(ExpressionRow) Or= BooleanRangeGraphReview(ExpressionRow, Slots(), Relations(), OriginHeads(), NextOrigins(), WorkLeft)
                For Side As Integer = 4 To 5
                    Dim As LongInt ChildRow = ExpressionProvenanceOriginal(Schema27Find("E", Schema27Value(OperandRow, Side)), OriginHeads(), NextOrigins(), WorkLeft)
                    If ChildRow > 0 Then Parents(ChildRow) = ExpressionRow
                Next Side
            End If
        End If
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: Boolean range work budget exceeded for " + RootPath: Exit Sub
    ' One impossible conjunction subsumes its nested impossible or all-equal
    ' cycles. Complete the parent walk before publishing any staged finding.
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        If (Pending(ExpressionRow) And 5) = 0 Then Continue For
        Dim As LongInt ParentRow = Parents(ExpressionRow)
        Do While ParentRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            If Pending(ParentRow) And 1 Then Pending(ExpressionRow) And= Not 5: Exit Do
            If Pending(ParentRow) And 4 Then Pending(ExpressionRow) And= Not 4
            ParentRow = Parents(ParentRow)
        Loop
    Next ExpressionRow
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: Boolean range work budget exceeded for " + RootPath: Exit Sub
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        If Pending(ExpressionRow) And 1 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-018", _
            "the selected comparisons on the same stable value have no common outcome.", "bool"
        If Pending(ExpressionRow) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-019", _
            "one selected comparison on the same stable value makes the other redundant.", "bool"
        If Pending(ExpressionRow) And 4 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-016", _
            "an ordered-comparison cycle in this conjunction requires its participating values to compare equal.", "bool"
    Next ExpressionRow
End Sub

#EndIf
' end of fb_linter_boolean_range_rules.bi
