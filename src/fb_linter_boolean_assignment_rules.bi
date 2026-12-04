' Project: fb-linter
' File: fb_linter_boolean_assignment_rules.bi
' Purpose: Review implicit normalization of arithmetic results to Boolean.
' Responsibilities: Actual destination types, parsed arithmetic and source sites.
' This file intentionally does NOT infer Boolean operands from declaration text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_ASSIGNMENT_RULES_BI
#Define FB_LINTER_BOOLEAN_ASSIGNMENT_RULES_BI

' FBC rejects arithmetic on Boolean operands. Accepted numeric arithmetic can
' instead be assigned to Boolean, where every nonzero result becomes true.
' A comparison or an explicit Boolean cast expresses that normalization intent.
Function BooleanArithmeticInput(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Sub RunBooleanArithmeticAssignmentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL410", "type-safety") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "numeric-assignment-targets"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original Boolean assignment destinations are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" AndAlso _
           (Schema27Number(RowIndex, 4) And &H1FF) = 1 Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt InputRow = BooleanArithmeticInput(Schema27Find("E", Schema27Value(RowIndex, 2)), OriginHeads(), NextOrigins(), WorkLeft)
            Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(InputRow, 1))
            Dim As ConversionNumericType SourceType
            If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(OperationRow, 2) = "binary" AndAlso _
               Schema27Value(InputRow, 11) = "builtin" AndAlso NumericSemanticExpressionType(InputRow, SourceType) Then
                Select Case Schema27Value(OperationRow, 3)
                Case "add", "subtract", "multiply", "divide", "integer-divide", "modulo", "power"
                    Findings(ExpressionId) = 1
                End Select
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: Boolean assignment work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, "FBL410", _
            "compiler implicitly normalizes a numeric arithmetic result to Boolean; use an explicit comparison or Boolean conversion when intended.", "type-safety"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_boolean_assignment_rules.bi
