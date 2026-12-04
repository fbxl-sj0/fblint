' Project: fb-linter builtin assertion policies
' File: fb_linter_composite_assertions.bi
' Purpose: Identify independent native assertion clauses with clearer failure sites.
' Responsibilities: Original Boolean shape, scalar evaluation and lifetime limits.
' This file intentionally does NOT parse source, infer call purity or rewrite tests.
#Ifndef FB_LINTER_COMPOSITE_ASSERTIONS_BI
#Define FB_LINTER_COMPOSITE_ASSERTIONS_BI

' This pass runs synchronously against the currently selected schema index.
' Do not retain row identities across the existing enabled-assertion query.
' Only scalar loads, constants and builtin Boolean operations qualify. Calls,
' strings, indexing, dereferences and arithmetic can introduce effects, traps
' or temporary cleanup whose timing would change between separate assertions.
Private Function CompositeAssertionPure(ByVal ExpressionRow As LongInt, _
    ByVal Depth As Integer, ByRef Normalized As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Normalized = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > 64 Then
        FailureText = "composite assertion expression budget exceeded": Return 0
    End If
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then
        FailureText = "composite assertion operand is unavailable": Return 0
    End If
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", IdentityText, "value")
    If TypeRow = 0 Then FailureText = "composite assertion native type is missing": Return 0
    Dim As String KindText = Schema27Value(TypeRow, 4)
    If Schema27Number(TypeRow, 6) = 0 AndAlso Schema20Choice(KindText, _
        "|boolean|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|enum|") = 0 Then Return 0

    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    If OperandRow = 0 Then
        If Schema27Value(ExpressionRow, 11) = "builtin" AndAlso _
           BooleanModelReceiptOperator(Schema27Value(ExpressionRow, 10)) Then
            FailureText = "composite assertion original operator is missing": Return 0
        End If
        Select Case Schema27Number(ExpressionRow, 8)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST, FBLINT_SEMANTIC_NODE_CLASS_VAR
            Normalized = (KindText = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0)
            Return -1
        End Select
        Return 0
    End If

    Dim As String FamilyText = Schema27Value(OperandRow, 2)
    Dim As String OperatorText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If FamilyText = "group" Then
        Return CompositeAssertionPure(LeftRow, Depth + 1, Normalized, WorkLeft, FailureText)
    End If
    Dim As Integer Builtin = (Schema27Value(ExpressionRow, 11) = "builtin" OrElse _
        (Schema27Value(ExpressionRow, 11) = "none" AndAlso _
         Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST))
    If Builtin = 0 Then Return 0
    Dim As Integer LeftNormalized, RightNormalized
    If FamilyText = "unary" AndAlso OperatorText = "not" Then
        If CompositeAssertionPure(LeftRow, Depth + 1, LeftNormalized, WorkLeft, FailureText) = 0 Then Return 0
        Normalized = LeftNormalized
        Return -1
    End If
    If FamilyText <> "binary" OrElse BooleanModelSafeBinary(OperatorText) = 0 Then Return 0
    If CompositeAssertionPure(LeftRow, Depth + 1, LeftNormalized, WorkLeft, FailureText) = 0 OrElse _
       CompositeAssertionPure(RightRow, Depth + 1, RightNormalized, WorkLeft, FailureText) = 0 Then Return 0
    Normalized = (BooleanModelRelation(OperatorText) OrElse OperatorText = "logical-and" OrElse _
        OperatorText = "logical-or" OrElse (LeftNormalized AndAlso RightNormalized))
    Return -1
End Function

Private Function CompositeAssertionUngroup(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    For Depth As Integer = 0 To 64
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        If ExpressionRow = 0 Then FailureText = "composite assertion group operand is missing": Return 0
    Next Depth
    FailureText = "composite assertion grouping budget exceeded"
    Return 0
End Function

Private Function CompositeAssertionCondition(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' The query caller keeps a failure label between validation stages.
    ' Classification owns its result text and must not mistake that label
    ' for a failure from this expression.
    FailureText = ""
    Dim As Integer Normalized
    If CompositeAssertionPure(ExpressionRow, 0, Normalized, WorkLeft, FailureText) = 0 Then Return 0
    ExpressionRow = CompositeAssertionUngroup(ExpressionRow, WorkLeft, FailureText)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String OperatorText = Schema27Value(OperandRow, 3)
    If Schema27Value(OperandRow, 2) = "binary" Then
        If OperatorText = "logical-and" Then Return -1
        If OperatorText <> "and" Then Return 0
    ElseIf Schema27Value(OperandRow, 2) = "unary" AndAlso OperatorText = "not" Then
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ExpressionRow = CompositeAssertionUngroup(ExpressionRow, WorkLeft, FailureText)
        If ExpressionRow = 0 Then Return 0
        OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        OperatorText = Schema27Value(OperandRow, 3)
        If Schema27Value(OperandRow, 2) <> "binary" OrElse _
           (OperatorText <> "logical-or" AndAlso OperatorText <> "or") Then Return 0
    Else
        Return 0
    End If
    ' FreeBASIC NOT and AND/OR are bitwise for ordinary integers. Separate
    ' assertions preserve truth only when these operands are normalized.
    Dim As Integer LeftNormalized, RightNormalized
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If CompositeAssertionPure(LeftRow, 0, LeftNormalized, WorkLeft, FailureText) = 0 OrElse _
       CompositeAssertionPure(RightRow, 0, RightNormalized, WorkLeft, FailureText) = 0 Then Return 0
    Return LeftNormalized AndAlso RightNormalized
End Function

#EndIf
' end of fb_linter_composite_assertions.bi
