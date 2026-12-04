' Project: fb-linter
' File: fb_linter_loop_condition_rules.bi
' Purpose: Review compiler-owned WHILE and DO/LOOP predicates.
' Responsibilities: Selected floating tests and storage-stable original conditions.
' This file intentionally does NOT parse headers or infer writes from names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOOP_CONDITION_RULES_BI
#Define FB_LINTER_LOOP_CONDITION_RULES_BI

#Include Once "fb_linter_floating_conditions.bi"

Declare Sub RunImmutableLoopConditionChecks(ByRef RootPath As String)

Sub RunLoopConditionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As Integer NeedsFloating = RuleIsEnabled("FBL-LOOP-016", "loop")
    Dim As Integer NeedsBoolean = RuleIsEnabled("FBL-LOOP-017", "loop")
    If NeedsBoolean Then RunImmutableLoopConditionChecks RootPath
    If NeedsFloating = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original loop conditions are unavailable for " + RootPath
            Exit Sub
        End If
        If NeedsFloating Then
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "enum-selected-numeric-operands"), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: selected floating loop operand domains are unavailable for " + RootPath
                Exit Sub
            End If
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To Schema27RowCount)
    Dim As Long FloatingLocations()
    If NeedsFloating Then ReDim FloatingLocations(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" AndAlso _
           Schema27Value(RowIndex, 4) <> "0" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 27))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NeedsFloating AndAlso LoopConditionFloating(ExpressionRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft) Then
                Dim As LongInt LocationRow = FloatingConditionLocation(StatementRow, WorkLeft)
                If LocationRow = 0 Then WorkLeft = -1: Exit Do
                FloatingLocations(StatementRow) = CLng(LocationRow)
                Pending(StatementRow) Or= 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: loop condition facts or bounded analysis are incomplete for " + RootPath: Exit Sub
    For StatementRow As LongInt = 1 To UBound(Pending)
        If Pending(StatementRow) And 1 Then FloatingConditionReport FloatingLocations(StatementRow)
    Next StatementRow
End Sub

#EndIf
' end of fb_linter_loop_condition_rules.bi
