'
' Project: fb-linter
' ------------------
'

' File: fb_linter_proposed_rules.bi
'
' Purpose:
'
'     Implement broad heuristic rules from the proposed FreeBASIC lint
'     checklist.
'
' Responsibilities:
'
'     - cover platform, runtime, and target hazards that are visible from
'       source text
'     - keep proposed checks represented as stable diagnostic IDs
'     - gate target-specific checks through the selected profile and target
'     - avoid changing the parser-backed semantic layer
'
' This file intentionally does NOT contain:
'
'     - exact symbol resolution
'     - control-flow graph analysis
'     - output formatting
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_PROPOSED_RULES_BI
#Define FB_LINTER_PROPOSED_RULES_BI

' FreeBASIC OPEN TCP passes timeout options through a 32-bit unsigned field.
Const PROPOSED_TCP_TIMEOUT_MAX_VALUE As ULongInt = 4294967295

' -------------------------------------------------------------------------
' Rule-state structures and lexical helpers
' -------------------------------------------------------------------------

Type ProposedLocalVar
    Name As String
    TypeName As String
    LineNumber As Integer
End Type

Sub ProposedAddVar(Vars() As ProposedLocalVar, ByRef VarCount As Integer, _
    ByRef NameText As String, ByRef TypeText As String, ByVal LineNumber As Integer)

    If Len(NameText) = 0 Then Exit Sub

    If VarCount > UBound(Vars) Then
        ReDim Preserve Vars(0 To (UBound(Vars) * 2) + 16) As ProposedLocalVar
    End If

    Vars(VarCount).Name = NameText
    Vars(VarCount).TypeName = TypeText
    Vars(VarCount).LineNumber = LineNumber
    VarCount += 1
End Sub

Function ProposedDeclarationName(ByRef CodeUpper As String) As String
    Dim As String Work
    Dim As Integer AsPos
    Dim As Integer I
    Dim As Integer StartPos
    Dim As String Ch

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "DIM ") Then
        Work = Trim(Mid(Work, Len("DIM ") + 1))
    ElseIf StartsWithText(Work, "STATIC ") Then
        Work = Trim(Mid(Work, 8))
    Else
        Return ""
    End If

    If StartsWithText(Work, "AS ") Then
        AsPos = InStr(4, Work, " ")
        If AsPos = 0 Then Return ""
        Work = Trim(Mid(Work, AsPos + 1))
    End If

    AsPos = InStr(Work, " AS ")
    If AsPos <> 0 Then Work = Left(Work, AsPos - 1)
    If InStr(Work, "(") <> 0 Then Work = Left(Work, InStr(Work, "(") - 1)
    If InStr(Work, "=") <> 0 Then Work = Left(Work, InStr(Work, "=") - 1)
    If InStr(Work, ",") <> 0 Then Work = Left(Work, InStr(Work, ",") - 1)

    Work = Trim(Work)
    StartPos = 1

    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)
        If Ch = "*" Or Ch = "$" Or Ch = "%" Or Ch = "!" Or Ch = "#" Or Ch = "&" Then
            Exit For
        End If
    Next I

    Return Trim(Left(Work, I - 1))
End Function

Function ProposedDeclarationType(ByRef CodeUpper As String) As String
    Dim As Integer AsPos
    Dim As String Work

    AsPos = InStr(CodeUpper, " AS ")
    If AsPos = 0 Then Return ""

    Work = Trim(Mid(CodeUpper, AsPos + 4))
    If InStr(Work, "=") <> 0 Then Work = Trim(Left(Work, InStr(Work, "=") - 1))
    If InStr(Work, ",") <> 0 Then Work = Trim(Left(Work, InStr(Work, ",") - 1))

    Return Work
End Function



Function ProposedFirstCastTargetHasConst(ByRef CodeUpper As String) As Integer
    Dim As Integer CastPos
    Dim As Integer TargetStart
    Dim As Integer CommaPos
    Dim As String TargetText

    CastPos = InStr(CodeUpper, "CAST(")
    If CastPos = 0 Then Return 0

    TargetStart = CastPos + Len("CAST(")
    CommaPos = InStr(TargetStart, CodeUpper, ",")
    If CommaPos = 0 Then Return 0

    TargetText = Mid(CodeUpper, TargetStart, CommaPos - TargetStart)
    If ContainsCodeToken(TargetText, "CONST") Then Return -1

    Return 0
End Function

Function ProposedIntegerExpressionValue(ByRef TextIn As String, _
    ByRef ValueOut As Integer) As Integer

    Dim As String Work
    Dim As Integer I
    Dim As String Ch
    Dim As String PartText
    Dim As Integer Sign
    Dim As Integer TermValue

    Work = Trim(TextIn)
    If Len(Work) = 0 Then Return 0

    ValueOut = 0
    PartText = ""
    Sign = 1

    '
    ' Fixed buffer sizes in declarations are often simple numeric expressions
    ' such as `3+1`.  Keep this intentionally small: if the expression uses
    ' symbols, suffixes, or function calls, the heuristic refuses to guess.
    '
    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = "+"
        End If

        If (Ch >= "0") And (Ch <= "9") Then
            PartText += Ch
        ElseIf Ch = " " Or Ch = Chr(ASCII_HORIZONTAL_TAB) Then
            ' Ignore whitespace between numeric terms and operators.
        ElseIf Ch = "+" Or Ch = "-" Then
            If Len(PartText) = 0 Then Return 0

            TermValue = ValInt(PartText)
            ValueOut += Sign * TermValue

            If Ch = "+" Then
                Sign = 1
            Else
                Sign = -1
            End If

            PartText = ""
        Else
            Return 0
        End If
    Next I

    Return -1
End Function

Function ProposedQuotedLiteralLength(ByRef TextIn As String, _
    ByVal StartPos As Integer, ByRef LengthOut As Integer) As Integer

    Dim As Integer I
    Dim As String Ch

    If StartPos <= 0 Or StartPos > Len(TextIn) Then Return 0
    If Mid(TextIn, StartPos, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then Return 0

    LengthOut = 0
    I = StartPos + 1

    Do While I <= Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            If I < Len(TextIn) And Mid(TextIn, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                LengthOut += 1
                I += 2
            Else
                Return -1
            End If
        Else
            LengthOut += 1
            I += 1
        End If
    Loop

    Return 0
End Function


Function ProposedArrayStatementName(ByRef CodeUpper As String, _
    ByRef KeywordText As String) As String

    Dim As String Work
    Dim As String KeywordUpper
    Dim As Integer NamePos
    Dim As Integer I
    Dim As String Ch

    Work = Trim(CodeUpper)
    KeywordUpper = UCase(Trim(KeywordText))
    NamePos = 0

    If StartsWithText(Work, KeywordUpper + " ") Then
        NamePos = Len(KeywordUpper) + 2
    Else
        NamePos = InStr(Work, ": " + KeywordUpper + " ")
        If NamePos <> 0 Then NamePos += Len(": ") + Len(KeywordUpper) + Len(" ")
    End If

    If NamePos = 0 Then Return ""

    Work = Trim(Mid(Work, NamePos))
    If Len(Work) = 0 Then Return ""

    If KeywordUpper = "REDIM" And StartsWithText(Work, "PRESERVE ") Then
        Work = Trim(Mid(Work, Len("PRESERVE ") + 1))
    End If

    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)

        If IsCodeIdentifierChar(Ch) = 0 And Ch <> "." And Ch <> "-" And Ch <> ">" Then
            Exit For
        End If
    Next I

    Return Left(Work, I - 1)
End Function









' ABI-size recognition is an ordered boundary-policy table. FB-LINTER: DISABLE-NEXT-LINE FBL111

Function ProposedNarrowingConversionRisk(ByRef CodeUpper As String) As Integer
    If InStr(CodeUpper, " AS BYTE") = 0 And _
       InStr(CodeUpper, " AS SHORT") = 0 And _
       InStr(CodeUpper, " AS INTEGER") = 0 Then
        Return 0
    End If

    If InStr(CodeUpper, "LONGINT") = 0 And _
       InStr(CodeUpper, "ULONGINT") = 0 Then
        Return 0
    End If

    If StartsWithText(CodeUpper, "DECLARE ") Then Return 0
    If StartsWithText(CodeUpper, "FUNCTION ") Then Return 0
    If StartsWithText(CodeUpper, "PRIVATE FUNCTION ") Then Return 0
    If StartsWithText(CodeUpper, "PUBLIC FUNCTION ") Then Return 0

    If InStr(CodeUpper, "=") <> 0 Then Return -1
    If InStr(CodeUpper, "CAST(BYTE") <> 0 Then Return -1
    If InStr(CodeUpper, "CAST(SHORT") <> 0 Then Return -1
    If InStr(CodeUpper, "CAST(INTEGER") <> 0 Then Return -1

    Return 0
End Function








Function ProposedLineHasClearOperation(ByRef CodeUpper As String) As Integer
    Dim As String Work

    ' CLEAR is a memory operation, but it also appears in member names,
    ' callback fields, flags, and ordinary prose.  Treat only a CLEAR
    ' statement/call at the start of the executable line as the raw memory
    ' operation.

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "CLEAR ") And InStr(Work, " AS ") <> 0 Then
        Return 0
    End If
    If CodeStartsWithKeyword(Work, "CLEAR") Then Return -1
    If StartsWithText(Work, "CLEAR(") Then Return -1

    Return 0
End Function

Function ProposedClearLengthUsesTarget(ByRef CodeUpper As String) As Integer
    Dim As String Work
    Dim As String ClearTarget
    Dim As String LengthTarget
    Dim As Integer LenPos
    Dim As Integer OpenPos

    If ProposedLineHasClearOperation(CodeUpper) = 0 Then Return 0

    Work = Trim(CodeUpper)
    Work = Trim(Mid(Work, Len("CLEAR") + 1))

    If Left(Work, 1) = "(" Then Work = Trim(Mid(Work, 2))
    If StartsWithText(Work, "BYVAL ") Then Work = Trim(Mid(Work, Len("BYVAL ") + 1))

    ClearTarget = ProjectIndexFirstIdentifier(Work)
    If Len(ClearTarget) = 0 Then Return 0

    LenPos = InStr(CodeUpper, "LEN(")
    If LenPos = 0 Then LenPos = InStr(CodeUpper, "LEN (")
    If LenPos = 0 Then Return 0

    OpenPos = InStr(LenPos, CodeUpper, "(")
    If OpenPos = 0 Then Return 0

    LengthTarget = ProjectIndexFirstIdentifier(Mid(CodeUpper, OpenPos + 1))

    If LengthTarget = ClearTarget Then Return -1

    Return 0
End Function

Function ProposedLineHasPlainClearStatement(ByRef CodeUpper As String) As Integer
    Dim As String Work

    ' Keep the older broad FBL804 rule focused on the source form a
    ' maintainer actually sees as a simple statement:
    '
    '     Clear SomeVariable
    '
    ' Function-style Clear(...), BYVAL raw-memory calls, MemSet(...), and
    ' multi-argument CLEAR operations are raw-storage forms.  They are
    ' covered by the comprehensive FBL-MEM and FBL-PTR rules.  Reporting
    ' FBL804 on those forms duplicates less-specific advice and also confuses
    ' enum elements named Clear with an executable statement.

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "CLEAR ") And InStr(Work, " AS ") <> 0 Then
        Return 0
    End If

    If Not CodeStartsWithKeyword(Work, "CLEAR") Then Return 0
    If Work = "CLEAR" Then Return 0
    If StartsWithText(Work, "CLEAR(") Then Return 0
    If InStr(Work, ",") <> 0 Then Return 0
    If InStr(Work, " BYVAL ") <> 0 Then Return 0
    If InStr(Work, "LEN(") <> 0 Then Return 0
    If InStr(Work, "SIZEOF(") <> 0 Then Return 0

    Return -1
End Function

Function ProposedLineStringHasEndianText(ByRef RawLine As String) As Integer
    Dim As Integer I
    Dim As Integer InString
    Dim As String Ch
    Dim As String LiteralText
    Dim As String LiteralUpper

    InString = 0
    LiteralText = ""

    For I = 1 To Len(RawLine)
        Ch = Mid(RawLine, I, 1)

        If Ch = Chr(34) Then
            If InString = 0 Then
                InString = -1
                LiteralText = ""
            ElseIf I < Len(RawLine) And Mid(RawLine, I + 1, 1) = Chr(34) Then
            ' The literal lexer consumes one source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                LiteralText += Chr(34)
                I += 1
            Else
                LiteralUpper = UCase(LiteralText)

                ' FB-LINTER: DISABLE-NEXT-LINE FBL751
                If InStr(LiteralUpper, "LITTLE ENDIAN") <> 0 Then Return -1
                ' FB-LINTER: DISABLE-NEXT-LINE FBL751
                If InStr(LiteralUpper, "BIG ENDIAN") <> 0 Then Return -1

                InString = 0
            End If
        ElseIf InString <> 0 Then
            LiteralText += Ch
        ElseIf Ch = "'" Then
            Exit For
        End If
    Next I

    Return 0
End Function

Function ProposedEndianAssumptionNeedsReview(ByRef RawLine As String, _
    ByRef CodeUpper As String) As Integer

    If ProposedLineStringHasEndianText(RawLine) Then Return -1

    If StartsWithText(CodeUpper, "#IFDEF __FB_BIGENDIAN__") Then Return 0
    If StartsWithText(CodeUpper, "#IFNDEF __FB_BIGENDIAN__") Then Return 0
    If StartsWithText(CodeUpper, "#ELSE") Then Return 0
    If StartsWithText(CodeUpper, "#ENDIF") Then Return 0

    If InStr(CodeUpper, "FBISHOSTBIGENDIAN") <> 0 Then Return 0
    If InStr(CodeUpper, "U16_FROM_LE") <> 0 Then Return 0
    If InStr(CodeUpper, "U16_FROM_BE") <> 0 Then Return 0
    If InStr(CodeUpper, "U32_FROM_LE") <> 0 Then Return 0
    If InStr(CodeUpper, "U32_FROM_BE") <> 0 Then Return 0
    If InStr(CodeUpper, "U16_SWAP") <> 0 Then Return 0
    If InStr(CodeUpper, "U32_SWAP") <> 0 Then Return 0

    If InStr(CodeUpper, "IF ") <> 0 And _
       (ContainsCodeToken(CodeUpper, "BIGENDIAN") Or _
        ContainsCodeToken(CodeUpper, "LITTLEENDIAN")) Then
        Return -1
    End If

    Return 0
End Function














Function ProposedDeallocateTarget(ByRef CodeUpper As String) As String
    Dim As Integer StartPos
    Dim As Integer EndPos
    Dim As String TargetText

    If ContainsCallToken(CodeUpper, "DEALLOCATE") = 0 Then Return ""

    StartPos = InStr(CodeUpper, "DEALLOCATE(")
    If StartPos = 0 Then Return ""

    StartPos += Len("DEALLOCATE(")
    EndPos = InStr(StartPos, CodeUpper, ")")
    If EndPos = 0 Then Return ""

    TargetText = Trim(Mid(CodeUpper, StartPos, EndPos - StartPos))
    Return TargetText
End Function

Function ProposedLineClearsDeallocateTarget(ByRef CodeUpper As String, _
    ByRef TargetText As String) As Integer

    Dim As String Work

    Work = Trim(CodeUpper)
    If Len(TargetText) = 0 Then Return 0

    If StartsWithText(Work, TargetText + " =") Then Return -1
    If StartsWithText(Work, TargetText + " = NULL") Then Return -1
    If StartsWithText(Work, TargetText + " = 0") Then Return -1
    If StartsWithText(Work, "END ") Then Return -1
    If StartsWithText(Work, "EXIT ") Then Return -1
    If StartsWithText(Work, "RETURN") Then Return -1
    If StartsWithText(Work, "FUNCTION =") Then Return -1
    If StartsWithText(Work, "ELSE") Then Return -1
    If StartsWithText(Work, "END IF") Then Return -1

    Return 0
End Function

Function ProposedDeallocateTargetNeedsClear(ByRef TargetText As String) As Integer
    If Len(TargetText) = 0 Then Return 0
    If InStr(TargetText, "->") <> 0 Then Return 0
    If InStr(TargetText, ".") <> 0 Then Return 0
    If InStr(TargetText, "(") <> 0 Then Return 0
    If InStr(TargetText, "*") <> 0 Then Return 0
    If InStr(TargetText, "[") <> 0 Then Return 0
    If InStr(TargetText, "]") <> 0 Then Return 0

    Return -1
End Function


Function ProposedLineHasAnyTargetName(ByRef CodeUpper As String) As Integer
    If LineContainsAny(CodeUpper, "__FB_WIN32__,__FB_LINUX__,__FB_DOS__,__FB_JS__,__FB_ANDROID__,__FB_WII__,__FB_XBOX__,__FB_NUTTX__") Then
        Return -1
    End If

    If LineContainsAny(CodeUpper, "__FB_DARWIN__,__FB_FREEBSD__,__FB_DRAGONFLY__,__FB_OPENBSD__,__FB_NETBSD__,__FB_CYGWIN__,__FB_UNIX__") Then
        Return -1
    End If

    If LineContainsAny(CodeUpper, "__FB_ARM__,__FB_X86__,__FB_X86_64__,__FB_64BIT__,__FB_32BIT__,__FB_BIGENDIAN__,__FB_LITTLEENDIAN__") Then
        Return -1
    End If

    If LineContainsAny(CodeUpper, "__FB_DEBUG__,__FB_MT__,__FB_FPU__,__FB_GCC__,__FB_CLANG__,__FB_BACKEND__,__FB_OUT_EXE__") Then
        Return -1
    End If

    If LineContainsAny(CodeUpper, "_WIN32_WINNT,WINVER,_WIN32,_WIN64") Then
        Return -1
    End If

    Return 0
End Function


Function ProposedLineLooksLikeTargetConditional(ByRef CodeUpper As String) As Integer
    If StartsWithText(CodeUpper, "#IF 0") Then Return 0
    If StartsWithText(CodeUpper, "#IF 1") Then Return 0
    If StartsWithText(CodeUpper, "#IFDEF ") Then Return 0
    If StartsWithText(CodeUpper, "#IFNDEF ") Then Return 0

    If LineContainsAny(CodeUpper, "WIN32,WINDOWS,LINUX,DOS,UNIX,DARWIN,FREEBSD,OPENBSD,NETBSD,DRAGONFLY,CYGWIN,ANDROID,NUTTX") Then
        Return -1
    End If

    If LineContainsAny(CodeUpper, "ARM,X86,BIGENDIAN,LITTLEENDIAN,CPU,TARGET,PLATFORM,OPERATING_SYSTEM") Then
        Return -1
    End If

    If ContainsCodeToken(CodeUpper, "64BIT") Or _
       ContainsCodeToken(CodeUpper, "32BIT") Then
        Return -1
    End If

    Return 0
End Function
















Function ProposedSimpleAssignmentName(ByRef CodeUpper As String) As String
    Dim As Integer EqualPos
    Dim As String LeftText
    Dim As String NameText

    If StartsWithText(CodeUpper, "IF ") Then Return ""
    If StartsWithText(CodeUpper, "ELSEIF ") Then Return ""
    If InStr(CodeUpper, "=>") <> 0 Then Return ""

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Return ""

    If StartsWithText(CodeUpper, "DIM ") Or StartsWithText(CodeUpper, "STATIC ") Then
        Return ProposedDeclarationName(CodeUpper)
    End If

    LeftText = Trim(Left(CodeUpper, EqualPos - 1))

    If StartsWithText(LeftText, "VAR ") Then
        LeftText = Trim(Mid(LeftText, 5))
    End If

    If InStr(LeftText, " ") <> 0 Then Return ""
    If InStr(LeftText, ".") <> 0 Then Return ""
    If InStr(LeftText, "->") <> 0 Then Return ""
    If InStr(LeftText, "(") <> 0 Then Return ""
    If InStr(LeftText, ")") <> 0 Then Return ""

    NameText = ProjectIndexFirstIdentifier(LeftText)
    If UCase(NameText) <> UCase(LeftText) Then Return ""

    Return NameText
End Function

Function ProposedSimpleAssignmentRhs(ByRef CodeUpper As String) As String
    Dim As Integer EqualPos

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Return ""

    Return Trim(Mid(CodeUpper, EqualPos + 1))
End Function

Function ProposedBareVariableName(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As Integer NameLength
    Dim As String Work
    Dim As String NameText

    Work = Trim(TextIn)
    NameLength = Len(Work)
    If NameLength = 0 Then Return ""

    If InStr("$%!#&", Right(Work, 1)) <> 0 Then NameLength -= 1
    If NameLength = 0 Then Return ""
    If ParserIsIdentStart(Left(Work, 1)) = 0 Then Return ""

    For I = 2 To NameLength
        If ParserIsIdentChar(Mid(Work, I, 1)) = 0 Then Return ""
    Next I

    NameText = Left(Work, NameLength)
    If ParserIsKeyword(NameText) OrElse ParserIsBuiltin(NameText) Then
        Return ""
    End If

    Return UCase(Work)
End Function

Function ProposedPlainAssignmentIdentifier(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As String Work

    Work = Trim(TextIn)
    If Len(Work) = 0 Then Return ""
    If ParserIsIdentStart(Left(Work, 1)) = 0 Then Return ""

    For I = 2 To Len(Work)
        If ParserIsIdentChar(Mid(Work, I, 1)) = 0 Then Return ""
    Next I

    If ParserIsKeyword(Work) OrElse ParserIsBuiltin(Work) Then Return ""

    Return UCase(Work)
End Function


Function ProposedSuspiciousAssignmentFormatting( _
    ByRef SourceLine As String, ByRef CodeUpper As String, _
    ByVal SegmentStart As Integer, ByVal SegmentEnd As Integer, _
    ByRef FindingColumn As Integer) As Integer

    Dim As Integer EqualPos
    Dim As Integer SourceLeadingWhitespace
    Dim As Integer SegmentLeadingWhitespace
    Dim As String SegmentText
    Dim As String WorkText
    Dim As String TargetName
    Dim As String RightText
    Dim As String FollowingChar

    FindingColumn = 0
    If Schema27CurrentProducerAvailable() OrElse (Options.SemanticAnalysis AndAlso Options.RequireSemantic) OrElse _
       (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-ASSIGN-006", "assignment") = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       SegmentStart < 1 OrElse SegmentEnd < SegmentStart OrElse _
       SegmentEnd > Len(CodeUpper) OrElse _
       CodeLineEndsWithContinuation(CodeUpper) Then
        Return 0
    End If

    SegmentText = Mid(CodeUpper, SegmentStart, _
        SegmentEnd - SegmentStart + 1)
    SegmentLeadingWhitespace = 0
    Do While SegmentLeadingWhitespace < Len(SegmentText)
        FollowingChar = Mid(SegmentText, SegmentLeadingWhitespace + 1, 1)
        If FollowingChar <> " " AndAlso _
           FollowingChar <> Chr(ASCII_HORIZONTAL_TAB) Then
            Exit Do
        End If
        SegmentLeadingWhitespace += 1
    Loop

    WorkText = TrimCodeWhitespace(SegmentText)
    EqualPos = ParserFindTopLevelAssignmentEqual(WorkText)
    If EqualPos <= 1 OrElse EqualPos >= Len(WorkText) Then Return 0

    TargetName = ProposedPlainAssignmentIdentifier( _
        Left(WorkText, EqualPos - 1))
    If Len(TargetName) = 0 Then Return 0

    FollowingChar = Mid(WorkText, EqualPos + 1, 1)
    If FollowingChar <> "-" AndAlso FollowingChar <> "*" Then Return 0

    RightText = TrimCodeWhitespace(Mid(WorkText, EqualPos + 2))
    If Len(RightText) = 0 Then Return 0

    SourceLeadingWhitespace = 0
    Do While SourceLeadingWhitespace < Len(SourceLine)
        FollowingChar = Mid(SourceLine, SourceLeadingWhitespace + 1, 1)
        If FollowingChar <> " " AndAlso _
           FollowingChar <> Chr(ASCII_HORIZONTAL_TAB) Then
            Exit Do
        End If
        SourceLeadingWhitespace += 1
    Loop

    ' CodeUpper is left-trimmed; restore its physical-line column offset.
    FindingColumn = SourceLeadingWhitespace + SegmentStart + _
        SegmentLeadingWhitespace + EqualPos - 1
    Return -1
End Function

Sub ProposedCheckAssignmentPatterns(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef SourceLine As String, _
    ByRef CodeUpper As String, ByVal SkipLine As Integer)

    Dim As Integer I
    Dim As Integer SegmentStart
    Dim As Integer SegmentComplete
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer AssignmentFormattingColumn
    Dim As String Ch
    Dim As String SegmentText

    If SkipLine <> 0 Then Exit Sub

    SegmentStart = 1
    I = 1
    Do While I <= Len(CodeUpper) + 1
        SegmentComplete = 0

        If I > Len(CodeUpper) Then
            SegmentComplete = -1
        Else
            Ch = Mid(CodeUpper, I, 1)

            If InString <> 0 Then
                If EscapedString <> 0 AndAlso Ch = "\" Then
                    I += 1
                ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                    If EscapedString = 0 AndAlso _
                       Mid(CodeUpper, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                        I += 1
                    Else
                        InString = 0
                        EscapedString = 0
                    End If
                End If
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                InString = -1
                If I > 1 AndAlso Mid(CodeUpper, I - 1, 1) = "!" Then
                    EscapedString = -1
                End If
            ElseIf Ch = ":" Then
                SegmentComplete = -1
            End If
        End If

        If SegmentComplete <> 0 Then
            SegmentText = Trim(Mid(CodeUpper, SegmentStart, I - SegmentStart))

            If Len(SegmentText) <> 0 Then
                If ProposedSuspiciousAssignmentFormatting( _
                   SourceLine, CodeUpper, SegmentStart, I - 1, _
                   AssignmentFormattingColumn) Then
                    AddFinding FilePath, LineNumber, _
                        AssignmentFormattingColumn, "FBL-ASSIGN-006", _
                        SEVERITY_INFO, "assignment", _
                        "`=` is directly adjacent to unary `-` or dereference `*`; FreeBASIC accepts this, but a space makes the operation easier to read and distinguish from `-=` or `*=`."
                End If

            End If

            SegmentStart = I + 1
        End If

        I += 1
    Loop
End Sub

' Proposed rules intentionally share one source pass so cross-line state remains coherent. FB-LINTER: DISABLE-NEXT-LINE FBL110 FBL111
Sub RunProposedRuleChecks(ByRef FilePath As String)
    Dim As String ExtLower
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As String LineText
    Dim As String RuleLineText
    Dim As String RawUpper
    Dim As String CodeUpper
    Dim As Integer BlockCommentDepth
    Dim As String NameText
    Dim As String TypeText
    Dim As String Work
    Dim As String TokenText
    Dim As Integer InType
    Dim As Integer IfDepth
    Dim As Integer NextLineIsContinuedIfBody
    Dim As Integer CurrentLineIsContinuedIfBody
    Dim As Integer MutexDepth
    Dim As Integer MutexLine
    Dim As Integer ThreadSeen
    Dim As Integer SharedSeen
    Dim As Integer ThreadSynchronizationDocumented
    Dim As Integer CompilerExtensionGateDepth
    Dim As Integer InAsmBlock

    ReDim Vars(0 To PROPOSED_INITIAL_LOCAL_VAR_CAPACITY - 1) As ProposedLocalVar
    Dim As Integer VarCount

    ExtLower = FileExtensionLower(FilePath)
    If ExtLower <> ".bas" And ExtLower <> ".bi" Then Exit Sub

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    LineNumber = 0

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1
        RuleLineText = StripBlockCommentsWithState(LineText, BlockCommentDepth)
        RawUpper = UCase(RuleLineText)
        CodeUpper = TrimUpperCode(RuleLineText)

        CurrentLineIsContinuedIfBody = NextLineIsContinuedIfBody
        NextLineIsContinuedIfBody = 0

        If InStr(CodeUpper, "THEN") <> 0 AndAlso _
           CodeLineEndsWithContinuation(CodeUpper) Then
            NextLineIsContinuedIfBody = -1
        End If

        If CodeStartsWithKeyword(CodeUpper, "IF") AndAlso _
           Right(Trim(CodeUpper), 4) = "THEN" Then
            IfDepth += 1
        End If

        If Len(CodeUpper) = 0 Then


            If (InStr(RawUpper, "THREAD") <> 0 OrElse _
                InStr(RawUpper, "SYNCHRON") <> 0) AndAlso _
               (InStr(RawUpper, "MUTEX") <> 0 OrElse _
                InStr(RawUpper, "LOCK") <> 0) Then
                ThreadSynchronizationDocumented = -1
            End If

            Continue Do
        End If

        ' Accepted Android macro definitions are retained by the native include pass.

        If InAsmBlock <> 0 Then
            If StartsWithText(CodeUpper, "END ASM") Then InAsmBlock = 0
            Continue Do
        End If

        If CodeUpper = "ASM" OrElse StartsWithText(CodeUpper, "ASM ") Then
            InAsmBlock = -1
        End If

        ' FBL806 follows actual later pointer reuse in the semantic pass.

        If StartsWithText(CodeUpper, "#IF") Then
            CompilerExtensionGateDepth += 1
        ElseIf StartsWithText(CodeUpper, "#ENDIF") Then
            If CompilerExtensionGateDepth > 0 Then CompilerExtensionGateDepth -= 1
        End If

        If StartsWithText(CodeUpper, "TYPE ") And InStr(CodeUpper, " AS ") = 0 Then
            InType = -1
        End If
        If StartsWithText(CodeUpper, "END TYPE") Then
            InType = 0
        End If

        ProposedCheckAssignmentPatterns FilePath, LineNumber, RuleLineText, _
            CodeUpper, _
            (InType <> 0 OrElse InAsmBlock <> 0 OrElse _
             CompilerExtensionGateDepth <> 0)

        ' Native array identities and predecessor paths own erase checks.

        If InStr(CodeUpper, "THREADCREATE") <> 0 Then ThreadSeen = -1
        If InStr(CodeUpper, " SHARED ") <> 0 Or StartsWithText(CodeUpper, "COMMON SHARED") Then SharedSeen = -1

        If StartsWithText(CodeUpper, "DIM ") Or StartsWithText(CodeUpper, "STATIC ") Then
            NameText = ProposedDeclarationName(CodeUpper)
            TypeText = ProposedDeclarationType(CodeUpper)
            ProposedAddVar Vars(), VarCount, NameText, TypeText, LineNumber





            /'
                FreeBASIC Long and ULong are fixed 32-bit types; LongInt and
                ULongInt are fixed 64-bit types on every supported target.
                Their spelling does not imply the platform's C long width.
                External ABI/layout checks must inspect the boundary itself,
                rather than report every correct fixed-width local variable.
            '/


        End If

        /' FRAME is a runtime image object, not necessarily a binary record. '/



        ' FBL420 uses the accepted destination and original RHS in the numeric
        ' semantic pass. Type names elsewhere on this line prove no conversion.

        ' Selected numeric comparison types own FBL421.


        ' Selected pointer and integer widths own FBL752.


        If FblintSemanticConstQualifierDiscardedAtLine( _
            FilePath, LineNumber) Then
            AddFinding FilePath, LineNumber, 1, "FBL426", _
                SEVERITY_WARNING, "type-safety", _
                "Compiler confirms pointer conversion discards Const qualification."
        End If

        ' Compiler character-buffer and storage lifetimes own FBL427.

        ' Original compiler SIZEOF input identities own FBL428.


        ' Native byte-count arguments and compiler LEN units own FBL429.

        ' Selected counts and observed input value histories own FBL430.

        ' FBL431 follows the actual Abs operand type and compiler value.

        ' Selected Rnd calls and bound destination names own FBL432.

        ' Selected initializer capacities and copy contracts own string truncation.

        ' Compiler-selected slice counts own FBL513.

        ' Selected MID argument contracts own replacement counts.

        ' Native trim and formatted file calls own FBL516 and FBL517.

        ' Accepted loop ownership and selected resize bounds own FBL523.

        ' Native automatic storage owns FBL524 and FBL525.


        If StartsWithText(CodeUpper, "END IF") OrElse _
           CodeStartsWithKeyword(CodeUpper, "ENDIF") Then
            If IfDepth > 0 Then
                IfDepth -= 1
            End If
        End If



        ' Native path states and selected ERR calls own error-context review.

        ' Native include resolution owns implementation-source review.

        ' Compiler-owned preprocessing and portability inputs own FBL953.

        ' Selected disk names, text modes, positions and removal statuses own file policies.



        If ContainsCodeToken(CodeUpper, "MUTEXLOCK") Then
            MutexDepth += 1
            If MutexLine = 0 Then MutexLine = LineNumber
        End If

        If ContainsCodeToken(CodeUpper, "MUTEXUNLOCK") Then
            If MutexDepth > 0 Then MutexDepth -= 1
        End If

        ' Native shared predicate bindings own Sleep synchronization review.

        ' Compiler-owned preprocessing and portability inputs own FBL751.

        ' Clearing a released pointer is not required when its value is unused.

        ' Compiler-selected raw Clear and original LEN inputs own FBL808.



        ' Compiler-owned preprocessing and portability inputs own FBL972.


    Loop

    SourceReaderClose Reader


    ' FBL805 uses local allocation identity, escapes and accepted release calls.

    ' Native control-flow paths own selected mutex balance.


    ' Native thread entries and actual Shared accesses own FBL711.
End Sub
#EndIf

' end of fb_linter_proposed_rules.bi
