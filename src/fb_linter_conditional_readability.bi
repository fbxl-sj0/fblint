' Project: fb-linter
' File: fb_linter_conditional_readability.bi
' Purpose: Prove native conditional readability without changing evaluation.
' Responsibilities: Exact scalar types, original operands and bounded pure values.
' This file intentionally does NOT rewrite source, infer aliases or merge cleanup scopes.
#Ifndef FB_LINTER_CONDITIONAL_READABILITY_BI
#Define FB_LINTER_CONDITIONAL_READABILITY_BI

Const CONDITIONAL_READABILITY_DEPTH_LIMIT As Integer = 64

Function ConditionalReadabilityType(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 Then
        FailureText = "compiler conditional readability work budget exceeded": Return 0
    End If
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If TypeRow = 0 Then
        FailureText = "compiler conditional readability type receipt is missing": Return 0
    End If
    If Schema27Number(TypeRow, 6) > 0 Then Return TypeRow
    If Schema20Choice(Schema27Value(TypeRow, 4), _
       "|boolean|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|single|double|enum|") = 0 Then Return 0
    Return TypeRow
End Function

Function ConditionalReadabilitySameType(ByVal FirstType As LongInt, ByVal SecondType As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If FirstType = 0 OrElse SecondType = 0 Then Return 0
    ' NT4..10: kind, nominal ID, pointers, ByRef, const bits, size and mangle modifier.
    For FieldIndex As Integer = 4 To 10
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "compiler conditional readability type budget exceeded": Return 0
        End If
        If Schema27Value(FirstType, FieldIndex) <> Schema27Value(SecondType, FieldIndex) Then Return 0
    Next FieldIndex
    Return -1
End Function

Function ConditionalReadabilityUngroup(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Do While ExpressionRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "compiler conditional readability group budget exceeded": Return 0
        End If
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    FailureText = "compiler conditional readability group operand is missing"
    Return 0
End Function

' Folding a statement assignment into IIf introduces an intermediate value.
' Managed arguments can run destructors between that value and its final store.
' Restrict this proposition to scalar parser trees without calls or temporary
' ownership, even when the call's result itself happens to be an integer.
Function ConditionalReadabilityPureValue(ByVal ExpressionRow As LongInt, ByVal Depth As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Depth > CONDITIONAL_READABILITY_DEPTH_LIMIT Then
        FailureText = "compiler conditional readability depth exceeded": Return 0
    End If
    If ConditionalReadabilityType(ExpressionRow, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ClassId = Schema27Number(ExpressionRow, 8)
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return -1
    If Schema27Value(ExpressionRow, 11) <> "builtin" Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As String OperatorText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If KindText = "group" Then
        Return ConditionalReadabilityPureValue(LeftRow, Depth + 1, WorkLeft, FailureText)
    End If
    If KindText = "unary" AndAlso Schema20Choice(OperatorText, "|not|negate|plus|") <> 0 Then
        Return ConditionalReadabilityPureValue(LeftRow, Depth + 1, WorkLeft, FailureText)
    End If
    If KindText <> "binary" OrElse _
       Schema20Choice(OperatorText, "|add|subtract|multiply|divide|integer-divide|modulus|power|shift-left|shift-right|and|or|xor|equivalence|implication|logical-and|logical-or|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then Return 0
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If ConditionalReadabilityPureValue(LeftRow, Depth + 1, WorkLeft, FailureText) = 0 Then Return 0
    Return ConditionalReadabilityPureValue(RightRow, Depth + 1, WorkLeft, FailureText)
End Function

Function ConditionalReadabilityIIf(ByVal ExpressionRow As LongInt, ByVal ConditionRow As LongInt, _
    ByVal TrueRow As LongInt, ByVal FalseRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ResultType = ConditionalReadabilityType(ExpressionRow, WorkLeft, FailureText)
    Dim As LongInt TrueType = ConditionalReadabilityType(TrueRow, WorkLeft, FailureText)
    Dim As LongInt FalseType = ConditionalReadabilityType(FalseRow, WorkLeft, FailureText)
    If ConditionalReadabilitySameType(ResultType, TrueType, WorkLeft, FailureText) = 0 OrElse _
       ConditionalReadabilitySameType(ResultType, FalseType, WorkLeft, FailureText) = 0 Then Return 0
    ConditionRow = ConditionalReadabilityUngroup(ConditionRow, WorkLeft, FailureText)
    If ConditionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ConditionRow, 1))
    If Schema27Value(ConditionRow, 11) <> "builtin" OrElse _
       Schema27Value(OperandRow, 2) <> "unary" OrElse Schema27Value(OperandRow, 3) <> "not" Then Return 0
    Dim As LongInt ValueRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    ValueRow = ConditionalReadabilityUngroup(ValueRow, WorkLeft, FailureText)
    If ValueRow = 0 Then Return 0
    Dim As LongInt ValueType = ConditionalReadabilityType(ValueRow, WorkLeft, FailureText)
    ' Integer Not is a bitwise complement, not general truth inversion.
    ' The Boolean operand may have effects: swapping IIf arms still evaluates
    ' that same operand once and keeps only the originally selected arm live.
    If ValueType = 0 OrElse Schema27Number(ValueType, 6) <> 0 Then Return 0
    If Schema27Value(ValueType, 4) = "boolean" Then Return -1
    ' Native built-in comparisons also produce canonical false/true values.
    ' Reuse the shared operator classification, never a source-text comparison.
    OperandRow = Schema27Find("EX", Schema27Value(ValueRow, 1))
    If Schema27Value(ValueRow, 11) <> "builtin" OrElse Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As String OperatorText = Schema27Value(OperandRow, 3)
    Return BooleanModelRelation(OperatorText)
End Function

Function ConditionalReadabilityAssignment(ByVal ConditionRow As LongInt, ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt, ByVal DestinationRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Schema27Number(DestinationRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt DestinationType = Schema27Find("NT", "node", Schema27Value(DestinationRow, 1), "value")
    If DestinationType = 0 Then
        FailureText = "compiler conditional readability destination type is missing": Return 0
    End If
    Dim As LongInt FirstType = ConditionalReadabilityType(FirstValue, WorkLeft, FailureText)
    Dim As LongInt SecondType = ConditionalReadabilityType(SecondValue, WorkLeft, FailureText)
    If ConditionalReadabilitySameType(DestinationType, FirstType, WorkLeft, FailureText) = 0 OrElse _
       ConditionalReadabilitySameType(DestinationType, SecondType, WorkLeft, FailureText) = 0 Then Return 0
    If ConditionalReadabilityPureValue(ConditionRow, 0, WorkLeft, FailureText) = 0 OrElse _
       ConditionalReadabilityPureValue(FirstValue, 0, WorkLeft, FailureText) = 0 Then Return 0
    Return ConditionalReadabilityPureValue(SecondValue, 0, WorkLeft, FailureText)
End Function

#EndIf
' end of fb_linter_conditional_readability.bi
