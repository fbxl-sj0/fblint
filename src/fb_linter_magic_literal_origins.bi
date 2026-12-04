' Project: fb-linter magic literal origins
' File: fb_linter_magic_literal_origins.bi
' Purpose: Separate written literal operands from named macro values.
' Responsibilities: Counted token coverage and native physical source ownership.
' This file intentionally does NOT inspect replacement text or infer argument bindings.
#Ifndef FB_LINTER_MAGIC_LITERAL_ORIGINS_BI
#Define FB_LINTER_MAGIC_LITERAL_ORIGINS_BI

Private Function MagicOriginClosure(ByRef Adjacency As LiteralAdjacencyIndex, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UByte Numbers(), Seen()
    ReDim Numbers(0 To Schema27RowCount), Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "literal-token-source-origins") = 0 Then
            FailureText = "literal-token-source-origins is unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "magic token origin budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If KeyText = "numeric-literal-kind" OrElse KeyText = "literal-token-source-kind" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "magic token origin has no expression": Return 0
            End If
            If KeyText = "numeric-literal-kind" Then
                Numbers(ExpressionRow) = 1
            Else
                If Seen(ExpressionRow) Then FailureText = "magic token origin is duplicated": Return 0
                Seen(ExpressionRow) = 1
                Dim As String KindText = Schema27Value(RowIndex, 4)
                Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, "literal-token-source")
                Select Case KindText
                Case "source", "argument", "definition"
                    If LocationRow = 0 Then FailureText = "magic token coordinates are missing": Return 0
                Case "unavailable"
                    If LocationRow > 0 Then FailureText = "unavailable magic token has coordinates": Return 0
                Case Else
                    FailureText = "magic token source kind is invalid": Return 0
                End Select
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "magic token coverage budget exceeded": Return 0
        If (Numbers(RowIndex) OrElse Adjacency.LiteralSlots(RowIndex) > 0) <> (Seen(RowIndex) <> 0) Then
            FailureText = "magic literal token coverage disagrees": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function MagicTokenLocation(ByVal TokenRow As LongInt, ByRef Comparison As SemanticExpressionFact, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = Schema27Value(TokenRow, 1)
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", IdentityText, "literal-token-source-kind"), 4)
    LocationRow = Schema27Find("LOC", "expression", IdentityText, "literal-token-source")
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "magic token location budget exceeded": Return 0
    If KindText = "unavailable" Then Return 0
    If KindText = "source" OrElse KindText = "argument" Then Return -1
    Dim As LongInt OriginRow = Schema27Find("MR", "expression", IdentityText, "start")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
    If MacroRow = 0 Then FailureText = "magic definition token has no macro supplier": Return 0
    Dim As LongInt OperatorOrigin = Schema27Find("MR", "expression", LTrim(Str(Comparison.Identity)), "operator")
    Dim As LongInt OperatorMacro = Schema27Find("MI", Schema27Value(OperatorOrigin, 3))
    ' Only the operator's own supplier identifies a predicate body. A named
    ' macro on the left may own the comparison's start, while its operator was
    ' written by the caller. Using that start would misclassify a named value.
    If OperatorMacro > 0 AndAlso Schema27Value(OperatorMacro, 3) = Schema27Value(MacroRow, 3) Then Return -1
    Return 0
End Function

Private Function MagicLiteralLocation(ByRef Literal As MagicComparisonLiteral, ByRef Comparison As SemanticExpressionFact, _
    ByRef Adjacency As LiteralAdjacencyIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Pending(0 To 127), Count = 1
    Pending(0) = Literal.Token.RowIndex: Literal.LocationRow = 0
    Do While Count > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "magic literal location budget exceeded": Return 0
        Count -= 1
        Dim As LongInt RowIndex = Pending(Count)
        If Adjacency.LeftRows(RowIndex) > 0 Then
            If Count + 2 > 128 Then FailureText = "magic literal adjacency depth exceeded": Return 0
            Pending(Count) = Adjacency.RightRows(RowIndex)
            Pending(Count + 1) = Adjacency.LeftRows(RowIndex): Count += 2
        Else
            Dim As LongInt LocationRow
            If MagicTokenLocation(RowIndex, Comparison, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
            If Literal.LocationRow = 0 Then Literal.LocationRow = LocationRow
        End If
    Loop
    Return Literal.LocationRow > 0
End Function

#EndIf
' end of fb_linter_magic_literal_origins.bi
