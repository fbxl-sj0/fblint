' Project: fb-linter compiler integration
' File: fb_linter_semantic_keywords.bi
' Purpose: Resolve accepted statement tokens through native keyword identities.
' Responsibilities: Bounded keyword tables and statement-opening lookup.
' This file intentionally does NOT tokenize source or classify runtime effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_KEYWORDS_BI
#Define FB_LINTER_SEMANTIC_KEYWORDS_BI

' Lexer keyword identities are bounded independently of source symbol IDs.
' Keep the established helper names while removing their dependency on the
' empty-body diagnostic. Flow infrastructure can now use the same native table.
Const EMPTY_BODY_KEYWORD_LIMIT As LongInt = 8192

Function EmptyBodyKeywordNames(Names() As String) As Integer
    ReDim Names(0 To EMPTY_BODY_KEYWORD_LIMIT)
    Dim As LongInt RowIndex = Schema27First("T")
    Dim As LongInt TokenValue
    Dim As Integer HasElse, HasElseIf, HasCase, HasDim
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           Schema27Value(RowIndex, 8) = Schema27Value(RowIndex, 9) Then
            TokenValue = Schema27Number(Schema27Find("K", "symbol", _
                Schema27Value(RowIndex, 1), "keyword-token"), 4)
            If TokenValue < 1 OrElse TokenValue > UBound(Names) Then Return 0
            Names(TokenValue) = UCase(Schema27Value(RowIndex, 2))
            Select Case Names(TokenValue)
            Case "ELSE": HasElse = -1
            Case "ELSEIF": HasElseIf = -1
            Case "CASE": HasCase = -1
            Case "DIM": HasDim = -1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (HasElse <> 0 AndAlso HasElseIf <> 0 AndAlso HasCase <> 0 AndAlso HasDim <> 0)
End Function

Function EmptyBodyKeyword(ByVal StatementRow As LongInt, Names() As String) As String
    Dim As LongInt TokenValue = Schema27Number(StatementRow, 9)
    If TokenValue < 1 OrElse TokenValue > UBound(Names) Then Return ""
    Return Names(TokenValue)
End Function

#EndIf
' end of fb_linter_semantic_keywords.bi
