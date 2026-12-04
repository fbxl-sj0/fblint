' Project: fb-linter numeric conversion checks
' File: fb_linter_conversion_rules.bi
' Purpose: Check explicit numeric conversions using original compiler operands.
' Responsibilities: Target types, constant values, cast ownership and diagnostics.
' This file intentionally does NOT parse casts or infer operands from source.
'
' EX preserves the operand before conversion folds or reuses its AST node.
' E supplies the selected result type and C supplies the original value.
' Enum storage keeps its compiler subtype; Boolean has the separate -1/0
' domain used by the shared conversion policy. Unevaluated query operands
' remain outside the runtime conversion advice.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONVERSION_RULES_BI
#Define FB_LINTER_CONVERSION_RULES_BI

#Include Once "fb_linter_conversion_policy.bi"

' -------------------------------------------------------------------------
' Compiler type domains and original cast inputs
' -------------------------------------------------------------------------

Function ConversionExpressionType(ByVal ExpressionRow As LongInt, _
    ByRef NumericType As ConversionNumericType) As LongInt
    NumericType.IsFloating = 0: NumericType.IsSigned = 0
    NumericType.IsBoolean = 0: NumericType.BitWidth = 0
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt DataTypeId = Schema27Number(ExpressionRow, 12)
    If (DataTypeId And &H1E0) <> 0 Then Return 0
    Dim As Integer TypeIndex = CInt(DataTypeId And 31)
    Select Case TypeIndex
    Case 1 To 3, 5, 6, 8 To 16, 27, 28
    Case Else: Return 0
    End Select
    ' A subtype on scalar numeric storage identifies an enum, not a user
    ' conversion. Different enum identities remain distinct for identity advice.
    If Schema27Number(ExpressionRow, 14) > 0 AndAlso TypeIndex <> 10 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(TypeIndex)))
    Select Case Schema27Value(TypeRow, 3)
    Case "integer"
    Case "float": NumericType.IsFloating = -1
    Case Else: Return 0
    End Select
    Dim As LongInt ByteWidth = Schema27Number(TypeRow, 4)
    If ByteWidth < 1 OrElse (ByteWidth > 8 AndAlso ByteWidth <> 16) Then Return 0
    NumericType.IsSigned = (Schema27Number(TypeRow, 6) <> 0)
    NumericType.IsBoolean = (TypeIndex = 1)
    NumericType.BitWidth = CInt(ByteWidth * 8)
    If ConversionTypeValid(NumericType, -1) = 0 Then Return 0
    Return TypeRow
End Function

Function ConversionReviewCast(ByVal OperandRow As LongInt) As UByte
    If Schema27Value(OperandRow, 2) <> "cast" OrElse Schema27Value(OperandRow, 3) <> "cast" Then Return 0
    Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(OperandRow, 1))
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If Schema27Value(ResultRow, 11) = "overloaded" Then Return 0
    Dim As ConversionNumericType SourceType, TargetType
    If ConversionExpressionType(InputRow, SourceType) = 0 OrElse _
       ConversionExpressionType(ResultRow, TargetType) = 0 Then Return 0
    Dim As UByte Flags
    Dim As LongInt ValueRow = NumericSemanticValue(InputRow)
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-024", "num") AndAlso _
       ConversionTypeLoss(SourceType, TargetType) <> 0 AndAlso _
       ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), TargetType) = 0 Then Flags Or= 1
    Return Flags
End Function

Sub ConversionPublish(ByRef RootPath As String, ByVal ExpressionRow As LongInt, ByVal Flags As UByte)
    If Flags And 1 Then
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As ConversionNumericType SourceType, TargetType
        Dim As LongInt SourceTypeRow = ConversionExpressionType(InputRow, SourceType)
        Dim As LongInt TargetTypeRow = ConversionExpressionType(ExpressionRow, TargetType)
        Dim As Integer LossFlags = ConversionTypeLoss(SourceType, TargetType)
        Dim As String MessageText = "explicit numeric cast from " + Schema27Value(SourceTypeRow, 2) + " to " + _
            Schema27Value(TargetTypeRow, 2) + " may lose "
        If LossFlags And CONVERSION_LOSS_RANGE Then MessageText += "range, "
        If LossFlags And CONVERSION_LOSS_SIGN Then MessageText += "sign, "
        If LossFlags And CONVERSION_LOSS_PRECISION Then MessageText += "precision, "
        If LossFlags And CONVERSION_LOSS_FRACTION Then MessageText += "fractional value, "
        MessageText = Left(MessageText, Len(MessageText) - 2) + "; check the input range or document an intentional conversion."
        NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-024", MessageText
    End If
End Sub

' -------------------------------------------------------------------------
' Atomic per-root analysis
' -------------------------------------------------------------------------

Sub RunConversionRuleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticConversionRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "explicit-cast-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "unevaluated-query-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: explicit compiler cast inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 Then Findings(ExpressionId) = ConversionReviewCast(RowIndex)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric conversion graph work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Findings(ExpressionId) Then ConversionPublish RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), Findings(ExpressionId)
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_conversion_rules.bi
