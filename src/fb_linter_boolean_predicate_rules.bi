' Project: fb-linter
' File: fb_linter_boolean_predicate_rules.bi
' Purpose: Review literal predicate choices and logical grouping.
' Responsibilities: Original operand roles, selected constants and scalar bindings.
' This file intentionally does NOT infer Boolean types from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_PREDICATE_RULES_BI
#Define FB_LINTER_BOOLEAN_PREDICATE_RULES_BI

' -------------------------------------------------------------------------
' Accepted predicate operands
' -------------------------------------------------------------------------

Private Function BooleanPredicateComparison(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Return (BooleanAlgebraBuiltin(ExpressionRow) AndAlso Schema27Value(OperandRow, 2) = "binary" AndAlso _
        BooleanModelRelation(Schema27Value(OperandRow, 3)))
End Function

Private Function BooleanPredicateBoolean(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    Return (TypeRow > 0 AndAlso Schema27Value(TypeRow, 4) = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0)
End Function

' Comparisons and short-circuit operators produce normalized truth even when
' their result type is Integer. Integer flags and masks remain a different
' domain, regardless of names such as READY or BOOL.
Private Function BooleanPredicateTruth(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    If BooleanPredicateBoolean(ExpressionRow) OrElse BooleanPredicateComparison(ExpressionRow) Then Return -1
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If BooleanAlgebraBuiltin(ExpressionRow) = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If OperationText = "logical-and" OrElse OperationText = "logical-or" Then Return -1
    If OperationText <> "and" AndAlso OperationText <> "or" Then Return 0
    Return (BooleanPredicateTruth(Schema27Find("E", Schema27Value(OperandRow, 4)), WorkLeft, Depth + 1) AndAlso _
        BooleanPredicateTruth(Schema27Find("E", Schema27Value(OperandRow, 5)), WorkLeft, Depth + 1))
End Function

Private Function BooleanPredicateOne(ByVal ExpressionRow As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return (NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) AndAlso Magnitude = 1 AndAlso NegativeValue = 0)
End Function

Private Function BooleanPredicateOpposite(ByVal ExpressionRow As LongInt, ByRef OperationText As String) As Integer
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" OrElse BooleanAlgebraBuiltin(ExpressionRow) = 0 Then Return 0
    Dim As String ChildOperation = Schema27Value(OperandRow, 3)
    Return ((OperationText = "and" AndAlso ChildOperation = "or") OrElse _
        (OperationText = "or" AndAlso ChildOperation = "and"))
End Function

' Equality alternatives are compared after the compiler's chosen promotions.
' Distinct source constants can become the same unsigned value. The subject
' must be the same scalar binding and both comparisons must use the same
' integer width/sign; calls, fields, array elements and floating tests stay
' outside this proof.
Private Function BooleanPredicateStableSymbol(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    Dim As LongInt Attributes = Schema27Number(SymbolRow, 7)
    ' The repeated read must be stable local or BYVAL storage. Shared, static
    ' and reference bindings can change between the two comparison operands.
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 OrElse _
       (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
    Return -1
End Function

Private Function BooleanPredicateAlternative(ByVal ExpressionRow As LongInt, ByRef OperationText As String, _
    ByRef SymbolId As LongInt, ByRef Value As NumericRangeValue, ByRef SelectedType As ConversionNumericType, _
    ByRef WorkLeft As LongInt, ByVal AllowOrdering As Integer = 0) As Integer
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If BooleanPredicateComparison(ExpressionRow) = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    OperationText = Schema27Value(OperandRow, 3)
    If NumericComparisonOperator(OperationText) = 0 Then Return 0
    If AllowOrdering = 0 AndAlso OperationText <> "equal" AndAlso OperationText <> "not-equal" Then Return 0
    Dim As LongInt SubjectRow = NumericUngroup(Schema27Find("E", Schema27Value(OperandRow, 4)), WorkLeft)
    Dim As LongInt SelectedSubject = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), 0)
    Dim As LongInt SelectedValue = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), -1)
    If Schema27Number(SubjectRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        SubjectRow = NumericUngroup(Schema27Find("E", Schema27Value(OperandRow, 5)), WorkLeft)
        SelectedSubject = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), -1)
        SelectedValue = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), 0)
        OperationText = NumericReverseComparison(OperationText)
    End If
    If Schema27Number(SubjectRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse ComparisonExpressionIsInteger(SubjectRow) = 0 Then Return 0
    SymbolId = Schema27Number(SubjectRow, 13)
    If SymbolId < 1 OrElse NumericSemanticInteger(SelectedValue, Value.Magnitude, Value.NegativeValue) = 0 Then Return 0
    If BooleanPredicateStableSymbol(SymbolId) = 0 Then Return 0
    Dim As ConversionNumericType ValueType
    If NumericComparisonType(SelectedSubject, SelectedType) = 0 OrElse NumericComparisonType(SelectedValue, ValueType) = 0 OrElse _
       SelectedType.IsFloating OrElse ValueType.IsFloating OrElse SelectedType.IsBoolean OrElse ValueType.IsBoolean Then Return 0
    Return (SelectedType.BitWidth = ValueType.BitWidth AndAlso SelectedType.IsSigned = ValueType.IsSigned)
End Function

Private Function BooleanPredicateConflictingAlternatives(ByVal LeftRow As LongInt, ByVal RightRow As LongInt, _
    ByRef OperationText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt LeftSymbol, RightSymbol
    Dim As String LeftOperation, RightOperation
    Dim As NumericRangeValue LeftValue, RightValue
    Dim As ConversionNumericType LeftType, RightType
    If BooleanPredicateAlternative(LeftRow, LeftOperation, LeftSymbol, LeftValue, LeftType, WorkLeft) = 0 OrElse _
       BooleanPredicateAlternative(RightRow, RightOperation, RightSymbol, RightValue, RightType, WorkLeft) = 0 Then Return 0
    If LeftSymbol <> RightSymbol OrElse LeftType.BitWidth <> RightType.BitWidth OrElse LeftType.IsSigned <> RightType.IsSigned OrElse _
       NumericRangeCompare(LeftValue, RightValue) = 0 Then Return 0
    Return (((OperationText = "or" OrElse OperationText = "logical-or") AndAlso LeftOperation = "not-equal" AndAlso RightOperation = "not-equal") OrElse _
        ((OperationText = "and" OrElse OperationText = "logical-and") AndAlso LeftOperation = "equal" AndAlso RightOperation = "equal"))
End Function

Private Function BooleanPredicateReview(ByVal ExpressionRow As LongInt, ByVal OperandRow As LongInt, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As UByte Result
    If BooleanAlgebraBuiltin(ExpressionRow) Then
        Dim As String OperationText = Schema27Value(OperandRow, 3)
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        If OperationText = "equal" AndAlso ((BooleanPredicateBoolean(LeftRow) AndAlso BooleanPredicateOne(RightRow)) OrElse _
           (BooleanPredicateBoolean(RightRow) AndAlso BooleanPredicateOne(LeftRow))) Then Result Or= 1
        If Schema27Value(OperandRow, 2) = "unary" AndAlso OperationText = "not" AndAlso BooleanPredicateComparison(LeftRow) Then Result Or= 2
        If Schema27Value(OperandRow, 2) = "binary" Then
            If OperationText = "or" OrElse OperationText = "logical-or" Then
                Dim As LongInt ValueRow
                If BooleanPredicateComparison(NumericUngroup(LeftRow, WorkLeft)) Then ValueRow = RightRow
                If BooleanPredicateComparison(NumericUngroup(RightRow, WorkLeft)) Then ValueRow = LeftRow
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If NumericSemanticInteger(ValueRow, Magnitude, NegativeValue) AndAlso Magnitude > 0 Then Result Or= 8
            End If
            If BooleanPredicateConflictingAlternatives(LeftRow, RightRow, OperationText, WorkLeft) Then Result Or= 16
        End If
    End If
    Return Result
End Function

' -------------------------------------------------------------------------
' Atomic per-root review
' -------------------------------------------------------------------------

Sub RunBooleanPredicateChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If RuleIsEnabled("FBL-BOOL-004", "bool") = 0 AndAlso RuleIsEnabled("FBL-BOOL-006", "bool") = 0 AndAlso _
       RuleIsEnabled("FBL-BOOL-011", "bool") = 0 AndAlso RuleIsEnabled("FBL-BOOL-012", "bool") = 0 Then Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Pending()
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
        Pending(ExpressionRow) = BooleanPredicateReview(ExpressionRow, OperandRow, WorkLeft)
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: Boolean predicate work budget exceeded for " + RootPath: Exit Sub
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        If Pending(ExpressionRow) And 1 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-004", _
            "compiler Boolean is compared with integer one; review the selected comparison and normalized -1/0 truth values.", "bool"
        If Pending(ExpressionRow) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-006", _
            "NOT applies to an ungrouped built-in comparison; group the intended negation explicitly.", "bool"
        If Pending(ExpressionRow) And 8 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-011", _
            "OR combines a comparison with a nonzero integer constant; this term is true whenever it is evaluated.", "bool"
        If Pending(ExpressionRow) And 16 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-012", _
            "the same scalar binding is compared with distinct selected integer values using conflicting equality alternatives.", "bool"
    Next ExpressionRow
End Sub

#EndIf
' end of fb_linter_boolean_predicate_rules.bi
