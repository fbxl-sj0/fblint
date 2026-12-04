' Project: fb-linter Boolean algebra
' File: fb_linter_boolean_algebra.bi
' Purpose: Check built-in negation and simplification from parser operands.
' Responsibilities: Exact values, result types and preserved evaluation paths.
' This file intentionally does NOT parse source, assume purity or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_ALGEBRA_BI
#Define FB_LINTER_BOOLEAN_ALGEBRA_BI

' Bound recursive parser-tree inspection to keep untrusted source off the stack.
Const BOOLEAN_ALGEBRA_ABSORPTION_DEPTH_LIMIT As Integer = 64

' Every traversal shares a query budget. Deep grouping cannot turn a set of
' otherwise bounded expression observations into unbounded repeated scans.
Function BooleanAlgebraUngroup(ByVal RowIndex As LongInt, ByRef Lookups As LongInt, _
    ByRef FailureText As String) As LongInt
    Do While RowIndex > 0
        Lookups += 1
        If Lookups > BOOLEAN_MODEL_CLAUSE_LIMIT Then
            FailureText = "compiler Boolean algebra traversal budget exceeded"
            Return 0
        End If
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return RowIndex
        RowIndex = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    FailureText = "compiler Boolean algebra group operand is missing"
    Return 0
End Function

Function BooleanAlgebraIntegral(ByVal RowIndex As LongInt) As Integer
    If ComparisonExpressionIsInteger(RowIndex) <> 0 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(RowIndex, 1), "value")
    Return (TypeRow > 0 AndAlso Schema27Value(TypeRow, 4) = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0)
End Function

Function BooleanAlgebraBuiltin(ByVal RowIndex As LongInt) As Integer
    Return (Schema27Value(RowIndex, 11) = "builtin" OrElse _
        (Schema27Value(RowIndex, 11) = "none" AndAlso _
         Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST))
End Function

Function BooleanAlgebraNumeric(ByVal RowIndex As LongInt) As Integer
    If BooleanAlgebraIntegral(RowIndex) <> 0 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(RowIndex, 1), "value")
    Return (TypeRow > 0 AndAlso Schema27Number(TypeRow, 6) = 0 AndAlso _
        Schema20Choice(Schema27Value(TypeRow, 4), "|single|double|") <> 0)
End Function

Function BooleanAlgebraNotOperand(ByVal RowIndex As LongInt) As LongInt
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
    If BooleanAlgebraBuiltin(RowIndex) = 0 OrElse Schema27Value(OperandRow, 2) <> "unary" OrElse _
       Schema27Value(OperandRow, 3) <> "not" Then Return 0
    Return Schema27Find("E", Schema27Value(OperandRow, 4))
End Function

Function BooleanAlgebraValueAdvice(ByVal ExpressionRow As LongInt, ByVal ValueRow As LongInt, _
    ByRef ValueText As String) As String
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ValueRow, 1), "value")
    Dim As LongInt ResultTypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    Dim As String CastText = "Cast"
    Dim As String TypeOfText = "TypeOf"
    ' Value preservation does not preserve overload selection. In particular,
    ' NOT promotes Byte/Short, and short-circuit operations can return Integer.
    ' TYPEOF is unevaluated and names the exact original result type in QB too.
    For FieldIndex As Integer = 4 To 9
        If Schema27Value(TypeRow, FieldIndex) <> Schema27Value(ResultTypeRow, FieldIndex) Then
            If Schema27Value(Schema27First("Q"), 4) = "qb" Then
                CastText = "__Cast": TypeOfText = "__TypeOf"
            End If
            Return CastText + "(" + TypeOfText + "(original expression), " + ValueText + ")"
        End If
    Next FieldIndex
    Return ValueText
End Function

Function BooleanAlgebraComparisonInverse(ByVal RowIndex As LongInt) As String
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
    If BooleanAlgebraBuiltin(RowIndex) = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" Then Return ""
    Dim As String OperatorText = Schema27Value(OperandRow, 3)
    If BooleanModelRelation(OperatorText) = 0 OrElse OperatorText = "identity-test" Then Return ""
    ' IEEE ordered comparisons are not complements when either value is NaN.
    ' Equality/inequality remain complements, including floating operands.
    If OperatorText <> "equal" AndAlso OperatorText <> "not-equal" Then
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(OperandRow, FieldIndex), "value")
            If Schema27Number(TypeRow, 6) = 0 AndAlso _
               Schema20Choice(Schema27Value(TypeRow, 4), "|single|double|") <> 0 Then Return ""
        Next FieldIndex
    End If
    Select Case OperatorText
    Case "equal": Return "<>"
    Case "not-equal": Return "="
    Case "less-than": Return ">="
    Case "greater-than": Return "<="
    Case "less-or-equal": Return ">"
    Case "greater-or-equal": Return "<"
    End Select
    Return ""
End Function

Function BooleanAlgebraOrderedFloatComparison(ByVal RowIndex As LongInt) As Integer
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
    If BooleanAlgebraBuiltin(RowIndex) = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
       Schema20Choice(Schema27Value(OperandRow, 3), _
        "|less-than|greater-than|less-or-equal|greater-or-equal|") = 0 Then Return 0
    For FieldIndex As Integer = 4 To 5
        Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(OperandRow, FieldIndex), "value")
        If Schema27Number(TypeRow, 6) = 0 AndAlso _
           Schema20Choice(Schema27Value(TypeRow, 4), "|single|double|") <> 0 Then Return -1
    Next FieldIndex
    Return 0
End Function

Function BooleanAlgebraConstantTruth(ByVal RowIndex As LongInt, ByRef TruthValue As Integer) As Integer
    If BooleanExpressionIsConstant(RowIndex) = 0 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
    Dim As String ValueText = Schema27Value(ValueRow, 4)
    Select Case Schema27Value(ValueRow, 3)
    Case "signed", "unsigned"
        ' The accepted wire grammar rejects padded decimal values. Signed
        ' zero can still carry a minus, and must remain false.
        TruthValue = (ValueText <> "0" AndAlso ValueText <> "-0")
    Case "float64-bits"
        TruthValue = (LCase(ValueText) <> "0x0000000000000000" AndAlso LCase(ValueText) <> "0x8000000000000000")
    Case Else: Return 0
    End Select
    Return -1
End Function

Function BooleanAlgebraTruthAdvice(ByVal ExpressionRow As LongInt, ByVal ValueRow As LongInt) As String
    Dim As String ValueText = "value"
    If Schema27Rows(ValueRow).WorkValue <> 0 Then Return BooleanAlgebraValueAdvice(ExpressionRow, ValueRow, ValueText)
    Dim As String TruthText = "CBool"
    Dim As String CastText = "Cast"
    Dim As String TypeOfText = "TypeOf"
    If Schema27Value(Schema27First("Q"), 4) = "qb" Then
        TruthText = "__CBool": CastText = "__Cast": TypeOfText = "__TypeOf"
    End If
    Dim As LongInt ValueTypeRow = Schema27Find("NT", "expression", Schema27Value(ValueRow, 1), "value")
    If Schema27Number(ValueTypeRow, 6) > 0 Then
        ' CBool(pointer) is not accepted by this compiler. A full-width null
        ' comparison supplies the truth value without narrowing the address.
        Return CastText + "(" + TypeOfText + "(original expression), (value <> 0))"
    End If
    ValueText = TruthText + "(value)"
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If Schema27Value(TypeRow, 4) = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0 Then Return ValueText
    Return CastText + "(" + TypeOfText + "(original expression), " + ValueText + ")"
End Function

' Repeated reads are equivalent only for this narrow stable-place class.
' Calls, properties, indices, fields and aliases do not become identical
' because their spelling or result types happen to agree. Shared/static and
' ByRef storage can change outside the local expression and is not folded.
Function BooleanAlgebraLocalAtom(ByVal RowIndex As LongInt, ByRef Negated As Integer, _
    ByRef Lookups As LongInt, ByRef FailureText As String) As LongInt
    Negated = 0
    Do
        RowIndex = BooleanAlgebraUngroup(RowIndex, Lookups, FailureText)
        If RowIndex = 0 Then Return 0
        Dim As LongInt ChildRow = BooleanAlgebraNotOperand(RowIndex)
        If ChildRow = 0 Then Exit Do
        Negated = Not Negated: RowIndex = ChildRow
    Loop
    If Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ComparisonExpressionIsInteger(RowIndex) <> 0 OrElse BooleanAlgebraIntegral(RowIndex) = 0 Then Return 0
    Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 13))
    Dim As LongInt Attributes = Schema27Number(SymbolRow, 7)
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
       (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN)) <> 0 Then Return 0
    Return Schema27Number(SymbolRow, 1)
End Function

' A nested tree is accepted only when every leaf is a stable local Boolean
' atom and every internal node uses the same built-in operator. The depth and
' shared lookup limits keep malformed or unusually deep models bounded.
Function BooleanAlgebraAbsorptionTree(ByVal ExpressionRow As LongInt, ByRef OperatorText As String, _
    ByVal TargetSymbol As LongInt, ByVal TargetNegated As Integer, ByRef FoundTarget As Integer, _
    ByRef Lookups As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Depth >= BOOLEAN_ALGEBRA_ABSORPTION_DEPTH_LIMIT Then Return 0
    ExpressionRow = BooleanAlgebraUngroup(ExpressionRow, Lookups, FailureText)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow > 0 AndAlso BooleanAlgebraBuiltin(ExpressionRow) <> 0 AndAlso _
       Schema27Value(OperandRow, 2) = "binary" AndAlso Schema27Value(OperandRow, 3) = OperatorText Then
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        If LeftRow = 0 OrElse RightRow = 0 Then Return 0
        If BooleanAlgebraAbsorptionTree(LeftRow, OperatorText, TargetSymbol, TargetNegated, _
            FoundTarget, Lookups, FailureText, Depth + 1) = 0 Then Return 0
        If BooleanAlgebraAbsorptionTree(RightRow, OperatorText, TargetSymbol, TargetNegated, _
            FoundTarget, Lookups, FailureText, Depth + 1) = 0 Then Return 0
        Return -1
    End If
    Dim As Integer Negated
    Dim As LongInt SymbolId = BooleanAlgebraLocalAtom(ExpressionRow, Negated, Lookups, FailureText)
    If Len(FailureText) > 0 OrElse SymbolId = 0 Then Return 0
    If SymbolId = TargetSymbol AndAlso Negated = TargetNegated Then FoundTarget = -1
    Return -1
End Function

' Absorption removes a nested same-family operator tree only when all leaves
' are stable local Boolean atoms. Calls, fields, aliases and mixed operator
' families can change evaluation or side effects, so those forms stay quiet.
Function BooleanAlgebraAbsorption(ByVal ExpressionRow As LongInt, ByVal LeftRow As LongInt, _
    ByVal RightRow As LongInt, ByRef OperatorText As String, ByRef RuleId As String, _
    ByRef MessageText As String, ByRef Lookups As LongInt, ByRef FailureText As String) As Integer
    For OuterSide As Integer = 0 To 1
        Dim As LongInt OuterAtomRow
        If OuterSide = 0 Then OuterAtomRow = LeftRow Else OuterAtomRow = RightRow
        OuterAtomRow = BooleanAlgebraUngroup(OuterAtomRow, Lookups, FailureText)
        If OuterAtomRow = 0 Then Return 0
        If BooleanAlgebraBuiltin(OuterAtomRow) = 0 Then Continue For
        Dim As LongInt NestedRow = Schema27Find("EX", Schema27Value(OuterAtomRow, 1))
        If NestedRow = 0 Then FailureText = "compiler Boolean absorption operator is missing": Return 0
        If Schema27Value(NestedRow, 2) <> "binary" Then Continue For
        Dim As String NestedOperatorText = Schema27Value(NestedRow, 3)
        Dim As Integer PairedOperators
        Select Case OperatorText
        Case "and": PairedOperators = (NestedOperatorText = "or")
        Case "or": PairedOperators = (NestedOperatorText = "and")
        Case "logical-and": PairedOperators = (NestedOperatorText = "logical-or")
        Case "logical-or": PairedOperators = (NestedOperatorText = "logical-and")
        End Select
        If PairedOperators = 0 Then Continue For
        Dim As Integer OuterNegated, FoundTarget
        Dim As LongInt OuterSymbol = BooleanAlgebraLocalAtom(OuterAtomRow, OuterNegated, Lookups, FailureText)
        If Len(FailureText) > 0 Then Return 0
        If OuterSymbol = 0 Then Continue For
        If BooleanAlgebraAbsorptionTree(OuterAtomRow, NestedOperatorText, OuterSymbol, OuterNegated, _
            FoundTarget, Lookups, FailureText) = 0 Then
            If Len(FailureText) > 0 Then Return 0
            Continue For
        End If
        If FoundTarget = 0 Then Continue For
        Dim As String ValueText = "value"
        If OuterNegated Then ValueText = "Not value"
        ValueText = BooleanAlgebraValueAdvice(ExpressionRow, OuterAtomRow, ValueText)
        RuleId = "FBL-BOOL-020"
        MessageText = "Boolean absorption reduces the expression to " + ValueText + _
            "; the nested same-family operator tree uses stable local Boolean values."
        Return -1
    Next OuterSide
    Return -1
End Function

Function BooleanAlgebraLogicalResult(ByVal ExpressionRow As LongInt, ByVal LeftRow As LongInt, _
    ByVal RightRow As LongInt, ByRef OperatorText As String, ByRef RuleId As String, _
    ByRef MessageText As String, ByRef Lookups As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer TruthLogic = (OperatorText = "logical-and" OrElse OperatorText = "logical-or")
    If TruthLogic = 0 AndAlso (Schema27Rows(LeftRow).WorkValue = 0 OrElse Schema27Rows(RightRow).WorkValue = 0) Then Return -1
    Dim As Integer LeftTruth, RightTruth, LeftConstant, RightConstant, NegateValue, ConstantResult, HasResult
    Dim As LongInt ValueRow
    Dim As String ValueText = "value"
    If ComparisonConstantEvidenceComplete(LeftRow) = 0 OrElse ComparisonConstantEvidenceComplete(RightRow) = 0 OrElse _
       (TruthLogic <> 0 AndAlso ((BooleanExpressionIsConstant(LeftRow) <> 0 AndAlso _
         Schema27Find("C", "expression", Schema27Value(LeftRow, 1)) = 0) OrElse _
        (BooleanExpressionIsConstant(RightRow) <> 0 AndAlso Schema27Find("C", "expression", Schema27Value(RightRow, 1)) = 0))) Then
        FailureText = "compiler Boolean algebra constant value receipt is missing"
        Return 0
    End If
    LeftConstant = ComparisonBooleanConstant(LeftRow, LeftTruth)
    RightConstant = ComparisonBooleanConstant(RightRow, RightTruth)
    If TruthLogic <> 0 Then
        LeftConstant = BooleanAlgebraConstantTruth(LeftRow, LeftTruth)
        RightConstant = BooleanAlgebraConstantTruth(RightRow, RightTruth)
    End If
    If LeftConstant <> 0 AndAlso RightConstant <> 0 Then
        ' Both operands retain their compiler values after folding. Treat
        ' this as a constant outcome, not a choice of which operand to keep.
        HasResult = -1
        Select Case OperatorText
        Case "and", "logical-and": ConstantResult = LeftTruth And RightTruth
        Case "or", "logical-or": ConstantResult = LeftTruth Or RightTruth
        Case "xor": ConstantResult = LeftTruth Xor RightTruth
        Case "equivalence": ConstantResult = LeftTruth Eqv RightTruth
        Case "implication": ConstantResult = LeftTruth Imp RightTruth
        End Select
    ElseIf (LeftConstant <> 0) <> (RightConstant <> 0) Then
        ValueRow = LeftRow
        Dim As Integer TruthValue = RightTruth
        If LeftConstant <> 0 Then ValueRow = RightRow: TruthValue = LeftTruth
        Select Case OperatorText
        Case "and", "logical-and"
            If TruthValue = 0 Then HasResult = -1: ConstantResult = 0
        Case "or", "logical-or"
            If TruthValue <> 0 Then HasResult = -1: ConstantResult = -1
        Case "xor": NegateValue = TruthValue
        Case "equivalence": NegateValue = Not TruthValue
        Case "implication"
            If (LeftConstant <> 0 AndAlso LeftTruth = 0) OrElse _
               (RightConstant <> 0 AndAlso RightTruth <> 0) Then
                HasResult = -1: ConstantResult = -1
            ElseIf RightConstant <> 0 Then
                NegateValue = -1
            End If
        End Select
        If HasResult = 0 Then
            If TruthLogic <> 0 AndAlso Schema27Rows(ValueRow).WorkValue = 0 Then
                Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ValueRow, 1), "value")
                ' A UDT truth condition may call a different conversion from
                ' CBool. Scalar numeric/pointer conversions have exact -1/0
                ' truth semantics, but no such overload assumption is made.
                If BooleanAlgebraNumeric(ValueRow) = 0 AndAlso Schema27Number(TypeRow, 6) = 0 Then Return -1
            End If
            If NegateValue <> 0 Then ValueText = "Not value"
            RuleId = "FBL-BOOL-020"
            Dim As String AdviceText = BooleanAlgebraValueAdvice(ExpressionRow, ValueRow, ValueText)
            If TruthLogic <> 0 Then AdviceText = BooleanAlgebraTruthAdvice(ExpressionRow, ValueRow)
            MessageText = "Boolean constant operand is redundant; use " + AdviceText + " and retain one evaluation of the value."
            Return -1
        End If
    ElseIf LeftConstant = 0 AndAlso RightConstant = 0 Then
        Dim As Integer LeftNegated, RightNegated
        Dim As LongInt LeftSymbol = BooleanAlgebraLocalAtom(LeftRow, LeftNegated, Lookups, FailureText)
        Dim As LongInt RightSymbol = BooleanAlgebraLocalAtom(RightRow, RightNegated, Lookups, FailureText)
        If Len(FailureText) > 0 Then Return 0
        If LeftSymbol = 0 OrElse RightSymbol = 0 Then _
            Return BooleanAlgebraAbsorption(ExpressionRow, LeftRow, RightRow, OperatorText, _
                RuleId, MessageText, Lookups, FailureText)
        If LeftSymbol <> RightSymbol Then Return -1
        If LeftNegated = RightNegated Then
            Select Case OperatorText
            Case "and", "logical-and", "or", "logical-or"
                RuleId = "FBL-BOOL-020"
                MessageText = "the same local Boolean value is tested twice; use " + _
                    BooleanAlgebraValueAdvice(ExpressionRow, LeftRow, ValueText) + "."
                Return -1
            Case "xor": HasResult = -1: ConstantResult = 0
            Case "equivalence", "implication": HasResult = -1: ConstantResult = -1
            End Select
        Else
            Select Case OperatorText
            Case "and", "logical-and", "equivalence": HasResult = -1: ConstantResult = 0
            Case "or", "logical-or", "xor": HasResult = -1: ConstantResult = -1
            End Select
        End If
    End If
    If HasResult <> 0 Then
        RuleId = "FBL-BOOL-023"
        Dim As String TruthText = "False"
        If ConstantResult <> 0 Then TruthText = "True"
        MessageText = "Boolean logical expression always yields " + TruthText + _
            "; review its logic, retaining any operand side effects and the original result type."
    End If
    Return -1
End Function

Function AppendBooleanAlgebraFinding(ByRef RootPath As String, ByVal ExpressionRow As LongInt, _
    ByRef Statement As BooleanReplayStatement, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef RuleId As String, ByRef MessageText As String, ByRef FailureText As String) As Integer
    Dim As String CategoryText = "bool"
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    If Len(RuleId) = 0 OrElse RuleIsEnabled(RuleId, CategoryText) = 0 Then Return -1
    If IsReplay <> 0 OrElse Statement.OriginalReplaySites <> 0 Then
        SitePath = Statement.SitePath: SiteLine = Statement.SiteLine: SiteColumn = Statement.SiteColumn
    Else
        BooleanExpressionSite RootPath, ExpressionRow, -1, SitePath, SiteLine, SiteColumn
    End If
    Return AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
        SiteLine, SiteColumn, MessageText, FailureText)
End Function

Function CollectCompilerBooleanAlgebra(ByRef RootPath As String, Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("EX")
    Dim As LongInt ExpressionRow, LeftRow, RightRow, ChildRow, OwnerRow, StatementRow, Slot, Lookups
    Dim As String OperatorText, RuleId, MessageText, ValueText, InverseText
    If Schema27Count("Q") <> 1 OrElse _
       Schema20Choice(Schema27Value(Schema27First("Q"), 4), "|fb|deprecated|fblite|qb|") = 0 Then
        FailureText = "compiler Boolean algebra dialect receipt is incomplete"
        Return 0
    End If
    Do While RowIndex > 0
        ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
        OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
        StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        Slot = 0
        If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
        If Slot = 0 OrElse Slot > StatementCount OrElse _
           ((Statements(Slot).NeedsEager <> 0) <> (IsReplay <> 0)) OrElse _
           BooleanAlgebraBuiltin(ExpressionRow) = 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        RuleId = "": MessageText = ""
        OperatorText = Schema27Value(RowIndex, 3)
        LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
        RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
        If Schema27Value(RowIndex, 2) = "unary" AndAlso OperatorText = "not" Then
            LeftRow = BooleanAlgebraUngroup(LeftRow, Lookups, FailureText)
            If LeftRow = 0 Then Return 0
            ChildRow = BooleanAlgebraNotOperand(LeftRow)
            If ChildRow > 0 AndAlso RuleIsEnabled("FBL-BOOL-030", "bool") <> 0 AndAlso _
               BooleanAlgebraNumeric(ChildRow) <> 0 Then
                RuleId = "FBL-BOOL-030": ValueText = "value"
                MessageText = "two built-in Not operators cancel after any numeric conversion; use " + _
                    BooleanAlgebraValueAdvice(ExpressionRow, ChildRow, ValueText) + " and evaluate the operand once."
            Else
                InverseText = BooleanAlgebraComparisonInverse(LeftRow)
                If Len(InverseText) > 0 AndAlso RuleIsEnabled("FBL-BOOL-021", "bool") <> 0 Then
                    RuleId = "FBL-BOOL-021"
                    MessageText = "negated built-in comparison can use " + InverseText + _
                        " instead, preserving operand order, evaluation count and the comparison result type."
                ElseIf RuleIsEnabled("FBL-BOOL-032", "bool") <> 0 AndAlso _
                       BooleanAlgebraOrderedFloatComparison(LeftRow) <> 0 Then
                    RuleId = "FBL-BOOL-032"
                    MessageText = "negated ordered floating comparison is also true for unordered (NaN) values; " + _
                        "make that case explicit rather than substituting the opposite comparison."
                End If
            End If
        ElseIf Schema27Value(RowIndex, 2) = "binary" AndAlso _
               Schema20Choice(OperatorText, "|and|or|logical-and|logical-or|xor|equivalence|implication|") <> 0 Then
            If LeftRow = 0 OrElse RightRow = 0 Then
                FailureText = "compiler Boolean algebra binary operand is missing"
                Return 0
            End If
            If RuleIsEnabled("FBL-BOOL-020", "bool") <> 0 OrElse RuleIsEnabled("FBL-BOOL-023", "bool") <> 0 Then
                If BooleanAlgebraLogicalResult(ExpressionRow, LeftRow, RightRow, OperatorText, RuleId, _
                    MessageText, Lookups, FailureText) = 0 Then Return 0
                If AppendBooleanAlgebraFinding(RootPath, ExpressionRow, Statements(Slot), Findings(), FindingCount, _
                    IsReplay, RuleId, MessageText, FailureText) = 0 Then Return 0
                RuleId = "": MessageText = ""
            End If
            If RuleIsEnabled("FBL-BOOL-031", "bool") <> 0 AndAlso _
               Schema20Choice(OperatorText, "|and|or|logical-and|logical-or|") <> 0 Then
                LeftRow = BooleanAlgebraUngroup(LeftRow, Lookups, FailureText)
                RightRow = BooleanAlgebraUngroup(RightRow, Lookups, FailureText)
                If LeftRow = 0 OrElse RightRow = 0 Then Return 0
                LeftRow = BooleanAlgebraNotOperand(LeftRow)
                RightRow = BooleanAlgebraNotOperand(RightRow)
                If LeftRow > 0 AndAlso RightRow > 0 AndAlso _
                   Schema27Rows(LeftRow).WorkValue <> 0 AndAlso Schema27Rows(RightRow).WorkValue <> 0 Then
                    Select Case OperatorText
                    Case "and": InverseText = "Or"
                    Case "or": InverseText = "And"
                    Case "logical-and": InverseText = "OrElse"
                    Case "logical-or": InverseText = "AndAlso"
                    End Select
                    RuleId = "FBL-BOOL-031"
                    MessageText = "paired Boolean negations can use Not (left " + InverseText + _
                        " right); retain operand order, the eager/short-circuit operator family and the original result type."
                End If
            End If
        End If
        If AppendBooleanAlgebraFinding(RootPath, ExpressionRow, Statements(Slot), Findings(), FindingCount, _
            IsReplay, RuleId, MessageText, FailureText) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_boolean_algebra.bi
