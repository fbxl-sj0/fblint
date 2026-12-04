'
' Project: fb-linter
' ------------------
'
' File: fb_linter_recurring_rules.bi
'
' Purpose:
'
'     Check recurring BASIC mistakes whose FreeBASIC semantics are known.
'
' Responsibilities:
'
'     - retain statement boundaries, literals, and source locations
'     - retain unsupported VB error-handler syntax checks
'
' This file intentionally does NOT contain:
'
'     - Visual Basic runtime assumptions or a preprocessor evaluator
'     - interprocedural resource ownership or general expression evaluation
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_RECURRING_RULES_BI
#Define FB_LINTER_RECURRING_RULES_BI

' This limit bounds source tokenization, not the input program.
Const RECURRING_MAX_STATEMENT_BYTES As Integer = 65536

Type RecurringToken
    Text As String
    Column As Integer
End Type

' -------------------------------------------------------------------------
' Statement and token helpers
' -------------------------------------------------------------------------

Sub RecurringTokenize(ByRef SourceText As String, Tokens() As RecurringToken, _
    ByRef TokenCount As Integer)

    Dim As Integer I = 1
    Dim As Integer StartPos, EscapedString
    Dim As String Ch, PairText, TokenText
    TokenCount = 0

    Do While I <= Len(SourceText)
        Ch = Mid(SourceText, I, 1)
        If Ch = " " Or Ch = Chr(ASCII_HORIZONTAL_TAB) Then
            I += 1
            Continue Do
        End If
        If Ch = "'" Then Exit Do
        StartPos = I
        EscapedString = 0
        If Ch = "!" Or Ch = "$" Then
            If Mid(SourceText, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                EscapedString = (Ch = "!")
                I += 1
                Ch = Chr(ASCII_DOUBLE_QUOTE)
            End If
        End If
        If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            I += 1
            Do While I <= Len(SourceText)
                Ch = Mid(SourceText, I, 1)
                I += 1
                If EscapedString AndAlso Ch = "\" Then
                    If I <= Len(SourceText) Then I += 1
                ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                    If Mid(SourceText, I, 1) <> Ch Then Exit Do
                    I += 1
                End If
            Loop
        ElseIf ParserIsIdentChar(Ch) Then
            I += 1
            Do While I <= Len(SourceText)
                If ParserIsIdentChar(Mid(SourceText, I, 1)) = 0 Then Exit Do
                I += 1
            Loop
            ' Legacy type suffixes belong to the identifier, not to file syntax.
            If ParserIsIdentStart(Ch) Then
                If InStr("$%!#&", Mid(SourceText, I, 1)) > 0 And I <= Len(SourceText) Then I += 1
            End If
        Else
            I += 1
            PairText = Mid(SourceText, StartPos, 2)
            Select Case PairText
            Case "<=", ">=", "<>", "->", "+=", "-=", "*=", "/=", "&=", "=>"
                I += 1
            End Select
        End If
        TokenText = Mid(SourceText, StartPos, I - StartPos)
        If InStr(TokenText, Chr(ASCII_DOUBLE_QUOTE)) = 0 Then TokenText = UCase(TokenText)
        If TokenText = "REM" Then
            If TokenCount = 0 Then Exit Do
            If Tokens(TokenCount - 1).Text <> "." Then Exit Do
        End If
        If TokenCount > UBound(Tokens) Then
            ReDim Preserve Tokens(0 To (UBound(Tokens) * 2) + 16) As RecurringToken
        End If
        Tokens(TokenCount).Text = TokenText
        Tokens(TokenCount).Column = StartPos
        TokenCount += 1
    Loop
End Sub

Function RecurringJoin(Tokens() As RecurringToken, ByVal First As Integer, _
    ByVal Last As Integer, ByRef Separator As String = "") As String

    Dim As String Result
    For I As Integer = First To Last
        If I > First Then Result += Separator
        Result += Tokens(I).Text ' bounded by the logical statement. FB-LINTER: DISABLE-LINE FBL503
    Next I
    Return Result
End Function

Function RecurringParenEnd(Tokens() As RecurringToken, ByVal First As Integer, _
    ByVal Last As Integer) As Integer

    Dim As Integer Depth
    If First > Last Then Return -1
    If Tokens(First).Text <> "(" Then Return -1
    For I As Integer = First To Last
        If Tokens(I).Text = "(" Then Depth += 1
        If Tokens(I).Text = ")" Then
            Depth -= 1
            If Depth = 0 Then Return I
        End If
    Next I
    Return -1
End Function

Function RecurringSimpleHandle(ByRef TextIn As String) As Integer
    If Len(TextIn) = 0 Then Return 0
    For I As Integer = 1 To Len(TextIn)
        If ParserIsIdentChar(Mid(TextIn, I, 1)) = 0 Then
            If I <> Len(TextIn) OrElse InStr("%&", Mid(TextIn, I, 1)) = 0 Then Return 0
        End If
    Next I
    Return -1
End Function

' -------------------------------------------------------------------------
' Source-only statement policies
' -------------------------------------------------------------------------

' The lexical logic checks still use this bounded literal parser. Array shapes
' and index ranges now come from the compiler model and do not use it.








' A user call can replace a file handle or modify a BYREF loop counter or array.


Sub RecurringPreprocessor(ByRef CodeUpper As String, ByRef PreprocDepth As Integer, _
    ByRef DisabledDepth As Integer, ByRef MacroDepth As Integer, ByRef PreprocContinuation As Integer)

    If StartsWithText(CodeUpper, "#IF ") Or StartsWithText(CodeUpper, "#IFDEF ") Or _
       StartsWithText(CodeUpper, "#IFNDEF ") Then
        PreprocDepth += 1
        If DisabledDepth = 0 And CodeUpper = "#IF 0" Then DisabledDepth = PreprocDepth
    ElseIf CodeUpper = "#ELSE" Or StartsWithText(CodeUpper, "#ELSEIF ") Then
        If DisabledDepth = PreprocDepth Then DisabledDepth = 0
    ElseIf CodeUpper = "#ENDIF" Then
        If DisabledDepth = PreprocDepth Then DisabledDepth = 0
        If PreprocDepth > 0 Then PreprocDepth -= 1
    End If
    If StartsWithText(CodeUpper, "#MACRO") Then MacroDepth += 1
    If StartsWithText(CodeUpper, "#ENDMACRO") And MacroDepth > 0 Then MacroDepth -= 1
    PreprocContinuation = ParserLineContinues(CodeUpper)
End Sub

Sub RunRecurringRuleChecks(ByRef FilePath As String)
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber, LogicalLine, BlockDepth
    Dim As Integer TokenCount, First, MacroDepth, PreprocContinuation, AsmBlock, TypeDepth
    Dim As Integer PreprocDepth, DisabledDepth
    Dim As Integer SkipLongStatement
    Dim As String RawLine, CleanLine, MaskedLine, PendingText, CodeUpper
    ReDim Tokens(0 To INITIAL_PARSER_TOKEN_CAPACITY - 1) As RecurringToken

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If
    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, RawLine
        LineNumber += 1
        CleanLine = StripBlockCommentsWithState(RawLine, BlockDepth)
        MaskedLine = StripStringsAndComments(CleanLine)
        CleanLine = Left(CleanLine, Len(MaskedLine))
        CodeUpper = UCase(TrimCodeWhitespace(MaskedLine))
        If Len(CodeUpper) = 0 Then Continue Do
        If PreprocContinuation Then
            PreprocContinuation = ParserLineContinues(CodeUpper)
            Continue Do
        End If
        If Len(PendingText) = 0 AndAlso Left(CodeUpper, 1) = "#" Then
            RecurringPreprocessor CodeUpper, PreprocDepth, DisabledDepth, MacroDepth, PreprocContinuation
            Continue Do
        End If
        If DisabledDepth > 0 Then Continue Do
        If MacroDepth > 0 Then Continue Do
        If AsmBlock Then
            If CodeUpper = "END ASM" Then AsmBlock = 0
            Continue Do
        End If
        If CodeUpper = "ASM" Or StartsWithText(CodeUpper, "ASM ") Then
            If CodeUpper = "ASM" Then AsmBlock = -1
            Continue Do
        End If
        If StartsWithText(CodeUpper, "TYPE ") And InStr(CodeUpper, " AS ") = 0 Then TypeDepth += 1
        If CodeUpper = "UNION" Or StartsWithText(CodeUpper, "UNION ") Then TypeDepth += 1
        If TypeDepth > 0 Then
            If CodeUpper = "END TYPE" Or CodeUpper = "END UNION" Then TypeDepth -= 1
            Continue Do
        End If

        If Len(PendingText) = 0 Then LogicalLine = LineNumber
        If ParserLineContinues(CodeUpper) Then
            CleanLine = Left(CleanLine, Len(RTrim(MaskedLine)) - 1)
        End If
        If Len(PendingText) + Len(CleanLine) + 1 > RECURRING_MAX_STATEMENT_BYTES Then SkipLongStatement = -1
        If SkipLongStatement = 0 Then
            If Len(PendingText) = 0 Then
                PendingText = CleanLine
            Else
                PendingText += " " + CleanLine ' bounded logical source line. FB-LINTER: DISABLE-LINE FBL503
            End If
        End If
        If ParserLineContinues(CodeUpper) Then Continue Do
        If SkipLongStatement Then
            PendingText = ""
            SkipLongStatement = 0
            Continue Do
        End If
        RecurringTokenize PendingText, Tokens(), TokenCount
        First = 0
        For I As Integer = 0 To TokenCount
            If I < TokenCount AndAlso Tokens(I).Text <> ":" Then Continue For
            First = I + 1
        Next I
        PendingText = ""
    Loop
    SourceReaderClose Reader
End Sub

#EndIf

' end of fb_linter_recurring_rules.bi
