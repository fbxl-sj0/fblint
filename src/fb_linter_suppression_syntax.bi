' Project: fb-linter suppression syntax
' File: fb_linter_suppression_syntax.bi
' Purpose: Parse native lint directives without discarding invalid selectors.
' Responsibilities: Marker ownership, complete lists, reasons and byte positions.
' This file intentionally does NOT apply suppressions or publish diagnostics.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SUPPRESSION_SYNTAX_BI
#Define FB_LINTER_SUPPRESSION_SYNTAX_BI

Const SUPPRESSION_PARSE_NONE As Integer = 0
Const SUPPRESSION_PARSE_FOUND As Integer = 1
Const SUPPRESSION_PARSE_UNAVAILABLE As Integer = -1
Const SUPPRESSION_SELECTOR_LIMIT As Integer = 4096
Const SUPPRESSION_SELECTOR_BYTES As Integer = 128
Const SUPPRESSION_PAYLOAD_BYTES As Integer = 65536

Type SuppressionParsedSelector
    Text As String
    BytePosition As Integer
End Type

Type SuppressionParsedDirective
    CommandText As String
    MarkerPosition As Integer
    CommandPosition As Integer
    KnownCommand As Integer
    Standalone As Integer
    HasReason As Integer
    SyntaxError As String
    ErrorPosition As Integer
    SelectorCount As Integer
    ReDim Selectors(Any) As SuppressionParsedSelector
End Type

' Positions are one-based UTF-8 byte offsets in the supplied comment fragment.
' The source collector owns decoding, lexical boundaries and editor columns.
Function SuppressionSyntaxSpace(ByRef TextIn As String, ByVal Position As Integer) As Integer
    If Position < 1 OrElse Position > Len(TextIn) Then Return 0
    Dim As Integer CodeByte = Asc(TextIn, Position)
    Return (CodeByte = 32 OrElse CodeByte = 9)
End Function

Function SuppressionSyntaxNameByte(ByVal CodeByte As Integer) As Integer
    Return ((CodeByte >= 65 AndAlso CodeByte <= 90) OrElse _
        (CodeByte >= 97 AndAlso CodeByte <= 122) OrElse _
        (CodeByte >= 48 AndAlso CodeByte <= 57) OrElse _
        CodeByte = 45 OrElse CodeByte = 95 OrElse CodeByte >= 128)
End Function

Function SuppressionSyntaxCommandKnown(ByRef CommandText As String) As Integer
    Select Case CommandText
    Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA", _
         "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE", _
         "DISABLE-FILE", "IGNORE-FILE", "ALLOW-FILE"
        Return -1
    End Select
    Return 0
End Function

' External code prefixes are literal ASCII names, not globs or rule-list
' expressions. The same check keeps an injected delimiter out of this policy.
Function SuppressionSyntaxExternalPrefixValid(ByRef PrefixText As String) As Integer
    If Len(PrefixText) = 0 OrElse Len(PrefixText) > SUPPRESSION_SELECTOR_BYTES Then Return 0
    For Position As Integer = 1 To Len(PrefixText)
        Dim As Integer CodeByte = Asc(PrefixText, Position)
        If CodeByte >= 128 OrElse SuppressionSyntaxNameByte(CodeByte) = 0 Then Return 0
    Next Position
    Return -1
End Function

Sub SuppressionSyntaxReset(ByRef Parsed As SuppressionParsedDirective)
    Parsed.CommandText = ""
    Parsed.MarkerPosition = 0: Parsed.CommandPosition = 0
    Parsed.KnownCommand = 0: Parsed.Standalone = 0: Parsed.HasReason = 0
    Parsed.SyntaxError = "": Parsed.ErrorPosition = 0
    Parsed.SelectorCount = 0
    Erase Parsed.Selectors
End Sub

Function SuppressionSyntaxAddSelector(ByRef Parsed As SuppressionParsedDirective, _
    ByRef TokenText As String, ByVal Position As Integer) As Integer
    If Parsed.SelectorCount >= SUPPRESSION_SELECTOR_LIMIT OrElse _
       Len(TokenText) > SUPPRESSION_SELECTOR_BYTES Then Return 0
    If Parsed.SelectorCount = 0 Then ReDim Parsed.Selectors(0 To 15)
    If Parsed.SelectorCount > UBound(Parsed.Selectors) Then _
        ReDim Preserve Parsed.Selectors(0 To (UBound(Parsed.Selectors) + 1) * 2 - 1)
    With Parsed.Selectors(Parsed.SelectorCount)
        .Text = UCase(TokenText)
        If .Text = "*" Then .Text = "ALL"
        .BytePosition = Position
    End With
    Parsed.SelectorCount += 1
    Return -1
End Function

' REASON is a separate field. In particular, ALL in an explanation is never
' allowed to donate a wildcard to the rule list.
Function SuppressionSyntaxReason(ByRef TextIn As String, ByVal FirstPosition As Integer, _
    ByRef Parsed As SuppressionParsedDirective) As Integer
    Dim As String UpperText = UCase(TextIn)
    Dim As Integer Position = FirstPosition
    ' The main tree's documented semicolon form separates the explanation
    ' from selectors. Its prose must not become additional rule names.
    Dim As Integer ReasonDelimiter = InStr(FirstPosition, TextIn, ";")
    ' The first owned delimiter starts the reason. A later semicolon is
    ' ordinary prose when REASON: has already introduced the explanation.
    Do
        Position = InStr(Position, UpperText, "REASON:")
        If Position = 0 OrElse (ReasonDelimiter > 0 AndAlso ReasonDelimiter < Position) Then Exit Do
        If Position = FirstPosition OrElse SuppressionSyntaxSpace(TextIn, Position - 1) OrElse _
           InStr(",);", Mid(TextIn, Position - 1, 1)) > 0 Then
            Parsed.HasReason = (Len(Trim(Mid(TextIn, Position + 7))) > 0)
            Dim As Integer LastPosition = Position - 1
            Do While LastPosition >= FirstPosition
                If SuppressionSyntaxSpace(TextIn, LastPosition) = 0 AndAlso _
                   Mid(TextIn, LastPosition, 1) <> ";" Then Exit Do
                LastPosition -= 1
            Loop
            Return LastPosition
        End If
        Position += 7
    Loop
    If ReasonDelimiter > 0 Then
        Parsed.HasReason = (Len(Trim(Mid(TextIn, ReasonDelimiter + 1))) > 0)
        Return ReasonDelimiter - 1
    End If
    Return Len(TextIn)
End Function

' A legacy NOLINT spelling is shared with other tools. Its first value must
' establish native ownership before it can outrank a later marker in prose.
Function SuppressionSyntaxLegacyOwned(ByRef CommentText As String, ByVal FirstPosition As Integer) As Integer
    Dim As String UpperText = UCase(CommentText)
    If Mid(UpperText, FirstPosition, 6) <> "NOLINT" Then Return 0
    Dim As Integer Position = FirstPosition + 6
    If Position <= Len(CommentText) Then
        If Mid(CommentText, Position, 1) <> "(" AndAlso Mid(CommentText, Position, 1) <> ":" AndAlso _
           SuppressionSyntaxSpace(CommentText, Position) = 0 Then Return 0
    End If
    Do While SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If Mid(CommentText, Position, 1) = ":" Then Position += 1
    Do While SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If Mid(CommentText, Position, 1) = "(" Then Position += 1
    Do While SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If Position > Len(CommentText) OrElse Mid(CommentText, Position, 1) = ")" OrElse _
       Mid(CommentText, Position, 1) = "#" Then Return -1
    If Mid(UpperText, Position, 3) = "FBL" Then Return -1
    Dim As Integer TokenPosition = Position
    Do While Position <= Len(CommentText)
        If SuppressionSyntaxSpace(CommentText, Position) OrElse InStr(",)", Mid(CommentText, Position, 1)) Then Exit Do
        Position += 1
        If Position - TokenPosition > SUPPRESSION_SELECTOR_BYTES Then Return 0
    Loop
    Dim As String TokenText = Mid(UpperText, TokenPosition, Position - TokenPosition)
    Return (TokenText = "*" OrElse TokenText = "ALL" OrElse TokenText = "REASON:")
End Function

' A second hash-delimited section belongs to other comment policies. Preserve
' its text without letting its rule-looking words or REASON field enter ours.
Function SuppressionSyntaxSectionEnd(ByRef CommentText As String, ByVal FirstPosition As Integer) As Integer
    Dim As Integer Position = FirstPosition
    Do
        Position = InStr(Position, CommentText, "#")
        If Position = 0 Then Return Len(CommentText)
        If Position = FirstPosition OrElse SuppressionSyntaxSpace(CommentText, Position - 1) OrElse _
           Mid(CommentText, Position - 1, 1) = ")" Then Return Position - 1
        Position += 1
    Loop
End Function

' A tool name in prose is not enough to establish intent. Without the colon,
' only a standalone marker followed by a recognized command is diagnosable.
' It remains invalid and can never enter the applied suppression list.
Function SuppressionSyntaxMissingColon(ByRef CommentText As String, _
    ByVal FirstPosition As Integer, ByRef Parsed As SuppressionParsedDirective) As Integer
    Dim As String UpperText = UCase(CommentText), MarkerText, CommandText
    For MarkerIndex As Integer = 0 To 1
        If MarkerIndex = 0 Then MarkerText = "FB-LINTER" Else MarkerText = "FBLINT"
        If Mid(UpperText, FirstPosition, Len(MarkerText)) <> MarkerText Then Continue For
        Dim As Integer ColonPosition = FirstPosition + Len(MarkerText), Position = ColonPosition
        If SuppressionSyntaxSpace(CommentText, Position) = 0 Then Continue For
        Do While SuppressionSyntaxSpace(CommentText, Position)
            Position += 1
        Loop
        If Mid(CommentText, Position, 1) = ":" Then Position += 1
        Do While SuppressionSyntaxSpace(CommentText, Position)
            Position += 1
        Loop
        If Mid(CommentText, Position, 1) = "(" Then Position += 1
        Do While SuppressionSyntaxSpace(CommentText, Position)
            Position += 1
        Loop
        Dim As Integer CommandPosition = Position
        Do While Position <= Len(CommentText)
            If SuppressionSyntaxNameByte(Asc(CommentText, Position)) = 0 Then Exit Do
            Position += 1
            If Position - CommandPosition > SUPPRESSION_SELECTOR_BYTES Then Return SUPPRESSION_PARSE_NONE
        Loop
        CommandText = Mid(UpperText, CommandPosition, Position - CommandPosition)
        If SuppressionSyntaxCommandKnown(CommandText) = 0 Then Continue For
        Parsed.MarkerPosition = FirstPosition: Parsed.Standalone = -1
        Parsed.CommandPosition = CommandPosition: Parsed.CommandText = CommandText
        Parsed.KnownCommand = -1: Parsed.ErrorPosition = ColonPosition
        Parsed.SyntaxError = "The suppression marker requires an adjacent colon."
        Return SUPPRESSION_PARSE_FOUND
    Next MarkerIndex
    Return SUPPRESSION_PARSE_NONE
End Function

' Embedded known directives remain accepted for older engineering comments.
' An unknown command is owned only when the marker begins the comment: prose
' such as "This mentions FBLINT: but ..." must not become a directive.
Function SuppressionSyntaxParse(ByRef CommentText As String, _
    ByRef Parsed As SuppressionParsedDirective) As Integer
    SuppressionSyntaxReset Parsed
    Dim As String UpperText = UCase(CommentText), MarkerText
    Dim As Integer FirstPosition = 1, Position, MarkerLength, CandidatePosition
    Dim As Integer LegacyNolint, CommandEnvelope, ListParenthesis, ListClosed
    Do While SuppressionSyntaxSpace(CommentText, FirstPosition)
        FirstPosition += 1
    Loop
    If SuppressionSyntaxLegacyOwned(CommentText, FirstPosition) Then
        Parsed.MarkerPosition = FirstPosition: MarkerLength = 6: LegacyNolint = -1
    End If
    For MarkerIndex As Integer = 0 To 1
        If LegacyNolint Then Exit For
        If MarkerIndex = 0 Then MarkerText = "FB-LINTER:" Else MarkerText = "FBLINT:"
        CandidatePosition = 1
        Do
            CandidatePosition = InStr(CandidatePosition, UpperText, MarkerText)
            If CandidatePosition = 0 Then Exit Do
            If CandidatePosition = 1 OrElse _
               SuppressionSyntaxNameByte(Asc(CommentText, CandidatePosition - 1)) = 0 Then
                If Parsed.MarkerPosition = 0 OrElse CandidatePosition < Parsed.MarkerPosition Then
                    Parsed.MarkerPosition = CandidatePosition
                    MarkerLength = Len(MarkerText)
                End If
                Exit Do
            End If
            CandidatePosition += Len(MarkerText)
        Loop
    Next MarkerIndex
    If Parsed.MarkerPosition = 0 Then
        If SuppressionSyntaxMissingColon(CommentText, FirstPosition, Parsed) = SUPPRESSION_PARSE_FOUND Then _
            Return SUPPRESSION_PARSE_FOUND
        Return SUPPRESSION_PARSE_NONE
    End If
    Parsed.Standalone = (Parsed.MarkerPosition = FirstPosition)
    Position = Parsed.MarkerPosition + MarkerLength
    Do While SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If LegacyNolint Then
        If Mid(CommentText, Position, 1) = ":" Then Position += 1
        Do While SuppressionSyntaxSpace(CommentText, Position)
            Position += 1
        Loop
        Parsed.CommandText = "DISABLE-LINE": Parsed.KnownCommand = -1
        Parsed.CommandPosition = Parsed.MarkerPosition
    Else
        If Mid(CommentText, Position, 1) = "(" Then
            CommandEnvelope = -1: Position += 1
            Do While SuppressionSyntaxSpace(CommentText, Position)
                Position += 1
            Loop
        End If
        Parsed.CommandPosition = Position
        Do While Position <= Len(CommentText)
            If SuppressionSyntaxNameByte(Asc(CommentText, Position)) = 0 Then Exit Do
            Position += 1
            If Position - Parsed.CommandPosition > SUPPRESSION_SELECTOR_BYTES Then Return SUPPRESSION_PARSE_UNAVAILABLE
        Loop
        Parsed.CommandText = UCase(Mid(CommentText, Parsed.CommandPosition, Position - Parsed.CommandPosition))
        Parsed.KnownCommand = SuppressionSyntaxCommandKnown(Parsed.CommandText)
        If Len(Parsed.CommandText) = 0 Then
            If Parsed.Standalone = 0 Then SuppressionSyntaxReset Parsed: Return SUPPRESSION_PARSE_NONE
            Parsed.SyntaxError = "Missing suppression command.": Parsed.ErrorPosition = Position
            Return SUPPRESSION_PARSE_FOUND
        End If
        If Parsed.KnownCommand = 0 Then
            If Parsed.Standalone = 0 Then SuppressionSyntaxReset Parsed: Return SUPPRESSION_PARSE_NONE
            Return SUPPRESSION_PARSE_FOUND
        End If
    End If
    Dim As String DirectiveText = Left(CommentText, SuppressionSyntaxSectionEnd(CommentText, Position))
    Dim As Integer LastPosition = SuppressionSyntaxReason(DirectiveText, Position, Parsed)
    If LastPosition - Position + 1 > SUPPRESSION_PAYLOAD_BYTES Then Return SUPPRESSION_PARSE_UNAVAILABLE
    Do While Position <= LastPosition AndAlso SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If Mid(CommentText, Position, 1) = "(" AndAlso Position <= LastPosition Then
        ListParenthesis = -1: Position += 1
    End If
    If CommandEnvelope Then
        Do While LastPosition >= Position AndAlso SuppressionSyntaxSpace(CommentText, LastPosition)
            LastPosition -= 1
        Loop
        If Mid(CommentText, LastPosition, 1) <> ")" Then
            Parsed.SyntaxError = "Unclosed suppression command.": Parsed.ErrorPosition = Parsed.MarkerPosition
            Return SUPPRESSION_PARSE_FOUND
        End If
        LastPosition -= 1
    End If
    Dim As Integer NeedSelector, TokenPosition
    Dim As String TokenText, Ch
    Do While Position <= LastPosition
        If SuppressionSyntaxSpace(CommentText, Position) Then Position += 1: Continue Do
        Ch = Mid(CommentText, Position, 1)
        If Ch = ")" AndAlso ListParenthesis Then
            ' Reject an incomplete list before NOLINT's trailing explanation
            ' can be accepted as prose. Invalid syntax must never suppress.
            If NeedSelector Then
                Parsed.SyntaxError = "Missing selector after comma.": Parsed.ErrorPosition = Position + 1
                ' Keep the existing end-of-section position when only padding
                ' follows the list. A foreign section starts after that padding.
                Dim As Integer TailPosition = Position + 1
                Do While TailPosition <= LastPosition AndAlso SuppressionSyntaxSpace(CommentText, TailPosition)
                    TailPosition += 1
                Loop
                If TailPosition > LastPosition Then Parsed.ErrorPosition = LastPosition + 1
                Return SUPPRESSION_PARSE_FOUND
            End If
            ListClosed = -1: Position += 1: Exit Do
        End If
        If Ch = "," Then
            If Parsed.SelectorCount = 0 OrElse NeedSelector Then
                Parsed.SyntaxError = "Missing selector before comma.": Parsed.ErrorPosition = Position
                Return SUPPRESSION_PARSE_FOUND
            End If
            NeedSelector = -1: Position += 1: Continue Do
        End If
        TokenPosition = Position
        Do While Position <= LastPosition
            Ch = Mid(CommentText, Position, 1)
            If SuppressionSyntaxSpace(CommentText, Position) OrElse InStr(",()", Ch) > 0 Then Exit Do
            Position += 1
        Loop
        If Position = TokenPosition Then
            Parsed.SyntaxError = "Unexpected suppression delimiter.": Parsed.ErrorPosition = Position
            Return SUPPRESSION_PARSE_FOUND
        End If
        TokenText = Mid(CommentText, TokenPosition, Position - TokenPosition)
        If SuppressionSyntaxAddSelector(Parsed, TokenText, TokenPosition) = 0 Then Return SUPPRESSION_PARSE_UNAVAILABLE
        NeedSelector = 0
    Loop
    Do While Position <= LastPosition AndAlso SuppressionSyntaxSpace(CommentText, Position)
        Position += 1
    Loop
    If ListParenthesis AndAlso ListClosed = 0 Then
        Parsed.SyntaxError = "Unclosed suppression selector list.": Parsed.ErrorPosition = LastPosition + 1
    ElseIf LegacyNolint AndAlso ListClosed AndAlso Position <= LastPosition Then
        ' NOLINT's closed native selector list may be followed by an ordinary
        ' explanation. It cannot donate additional selectors or ALL.
        Parsed.HasReason = (Len(Trim(Mid(CommentText, Position, LastPosition - Position + 1))) > 0)
    ElseIf Position <= LastPosition Then
        Parsed.SyntaxError = "Unexpected text after suppression selector list.": Parsed.ErrorPosition = Position
    ElseIf NeedSelector Then
        Parsed.SyntaxError = "Missing selector after comma.": Parsed.ErrorPosition = LastPosition + 1
    End If
    Return SUPPRESSION_PARSE_FOUND
End Function

' Applying a selector and diagnosing it are different operations. The raw
' tokens above retain every spelling; this projection admits only catalog
' identities and an explicit wildcard. Delimiter bytes cannot inject codes.
Function SuppressionSyntaxResolvedRules(ByRef Parsed As SuppressionParsedDirective, _
    ByRef CatalogText As String) As String
    Dim As String RulesText = "|", CatalogView = "|" + CatalogText + "|"
    If Parsed.KnownCommand = 0 OrElse Len(Parsed.SyntaxError) > 0 Then Return RulesText
    If Parsed.SelectorCount = 0 Then Return "|ALL|"
    For SelectorIndex As Integer = 0 To Parsed.SelectorCount - 1
        With Parsed.Selectors(SelectorIndex)
            If InStr(.Text, "|") Then Continue For
            If .Text <> "ALL" AndAlso InStr(CatalogView, "|" + .Text + "|") = 0 Then Continue For
            If InStr(RulesText, "|" + .Text + "|") = 0 Then RulesText += .Text + "|"
        End With
    Next SelectorIndex
    Return RulesText
End Function

#EndIf
' end of fb_linter_suppression_syntax.bi
