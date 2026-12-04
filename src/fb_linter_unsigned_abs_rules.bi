' Project: fb-linter
' File: fb_linter_unsigned_abs_rules.bi
' Purpose: Review signed ABS before a selected unsigned conversion.
' Responsibilities: Original intrinsic inputs, target widths and minimum values.
' This file intentionally does NOT rewrite ABS or infer values from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNSIGNED_ABS_RULES_BI
#Define FB_LINTER_UNSIGNED_ABS_RULES_BI

' -------------------------------------------------------------------------
' Original expression and selected integer domains
' -------------------------------------------------------------------------

Private Function UnsignedAbsType(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType) As Integer
    If NumericSemanticExpressionType(ExpressionRow, NumericType) Then Return -1
    If ExpressionRow = 0 OrElse (Schema27Number(ExpressionRow, 12) And &H1FFll) <> 10 Then Return 0
    Dim As LongInt EnumRow = Schema27Find("S", Schema27Value(ExpressionRow, 14))
    If Schema27Number(EnumRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse _
       Schema27Rows(EnumRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "10")
    Dim As LongInt ByteWidth = Schema27Number(TypeRow, 4)
    If Schema27Value(TypeRow, 3) <> "integer" OrElse ByteWidth < 1 OrElse ByteWidth > 8 Then Return 0
    NumericType.BitWidth = CInt(ByteWidth * 8)
    NumericType.IsSigned = (Schema27Number(TypeRow, 6) <> 0)
    NumericType.IsFloating = 0: NumericType.IsBoolean = 0
    Return ConversionTypeValid(NumericType)
End Function

Private Function UnsignedAbsMinimumPossible(ByVal InputRow As LongInt, ByVal OperationWidth As Integer, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse InputRow = 0 Then Return 0
        Dim As ConversionNumericType InputType
        If UnsignedAbsType(InputRow, InputType) = 0 Then Return 0
        If InputType.IsFloating OrElse InputType.IsSigned = 0 OrElse InputType.BitWidth < OperationWidth Then Return 0
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(InputRow, Magnitude, NegativeValue) Then _
            Return (NegativeValue AndAlso Magnitude = (1ull Shl (OperationWidth - 1)))
        Dim As LongInt OriginalRow = ExpressionProvenanceOriginal(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
        If OriginalRow <> InputRow Then
            InputRow = OriginalRow: Continue For
        End If
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(InputRow, 1))
        If Schema27Value(OperandRow, 2) <> "cast" Then Return -1
        Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As ConversionNumericType ChildType
        If UnsignedAbsType(ChildRow, ChildType) = 0 OrElse ChildType.IsFloating Then Return -1
        ' A value-preserving widening conversion cannot introduce the wider
        ' signed minimum. Narrowing and sign-changing conversions can do so.
        If ChildType.BitWidth < InputType.BitWidth Then Return 0
        If ChildType.BitWidth <> InputType.BitWidth OrElse ChildType.IsSigned = 0 Then Return -1
        InputRow = ChildRow
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function UnsignedAbsRisk(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Select Case Schema27Value(OperandRow, 2)
        Case "cast"
            ' A conversion after the signed operation cannot repair its minimum.
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Case "intrinsic-unary"
            If Schema27Value(OperandRow, 3) <> "absolute-value" Then Return 0
            Dim As ConversionNumericType OperationType
            If UnsignedAbsType(ExpressionRow, OperationType) = 0 OrElse OperationType.IsFloating OrElse _
               OperationType.IsSigned = 0 Then Return 0
            Return UnsignedAbsMinimumPossible(Schema27Find("E", Schema27Value(OperandRow, 4)), _
                OperationType.BitWidth, OriginHeads(), NextOrigins(), WorkLeft)
        Case Else
            Return 0
        End Select
    Next Depth
    WorkLeft = -1: Return 0
End Function

' -------------------------------------------------------------------------
' Complete the selected policy before publishing findings
' -------------------------------------------------------------------------

Sub RunUnsignedAbsChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-025", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As String Capabilities(0 To 2) = {"parsed-expression-origins", "parsed-macro-expressions", "numeric-assignment-targets"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Capabilities)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(CapabilityIndex)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: unsigned ABS inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(RowIndex, 2) = "cast" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            Dim As ConversionNumericType TargetType
            If UnsignedAbsType(ExpressionRow, TargetType) AndAlso TargetType.IsFloating = 0 AndAlso TargetType.IsSigned = 0 Then
                If UnsignedAbsRisk(Schema27Find("E", Schema27Value(RowIndex, 4)), OriginHeads(), NextOrigins(), WorkLeft) Then Pending(ExpressionId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As ConversionNumericType TargetType
            If Unevaluated(ExpressionId) = 0 AndAlso NumericSemanticType(Schema27Number(RowIndex, 4), 0, _
               TargetType, Schema27Rows(RowIndex).ModuleOrdinal) Then
                If TargetType.IsFloating = 0 AndAlso TargetType.IsSigned = 0 Then
                    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                    If UnsignedAbsRisk(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft) Then Pending(ExpressionId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: unsigned ABS work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Pending)
        If Pending(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), _
            -1, "FBL-NUM-025", "signed Abs can encounter its minimum value before unsigned conversion."
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_unsigned_abs_rules.bi
