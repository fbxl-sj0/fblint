' Project: fb-linter
' File: fb_linter_source_lexing.bi
' Purpose: Mask source comments without changing physical token coordinates.
' Responsibilities: Nested comments, string boundaries and optional literal retention.
' This file intentionally does NOT resolve symbols or evaluate preprocessing.
'
' The caller owns the block-comment and OPTION ESCAPE state. Unsupported
' literal boundaries return failure instead of shifting subsequent columns.
' Included-header and call-site consumers share this lexer, not separate
' approximations of quote/comment syntax.
' RemKeywordActive can come from the compiler's committed keyword state.
' Its default retains the existing callers' ordinary REM comment convention.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SOURCE_LEXING_BI
#Define FB_LINTER_SOURCE_LEXING_BI

' Optional comment tags preserve outer comment boundaries without copying a
' second lexer into security consumers. Nested blocks belong to one comment.
Const SOURCE_COMMENT_BLOCK_FIRST As Integer = 1
Const SOURCE_COMMENT_BLOCK_TEXT As Integer = 2
Const SOURCE_COMMENT_BLOCK_LAST As Integer = 3
Const SOURCE_COMMENT_LINE_FIRST As Integer = 4
Const SOURCE_COMMENT_LINE_TEXT As Integer = 5

' Shared quote boundaries remain owned by the source masker. Native literal
' policies use their compiler token and join records independently.
Function StringLiteralQuotedEnd(ByRef SourceLine As String, _
    ByVal OpenPosition As Integer, ByVal EscapesActive As Integer) _
    As Integer

    Dim As Integer Position
    Dim As String Character

    Position = OpenPosition
    If Mid(SourceLine, Position, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then Return 0
    Position += 1

    Do While Position <= Len(SourceLine)
        Character = Mid(SourceLine, Position, 1)
        If EscapesActive <> 0 AndAlso Character = "\" Then
            ' The lexer consumes the character after an escape introducer.
            ' Doubled quotes are accepted in both escaped and plain literals.
            Position += 2
        ElseIf Character = Chr(ASCII_DOUBLE_QUOTE) Then
            If Position < Len(SourceLine) AndAlso _
               Mid(SourceLine, Position + 1, 1) = _
                   Chr(ASCII_DOUBLE_QUOTE) Then
                Position += 2
            Else
                Return Position
            End If
        Else
            Position += 1
        End If
    Loop
    Return 0
End Function

Function StringLiteralEndPosition(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal OptionEscapeActive As Integer) _
    As Integer

    Dim As Integer EndPosition
    Dim As String Character

    Character = Mid(SourceLine, StartPosition, 1)
    If Character = "!" OrElse Character = "$" Then
        Return StringLiteralQuotedEnd(SourceLine, StartPosition + 1, _
            (Character = "!"))
    End If
    EndPosition = StringLiteralQuotedEnd(SourceLine, StartPosition, _
        OptionEscapeActive)
    If EndPosition > 0 AndAlso OptionEscapeActive = 0 Then
        ' OPTION ESCAPE can arrive through an include or conditional branch.
        ' A changed closing-quote boundary makes a plain token uncertain.
        If EndPosition <> StringLiteralQuotedEnd( _
           SourceLine, StartPosition, -1) Then Return -1
    End If
    Return EndPosition
End Function

Function SourceLiteralEnd(ByRef SourceLine As String, ByVal Position As Integer, _
    ByVal OptionEscapeActive As Integer, ByVal KnownNoEscape As Integer = 0) As Integer
    If KnownNoEscape = 0 Then Return StringLiteralEndPosition(SourceLine, Position, OptionEscapeActive)
    ' A compiler-confirmed modern fb module cannot enable legacy OPTION ESCAPE.
    ' Explicit !/$ prefixes still own their escape mode. Other callers retain
    ' the conservative boundary check for unknown legacy include state.
    Select Case Mid(SourceLine, Position, 1)
    Case "!": Return StringLiteralQuotedEnd(SourceLine, Position + 1, -1)
    Case "$": Return StringLiteralQuotedEnd(SourceLine, Position + 1, 0)
    End Select
    Return StringLiteralQuotedEnd(SourceLine, Position, 0)
End Function

Function SourceMaskLine(ByRef SourceLine As String, _
    ByRef BlockDepth As Integer, ByRef OptionEscapeActive As Integer, _
    ByRef MaskOut As String, ByVal KeepLiterals As Integer = 0, ByVal KnownNoEscape As Integer = 0, _
    ByVal CommentTags As String Ptr = 0, ByVal RemKeywordActive As Integer = -1, _
    ByVal DiscardContinuations As Integer = 0, ByVal ContinuationByte As Integer Ptr = 0) As Integer

    Dim As Integer Position
    Dim As Integer LiteralEnd
    Dim As Integer WordEnd
    Dim As String PairText
    Dim As String WordText

    MaskOut = UCase(SourceLine)
    If CommentTags <> 0 Then *CommentTags = String(Len(SourceLine), Chr(0))
    If ContinuationByte <> 0 Then *ContinuationByte = 0
    Position = 1
    Do While Position <= Len(SourceLine)
        PairText = Mid(SourceLine, Position, 2)
        If PairText = "/'" Then
            If BlockDepth >= MAX_STACK_DEPTH Then Return 0
            If CommentTags <> 0 Then
                Mid(*CommentTags, Position, 2) = Chr(SOURCE_COMMENT_BLOCK_TEXT) + Chr(SOURCE_COMMENT_BLOCK_TEXT)
                If BlockDepth = 0 Then Mid(*CommentTags, Position, 1) = Chr(SOURCE_COMMENT_BLOCK_FIRST)
            End If
            BlockDepth += 1
            Mid(MaskOut, Position, 2) = "  "
            Position += 2
            Continue Do
        End If
        If BlockDepth > 0 Then
            If PairText = "'/" Then
                BlockDepth -= 1
                If CommentTags <> 0 Then
                    Mid(*CommentTags, Position, 2) = Chr(SOURCE_COMMENT_BLOCK_TEXT) + Chr(SOURCE_COMMENT_BLOCK_TEXT)
                    If BlockDepth = 0 Then Mid(*CommentTags, Position + 1, 1) = Chr(SOURCE_COMMENT_BLOCK_LAST)
                End If
                Mid(MaskOut, Position, 2) = "  "
                Position += 2
            Else
                If CommentTags <> 0 Then Mid(*CommentTags, Position, 1) = Chr(SOURCE_COMMENT_BLOCK_TEXT)
                Mid(MaskOut, Position, 1) = " "
                Position += 1
            End If
            Continue Do
        End If
        If Mid(SourceLine, Position, 1) = "'" Then
            If CommentTags <> 0 Then
                Mid(*CommentTags, Position) = Chr(SOURCE_COMMENT_LINE_FIRST) + _
                    String(Len(SourceLine) - Position, Chr(SOURCE_COMMENT_LINE_TEXT))
            End If
            Mid(MaskOut, Position) = Space(Len(SourceLine) - Position + 1)
            Exit Do
        End If
        LiteralEnd = SourceLiteralEnd(SourceLine, Position, OptionEscapeActive, KnownNoEscape)
        If LiteralEnd < 0 Then Return 0
        If LiteralEnd = 0 AndAlso (Mid(SourceLine, Position, 1) = Chr(ASCII_DOUBLE_QUOTE) OrElse _
           ((Mid(SourceLine, Position, 1) = "!" OrElse Mid(SourceLine, Position, 1) = "$") AndAlso _
            Mid(SourceLine, Position + 1, 1) = Chr(ASCII_DOUBLE_QUOTE))) Then
            ' Do not turn the tail of an unterminated literal into a comment.
            Return 0
        End If
        If LiteralEnd > 0 Then
            If KeepLiterals <> 0 Then
                ' Include filenames remain case-preserving source spelling.
                Mid(MaskOut, Position, LiteralEnd - Position + 1) = _
                    Mid(SourceLine, Position, LiteralEnd - Position + 1)
            Else
                Mid(MaskOut, Position, LiteralEnd - Position + 1) = _
                    "?" + Space(LiteralEnd - Position)
            End If
            Position = LiteralEnd + 1
            Continue Do
        End If
        If ParserIsIdentStart(Mid(SourceLine, Position, 1)) <> 0 Then
            WordEnd = Position + 1
            Do While WordEnd <= Len(SourceLine)
                If ParserIsIdentChar(Mid(SourceLine, WordEnd, 1)) = 0 Then Exit Do
                WordEnd += 1
            Loop
            WordText = Mid(MaskOut, Position, WordEnd - Position)
            If DiscardContinuations AndAlso WordText = "_" AndAlso Mid(SourceLine, WordEnd, 2) <> "##" Then
                ' lexNextToken discards the rest of a physical line after a
                ' lone underscore. A pasted token or _value is not a marker.
                If ContinuationByte <> 0 Then *ContinuationByte = Position
                Mid(MaskOut, Position) = Space(Len(SourceLine) - Position + 1)
                Exit Do
            End If
            ' The native identifier lexer consumes a type suffix before
            ' resolving keywords. REM$ and the other suffixed forms are
            ' identifiers, not comments; ## is the distinct macro operator.
            If WordText = "REM" Then
                Select Case Mid(SourceLine, WordEnd, 1)
                Case "%", "&", "!", "$"
                    WordText += Mid(SourceLine, WordEnd, 1)
                    WordEnd += 1
                Case "#"
                    If Mid(SourceLine, WordEnd + 1, 1) <> "#" Then
                        WordText += "#": WordEnd += 1
                    End If
                End Select
            End If
            ' REM is a whole keyword, not a whitespace-delimited prefix.
            ' The native lexer consumes the remainder even when a colon,
            ' punctuation or an unmatched quote follows the keyword.
            If WordText = "REM" AndAlso RemKeywordActive Then
                If CommentTags <> 0 Then
                    Mid(*CommentTags, Position) = Chr(SOURCE_COMMENT_LINE_FIRST) + _
                        String(Len(SourceLine) - Position, Chr(SOURCE_COMMENT_LINE_TEXT))
                End If
                Mid(MaskOut, Position) = Space(Len(SourceLine) - Position + 1)
                Exit Do
            End If
            Position = WordEnd
        Else
            Position += 1
        End If
    Loop
    WordText = Trim(MaskOut)
    If WordText = "OPTION ESCAPE" Then OptionEscapeActive = -1
    If WordText = "OPTION NOESCAPE" Then OptionEscapeActive = 0
    Return -1
End Function

#EndIf
' end of fb_linter_source_lexing.bi
