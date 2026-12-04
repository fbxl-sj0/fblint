' Project: fb-linter native floating arithmetic
' File: fb_linter_floating_arithmetic_facts.bi
' Purpose: Classify original built-in floating arithmetic using native types.
' Responsibilities: Operation results, selected primitive inputs and constant contexts.
' This file intentionally does NOT evaluate expressions or infer types from receivers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOATING_ARITHMETIC_FACTS_BI
#Define FB_LINTER_FLOATING_ARITHMETIC_FACTS_BI
#Include Once "fb_linter_semantic_expression_contexts.bi"
#Include Once "fb_linter_semantic_native_comparisons.bi"

Function FloatingArithmeticOperator(ByRef FamilyText As String, ByRef OperatorText As String) As Integer
    If FamilyText = "unary" Then Return (OperatorText = "negate")
    If FamilyText <> "binary" Then Return 0
    Return (OperatorText = "add" OrElse OperatorText = "subtract" OrElse OperatorText = "multiply" OrElse _
        OperatorText = "divide" OrElse OperatorText = "power")
End Function

Function FloatingArithmeticSelection(ByRef Operation As SemanticExpressionOperation, _
    ByRef ResultValue As SemanticScalarView, ByRef FailureText As String) As Integer
    ' Primitive original inputs have a complete selected-input contract.
    ' Enums and implicit UDT conversions are outside that contract. Their
    ' built-in E result still records the operation type before assignment.
    If SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If Operation.HasSelectedOperands = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "floating arithmetic selected primitive inputs are unavailable or inconsistent": Return 0
    End If
    Dim As SemanticScalarView LeftValue, RightValue
    If SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.SelectedLeft.Identity, LeftValue, FailureText) = 0 OrElse _
       SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Operation.SelectedRight.Identity, RightValue, FailureText) = 0 Then Return 0
    Dim As Integer ResultFloat = SemanticScalarFloating(ResultValue)
    Dim As Integer LeftFloat = SemanticScalarFloating(LeftValue), RightFloat = SemanticScalarFloating(RightValue)
    If ResultFloat Then
        If LeftFloat = 0 OrElse RightFloat = 0 OrElse _
           (LeftValue.Dtype And &h1ff) <> (RightValue.Dtype And &h1ff) OrElse _
           (LeftValue.Dtype And &h1ff) <> (ResultValue.Dtype And &h1ff) Then
            FailureText = "floating arithmetic result disagrees with its selected input types": Return 0
        End If
    ElseIf LeftFloat OrElse RightFloat OrElse Operation.OperatorText = "divide" OrElse Operation.OperatorText = "power" Then
        FailureText = "floating arithmetic selection has a nonfloating result": Return 0
    End If
    Return -1
End Function

Function FloatingArithmeticFacts(ByVal OperatorRow As LongInt, ByRef Index As SemanticExpressionPolicyIndex, _
    ByRef Candidate As Integer, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact EmptyFact
    Dim As SemanticExpressionOperation Operation
    Dim As SemanticScalarView ResultValue
    Dim As Integer ConstantDeclaration, HasUse
    Dim As String BindingText
    Candidate = 0: Fact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "floating arithmetic fact budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionPolicyLive(Index) = 0 OrElse OperatorRow < 1 OrElse OperatorRow > Schema27RowCount OrElse _
       Schema27Value(OperatorRow, 0) <> "EX" Then
        FailureText = "floating arithmetic operation handle is invalid": Return 0
    End If
    Dim As String FamilyText = Schema27Value(OperatorRow, 2), OperatorText = Schema27Value(OperatorRow, 3)
    If FloatingArithmeticOperator(FamilyText, OperatorText) = 0 Then Return -1
    If SemanticExpressionRead(Schema27Number(OperatorRow, 1), Fact) = 0 OrElse _
       SemanticExpressionGetOperation(Fact, Operation) = 0 Then
        FailureText = "floating arithmetic original operation is unavailable": GoTo FloatingArithmeticFailed
    End If
    If SemanticExpressionPolicyContext(Index, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) = 0 Then GoTo FloatingArithmeticFailed
    If ConstantDeclaration Then Return -1
    ' Positive code membership is not a proof of reachability. It retains
    ' original folded operands of live results and excludes unevaluated query
    ' operands from findings, without claiming missing H links prove anything.
    If HasUse = 0 Then Return -1
    BindingText = Schema27Value(Fact.RowIndex, 11)
    If FamilyText = "binary" Then
        If SemanticNumericBuiltinResult(Operation) = 0 Then Return -1
    Else
        If BindingText <> "builtin" AndAlso Fact.ClassId <> 16 Then Return -1
        ' The compiler's native constant result is the unary-negation policy
        ' exception. Binary constant arithmetic in ordinary executable source
        ' is deliberately retained, even when folding removes its lowered BOP.
        If Fact.ClassId = 16 Then Return -1
    End If
    If SemanticScalarRead(SEMANTIC_SCALAR_EXPRESSION, Fact.Identity, ResultValue, FailureText) = 0 Then GoTo FloatingArithmeticFailed
    If FamilyText = "binary" Then
        If FloatingArithmeticSelection(Operation, ResultValue, FailureText) = 0 Then GoTo FloatingArithmeticFailed
    End If
    If SemanticScalarFloating(ResultValue) = 0 Then Return -1
    If BindingText <> "builtin" AndAlso Fact.ClassId <> 16 Then Return -1
    Candidate = -1
    Return -1
FloatingArithmeticFailed:
    Candidate = 0: Fact = EmptyFact
    Return 0
End Function

#EndIf
' end of fb_linter_floating_arithmetic_facts.bi
