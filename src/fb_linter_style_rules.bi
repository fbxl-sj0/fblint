'
' Project: fb-linter style analysis
' ---------------------------------
'
' File: fb_linter_style_rules.bi
'
' Purpose:
'
'     Check indentation, horizontal whitespace, and selected identifier style
'     without confusing strings, comments, continuations, or preprocessor
'     bodies for code. This is a private include owned by fb_linter.bas.
'
' Responsibilities:
'
'     - validate configurable space-based indentation levels
'     - compare block bodies and boundary keywords with their opening lines
'     - check comma spacing outside strings and comments
'     - inspect compiler-bound declarations for visually ambiguous names
'     - describe deterministic style repairs to the opt-in fix pass
'     - abandon structural facts when conditional preprocessing makes them unknown
'
' This file intentionally does NOT contain:
'
'     - ambiguous tab expansion or whole-file source formatting
'     - expression operator-precedence analysis
'     - policy for tab expansion or generated external bindings
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

Type StyleBlockFrame
    BlockKind As String
    IndentSpaces As Integer
    IndentReliable As Integer
End Type

' -------------------------------------------------------------------------
' Source masking and indentation helpers
' -------------------------------------------------------------------------

Function StyleMaskStringsAndComments(ByRef LineText As String, _
    ByRef BlockCommentDepth As Integer) As String

    Dim As String Result
    Dim As String Ch
    Dim As String PairText
    Dim As Integer I
    Dim As Integer InString
    Dim As Integer EscapedString

    Result = Space(Len(LineText))
    I = 1

    Do While I <= Len(LineText)
        Ch = Mid(LineText, I, 1)
        PairText = ""

        If I < Len(LineText) Then
            PairText = Mid(LineText, I, 2)
        End If

        If BlockCommentDepth > 0 Then
            If PairText = "/'" Then
                BlockCommentDepth += 1
                I += 2
            ElseIf PairText = "'/" Then
                BlockCommentDepth -= 1
                I += 2
            Else
                I += 1
            End If
        ElseIf InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 1

                If I <= Len(LineText) Then
                    I += 1
                End If
            ElseIf Ch = """" Then
                If EscapedString = 0 AndAlso I < Len(LineText) AndAlso _
                   Mid(LineText, I + 1, 1) = """" Then
                    I += 2
                Else
                    InString = 0
                    EscapedString = 0
                    I += 1
                End If
            Else
                I += 1
            End If
        ElseIf PairText = "/'" Then
            BlockCommentDepth += 1
            I += 2
        ElseIf Ch = "'" Then
            Exit Do
        ElseIf Ch = """" Then
            InString = -1
            EscapedString = 0

            If I > 1 Then
                If Mid(LineText, I - 1, 1) = "!" Then EscapedString = -1
            End If

            I += 1
        Else
            ' Result has the source line's exact length and I is bounded by that length. FB-LINTER: DISABLE-NEXT-LINE FBL514
            Mid(Result, I, 1) = Ch
            I += 1
        End If
    Loop

    Return Result
End Function

Function StyleLeadingIndent(ByRef LineText As String, _
    ByRef HasIndentTab As Integer) As Integer

    Dim As Integer I
    Dim As String Ch

    HasIndentTab = 0

    For I = 1 To Len(LineText)
        Ch = Mid(LineText, I, 1)

        If Ch = " " Then
            Continue For
        ElseIf Ch = Chr(ASCII_HORIZONTAL_TAB) Then
            HasIndentTab = -1
        Else
            Return I - 1
        End If
    Next I

    Return Len(LineText)
End Function

Function StyleLineIsLabel(ByRef CodeUpper As String) As Integer
    Dim As String Work
    Dim As String Ch
    Dim As Integer I

    Work = TrimCodeWhitespace(CodeUpper)

    If Len(Work) < 2 Then Return 0
    If Right(Work, 1) <> ":" Then Return 0

    For I = 1 To Len(Work) - 1
        Ch = Mid(Work, I, 1)

        If IsCodeIdentifierChar(Ch) = 0 AndAlso Ch <> "." Then
            Return 0
        End If
    Next I

    Return -1
End Function

Function StyleLineIsAccessLabel(ByRef CodeUpper As String) As Integer
    Dim As String Work

    Work = UCase(TrimCodeWhitespace(CodeUpper))

    If Work = "PRIVATE:" Then Return -1
    If Work = "PROTECTED:" Then Return -1
    If Work = "PUBLIC:" Then Return -1

    Return 0
End Function

Function StyleIsConditionalDirective(ByRef CodeUpper As String) As Integer
    If StartsWithText(CodeUpper, "#IF") Then Return -1
    If StartsWithText(CodeUpper, "#ELSE") Then Return -1
    If StartsWithText(CodeUpper, "#ENDIF") Then Return -1

    Return 0
End Function

Function StyleEndsWithKeyword(ByRef CodeUpper As String, _
    ByRef KeywordText As String) As Integer

    Dim As String Work
    Dim As Integer PrefixLength

    Work = TrimCodeWhitespace(CodeUpper)

    If Len(Work) < Len(KeywordText) Then Return 0
    If Right(Work, Len(KeywordText)) <> KeywordText Then Return 0

    PrefixLength = Len(Work) - Len(KeywordText)

    If PrefixLength = 0 Then Return -1
    If IsCodeIdentifierChar(Mid(Work, PrefixLength, 1)) = 0 Then Return -1

    Return 0
End Function

Declare Function StyleLineEndsWithContinuation( _
    ByRef CodeText As String) As Integer

Function StyleWithoutContinuation(ByRef CodeText As String) As String
    Dim As String Work

    Work = RTrim(CodeText)

    If StyleLineEndsWithContinuation(Work) Then
        Work = RTrim(Left(Work, Len(Work) - 1))
    End If

    Return Work
End Function

Function StyleLineEndsWithContinuation(ByRef CodeText As String) As Integer
    Dim As String PreviousChar
    Dim As String Work

    Work = TrimCodeWhitespace(CodeText)

    If Len(Work) < 2 OrElse Right(Work, 1) <> "_" Then Return 0

    PreviousChar = Mid(Work, Len(Work) - 1, 1)

    If PreviousChar = " " OrElse _
       PreviousChar = Chr(ASCII_HORIZONTAL_TAB) Then
        Return -1
    End If

    Return 0
End Function

' -------------------------------------------------------------------------
' Block classification
' -------------------------------------------------------------------------

Function StyleClosingBlockKind(ByRef CodeUpper As String) As String
    If IsRoutineEnd(CodeUpper) Then Return "ROUTINE"
    If StartsWithText(CodeUpper, "END IF") OrElse _
       StartsWithText(CodeUpper, "ENDIF") Then Return "IF"
    If StartsWithText(CodeUpper, "END SELECT") OrElse _
       StartsWithText(CodeUpper, "ENDSELECT") Then Return "SELECT"
    If CodeStartsWithKeyword(CodeUpper, "NEXT") Then Return "FOR"
    If CodeStartsWithKeyword(CodeUpper, "LOOP") Then Return "DO"
    If CodeStartsWithKeyword(CodeUpper, "WEND") Then Return "WHILE"
    If StartsWithText(CodeUpper, "END TYPE") Then Return "TYPE"
    If StartsWithText(CodeUpper, "END UNION") Then Return "UNION"
    If StartsWithText(CodeUpper, "END ENUM") Then Return "ENUM"
    If StartsWithText(CodeUpper, "END NAMESPACE") Then Return "NAMESPACE"
    If StartsWithText(CodeUpper, "END SCOPE") Then Return "SCOPE"
    If StartsWithText(CodeUpper, "END WITH") Then Return "WITH"

    Return ""
End Function

Function StyleOpeningBlockKind(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = TrimCodeWhitespace(CodeUpper)

    /'
        FUNCTION, PROPERTY, and OPERATOR also name the current routine result.
        An assignment to that result is a statement, not a nested declaration.
    '/
    If StartsWithText(Work, "FUNCTION =") OrElse _
       StartsWithText(Work, "FUNCTION=") OrElse _
       StartsWithText(Work, "PROPERTY =") OrElse _
       StartsWithText(Work, "PROPERTY=") OrElse _
       StartsWithText(Work, "OPERATOR =") OrElse _
       StartsWithText(Work, "OPERATOR=") Then
        Return ""
    End If

    If Len(RoutineStartName(Work)) <> 0 Then Return "ROUTINE"

    If (CodeStartsWithKeyword(Work, "IF") OrElse StartsWithText(Work, "IF(")) AndAlso _
       StyleEndsWithKeyword(Work, "THEN") Then
        Return "IF"
    End If

    If StartsWithText(Work, "SELECT CASE") Then Return "SELECT"
    If CodeStartsWithKeyword(Work, "FOR") Then Return "FOR"
    If CodeStartsWithKeyword(Work, "DO") Then Return "DO"
    If CodeStartsWithKeyword(Work, "WHILE") Then Return "WHILE"
    If CodeStartsWithKeyword(Work, "WITH") Then Return "WITH"
    If Work = "SCOPE" Then Return "SCOPE"
    If CodeStartsWithKeyword(Work, "NAMESPACE") Then Return "NAMESPACE"
    If CodeStartsWithKeyword(Work, "UNION") Then Return "UNION"
    If CodeStartsWithKeyword(Work, "ENUM") Then Return "ENUM"
    /'
        Compatibility dialects permit one-line TYPE aliases. A block TYPE has
        no AS clause on its opening line, so aliases must not alter the stack.
    '/
    If CodeStartsWithKeyword(Work, "TYPE") AndAlso _
       InStr(Work, " AS ") = 0 Then
        Return "TYPE"
    End If

    Return ""
End Function

Function StyleMiddleBlockKind(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = TrimCodeWhitespace(CodeUpper)

    If Work = "ELSE" Then Return "IF"

    If CodeStartsWithKeyword(Work, "ELSEIF") AndAlso _
       StyleEndsWithKeyword(Work, "THEN") Then
        Return "IF"
    End If

    If CodeStartsWithKeyword(Work, "CASE") Then Return "CASE"
    If Work = "PRIVATE" OrElse Work = "PROTECTED" OrElse _
       Work = "PUBLIC" Then Return "ACCESS"

    Return ""
End Function

' -------------------------------------------------------------------------
' Whitespace diagnostics
' -------------------------------------------------------------------------

Sub StyleReportFixableFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal FindingColumn As Integer, _
    ByVal StartColumn As Integer, ByVal RemoveLength As Integer, _
    ByRef ReplacementText As String, ByRef RuleId As String, _
    ByRef Message As String)

    If FixCollectionMode <> 0 Then
        RecordSourceFix FilePath, LineNumber, StartColumn, RemoveLength, _
            ReplacementText, RuleId
    Else
        AddFinding FilePath, LineNumber, FindingColumn, RuleId, _
            SEVERITY_WARNING, "format", Message
    End If
End Sub

Sub StyleCheckCommaSpacing(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByRef LineText As String, ByRef MaskedLine As String)

    Dim As String Ch
    Dim As String PreviousChar
    Dim As String PreviousCodeChar
    Dim As String NextChar
    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer PreviousCodePosition

    For I = 1 To Len(MaskedLine)
        Ch = Mid(MaskedLine, I, 1)

        If Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth > 0 Then ParenthesisDepth -= 1
        ElseIf Ch = "," Then
            PreviousChar = ""
            NextChar = ""

            /'
                MaskedLine establishes that the comma is code. Read adjacent
                characters from the original line so a masked string argument
                is not mistaken for whitespace before the comma.
            '/
            If I > 1 Then PreviousChar = Mid(LineText, I - 1, 1)
            If I < Len(LineText) Then NextChar = Mid(LineText, I + 1, 1)

            If ParenthesisDepth > 0 AndAlso _
               (PreviousChar = " " OrElse _
                PreviousChar = Chr(ASCII_HORIZONTAL_TAB)) Then
                PreviousCodePosition = I - 1

                Do While PreviousCodePosition > 0
                    PreviousCodeChar = Mid(LineText, PreviousCodePosition, 1)

                    If PreviousCodeChar <> " " AndAlso _
                       PreviousCodeChar <> Chr(ASCII_HORIZONTAL_TAB) Then
                        Exit Do
                    End If

                    PreviousCodePosition -= 1
                Loop

                /'
                    Empty arguments use adjacent commas. Spacing after the
                    first comma must not simultaneously count as space before
                    the second comma.
                '/
                If PreviousCodeChar <> "," AndAlso _
                   PreviousCodeChar <> "(" Then
                    StyleReportFixableFinding FilePath, LineNumber, I - 1, _
                        PreviousCodePosition + 1, _
                        I - PreviousCodePosition - 1, "", "FBL018", _
                        "Remove whitespace immediately before a comma inside parentheses."
                End If
            End If

            If Len(NextChar) <> 0 AndAlso _
               NextChar <> " " AndAlso _
               NextChar <> Chr(ASCII_HORIZONTAL_TAB) AndAlso _
               NextChar <> "," AndAlso _
               NextChar <> ")" AndAlso _
               NextChar <> ";" Then
                StyleReportFixableFinding FilePath, LineNumber, I + 1, _
                    I + 1, 0, " ", "FBL019", "Add whitespace after a comma."
            End If
        End If
    Next I
End Sub

Function StyleProcessClosingLine(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal IndentSpaces As Integer, _
    ByVal CanCompareIndent As Integer, ByRef WorkCode As String, _
    Frames() As StyleBlockFrame, ByRef FrameCount As Integer) As Integer

    Dim As String ClosingKind
    Dim As Integer CloseCount
    Dim As Integer ScanPosition
    Dim As Integer ExpectedFrameIndex
    Dim As Integer MultiCloseMatches

    ClosingKind = StyleClosingBlockKind(WorkCode)

    If Len(ClosingKind) = 0 Then Return 0

    If ClosingKind = "SELECT" AndAlso FrameCount > 0 Then
        If Frames(FrameCount - 1).BlockKind = "CASE" Then
            FrameCount -= 1
        End If
    End If

    If ClosingKind = "TYPE" AndAlso FrameCount > 0 Then
        If Frames(FrameCount - 1).BlockKind = "ACCESS" Then
            FrameCount -= 1
        End If
    End If

    If FrameCount = 0 Then Return -1

    If Frames(FrameCount - 1).BlockKind <> ClosingKind Then
        FrameCount = 0
        Return -1
    End If

    CloseCount = 1

    If ClosingKind = "FOR" Then
        For ScanPosition = 1 To Len(WorkCode)
            If Mid(WorkCode, ScanPosition, 1) = "," Then CloseCount += 1
        Next ScanPosition
    End If

    /'
        NEXT counter1, counter2 closes nested FOR blocks from inner to outer.
        When every named counter maps to the contiguous FOR frames at the top
        of the style stack, established source may align the closing line with
        either the outer frame or the innermost frame. Both forms express the
        same combined terminator and should remain style-clean.
    '/
    ExpectedFrameIndex = FrameCount - 1
    MultiCloseMatches = 0

    If CloseCount > 1 AndAlso CloseCount <= FrameCount Then
        MultiCloseMatches = -1

        For ScanPosition = FrameCount - CloseCount To FrameCount - 1
            If Frames(ScanPosition).BlockKind <> ClosingKind Then
                MultiCloseMatches = 0
                Exit For
            End If
        Next ScanPosition

        If MultiCloseMatches <> 0 Then
            ExpectedFrameIndex = FrameCount - CloseCount
        End If
    End If

    If CanCompareIndent <> 0 AndAlso _
       Frames(ExpectedFrameIndex).IndentReliable <> 0 AndAlso _
       IndentSpaces <> Frames(ExpectedFrameIndex).IndentSpaces Then
        If MultiCloseMatches = 0 OrElse _
           IndentSpaces <> Frames(FrameCount - 1).IndentSpaces Then
            StyleReportFixableFinding FilePath, LineNumber, 1, 1, _
                IndentSpaces, Space(Frames(ExpectedFrameIndex).IndentSpaces), _
                "FBL017", _
                "Closing block indentation does not match its opening line."
        End If
    End If

    FrameCount -= 1
    CloseCount -= 1

    Do While CloseCount > 0 AndAlso FrameCount > 0
        If Frames(FrameCount - 1).BlockKind <> ClosingKind Then Exit Do
        FrameCount -= 1
        CloseCount -= 1
    Loop

    Return -1
End Function

Function StyleProcessMiddleLine(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal IndentSpaces As Integer, _
    ByVal CanCompareIndent As Integer, ByVal IndentWidth As Integer, _
    ByRef WorkCode As String, _
    Frames() As StyleBlockFrame, ByRef FrameCount As Integer) As Integer

    Dim As String MiddleKind
    Dim As Integer ExpectedIndent
    Dim As Integer HadPreviousAccess
    Dim As Integer HadPreviousCase
    Dim As Integer PreviousAccessIndent
    Dim As Integer PreviousCaseIndent
    Dim As Integer PreviousAccessReliable
    Dim As Integer PreviousCaseReliable
    Dim As Integer ExpectedIndentReliable

    MiddleKind = StyleMiddleBlockKind(WorkCode)

    If Len(MiddleKind) = 0 Then Return 0

    If MiddleKind = "CASE" Then
        If FrameCount > 0 Then
            If Frames(FrameCount - 1).BlockKind = "CASE" Then
                HadPreviousCase = -1
                PreviousCaseIndent = Frames(FrameCount - 1).IndentSpaces
                PreviousCaseReliable = Frames(FrameCount - 1).IndentReliable
                FrameCount -= 1
            End If
        End If

        If FrameCount = 0 OrElse _
           Frames(FrameCount - 1).BlockKind <> "SELECT" Then
            FrameCount = 0
            Return -1
        End If

        /'
            FreeBASIC projects commonly either align Case with Select Case or
            indent it by one level. Accept both established forms, then require
            every clause in one Select block to use the first clause's form.
        '/
        If HadPreviousCase <> 0 Then
            ExpectedIndent = PreviousCaseIndent
            ExpectedIndentReliable = PreviousCaseReliable And CanCompareIndent
        ElseIf IndentSpaces = Frames(FrameCount - 1).IndentSpaces OrElse _
               IndentSpaces = Frames(FrameCount - 1).IndentSpaces + _
                   IndentWidth Then
            ExpectedIndent = IndentSpaces
            ExpectedIndentReliable = _
                Frames(FrameCount - 1).IndentReliable And CanCompareIndent
        Else
            ExpectedIndent = Frames(FrameCount - 1).IndentSpaces + _
                IndentWidth
            ExpectedIndentReliable = _
                Frames(FrameCount - 1).IndentReliable And CanCompareIndent
        End If

        If ExpectedIndentReliable <> 0 AndAlso _
           IndentSpaces <> ExpectedIndent Then
            StyleReportFixableFinding FilePath, LineNumber, 1, 1, _
                IndentSpaces, Space(ExpectedIndent), "FBL016", _
                "Case clause indentation is inconsistent within its Select Case block."
        End If

        ' Frames is a fixed-size local work stack and therefore cannot be empty. FB-LINTER: DISABLE-NEXT-LINE FBL-ARR-004
        If FrameCount <= UBound(Frames) Then
            Frames(FrameCount).BlockKind = "CASE"
            Frames(FrameCount).IndentSpaces = ExpectedIndent
            Frames(FrameCount).IndentReliable = ExpectedIndentReliable
            FrameCount += 1
        End If

        Return -1
    End If

    If MiddleKind = "ACCESS" Then
        If FrameCount > 0 Then
            If Frames(FrameCount - 1).BlockKind = "ACCESS" Then
                HadPreviousAccess = -1
                PreviousAccessIndent = Frames(FrameCount - 1).IndentSpaces
                PreviousAccessReliable = _
                    Frames(FrameCount - 1).IndentReliable
                FrameCount -= 1
            End If
        End If

        If FrameCount = 0 OrElse _
           Frames(FrameCount - 1).BlockKind <> "TYPE" Then
            Return -1
        End If

        /'
            Access labels are commonly aligned with Type or indented once.
            Members below the label form the next indentation level.
        '/
        If HadPreviousAccess <> 0 Then
            ExpectedIndent = PreviousAccessIndent
            ExpectedIndentReliable = PreviousAccessReliable And _
                CanCompareIndent
        ElseIf IndentSpaces = Frames(FrameCount - 1).IndentSpaces OrElse _
               IndentSpaces = Frames(FrameCount - 1).IndentSpaces + _
                   IndentWidth Then
            ExpectedIndent = IndentSpaces
            ExpectedIndentReliable = _
                Frames(FrameCount - 1).IndentReliable And CanCompareIndent
        Else
            ExpectedIndent = Frames(FrameCount - 1).IndentSpaces + _
                IndentWidth
            ExpectedIndentReliable = _
                Frames(FrameCount - 1).IndentReliable And CanCompareIndent
        End If

        If ExpectedIndentReliable <> 0 AndAlso _
           IndentSpaces <> ExpectedIndent Then
            StyleReportFixableFinding FilePath, LineNumber, 1, 1, _
                IndentSpaces, Space(ExpectedIndent), "FBL016", _
                "Access label indentation is inconsistent within its Type block."
        End If

        ' Frames is a fixed-size local work stack and therefore cannot be empty. FB-LINTER: DISABLE-NEXT-LINE FBL-ARR-004
        If FrameCount <= UBound(Frames) Then
            Frames(FrameCount).BlockKind = "ACCESS"
            Frames(FrameCount).IndentSpaces = ExpectedIndent
            Frames(FrameCount).IndentReliable = ExpectedIndentReliable
            FrameCount += 1
        End If

        Return -1
    End If

    If FrameCount = 0 OrElse _
       Frames(FrameCount - 1).BlockKind <> "IF" Then
        FrameCount = 0
        Return -1
    End If

    If CanCompareIndent <> 0 AndAlso _
       Frames(FrameCount - 1).IndentReliable <> 0 AndAlso _
       IndentSpaces <> Frames(FrameCount - 1).IndentSpaces Then
        StyleReportFixableFinding FilePath, LineNumber, 1, 1, _
            IndentSpaces, Space(Frames(FrameCount - 1).IndentSpaces), _
            "FBL017", _
            "Else or ElseIf indentation does not match its If block."
    End If

    Return -1
End Function

Sub StyleProcessLogicalLine(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal IndentSpaces As Integer, _
    ByVal CanCompareIndent As Integer, ByVal IndentWidth As Integer, _
    ByRef CodeUpper As String, _
    Frames() As StyleBlockFrame, ByRef FrameCount As Integer)

    Dim As String OpeningKind
    Dim As String WorkCode
    Dim As Integer ColonPosition
    Dim As Integer ExpectedIndent
    Dim As Integer OpeningIndent
    Dim As Integer OpeningIndentReliable

    If Len(CodeUpper) = 0 Then Exit Sub
    If Left(CodeUpper, 1) = "#" Then Exit Sub
    If StyleLineIsLabel(CodeUpper) AndAlso _
       StyleLineIsAccessLabel(CodeUpper) = 0 Then Exit Sub

    WorkCode = TrimCodeWhitespace(CodeUpper)
    ColonPosition = InStr(WorkCode, ":")

    /'
        A colon commonly places a short statement after Case Else or a block
        boundary. Process that boundary so it cannot leave the stack stale.
        Other packed statements and labels are intentionally left alone.
    '/
    If ColonPosition <> 0 Then
        WorkCode = TrimCodeWhitespace(Left(WorkCode, ColonPosition - 1))

        If Len(StyleClosingBlockKind(WorkCode)) = 0 AndAlso _
           Len(StyleMiddleBlockKind(WorkCode)) = 0 Then
            Exit Sub
        End If
    End If

    If StyleProcessClosingLine(FilePath, LineNumber, IndentSpaces, _
        CanCompareIndent, WorkCode, Frames(), FrameCount) Then Exit Sub

    If StyleProcessMiddleLine(FilePath, LineNumber, IndentSpaces, _
        CanCompareIndent, IndentWidth, WorkCode, Frames(), FrameCount) Then Exit Sub

    OpeningIndent = IndentSpaces
    OpeningIndentReliable = CanCompareIndent

    If FrameCount > 0 Then
        ExpectedIndent = Frames(FrameCount - 1).IndentSpaces + _
            IndentWidth

        If CanCompareIndent <> 0 AndAlso _
           Frames(FrameCount - 1).IndentReliable <> 0 AndAlso _
           IndentSpaces <> ExpectedIndent Then
            StyleReportFixableFinding FilePath, LineNumber, 1, 1, _
                IndentSpaces, Space(ExpectedIndent), "FBL016", _
                "Statement indentation does not match the surrounding block."
            OpeningIndent = ExpectedIndent
        End If

        OpeningIndentReliable = OpeningIndentReliable And _
            Frames(FrameCount - 1).IndentReliable
    End If

    OpeningKind = StyleOpeningBlockKind(WorkCode)

    If Len(OpeningKind) <> 0 Then
        ' Frames is a fixed-size local work stack and therefore cannot be empty. FB-LINTER: DISABLE-NEXT-LINE FBL-ARR-004
        If FrameCount <= UBound(Frames) Then
            Frames(FrameCount).BlockKind = OpeningKind
            Frames(FrameCount).IndentSpaces = OpeningIndent
            Frames(FrameCount).IndentReliable = OpeningIndentReliable
            FrameCount += 1
        Else
            FrameCount = 0
        End If
    End If
End Sub

' -------------------------------------------------------------------------
' Automatic indentation policy
' -------------------------------------------------------------------------

Function StyleAutoIndentScan(ByRef FilePath As String, _
    ByVal CandidateWidth As Integer, ByRef MinimumIndent As Integer) As Integer

    Dim As SourceTextReader Reader
    Dim As Integer BlockCommentDepth
    Dim As Integer HasIndentTab
    Dim As Integer IndentSpaces
    Dim As Integer InPreprocessorBody
    Dim As Integer InAsmBody
    Dim As Integer InContinuation
    Dim As String LineText
    Dim As String MaskedLine
    Dim As String CodeText
    Dim As String CodeUpper

    StyleAutoIndentScan = -1

    If SourceReaderOpen(FilePath, Reader) = 0 Then Return 0

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        MaskedLine = StyleMaskStringsAndComments(LineText, BlockCommentDepth)
        CodeText = TrimCodeWhitespace(MaskedLine)
        CodeUpper = UCase(CodeText)

        If InPreprocessorBody <> 0 Then
            If StartsWithText(CodeUpper, "#ENDMACRO") OrElse _
               StartsWithText(CodeUpper, "#ENDASM") Then
                InPreprocessorBody = 0
            End If

            InContinuation = 0
            Continue Do
        End If

        If StartsWithText(CodeUpper, "#MACRO") OrElse _
           StartsWithText(CodeUpper, "#ASM") Then
            InPreprocessorBody = -1
            InContinuation = 0
            Continue Do
        End If

        If Left(CodeUpper, 1) = "#" Then
            InContinuation = 0
            Continue Do
        End If
        If CodeStartsWithKeyword(CodeUpper, "REM") Then CodeUpper = ""
        If Len(CodeUpper) = 0 Then Continue Do

        If InAsmBody <> 0 Then
            If StartsWithText(CodeUpper, "END ASM") Then InAsmBody = 0
            Continue Do
        End If

        If CodeUpper = "ASM" Then
            InAsmBody = -1
            Continue Do
        End If

        IndentSpaces = StyleLeadingIndent(LineText, HasIndentTab)

        /'
            Access labels establish a Type member level and are therefore
            useful evidence. Ordinary labels are deliberately excluded because
            they may be positioned for control-flow readability rather than
            indentation structure.
        '/
        If InContinuation = 0 AndAlso _
           HasIndentTab = 0 AndAlso IndentSpaces > 0 AndAlso _
           (StyleLineIsLabel(CodeUpper) = 0 OrElse _
            StyleLineIsAccessLabel(CodeUpper) <> 0) Then
            If CandidateWidth = 0 Then
                If MinimumIndent = 0 OrElse IndentSpaces < MinimumIndent Then
                    MinimumIndent = IndentSpaces
                End If
            ElseIf (IndentSpaces Mod CandidateWidth) <> 0 Then
                StyleAutoIndentScan = 0
            End If
        End If

        InContinuation = StyleLineEndsWithContinuation(CodeUpper)
    Loop

    SourceReaderClose Reader
End Function

Function StyleAutomaticIndentWidth(ByRef FilePath As String) As Integer

    Dim As Integer CandidateWidth
    Dim As Integer UnusedMinimum
    Dim As Integer Result

    Result = Options.IndentWidth

    If Options.AutoIndentWidth = 0 Then Return Result

    If StyleAutoIndentScan(FilePath, 0, CandidateWidth) = 0 Then _
        Return Result

    If CandidateWidth < MIN_AUTOMATIC_INDENT_WIDTH OrElse _
       CandidateWidth > MAX_INDENT_WIDTH Then
        Return Result
    End If

    If StyleAutoIndentScan(FilePath, CandidateWidth, UnusedMinimum) = 0 Then
        Return Result
    End If

    Result = CandidateWidth
    Return Result
End Function

Function StyleHexLiteralSuffixIsValid(ByRef MaskedLine As String, _
    ByVal SuffixStart As Integer) As Integer

    Dim As Integer SuffixEnd
    Dim As String Ch

    If SuffixStart > Len(MaskedLine) Then Return -1

    Ch = UCase(Mid(MaskedLine, SuffixStart, 1))
    SuffixEnd = SuffixStart

    If Ch = "U" Then
        SuffixEnd += 1
        If UCase(Mid(MaskedLine, SuffixEnd, 1)) = "L" Then
            SuffixEnd += 1
            If UCase(Mid(MaskedLine, SuffixEnd, 1)) = "L" Then _
                SuffixEnd += 1
        End If
    ElseIf Ch = "L" Then
        SuffixEnd += 1
        If UCase(Mid(MaskedLine, SuffixEnd, 1)) = "L" Then _
            SuffixEnd += 1
    ElseIf Ch = "%" OrElse Ch = "&" OrElse Ch = "!" OrElse Ch = "#" Then
        SuffixEnd += 1
    ElseIf IsCodeIdentifierChar(Mid(MaskedLine, SuffixStart, 1)) Then
        Return 0
    Else
        Return -1
    End If

    If SuffixEnd <= Len(MaskedLine) AndAlso _
       IsCodeIdentifierChar(Mid(MaskedLine, SuffixEnd, 1)) Then
        Return 0
    End If

    Return -1
End Function

Sub StyleCheckMixedCaseHexLiterals(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef MaskedLine As String, _
    ByRef CodeUpper As String)

    Dim As Integer Cursor
    Dim As Integer DigitCursor
    Dim As Integer HasUpperHexDigit
    Dim As Integer HasLowerHexDigit
    Dim As String Ch

    If RuleIsEnabled("FBL-STYLE-003", "style") = 0 Then Exit Sub
    If NumericSpellingPhysicalCompatibility() = 0 Then Exit Sub
    If Len(CodeUpper) = 0 OrElse _
       ContainsCodeToken(CodeUpper, "REM") <> 0 Then Exit Sub

    Cursor = 1
    Do While Cursor < Len(MaskedLine)
        If Mid(MaskedLine, Cursor, 1) <> "&" Then
            Cursor += 1
            Continue Do
        End If

        If Cursor > 1 AndAlso _
           IsCodeIdentifierChar(Mid(MaskedLine, Cursor - 1, 1)) Then
            Cursor += 1
            Continue Do
        End If

        If UCase(Mid(MaskedLine, Cursor, 2)) <> "&H" Then
            Cursor += 1
            Continue Do
        End If

        DigitCursor = Cursor + 2
        HasUpperHexDigit = 0
        HasLowerHexDigit = 0

        Do While DigitCursor <= Len(MaskedLine)
            Ch = Mid(MaskedLine, DigitCursor, 1)

            If (Ch >= "0" AndAlso Ch <= "9") OrElse _
               (Ch >= "A" AndAlso Ch <= "F") OrElse _
               (Ch >= "a" AndAlso Ch <= "f") Then
                If Ch >= "A" AndAlso Ch <= "F" Then
                    HasUpperHexDigit = -1
                ElseIf Ch >= "a" AndAlso Ch <= "f" Then
                    HasLowerHexDigit = -1
                End If
                DigitCursor += 1
            Else
                Exit Do
            End If
        Loop

        If DigitCursor > Cursor + 2 AndAlso _
           StyleHexLiteralSuffixIsValid(MaskedLine, DigitCursor) <> 0 AndAlso _
           HasUpperHexDigit <> 0 AndAlso HasLowerHexDigit <> 0 Then
            AddFinding FilePath, LineNumber, Cursor, "FBL-STYLE-003", _
                SEVERITY_WARNING, "style", _
                "Hexadecimal literal uses mixed-case digits; use one letter case consistently."
        End If

        If DigitCursor > Cursor + 2 Then
            Cursor = DigitCursor
        Else
            Cursor += 1
        End If
    Loop
End Sub

Sub StyleCheckCompilerNameStyle(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef LineText As String)

    Dim As LongInt Cursor
    Dim As LongInt ColumnNumber
    Dim As Integer NameResult
    Dim As String DeclaredName
    Dim As String RuleId
    Dim As String Category
    Dim As String Message

    If RuleIsEnabled("FBL-NAME-001", "naming") = 0 AndAlso _
       RuleIsEnabled("FBL-NAME-002", "naming") = 0 AndAlso _
       RuleIsEnabled("FBL-NAME-003", "naming") = 0 AndAlso _
       RuleIsEnabled("FBL-NAME-004", "naming") = 0 Then Exit Sub

    Cursor = 0
    Do
        NameResult = FblintSemanticNextNameStyleDeclarationOnLine( _
            FilePath, LineNumber, LineText, Cursor, _
            RuleId, DeclaredName, ColumnNumber)
        If NameResult = 0 Then Exit Do
        If NameResult < 0 AndAlso RuleIsEnabled(RuleId, "naming") <> 0 Then
            ' Original compiler names are staged by the root-level consumer.
            ' A physical-line pass cannot recover discarded prototype names.
            If RuleId <> "FBL-NAME-004" Then Continue Do
            If RuleId = "FBL-NAME-004" AndAlso ContractFactsComplete <> 0 AndAlso _
               (Options.Profile = "style" OrElse SelectedRuleCount > 0) Then Continue Do
            Category = "naming"
            If RuleId = "FBL-NAME-004" Then
                Message = "Identifier '" + DeclaredName + _
                    "' contains only underscores and digits; use a descriptive name."
            Else
                Message = "Identifier '" + DeclaredName + _
                    "' is visually ambiguous with a digit; prefer a descriptive name."
            End If
            AddFinding FilePath, LineNumber, CInt(ColumnNumber), RuleId, _
                SEVERITY_WARNING, Category, Message
        End If
    Loop
End Sub

' -------------------------------------------------------------------------
' File pass
' -------------------------------------------------------------------------

Sub RunStyleRuleChecks(ByRef FilePath As String)
    Dim Frames(0 To MAX_STACK_DEPTH - 1) As StyleBlockFrame
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As Integer BlockCommentDepth
    Dim As Integer FrameCount
    Dim As Integer HasIndentTab
    Dim As Integer IndentSpaces
    Dim As Integer PendingIndent
    Dim As Integer PendingLine
    Dim As Integer PendingHasIndentTab
    Dim As Integer ActiveIndentWidth
    Dim As Integer IndentWidthViolationCount
    Dim As Integer FirstIndentWidthViolationLine
    Dim As Integer InPreprocessorContinuation
    Dim As Integer InPreprocessorBody
    Dim As Integer InAsmBody
    Dim As String LineText
    Dim As String MaskedLine
    Dim As String CodeText
    Dim As String CodeUpper
    Dim As String PendingCode

    If Options.EnableStrict = 0 AndAlso Options.Profile <> "style" Then Exit Sub
    If PathLooksExternalIncludeBinding(FilePath) Then Exit Sub

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    /'
        UTF-16 and UTF-32 source retains embedded NUL bytes in the shared
        source cache. The language may support that source encoding, but this
        byte-oriented style pass cannot safely identify whitespace or commas
        within it. Semantic checks remain active in the primary pass.
    '/
    If SourceCacheFiles(Reader.CacheIndex).HasNulBytes <> 0 Then
        SourceReaderClose Reader
        Exit Sub
    End If

    ActiveIndentWidth = StyleAutomaticIndentWidth(FilePath)

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1
        MaskedLine = StyleMaskStringsAndComments(LineText, BlockCommentDepth)
        CodeText = TrimCodeWhitespace(MaskedLine)
        CodeUpper = UCase(CodeText)

        If InPreprocessorBody <> 0 Then
            If StartsWithText(CodeUpper, "#ENDMACRO") OrElse _
               StartsWithText(CodeUpper, "#ENDASM") Then
                InPreprocessorBody = 0
            End If

            Continue Do
        End If

        If StartsWithText(CodeUpper, "#MACRO") OrElse _
           StartsWithText(CodeUpper, "#ASM") Then
            InPreprocessorBody = -1
            PendingCode = ""
            Continue Do
        End If

        If InPreprocessorContinuation <> 0 OrElse Left(CodeUpper, 1) = "#" Then
            If StyleIsConditionalDirective(CodeUpper) Then FrameCount = 0
            InPreprocessorContinuation = StyleLineEndsWithContinuation(CodeUpper)
            PendingCode = ""
            Continue Do
        End If

        If CodeStartsWithKeyword(CodeUpper, "REM") Then CodeUpper = ""
        If Len(CodeUpper) = 0 AndAlso Len(PendingCode) = 0 Then Continue Do

        If InAsmBody <> 0 Then
            If StartsWithText(CodeUpper, "END ASM") Then InAsmBody = 0
            Continue Do
        End If

        If CodeUpper = "ASM" Then
            InAsmBody = -1
            Continue Do
        End If

        StyleCheckMixedCaseHexLiterals(FilePath, LineNumber, _
            MaskedLine, CodeUpper)

        IndentSpaces = StyleLeadingIndent(LineText, HasIndentTab)

        If Len(PendingCode) = 0 Then
            PendingIndent = IndentSpaces
            PendingLine = LineNumber
            PendingHasIndentTab = HasIndentTab

            If HasIndentTab = 0 AndAlso _
               StyleLineIsLabel(CodeUpper) = 0 AndAlso _
               (IndentSpaces Mod ActiveIndentWidth) <> 0 Then
                If FixCollectionMode = 0 Then
                    IndentWidthViolationCount += 1

                    If FirstIndentWidthViolationLine = 0 Then
                        FirstIndentWidthViolationLine = LineNumber
                    End If
                End If
            End If
        End If

        StyleCheckCommaSpacing FilePath, LineNumber, LineText, MaskedLine
        If Len(CodeText) <> 0 Then
            StyleCheckCompilerNameStyle FilePath, LineNumber, LineText
        End If

        If Len(PendingCode) <> 0 Then
            ' Logical statements are capped by physical source line lengths. FB-LINTER: DISABLE-NEXT-LINE FBL503
            PendingCode += " "
        End If

        ' Logical statements are capped by physical source line lengths. FB-LINTER: DISABLE-NEXT-LINE FBL503
        PendingCode += StyleWithoutContinuation(CodeUpper)

        If StyleLineEndsWithContinuation(CodeUpper) Then Continue Do

        CodeUpper = UCase(TrimCodeWhitespace(PendingCode))

        StyleProcessLogicalLine FilePath, PendingLine, PendingIndent, _
            (PendingHasIndentTab = 0 AndAlso _
             (PendingIndent Mod ActiveIndentWidth) = 0), ActiveIndentWidth, _
            CodeUpper, Frames(), FrameCount

        PendingCode = ""
    Loop

    SourceReaderClose Reader

    If IndentWidthViolationCount <> 0 Then
        AddFinding FilePath, FirstIndentWidthViolationLine, 1, "FBL015", _
            SEVERITY_WARNING, "format", "File contains " + _
            LTrim(Str(IndentWidthViolationCount)) + _
            " indentation line(s) that are not multiples of the configured width (" + _
            LTrim(Str(ActiveIndentWidth)) + " spaces)."
    End If
End Sub

' end of fb_linter_style_rules.bi
