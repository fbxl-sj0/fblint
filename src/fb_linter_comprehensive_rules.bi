'
' Project: fb-linter
' ------------------
'

' File: fb_linter_comprehensive_rules.bi
'
' Purpose:
'
'     Implement named rule families from the comprehensive FreeBASIC lint
'     proposal.
'
' Responsibilities:
'
'     - preserve comprehensive FBL-* rule IDs as first-class diagnostics
'     - catch compiler, include, option, API, pointer, string, array, I/O,
'       memory, documentation, test, and build risk families
'     - compare direct enum casts with simple compiler-bound enum values
'     - match direct variadic-procedure calls to source declarations by
'       compiler symbol identity
'     - report repeated resolved calls across simple If/ElseIf conditions
'     - suppress only duplicate emissions of the same cause at one location
'
' Source ownership:
'
'     The rule scan borrows immutable lines from the process source cache.
'     Reader cursors are local and are closed before early or normal return.
'
' This file intentionally does NOT contain:
'
'     - output formatting
'     - automatic source rewriting
'     - application-specific analyzer behavior
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_COMPREHENSIVE_RULES_BI
#Define FB_LINTER_COMPREHENSIVE_RULES_BI

#Include Once "fb_linter_semantic_producer.bi"

Type ComprehensiveRuleSeen
    RuleId As String
    LineNumber As Integer
    ColumnNumber As Integer
    Message As String
End Type

Type ComprehensiveMacroAuditFact
    NameText As String
    ParameterText As String
    BodyText As String
    DefinitionLine As Integer
    IsFunctionLike As Integer
    IsVariadic As Integer
    HasMultipleStatements As Integer
    IsActive As Integer
End Type






' Excessive same-line operator counts stay quiet rather than growing scratch arrays.
Const FBLINT_STYLE_PRECEDENCE_OPERATOR_CAPACITY As Integer = 32

Type CompNumIntegerValue
    Magnitude As ULongInt
    IsNegative As Integer
End Type

Const COMP_CLEAR_FLAG_ZERO_BYTE_COUNT As Integer = 1
Const COMP_CLEAR_FLAG_FILL_TRUNCATION As Integer = 2
Const COMP_DESIGN_BOOLEAN_AND As Integer = 1
Const COMP_DESIGN_BOOLEAN_OR As Integer = 2
Const COMP_DESIGN_BOOLEAN_ANDALSO As Integer = 4
Const COMP_DESIGN_BOOLEAN_ORELSE As Integer = 8
Const COMP_MAX_VARIADIC_PROCEDURE_FACTS As LongInt = 1024

Declare Sub CompNumStripOuterParens(ByRef SourceLine As String, _
    ByRef StartPosition As Integer, ByRef EndPosition As Integer)

Declare Sub CompNumTrimSourceRange(ByRef SourceLine As String, _
    ByRef StartPosition As Integer, ByRef EndPosition As Integer)

Declare Function CompBoolFindSingleLogicalOperator( _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer, ByRef OperatorStartOut As Integer, _
    ByRef OperatorEndOut As Integer) As LongInt

Declare Function CompNumMatchingCloseParen(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer) As Integer

Declare Function CompNumParseIntegerValueLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef ValueOut As CompNumIntegerValue) As Integer

Declare Function CompNumFindSingleComparison(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, ByRef OperatorEndOut As Integer) _
    As LongInt

Declare Function CompNumReverseComparisonOperator( _
    ByVal ComparisonOperator As LongInt) As LongInt

' -------------------------------------------------------------------------
' Source and target context
' -------------------------------------------------------------------------

Function CompHas(ByRef TextIn As String, ByRef Needle As String) As Integer
    If InStr(TextIn, Needle) <> 0 Then Return -1
    Return 0
End Function

Function CompStarts(ByRef TextIn As String, ByRef Prefix As String) As Integer
    Return StartsWithText(Trim(TextIn), Prefix)
End Function

Function CompOptionIsLanguageDirective(ByRef CodeUpper As String) As Integer
    Dim As String NormalizedCode

    NormalizedCode = ReplaceAll(CodeUpper, " ", "")
    NormalizedCode = ReplaceAll(NormalizedCode, Chr(9), "")

    Return IIf(NormalizedCode = "#LANG", -1, 0)
End Function

Function CompOptionIsIncludeDirective(ByRef CodeUpper As String) As Integer
    Dim As Integer FollowingPosition
    Dim As String FollowingCharacter

    If CompStarts(CodeUpper, "#INCLUDE") = 0 Then Return 0

    FollowingPosition = Len("#INCLUDE") + 1
    If FollowingPosition > Len(CodeUpper) Then Return -1

    FollowingCharacter = Mid(CodeUpper, FollowingPosition, 1)
    If FollowingCharacter = " " OrElse _
       FollowingCharacter = Chr(ASCII_HORIZONTAL_TAB) OrElse _
       FollowingCharacter = "<" Then
        Return -1
    End If

    Return 0
End Function

Function CompOptionLanguageName(ByRef SourceLine As String, _
    ByRef CodeUpper As String) As String

    Dim As Integer Position
    Dim As Integer QuoteEnd
    Dim As Integer LanguageStart
    Dim As String Character

    If CompOptionIsLanguageDirective(CodeUpper) = 0 Then Return ""

    Position = 1
    Do While Position <= Len(SourceLine)
        Character = Mid(SourceLine, Position, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If Mid(SourceLine, Position, 1) <> "#" Then Return ""
    Position += 1

    Do While Position <= Len(SourceLine)
        Character = Mid(SourceLine, Position, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If UCase(Mid(SourceLine, Position, Len("LANG"))) <> "LANG" Then
        Return ""
    End If
    Position += Len("LANG")

    If Position <= Len(SourceLine) AndAlso _
       IsCodeIdentifierChar(Mid(SourceLine, Position, 1)) Then
        Return ""
    End If

    Do While Position <= Len(SourceLine)
        Character = Mid(SourceLine, Position, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If Mid(SourceLine, Position, 1) <> Chr(34) Then Return ""

    LanguageStart = Position + 1
    QuoteEnd = InStr(LanguageStart, SourceLine, Chr(34))
    If QuoteEnd <= LanguageStart Then Return ""

    Position = QuoteEnd + 1
    Do While Position <= Len(SourceLine)
        Character = Mid(SourceLine, Position, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If Position <= Len(SourceLine) AndAlso _
       Mid(SourceLine, Position, 1) <> "'" Then
        Return ""
    End If

    Return UCase(Mid(SourceLine, LanguageStart, _
        QuoteEnd - LanguageStart))
End Function

Function CompOptionCommandLineLanguageName( _
    ByRef SourceLine As String) As String

    Dim As Integer Position
    Dim As Integer QuoteStart
    Dim As Integer TokenStart
    Dim As String Ch
    Dim As String CommandText
    Dim As String TokenText

    QuoteStart = InStr(SourceLine, Chr(34))
    If QuoteStart = 0 Then Return ""

    Position = QuoteStart + 1
    Do While Position <= Len(SourceLine)
        Ch = Mid(SourceLine, Position, 1)
        If Ch = Chr(34) Then
            If Position < Len(SourceLine) AndAlso _
               Mid(SourceLine, Position + 1, 1) = Chr(34) Then
                CommandText += Chr(34)
                Position += 2
                Continue Do
            End If
            Exit Do
        End If
        CommandText += Ch
        Position += 1
    Loop

    Position = 1
    Do While Position <= Len(CommandText)
        Do While Position <= Len(CommandText)
            Ch = Mid(CommandText, Position, 1)
            If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
            Position += 1
        Loop
        If Position > Len(CommandText) Then Exit Do

        TokenStart = Position
        Do While Position <= Len(CommandText)
            Ch = Mid(CommandText, Position, 1)
            If Ch = " " OrElse Ch = Chr(9) Then Exit Do
            Position += 1
        Loop

        TokenText = UCase(Mid(CommandText, TokenStart, _
            Position - TokenStart))
        TokenText = ReplaceAll(TokenText, Chr(34), "")
        If TokenText = "-LANG" Then
            Do While Position <= Len(CommandText)
                Ch = Mid(CommandText, Position, 1)
                If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
                Position += 1
            Loop
            If Position > Len(CommandText) Then Return ""

            TokenStart = Position
            Do While Position <= Len(CommandText)
                Ch = Mid(CommandText, Position, 1)
                If Ch = " " OrElse Ch = Chr(9) Then Exit Do
                Position += 1
            Loop
            TokenText = UCase(Mid(CommandText, TokenStart, _
                Position - TokenStart))
            Return ReplaceAll(TokenText, Chr(34), "")
        ElseIf Left(TokenText, Len("-LANG=")) = "-LANG=" Then
            Return Mid(TokenText, Len("-LANG=") + 1)
        End If
    Loop

    Return ""
End Function

Function CompOptionConditionalStarts(ByRef CodeUpper As String) As Integer
    Dim As Integer BoundaryPosition
    Dim As String FollowingCharacter

    If CodeUpper = "#IF" OrElse CompStarts(CodeUpper, "#IF ") OrElse _
       CompStarts(CodeUpper, "#IF(") Then
        Return -1
    End If

    If Left(CodeUpper, Len("#IFDEF")) = "#IFDEF" Then
        BoundaryPosition = Len("#IFDEF") + 1
        If BoundaryPosition > Len(CodeUpper) Then Return -1
        FollowingCharacter = Mid(CodeUpper, BoundaryPosition, 1)
        If FollowingCharacter = " " OrElse _
           FollowingCharacter = Chr(9) Then
            Return -1
        End If
    End If

    If Left(CodeUpper, Len("#IFNDEF")) = "#IFNDEF" Then
        BoundaryPosition = Len("#IFNDEF") + 1
        If BoundaryPosition > Len(CodeUpper) Then Return -1
        FollowingCharacter = Mid(CodeUpper, BoundaryPosition, 1)
        If FollowingCharacter = " " OrElse _
           FollowingCharacter = Chr(9) Then
            Return -1
        End If
    End If

    Return 0
End Function

Function CompOptionConditionalEnds(ByRef CodeUpper As String) As Integer
    If CodeUpper = "#ENDIF" OrElse CompStarts(CodeUpper, "#ENDIF ") Then
        Return -1
    End If

    Return 0
End Function

Function CompOptionLineDeclaresExplicit(ByRef CodeUpper As String) _
    As Integer

    Dim As Integer Position
    Dim As Integer SegmentStart
    Dim As Integer SegmentLength
    Dim As String SegmentText
    Dim As String FollowingCharacter

    SegmentStart = 1
    Position = 1

    Do While Position <= Len(CodeUpper) + 1
        If Position > Len(CodeUpper) OrElse _
           Mid(CodeUpper, Position, 1) = ":" Then
            SegmentLength = Position - SegmentStart
            SegmentText = TrimCodeWhitespace(Mid(CodeUpper, _
                SegmentStart, SegmentLength))

            If CompStarts(SegmentText, "OPTION EXPLICIT") Then
                If Len(SegmentText) = Len("OPTION EXPLICIT") Then
                    Return -1
                End If

                FollowingCharacter = Mid(SegmentText, _
                    Len("OPTION EXPLICIT") + 1, 1)
                If IsCodeIdentifierChar(FollowingCharacter) = 0 Then
                    Return -1
                End If
            End If

            SegmentStart = Position + 1
        End If

        Position += 1
    Loop

    Return 0
End Function

Function CompOptionLineHasModuleContent(ByRef CodeUpper As String) _
    As Integer

    Dim As Integer Position
    Dim As Integer SegmentStart
    Dim As Integer SegmentLength
    Dim As String SegmentText

    If CompOptionIsIncludeDirective(CodeUpper) Then Return -1

    SegmentStart = 1
    Position = 1

    Do While Position <= Len(CodeUpper) + 1
        If Position > Len(CodeUpper) OrElse _
           Mid(CodeUpper, Position, 1) = ":" Then
            SegmentLength = Position - SegmentStart
            SegmentText = TrimCodeWhitespace(Mid(CodeUpper, _
                SegmentStart, SegmentLength))

            If Len(SegmentText) <> 0 AndAlso _
               Left(SegmentText, 1) <> "#" AndAlso _
               CompStarts(SegmentText, "OPTION ") = 0 Then
                Return -1
            End If

            SegmentStart = Position + 1
        End If

        Position += 1
    Loop

    Return 0
End Function





Function CompPathHas(ByRef PathIn As String, ByRef Needle As String) As Integer
    If InStr(UCase(PathIn), UCase(Needle)) <> 0 Then Return -1
    Return 0
End Function

Function CompPathIsTestSource(ByRef PathIn As String) As Integer
    Dim As String FileUpper

    ' Command-line paths can begin directly with tests\ rather than include
    ' a project-root separator.  Treat both forms as test-only source.
    If CompStarts(UCase(PathIn), "TESTS\") Then Return -1
    If CompStarts(UCase(PathIn), "TESTS/") Then Return -1
    If CompPathHas(PathIn, "\TESTS\") Then Return -1
    If CompPathHas(PathIn, "/TESTS/") Then Return -1

    FileUpper = UCase(FileNameOnly(PathIn))
    If CompStarts(FileUpper, "TEST_") Then Return -1
    If InStr(FileUpper, "_TEST.") <> 0 Then Return -1
    If InStr(FileUpper, "_SMOKE.") <> 0 Then Return -1

    Return 0
End Function

Function CompFileHeaderMentions(ByRef FilePath As String, _
    ByRef NeedleText As String) As Integer

    Dim As SourceTextReader Reader
    Dim As Integer LineCount
    Dim As String RawLine
    Dim As String NeedleUpper

    If ProjectIndexFileExists(FilePath) = 0 Then Return 0

    NeedleUpper = UCase(NeedleText)
    If SourceReaderOpen(FilePath, Reader) = 0 Then Return 0

    Do While SourceReaderEof(Reader) = 0 And _
        LineCount < MAX_TEXT_SEARCH_SCAN_LINES
        SourceReaderLineInput Reader, RawLine
        LineCount += 1

        If InStr(UCase(RawLine), NeedleUpper) <> 0 Then
            SourceReaderClose Reader
            Return -1
        End If
    Loop

    SourceReaderClose Reader

    Return 0
End Function

Function CompCompilerCmdlineDisablesWarnings(ByRef SourceLine As String) _
    As Integer

    Dim As Integer Cursor
    Dim As Integer PayloadClosed
    Dim As Integer TokenStart
    Dim As Integer WarningsDisabled
    Dim As String WorkText
    Dim As String CommandText
    Dim As String Character
    Dim As String TokenText
    Dim As String NextTokenText

    WorkText = UCase(Trim(SourceLine))
    If Len(WorkText) <= Len("#CMDLINE") OrElse _
       Left(WorkText, Len("#CMDLINE")) <> "#CMDLINE" Then
        Return 0
    End If

    Cursor = Len("#CMDLINE") + 1
    Character = Mid(WorkText, Cursor, 1)
    If Character <> " " AndAlso Character <> Chr(ASCII_HORIZONTAL_TAB) And _
       Character <> "!" Then
        Return 0
    End If

    Do While Cursor <= Len(WorkText)
        Character = Mid(WorkText, Cursor, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        Cursor += 1
    Loop

    If Cursor <= Len(WorkText) AndAlso Mid(WorkText, Cursor, 1) = "!" Then
        Cursor += 1
    End If
    If Cursor > Len(WorkText) OrElse _
       Mid(WorkText, Cursor, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then
        Return 0
    End If

    Cursor += 1
    Do While Cursor <= Len(WorkText)
        Character = Mid(WorkText, Cursor, 1)
        If Character = Chr(ASCII_DOUBLE_QUOTE) Then
            If Cursor < Len(WorkText) AndAlso _
               Mid(WorkText, Cursor + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                CommandText += Character
                Cursor += 2
                Continue Do
            End If

            PayloadClosed = -1
            Cursor += 1
            Exit Do
        End If

        CommandText += Character
        Cursor += 1
    Loop

    If PayloadClosed = 0 Then Return 0

    Do While Cursor <= Len(WorkText)
        Character = Mid(WorkText, Cursor, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        Cursor += 1
    Loop
    If Cursor <= Len(WorkText) AndAlso _
       Mid(WorkText, Cursor, 1) <> "'" Then
        Return 0
    End If

    Cursor = 1
    Do While Cursor <= Len(CommandText)
        Do While Cursor <= Len(CommandText)
            Character = Mid(CommandText, Cursor, 1)
            If Character <> " " AndAlso _
               Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            Cursor += 1
        Loop
        If Cursor > Len(CommandText) Then Exit Do

        TokenStart = Cursor
        Do While Cursor <= Len(CommandText)
            Character = Mid(CommandText, Cursor, 1)
            If Character = " " OrElse _
               Character = Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            Cursor += 1
        Loop

        TokenText = Mid(CommandText, TokenStart, Cursor - TokenStart)
        If TokenText = "-W" Then
            Do While Cursor <= Len(CommandText)
                Character = Mid(CommandText, Cursor, 1)
                If Character <> " " AndAlso _
                   Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                Cursor += 1
            Loop
            If Cursor > Len(CommandText) Then Return 0

            TokenStart = Cursor
            Do While Cursor <= Len(CommandText)
                Character = Mid(CommandText, Cursor, 1)
                If Character = " " OrElse _
                   Character = Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                Cursor += 1
            Loop
            NextTokenText = Mid(CommandText, TokenStart, _
                Cursor - TokenStart)
            If NextTokenText = "NONE" Then
                WarningsDisabled = -1
            ElseIf NextTokenText <> "ERROR" Then
                ' -w error changes warning handling, not the warning threshold.
                WarningsDisabled = 0
            End If
        End If
    Loop

    Return WarningsDisabled
End Function

' -------------------------------------------------------------------------
' Includes and declaration contracts
' -------------------------------------------------------------------------

Function CompSuppressNeedsTestMarker(ByRef RawUpper As String) As Integer
    ' This helper audits lint suppressions; it is not an untested suppression. FB-LINTER: DISABLE-NEXT-LINE FBL-TEST-004
    If CompHas(RawUpper, "LINT:DISABLE") = 0 Then Return 0
    If CompHas(RawUpper, "TESTED") Then Return 0
    If CompHas(RawUpper, "TEST:") Then Return 0

    Return -1
End Function

Function CompDocExampleNeedsTestMarker(ByRef RawUpper As String) As Integer
    If CompHas(RawUpper, "EXAMPLE:") = 0 Then Return 0

    If CompHas(RawUpper, "FOR EXAMPLE:") Then Return 0
    ' This helper recognizes documentation examples; it does not build a path. FB-LINTER: DISABLE-NEXT-LINE FBL-IO-012
    If CompHas(RawUpper, "```") = 0 AndAlso _
       CompHas(RawUpper, "@EXAMPLE") = 0 AndAlso _
       CompHas(RawUpper, String(2, Chr(92)) + "EXAMPLE") = 0 Then
        Return 0
    End If

    If CompHas(RawUpper, "TESTED") Then Return 0
    If CompHas(RawUpper, "COVERED") Then Return 0

    Return -1
End Function



Function CompIncludeLooksPrivateImplementation( _
    ByRef FilePath As String, _
    ByRef HeaderUpper As String _
) As Integer

    Dim As String UpperPath

    UpperPath = UCase(FilePath)

    If CompHas(UpperPath, "-PRIVATE.BI") Then Return -1
    If CompHas(UpperPath, "\PRIVATE.BI") Then Return -1
    If CompHas(UpperPath, "/PRIVATE.BI") Then Return -1
    If CompHas(UpperPath, "_IMPL.BI") Then Return -1
    If CompHas(UpperPath, "\FONT_INIT.BI") Then Return -1
    If CompHas(UpperPath, "/FONT_INIT.BI") Then Return -1
    If CompHas(UpperPath, "-PLATFORM.BI") Then Return -1
    If CompHas(UpperPath, "\SIMULATOR-SRC\") Then Return -1
    If CompHas(UpperPath, "/SIMULATOR-SRC/") Then Return -1

    /'
        Some old-style applications keep their translation-unit body in a
        .bi file so focused smoke programs can include the same implementation.
        The file must identify that ownership explicitly; an ordinary public
        API header does not receive this exception.
    '/
    If CompHas(HeaderUpper, "PRIVATE IMPLEMENTATION INCLUDE") Then Return -1

    Return 0
End Function

Function CompIncludeUpperMacroInvocation(ByRef CodeText As String) As Integer
    Dim As Integer ParenPos
    Dim As Integer I
    Dim As String WorkText
    Dim As String NameText
    Dim As String Ch

    WorkText = Trim(CodeText)
    ParenPos = InStr(WorkText, "(")
    If ParenPos <= 1 Then Return 0

    NameText = Trim(Left(WorkText, ParenPos - 1))
    If Len(NameText) = 0 Then Return 0
    If InStr(NameText, " ") <> 0 Then Return 0

    For I = 1 To Len(NameText)
        Ch = Mid(NameText, I, 1)

        If (Ch >= "A" And Ch <= "Z") OrElse _
           (Ch >= "0" And Ch <= "9") OrElse _
           Ch = "_" Then
            ' all-uppercase macro-style identifier
        Else
            Return 0
        End If
    Next I

    Return -1
End Function

' Return a normalised name only for a function-like macro definition. The
' include policy uses this to distinguish a declaration-generating macro from
' an ordinary call at include scope.
Function CompIncludeMacroDefinitionName(ByRef CodeUpper As String) As String
    Dim As Integer ParenPos
    Dim As Integer I
    Dim As String WorkText
    Dim As String NameText
    Dim As String Ch

    If CompStarts(CodeUpper, "#MACRO") = 0 Then Return ""

    WorkText = Trim(Mid(CodeUpper, 7))
    ParenPos = InStr(WorkText, "(")

    If ParenPos <= 1 Then Return ""

    NameText = Trim(Left(WorkText, ParenPos - 1))

    For I = 1 To Len(NameText)
        Ch = Mid(NameText, I, 1)

        If (Ch >= "A" And Ch <= "Z") OrElse _
           (Ch >= "0" And Ch <= "9") OrElse _
           Ch = "_" Then
            ' Macro names follow the same identifier rules as FreeBASIC names.
        Else
            Return ""
        End If
    Next I

    Return NameText
End Function

' A macro invocation is safe for FBL-INC-005 only after its own definition
' established that it begins with a declaration or a routine definition.
Function CompIncludeKnownDeclarationMacroInvocation(ByRef CodeText As String, _
    ByRef DeclarationMacros As String) As Integer

    Dim As Integer ParenPos
    Dim As String WorkText
    Dim As String NameText

    WorkText = Trim(CodeText)
    ParenPos = InStr(WorkText, "(")

    If ParenPos <= 1 Then Return 0

    NameText = Trim(Left(WorkText, ParenPos - 1))

    If Len(NameText) = 0 OrElse InStr(NameText, " ") <> 0 Then Return 0

    If InStr(DeclarationMacros, ";" + UCase(NameText) + ";") <> 0 Then Return -1

    Return 0
End Function

' A declaration-generating macro has no include-scope side effect when called.
' Do not trust an arbitrary macro merely because it is function-like.
Function CompIncludeMacroStartsDeclaration(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "DECLARE ") Then Return -1
    If CompStarts(CodeUpper, "SUB ") Then Return -1
    If CompStarts(CodeUpper, "FUNCTION ") Then Return -1
    If CompStarts(CodeUpper, "PROPERTY ") Then Return -1
    If CompStarts(CodeUpper, "CONSTRUCTOR ") Then Return -1
    If CompStarts(CodeUpper, "DESTRUCTOR ") Then Return -1
    If CompStarts(CodeUpper, "PRIVATE SUB ") Then Return -1
    If CompStarts(CodeUpper, "PRIVATE FUNCTION ") Then Return -1
    If CompStarts(CodeUpper, "PRIVATE PROPERTY ") Then Return -1
    If CompStarts(CodeUpper, "PRIVATE CONSTRUCTOR ") Then Return -1
    If CompStarts(CodeUpper, "PRIVATE DESTRUCTOR ") Then Return -1
    If CompStarts(CodeUpper, "PUBLIC SUB ") Then Return -1
    If CompStarts(CodeUpper, "PUBLIC FUNCTION ") Then Return -1
    If CompStarts(CodeUpper, "PUBLIC PROPERTY ") Then Return -1
    If CompStarts(CodeUpper, "PUBLIC CONSTRUCTOR ") Then Return -1
    If CompStarts(CodeUpper, "PUBLIC DESTRUCTOR ") Then Return -1

    Return 0
End Function

' This classifier keeps the public-include grammar in one auditable decision table. FB-LINTER: DISABLE-NEXT-LINE FBL111
Function CompDocSharedMutableDeclaration(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "COMMON SHARED ") = 0 AndAlso _
       CompStarts(CodeUpper, "DIM SHARED ") = 0 AndAlso _
       CompStarts(CodeUpper, "DIM SHARED AS ") = 0 Then
        Return 0
    End If

    If CompHas(CodeUpper, "=>") Then Return 0
    If CompHas(CodeUpper, "= _") Then Return 0
    If CompHas(CodeUpper, " AS CONST ") Then Return 0

    Return -1
End Function


Function CompFamilyDeclarationHit(ByRef RawUpper As String, ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "DIM ") Then Return -1
    If CompStarts(CodeUpper, "DECLARE ") Then Return -1
    ' This helper recognizes documentation tags; it is not undocumented. FB-LINTER: DISABLE-NEXT-LINE FBL-DECL-015
    If CompHas(RawUpper, "@RETURNS") Then Return -1
    If CompHas(CodeUpper, "BYREF") Then Return -1
    Return 0
End Function

Function CompHasTopLevelComma(ByRef TextIn As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As String Ch

    Depth = 0

    For I = 1 To Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If Ch = "(" Or Ch = "[" Or Ch = "{" Then
            Depth += 1
        ElseIf Ch = ")" Or Ch = "]" Or Ch = "}" Then
            If Depth > 0 Then Depth -= 1
        ElseIf Ch = "," And Depth = 0 Then
            Return -1
        End If
    Next I

    Return 0
End Function




' Type aliases have no End Type.  Only block-form UDTs contribute declaration scope.
Function CompTypeBeginsBlock(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "TYPE ") = 0 AndAlso CodeUpper <> "TYPE" Then Return 0
    If InStr(CodeUpper, " AS ") <> 0 Then Return 0

    Return -1
End Function

Function CompFamilyReturnHit(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "RETURN") Then Return -1
    If CompStarts(CodeUpper, "EXIT FUNCTION") Then Return -1
    If CompHas(CodeUpper, " EXIT FUNCTION") Then Return -1
    Return 0
End Function

Function CompReturnFunctionName(ByRef CodeUpper As String) As String
    Dim As String WorkText
    Dim As Integer StopPos
    Dim As Integer SpacePos
    Dim As Integer ParenPos

    If CompStarts(CodeUpper, "PRIVATE FUNCTION ") Then
        WorkText = Trim(Mid(CodeUpper, Len("PRIVATE FUNCTION ") + 1))
    ElseIf CompStarts(CodeUpper, "PUBLIC FUNCTION ") Then
        WorkText = Trim(Mid(CodeUpper, Len("PUBLIC FUNCTION ") + 1))
    ' This routine-name parser has distinct modifier branches. FB-LINTER: DISABLE-NEXT-LINE FBL-BOOL-008
    ElseIf CompStarts(CodeUpper, "STATIC FUNCTION ") Then
        WorkText = Trim(Mid(CodeUpper, Len("STATIC FUNCTION ") + 1))
    ElseIf CompStarts(CodeUpper, "FUNCTION ") Then
        WorkText = Trim(Mid(CodeUpper, Len("FUNCTION ") + 1))
    Else
        Return ""
    End If

    StopPos = Len(WorkText) + 1
    SpacePos = InStr(WorkText, " ")
    If SpacePos > 0 AndAlso SpacePos < StopPos Then StopPos = SpacePos
    ParenPos = InStr(WorkText, "(")
    If ParenPos > 0 AndAlso ParenPos < StopPos Then StopPos = ParenPos

    Return Trim(Left(WorkText, StopPos - 1))
End Function

Function CompReturnResultAssign(ByRef CodeUpper As String, _
    ByRef FunctionName As String) As Integer

    If Len(FunctionName) = 0 Then Return 0
    If CompStarts(CodeUpper, "FUNCTION =") Then Return -1
    If CompStarts(CodeUpper, "FUNCTION=") Then Return -1
    If CompStarts(CodeUpper, FunctionName + " =") Then Return -1
    If CompStarts(CodeUpper, FunctionName + "=") Then Return -1
    If CompHas(CodeUpper, " THEN FUNCTION =") Then Return -1
    If CompHas(CodeUpper, " THEN FUNCTION=") Then Return -1
    If CompHas(CodeUpper, " THEN " + FunctionName + " =") Then Return -1
    If CompHas(CodeUpper, " THEN " + FunctionName + "=") Then Return -1
    If CompHas(CodeUpper, ": FUNCTION =") Then Return -1
    If CompHas(CodeUpper, ": FUNCTION=") Then Return -1
    If CompHas(CodeUpper, ": " + FunctionName + " =") Then Return -1
    If CompHas(CodeUpper, ": " + FunctionName + "=") Then Return -1
    Return 0
End Function

Function CompReturnConditionalAssign(ByRef CodeUpper As String, _
    ByRef FunctionName As String) As Integer

    If Len(FunctionName) = 0 Then Return 0
    If CompStarts(CodeUpper, "IF ") = 0 AndAlso _
       CompStarts(CodeUpper, "ELSEIF ") = 0 AndAlso _
       CompStarts(CodeUpper, "CASE ") = 0 Then
        Return 0
    End If

    If CompReturnResultAssign(CodeUpper, FunctionName) Then Return -1
    Return 0
End Function

Function CompReturnExpression(ByRef CodeUpper As String, ByRef RawUpper As String) As Integer
    Dim As Integer ReturnPos
    Dim As Integer SearchPos
    Dim As String BeforeChar
    Dim As String AfterChar
    Dim As String ReturnText

    /'
        FreeBASIC permits multiple statements on one physical line. A return
        following `:` or `Then` is just as conclusive as a line-leading return,
        provided RETURN is a standalone token rather than part of an identifier.
    '/
    SearchPos = 1

    Do
        ReturnPos = InStr(SearchPos, CodeUpper, "RETURN")
        If ReturnPos = 0 Then Exit Do

        BeforeChar = ""
        AfterChar = ""

        If ReturnPos > 1 Then
            BeforeChar = Mid(CodeUpper, ReturnPos - 1, 1)
        End If

        If ReturnPos + Len("RETURN") <= Len(CodeUpper) Then
            AfterChar = Mid(CodeUpper, ReturnPos + Len("RETURN"), 1)
        End If

        If (Len(BeforeChar) = 0 OrElse IsCodeIdentifierChar(BeforeChar) = 0) AndAlso _
           (Len(AfterChar) = 0 OrElse IsCodeIdentifierChar(AfterChar) = 0) Then
            ReturnText = Trim(Mid(CodeUpper, ReturnPos + Len("RETURN")))
            If Len(ReturnText) > 0 AndAlso Left(ReturnText, 1) <> ":" Then Return -1

            ' TrimUpperCode removes string literal contents. Preserve an empty
            ' string result as a real return expression instead of mistaking
            ' `Return ""` for a value-less return.
            If Len(ReturnText) = 0 Then
                If InStr(RawUpper, "RETURN " + Chr(34)) <> 0 OrElse _
                   InStr(RawUpper, "RETURN" + Chr(34)) <> 0 Then
                    Return -1
                End If
            End If
        End If

        SearchPos = ReturnPos + Len("RETURN")
    Loop

    Return 0
End Function






Function CompReturnRecursiveCall(ByRef CodeUpper As String, _
    ByRef FunctionName As String) As Integer

    Dim As String CallText
    Dim As Integer CallPos
    Dim As String BeforeChar

    If Len(FunctionName) = 0 Then Return 0
    If CompReturnFunctionName(CodeUpper) = FunctionName Then Return 0

    CallText = FunctionName + "("
    CallPos = InStr(CodeUpper, CallText)

    Do While CallPos <> 0
        BeforeChar = ""

        If CallPos > 1 Then
            BeforeChar = Mid(CodeUpper, CallPos - 1, 1)
        End If

        If Len(BeforeChar) = 0 OrElse IsCodeIdentifierChar(BeforeChar) = 0 Then
            Return -1
        End If

        CallPos = InStr(CallPos + Len(CallText), CodeUpper, CallText)
    Loop

    Return 0
End Function

Function CompFamilyControlFlowHit(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "GOTO") Then Return -1
    If CompHas(CodeUpper, "LABEL") Then Return -1
    If CompHas(CodeUpper, "ERRORHANDLER") Then Return -1
    If CodeUpper = "END" Then Return -1
    Return 0
End Function

Function CompFamilyErrorHit(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "ON ERROR") Then Return -1
    If CompHas(CodeUpper, "ERR") Then Return -1
    If CompStarts(CodeUpper, "RESUME NEXT") Then Return -1
    If CompStarts(CodeUpper, "OPEN ") Then Return -1
    Return 0
End Function

Function CompFamilyPointerHit(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, " PTR") Then Return -1
    If CompHas(CodeUpper, "ALLOCATE(") Then Return -1
    If CompHas(CodeUpper, "REALLOCATE(") Then Return -1
    If CompHas(CodeUpper, "DEALLOCATE(") Then Return -1
    If CompHas(CodeUpper, "STRPTR(") Then Return -1
    If CompHas(CodeUpper, "VARPTR(") Then Return -1
    Return 0
End Function

Declare Function CompPtrStarIsUnary(ByRef CodeUpper As String, ByVal StarPos As Integer) As Integer

' -------------------------------------------------------------------------
' Pointer lifetime and allocation policy
' -------------------------------------------------------------------------

Function CompPtrDereferenceName(ByRef CodeUpper As String) As String
    Dim As Integer StarPos
    Dim As Integer ScanPos
    Dim As Integer NameStart
    Dim As Integer NameEnd
    Dim As String NameText
    Dim As String NextChar

    If CompStarts(CodeUpper, "#") Then Return ""

    StarPos = InStr(CodeUpper, "*")

    Do While StarPos <> 0
        If CompPtrStarIsUnary(CodeUpper, StarPos) = 0 Then
            StarPos = InStr(StarPos + 1, CodeUpper, "*")
            Continue Do
        End If

        ScanPos = StarPos + 1

        Do While ScanPos <= Len(CodeUpper)
            If Mid(CodeUpper, ScanPos, 1) <> " " And _
               Mid(CodeUpper, ScanPos, 1) <> Chr(9) Then
                Exit Do
            End If

            ScanPos += 1
        Loop

        If ScanPos <= Len(CodeUpper) Then
            If IsCodeIdentifierChar(Mid(CodeUpper, ScanPos, 1)) Then
                NameStart = ScanPos
                NameEnd = ScanPos

                Do While NameEnd <= Len(CodeUpper)
                    If IsCodeIdentifierChar(Mid(CodeUpper, NameEnd, 1)) = 0 Then
                        Exit Do
                    End If

                    NameEnd += 1
                Loop

                NameText = Mid(CodeUpper, NameStart, NameEnd - NameStart)

                If NameText = "P" Then
                    NextChar = ""

                    If NameEnd <= Len(CodeUpper) Then
                        NextChar = Mid(CodeUpper, NameEnd, 1)
                    End If

                    If Len(NextChar) = 0 Or IsCodeIdentifierChar(NextChar) = 0 Then
                        Return NameText
                    End If
                End If
            End If
        End If

        StarPos = InStr(StarPos + 1, CodeUpper, "*")
    Loop

    Return ""
End Function

Function CompPtrDereference(ByRef CodeUpper As String) As Integer
    If Len(CompPtrDereferenceName(CodeUpper)) <> 0 Then Return -1
    Return 0
End Function

Function CompPtrNullCheckName(ByRef CodeUpper As String) As String
    If CompStarts(CodeUpper, "IF") = 0 AndAlso _
       CompStarts(CodeUpper, "ELSEIF") = 0 AndAlso _
       CompStarts(CodeUpper, "WHILE") = 0 AndAlso _
       CompStarts(CodeUpper, "DO WHILE") = 0 AndAlso _
       CompStarts(CodeUpper, "LOOP UNTIL") = 0 Then
        Return ""
    End If

    If CompHas(CodeUpper, "P <> 0") Then Return "P"
    If CompHas(CodeUpper, "P = 0") Then Return "P"
    If CompHas(CodeUpper, "P <> NULL") Then Return "P"
    If CompHas(CodeUpper, "P = NULL") Then Return "P"
    Return ""
End Function

Function CompPtrNullCheck(ByRef CodeUpper As String) As Integer
    If Len(CompPtrNullCheckName(CodeUpper)) <> 0 Then Return -1
    Return 0
End Function

/'
    A one-line null guard followed by Return establishes that p is non-null
    on every later reachable line in the current routine.  Restrict this to
    the exact guard-clause form so an enclosing conditional cannot be mistaken
    for a routine-wide proof.
'/
Function CompPtrReturningNullGuardName(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "IF P = 0 THEN RETURN") Then Return "P"
    If StartsWithText(Work, "IF P=0 THEN RETURN") Then Return "P"
    If StartsWithText(Work, "IF P = NULL THEN RETURN") Then Return "P"
    If StartsWithText(Work, "IF P=NULL THEN RETURN") Then Return "P"

    Return ""
End Function

' A multiline guard is proved only when it begins at routine-local If depth 1.
Function CompPtrMultilineNullGuardName(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = Trim(CodeUpper)

    If Work = "IF P = 0 THEN" Then Return "P"
    If Work = "IF P=0 THEN" Then Return "P"
    If Work = "IF P = NULL THEN" Then Return "P"
    If Work = "IF P=NULL THEN" Then Return "P"
    If Work = "IF( P = 0 ) THEN" Then Return "P"
    If Work = "IF( P=0 ) THEN" Then Return "P"
    If Work = "IF( P = NULL ) THEN" Then Return "P"
    If Work = "IF( P=NULL ) THEN" Then Return "P"

    Return ""
End Function

/'
    An explicit non-null branch proves the pointer only until an Else, an
    assignment to that pointer, or the matching End If.  This complements the
    routine-wide guard-clause rule without allowing the local proof to escape
    its branch.
'/
Function CompPtrNonNullBranchName(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = Trim(CodeUpper)

    If Work = "IF P <> 0 THEN" Then Return "P"
    If Work = "IF P<>0 THEN" Then Return "P"
    If Work = "IF P <> NULL THEN" Then Return "P"
    If Work = "IF P<>NULL THEN" Then Return "P"
    If Work = "IF( P <> 0 ) THEN" Then Return "P"
    If Work = "IF( P<>0 ) THEN" Then Return "P"
    If Work = "IF( P <> NULL ) THEN" Then Return "P"
    If Work = "IF( P<>NULL ) THEN" Then Return "P"
    If Work = "ELSEIF P <> 0 THEN" Then Return "P"
    If Work = "ELSEIF P<>0 THEN" Then Return "P"
    If Work = "ELSEIF P <> NULL THEN" Then Return "P"
    If Work = "ELSEIF P<>NULL THEN" Then Return "P"

    Return ""
End Function

' A short-circuit guard is local to the right side of its AndAlso expression.
Function CompPtrShortCircuitDerefIsGuarded(ByRef CodeUpper As String, _
    ByRef PointerName As String) As Integer

    Dim As Integer AndAlsoPos
    Dim As Integer DereferencePos
    Dim As Integer GuardPos

    If Len(PointerName) = 0 Then Return 0

    AndAlsoPos = InStr(CodeUpper, " ANDALSO ")
    If AndAlsoPos = 0 Then Return 0

    GuardPos = InStr(CodeUpper, PointerName + " <> 0")
    If GuardPos = 0 Then GuardPos = InStr(CodeUpper, PointerName + " = 0")
    If GuardPos = 0 Then GuardPos = InStr(CodeUpper, PointerName + " <> NULL")
    If GuardPos = 0 Then GuardPos = InStr(CodeUpper, PointerName + " = NULL")
    If GuardPos = 0 OrElse GuardPos > AndAlsoPos Then Return 0

    DereferencePos = InStr(AndAlsoPos + Len(" ANDALSO "), _
        CodeUpper, "*" + PointerName)
    If DereferencePos = 0 Then
        DereferencePos = InStr(AndAlsoPos + Len(" ANDALSO "), _
            CodeUpper, "* " + PointerName)
    End If

    If DereferencePos > AndAlsoPos Then Return -1

    Return 0
End Function

Function CompPtrLastIdentifier(ByRef TextIn As String) As String
    Dim As Integer ScanIndex
    Dim As Integer NameEnd
    Dim As Integer NameStart

    ScanIndex = Len(TextIn)

    Do While ScanIndex >= 1
        If Mid(TextIn, ScanIndex, 1) <> " " And Mid(TextIn, ScanIndex, 1) <> Chr(9) Then
            Exit Do
        End If

        ScanIndex -= 1
    Loop

    If ScanIndex < 1 Then Return ""
    If IsCodeIdentifierChar(Mid(TextIn, ScanIndex, 1)) = 0 Then Return ""

    NameEnd = ScanIndex
    NameStart = ScanIndex

    Do While NameStart >= 1
        If IsCodeIdentifierChar(Mid(TextIn, NameStart, 1)) = 0 Then
            Exit Do
        End If

        NameStart -= 1
    Loop

    NameStart += 1
    Return Mid(TextIn, NameStart, NameEnd - NameStart + 1)
End Function

Function CompPtrAssignmentLeftName(ByRef CodeUpper As String) As String
    Dim As Integer EqualPos
    Dim As String LeftText
    Dim As String DeclTarget

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Return ""

    LeftText = Trim(Left(CodeUpper, EqualPos - 1))
    If Len(LeftText) = 0 Then Return ""

    If InStr(LeftText, "*") <> 0 Then Return ""
    If InStr(LeftText, "->") <> 0 Then Return ""
    If InStr(LeftText, ".") <> 0 Then Return ""

    If InStr(LeftText, " ") <> 0 Then
        DeclTarget = AllocationTargetFromDeclaration(LeftText)
        If Len(DeclTarget) <> 0 Then Return DeclTarget
    End If

    Return CompPtrLastIdentifier(LeftText)
End Function

Function CompPtrDeleteTarget(ByRef CodeUpper As String) As String
    Dim As String WorkText

    WorkText = Trim(CodeUpper)

    If CompStarts(WorkText, "DELETE[] ") Then
        WorkText = Trim(Mid(WorkText, Len("DELETE[] ") + 1))
    ElseIf CompStarts(WorkText, "DELETE [] ") Then
        WorkText = Trim(Mid(WorkText, Len("DELETE [] ") + 1))
    ElseIf CompStarts(WorkText, "DELETE ") Then
        WorkText = Trim(Mid(WorkText, Len("DELETE ") + 1))
    Else
        Return ""
    End If

    Return ProjectIndexFirstIdentifier(WorkText)
End Function

Function CompPtrNewTypeTextIsSimple(ByRef TypeText As String) As Integer
    Dim As Integer ScanIndex
    Dim As String CharacterText

    If Len(Trim(TypeText)) = 0 Then Return 0

    For ScanIndex = 1 To Len(TypeText)
        CharacterText = Mid(TypeText, ScanIndex, 1)
        If IsCodeIdentifierChar(CharacterText) = 0 AndAlso _
           CharacterText <> " " AndAlso CharacterText <> Chr(9) AndAlso _
           CharacterText <> "." Then
            Return 0
        End If
    Next ScanIndex

    Return -1
End Function

' FBC lowers New/Delete before exporting procedure AST nodes. Keep the source
' shape check narrow and let schema-12 binding facts establish pointer identity.
Function CompPtrDirectNewDeclarationShape(ByRef CodeUpper As String, _
    ByRef TargetNameOut As String) As Integer

    Dim As Integer EqualPosition
    Dim As Integer OpenBracketPosition
    Dim As Integer CloseBracketPosition
    Dim As String LeftText
    Dim As String RightText
    Dim As String TypeText

    TargetNameOut = ""
    EqualPosition = InStr(CodeUpper, "=")
    If EqualPosition = 0 Then Return 0

    LeftText = Trim(Left(CodeUpper, EqualPosition - 1))
    If StartsWithText(LeftText, "DIM AS ") = 0 OrElse _
       InStr(LeftText, ",") <> 0 OrElse _
       InStr(LeftText, "(") <> 0 Then
        Return 0
    End If

    TargetNameOut = AllocationTargetFromDeclaration(LeftText)
    If Len(TargetNameOut) = 0 Then Return 0

    RightText = Trim(Mid(CodeUpper, EqualPosition + 1))
    If StartsWithText(RightText, "NEW ") = 0 Then Return 0

    TypeText = Trim(Mid(RightText, Len("NEW ") + 1))
    If Len(TypeText) = 0 OrElse InStr(TypeText, ":") <> 0 OrElse _
       InStr(TypeText, "(") <> 0 OrElse _
       Mid(TypeText, Len(TypeText), 1) = "_" Then
        Return 0
    End If

    OpenBracketPosition = InStr(TypeText, "[")
    CloseBracketPosition = InStrRev(TypeText, "]")
    If OpenBracketPosition <> 0 Then
        If CloseBracketPosition <> Len(TypeText) OrElse _
           OpenBracketPosition <= 1 Then
            Return 0
        End If

        TypeText = Trim(Left(TypeText, OpenBracketPosition - 1))
        If CompPtrNewTypeTextIsSimple(TypeText) = 0 Then Return 0
        Return 2
    End If

    If CloseBracketPosition <> 0 OrElse _
       CompPtrNewTypeTextIsSimple(TypeText) = 0 Then
        Return 0
    End If

    Return 1
End Function

Function CompPtrDirectDeclarationTargetRange(ByRef SourceLine As String, _
    ByRef TargetName As String, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As Integer EqualPosition
    Dim As Integer TargetPosition
    Dim As Integer TargetEndPosition
    Dim As String LeftText
    Dim As String SourceUpper
    Dim As String BoundaryText

    StartColumnOut = 0
    EndColumnOut = 0
    If Len(TargetName) = 0 Then Return 0

    EqualPosition = InStr(SourceLine, "=")
    If EqualPosition = 0 Then Return 0
    LeftText = Left(SourceLine, EqualPosition - 1)
    SourceUpper = UCase(LeftText)
    TargetPosition = InStrRev(SourceUpper, UCase(TargetName))
    If TargetPosition = 0 Then Return 0

    TargetEndPosition = TargetPosition + Len(TargetName)
    If TargetPosition > 1 Then
        BoundaryText = Mid(SourceUpper, TargetPosition - 1, 1)
        If IsCodeIdentifierChar(BoundaryText) <> 0 OrElse _
           InStr("$%&!#", BoundaryText) <> 0 Then
            Return 0
        End If
    End If
    If TargetEndPosition <= Len(SourceUpper) Then
        BoundaryText = Mid(SourceUpper, TargetEndPosition, 1)
        If IsCodeIdentifierChar(BoundaryText) <> 0 OrElse _
           InStr("$%&!#", BoundaryText) <> 0 Then
            Return 0
        End If
    End If

    StartColumnOut = TargetPosition - 1
    EndColumnOut = StartColumnOut + Len(TargetName)
    Return -1
End Function

Function CompPtrDirectDeleteTarget(ByRef CodeUpper As String, _
    ByRef SourceLine As String, ByRef TargetNameOut As String, _
    ByRef IsArrayDeleteOut As Integer, _
    ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As Integer SourceCursor
    Dim As Integer TargetEndPosition
    Dim As Integer SourceDeleteIsArray
    Dim As String WorkText
    Dim As String TargetText
    Dim As String CharacterText

    TargetNameOut = ""
    IsArrayDeleteOut = 0
    StartColumnOut = 0
    EndColumnOut = 0

    WorkText = Trim(CodeUpper)
    If CompStarts(WorkText, "DELETE[] ") Then
        IsArrayDeleteOut = -1
        TargetText = Trim(Mid(WorkText, Len("DELETE[] ") + 1))
    ElseIf CompStarts(WorkText, "DELETE [] ") Then
        IsArrayDeleteOut = -1
        TargetText = Trim(Mid(WorkText, Len("DELETE [] ") + 1))
    ElseIf CompStarts(WorkText, "DELETE ") Then
        TargetText = Trim(Mid(WorkText, Len("DELETE ") + 1))
    Else
        Return 0
    End If

    If Len(TargetText) = 0 Then Return 0
    For SourceCursor = 1 To Len(TargetText)
        CharacterText = Mid(TargetText, SourceCursor, 1)
        If IsCodeIdentifierChar(CharacterText) = 0 Then Return 0
    Next SourceCursor

    SourceCursor = 1
    Do While SourceCursor <= Len(SourceLine) AndAlso _
             (Mid(SourceLine, SourceCursor, 1) = " " OrElse _
              Mid(SourceLine, SourceCursor, 1) = Chr(9))
        SourceCursor += 1
    Loop
    If UCase(Mid(SourceLine, SourceCursor, Len("DELETE"))) <> "DELETE" Then
        Return 0
    End If
    SourceCursor += Len("DELETE")

    Do While SourceCursor <= Len(SourceLine) AndAlso _
             (Mid(SourceLine, SourceCursor, 1) = " " OrElse _
              Mid(SourceLine, SourceCursor, 1) = Chr(9))
        SourceCursor += 1
    Loop

    If SourceCursor <= Len(SourceLine) AndAlso _
       Mid(SourceLine, SourceCursor, 1) = "[" Then
        If SourceCursor >= Len(SourceLine) OrElse _
           Mid(SourceLine, SourceCursor + 1, 1) <> "]" Then
            Return 0
        End If
        SourceDeleteIsArray = -1
        SourceCursor += 2
        Do While SourceCursor <= Len(SourceLine) AndAlso _
                 (Mid(SourceLine, SourceCursor, 1) = " " OrElse _
                  Mid(SourceLine, SourceCursor, 1) = Chr(9))
            SourceCursor += 1
        Loop
    End If

    If SourceDeleteIsArray <> IsArrayDeleteOut Then Return 0

    TargetEndPosition = SourceCursor + Len(TargetText)
    If TargetEndPosition > Len(SourceLine) + 1 OrElse _
       UCase(Mid(SourceLine, SourceCursor, Len(TargetText))) <> _
           UCase(TargetText) Then
        Return 0
    End If
    If TargetEndPosition <= Len(SourceLine) Then
        CharacterText = Mid(SourceLine, TargetEndPosition, 1)
        If IsCodeIdentifierChar(CharacterText) <> 0 OrElse _
           InStr("$%&!#", CharacterText) <> 0 Then
            Return 0
        End If
    End If

    TargetNameOut = TargetText
    StartColumnOut = SourceCursor - 1
    EndColumnOut = StartColumnOut + Len(TargetText)
    Return -1
End Function

Function CompPtrFieldNullGuardName(ByRef CodeUpper As String) As String
    Dim As Integer ArrowPos
    Dim As Integer EqualPos
    Dim As Integer StartPos
    Dim As Integer EndPos

    If CompStarts(CodeUpper, "IF") = 0 AndAlso _
       CompStarts(CodeUpper, "ELSEIF") = 0 Then
        Return ""
    End If

    ArrowPos = InStr(CodeUpper, "->")
    If ArrowPos = 0 Then Return ""

    EqualPos = InStr(CodeUpper, " = NULL")
    If EqualPos = 0 Then EqualPos = InStr(CodeUpper, "= NULL")
    If EqualPos = 0 Then Return ""

    StartPos = ArrowPos

    Do While StartPos >= 1
        If IsCodeIdentifierChar(Mid(CodeUpper, StartPos, 1)) = 0 And _
           Mid(CodeUpper, StartPos, 1) <> "-" And _
           Mid(CodeUpper, StartPos, 1) <> ">" Then
            Exit Do
        End If

        StartPos -= 1
    Loop

    StartPos += 1
    EndPos = EqualPos - 1

    Do While EndPos >= StartPos
        If Mid(CodeUpper, EndPos, 1) <> " " And Mid(CodeUpper, EndPos, 1) <> Chr(9) Then
            Exit Do
        End If

        EndPos -= 1
    Loop

    If EndPos < StartPos Then Return ""
    Return Mid(CodeUpper, StartPos, EndPos - StartPos + 1)
End Function

Function CompPtrSafeAssignmentName(ByRef CodeUpper As String, ByRef SafeFields As String) As String
    Dim As String LeftName
    Dim As String RightText
    Dim As String FieldName
    Dim As Integer EqualPos
    Dim As Integer FieldStart
    Dim As Integer FieldEnd

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Return ""

    LeftName = CompPtrAssignmentLeftName(CodeUpper)
    If Len(LeftName) = 0 Then Return ""

    RightText = Trim(Mid(CodeUpper, EqualPos + 1))

    If CompStarts(RightText, "@") Then Return LeftName
    If CompHas(RightText, "LEXGETTEXT(") Then Return LeftName
    If CompHas(RightText, "LISTNEWNODE(") Then Return LeftName

    FieldStart = InStr(RightText, "->")

    If FieldStart <> 0 Then
        FieldEnd = FieldStart

        Do While FieldEnd <= Len(RightText)
            If IsCodeIdentifierChar(Mid(RightText, FieldEnd, 1)) = 0 And _
               Mid(RightText, FieldEnd, 1) <> "-" And _
               Mid(RightText, FieldEnd, 1) <> ">" Then
                Exit Do
            End If

            FieldEnd += 1
        Loop

        FieldStart -= 1

        Do While FieldStart >= 1
            If IsCodeIdentifierChar(Mid(RightText, FieldStart, 1)) = 0 Then
                Exit Do
            End If

            FieldStart -= 1
        Loop

        FieldStart += 1
        FieldName = Mid(RightText, FieldStart, FieldEnd - FieldStart)

        If Len(FieldName) <> 0 AndAlso _
           InStr(SafeFields, ";" + FieldName + ";") <> 0 Then
            Return LeftName
        End If
    End If

    Return ""
End Function

Function CompPtrAllocateMissingSizeOf(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "ALLOCATE(") = 0 Then Return 0
    If CompHas(CodeUpper, "CALLOCATE(") Then Return 0
    If CompHas(CodeUpper, "SIZEOF(") Then Return 0
    If CompHas(CodeUpper, "ALLOCATE(10)") Then Return -1
    If CompHas(CodeUpper, "ALLOCATE( 10 )") Then Return -1
    Return 0
End Function

Function CompPtrAllocateSizeOfPointer(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "ALLOCATE(SIZEOF(P))") Then Return -1
    If CompHas(CodeUpper, "ALLOCATE( SIZEOF(P) )") Then Return -1
    Return 0
End Function

Function CompPtrDirectReallocate(ByRef CodeUpper As String) As Integer
    Return ReallocateLosesOriginalPointer(CodeUpper)
End Function

Function CompPtrReallocateNeedsClear(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "REALLOCATE(STRINGRECORD") Then Return -1
    Return 0
End Function

Function CompPtrAllocateDynamicType(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "ALLOCATE(STRINGRECORD") Then Return -1
    Return 0
End Function

Function CompPtrDeallocate(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "DEALLOCATE(P)") Then Return -1
    If CompHas(CodeUpper, "DEALLOCATE( P )") Then Return -1
    Return 0
End Function

Function CompPtrDeallocateTarget(ByRef CodeUpper As String) As String
    Dim As Integer StartPos
    Dim As Integer EndPos
    Dim As String TargetText

    If CompStarts(CodeUpper, "#") Then Return ""

    StartPos = InStr(CodeUpper, "DEALLOCATE(")
    If StartPos = 0 Then Return ""

    StartPos += Len("DEALLOCATE(")
    EndPos = InStr(StartPos, CodeUpper, ")")
    If EndPos = 0 Then Return ""

    TargetText = Trim(Mid(CodeUpper, StartPos, EndPos - StartPos))
    If Len(TargetText) = 0 Then Return ""
    If InStr(TargetText, " ") <> 0 Then Return ""
    If InStr(TargetText, ".") <> 0 Then Return ""
    If InStr(TargetText, "->") <> 0 Then Return ""
    If InStr(TargetText, "[") <> 0 Then Return ""
    If InStr(TargetText, "(") <> 0 Then Return ""

    Return TargetText
End Function

Function CompPtrLineClearsDeallocatedTarget(ByRef CodeUpper As String, _
    ByRef TargetText As String) As Integer

    Dim As String WorkText
    Dim As Integer EqualPos
    Dim As String RightText

    If Len(TargetText) = 0 Then Return 0

    WorkText = Trim(CodeUpper)

    If CompStarts(WorkText, TargetText + " = 0") Then Return -1
    If CompStarts(WorkText, TargetText + "=0") Then Return -1
    If CompStarts(WorkText, TargetText + " = NULL") Then Return -1
    If CompStarts(WorkText, TargetText + "=NULL") Then Return -1
    If CompStarts(WorkText, TargetText + " = ALLOCATE(") Then Return -1
    If CompStarts(WorkText, TargetText + "=ALLOCATE(") Then Return -1
    If CompStarts(WorkText, TargetText + " = CALLOCATE(") Then Return -1
    If CompStarts(WorkText, TargetText + "=CALLOCATE(") Then Return -1

    If CompStarts(WorkText, TargetText + " =") OrElse _
       CompStarts(WorkText, TargetText + "=") Then
        EqualPos = InStr(WorkText, "=")
        If EqualPos > 0 Then
            RightText = Trim(Mid(WorkText, EqualPos + 1))
            If ContainsCodeToken(RightText, TargetText) = 0 Then Return -1
        End If
    End If

    Return 0
End Function

Function CompPtrLineUsesDeallocatedTarget(ByRef CodeUpper As String, _
    ByRef TargetText As String) As Integer

    If Len(TargetText) = 0 Then Return 0
    If CompPtrLineClearsDeallocatedTarget(CodeUpper, TargetText) Then Return 0

    If ContainsCodeToken(CodeUpper, TargetText) Then Return -1
    If CompHas(CodeUpper, "*" + TargetText) Then Return -1
    If CompHas(CodeUpper, TargetText + "->") Then Return -1

    Return 0
End Function

Function CompPtrDeallocateStringRecord(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "DEALLOCATE(STRINGRECORD") Then Return -1
    Return 0
End Function

Function CompPtrAddressStored(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "GLOBALPTR") And CompHas(CodeUpper, "VARPTR(") Then Return -1
    Return 0
End Function

Function CompPtrReturnedLocal(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "RETURN VARPTR(") Then Return -1
    Return 0
End Function

Function CompPtrAnyArithmetic(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "PTRARRAY[") Then Return -1
    If CompHas(CodeUpper, "ANY PTR") And CompHas(CodeUpper, " + ") Then Return -1
    Return 0
End Function

Function CompPtrPointerToInteger(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "CAST(INTEGER, P)") Then Return -1
    If CompHas(CodeUpper, "CAST( INTEGER, P )") Then Return -1
    Return 0
End Function

Function CompPtrVarPtrString(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "VARPTR(STRING)") Then Return -1
    Return 0
End Function

Function CompPtrStrPtrTemporary(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "STRPTR(") And CompHas(CodeUpper, "&") Then Return -1
    Return 0
End Function

Function CompPtrPlacementNew(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "NEW(P)") Then Return -1
    If CompHas(CodeUpper, "NEW (P)") Then Return -1
    Return 0
End Function

Function CompPtrRawClearDynamic(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer ScanPosition
    Dim As Integer TargetStart
    ' Compiler identities stay 64-bit even when the inspected target is 32-bit.
    Dim As LongInt VariableSymbolId
    Dim As LongInt VariableDataTypeId
    Dim As LongInt VariableSubTypeId
    Dim As String MaskedSource
    Dim As String WorkText
    Dim As String TargetName
    Dim As String ProcedureName
    Dim As String VariableKind
    Dim As String Character

    If FblintSemanticAuthoritative = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    WorkText = UCase(TrimCodeWhitespace(MaskedSource))
    If WorkText <> CodeUpper OrElse _
       CodeStartsWithKeyword(WorkText, "CLEAR") = 0 Then
        Return 0
    End If

    ScanPosition = Len("CLEAR") + 1
    Do While ScanPosition <= Len(WorkText)
        Character = Mid(WorkText, ScanPosition, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        ScanPosition += 1
    Loop

    If ScanPosition > Len(WorkText) OrElse _
       ProjectIndexIsIdentStart(Mid(WorkText, ScanPosition, 1)) = 0 Then
        Return 0
    End If

    TargetStart = ScanPosition
    ScanPosition += 1
    Do While ScanPosition <= Len(WorkText)
        Character = Mid(WorkText, ScanPosition, 1)
        If IsCodeIdentifierChar(Character) = 0 Then Exit Do
        ScanPosition += 1
    Loop
    TargetName = Mid(WorkText, TargetStart, ScanPosition - TargetStart)

    If ScanPosition <= Len(WorkText) Then
        Character = Mid(WorkText, ScanPosition, 1)
        If Character <> " " AndAlso Character <> Chr(9) AndAlso _
           Character <> "," AndAlso Character <> ":" Then
            Return 0
        End If
    End If

    ProcedureName = FblintSemanticProcedureNameAtLine( _
        FilePath, LineNumber)
    If FblintSemanticVariableInfoForScope(ProcedureName, TargetName, _
       VariableSymbolId, VariableDataTypeId, VariableSubTypeId, _
       VariableKind) = 0 Then
        Return 0
    End If

    If VariableKind = "dynamic-string" Then Return -1
    If VariableKind <> "aggregate" OrElse VariableSubTypeId <= 0 Then
        Return 0
    End If

    Return FblintSemanticTypeHasLifetimeOperation(VariableSubTypeId)
End Function

' -------------------------------------------------------------------------
' String conversion and file handling
' -------------------------------------------------------------------------

Function CompStrCallIsQualified(ByRef CodeUpper As String, _
    ByVal CallStartPosition As Integer) As Integer

    Dim As Integer ScanPosition
    Dim As String Character

    ScanPosition = CallStartPosition - 1
    Do While ScanPosition >= 1
        Character = Mid(CodeUpper, ScanPosition, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        ScanPosition -= 1
    Loop

    If ScanPosition >= 1 Then
        Character = Mid(CodeUpper, ScanPosition, 1)
        If Character = "." OrElse Character = ">" Then Return -1
    End If

    Return 0
End Function

Function CompStrArgumentIsStringLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer) As Integer

    Dim As Integer EscapedString
    Dim As Integer I
    Dim As String Character

    If StartPosition > EndPosition Then Return 0
    If Mid(SourceLine, StartPosition, 1) = "!" Then
        EscapedString = -1
        StartPosition += 1
    End If

    If StartPosition >= EndPosition OrElse _
       Mid(SourceLine, StartPosition, 1) <> Chr(ASCII_DOUBLE_QUOTE) OrElse _
       Mid(SourceLine, EndPosition, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then
        Return 0
    End If

    I = StartPosition + 1
    Do While I < EndPosition
        Character = Mid(SourceLine, I, 1)
        If EscapedString <> 0 AndAlso Character = "\" Then
            I += 2
            Continue Do
        ElseIf Character = Chr(ASCII_DOUBLE_QUOTE) Then
            If EscapedString = 0 AndAlso _
               I + 1 < EndPosition AndAlso _
               Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                I += 2
                Continue Do
            End If
            Return 0
        End If
        I += 1
    Loop

    Return -1
End Function





Function CompHasFileIoStatement(ByRef CodeUpper As String, _
    ByRef VerbText As String) As Integer

    Dim As String Needle

    Needle = UCase(VerbText) + " #"

    If CompStarts(CodeUpper, Needle) Then Return -1
    If InStr(CodeUpper, ": " + Needle) <> 0 Then Return -1

    Return 0
End Function


Function CompIoOpenStatement(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "OPEN AS ") Then Return 0
    If CompStarts(CodeUpper, "OPEN ") Then Return -1
    Return 0
End Function














Function CompFamilyArrayHit(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "REDIM") Then Return -1
    If CompHas(CodeUpper, "UBOUND(") Then Return -1
    If CompHas(CodeUpper, "LBOUND(") Then Return -1
    If CompHas(CodeUpper, "ERASE ") Then Return -1
    If CompHas(CodeUpper, "VALUES(") Then Return -1
    Return 0
End Function

Function CompArrayHasBoundCall(ByRef CodeUpper As String, ByRef BoundName As String) As Integer
    If ContainsCodeToken(CodeUpper, BoundName) = 0 Then Return 0
    If CompHas(CodeUpper, BoundName + "(") Then Return -1
    If CompHas(CodeUpper, BoundName + " (") Then Return -1
    Return 0
End Function


Declare Function CompArrayBoundName(ByRef CodeUpper As String, _
    ByRef BoundName As String) As String
Declare Function CompArrayNameInSet(ByRef ArraySet As String, _
    ByRef ArrayName As String) As Integer





Function CompArrayNameAfterKeyword(ByRef CodeUpper As String, ByRef KeywordText As String) As String
    Dim As String RestText
    Dim As Integer I
    Dim As String Ch

    If CompStarts(CodeUpper, KeywordText) = 0 Then Return ""

    RestText = Trim(Mid(CodeUpper, Len(KeywordText) + 1))
    If Len(RestText) = 0 Then Return ""

    For I = 1 To Len(RestText)
        Ch = Mid(RestText, I, 1)
        If Ch = "(" Or Ch = " " Or Ch = "," Or Ch = ":" Then
            Return Left(RestText, I - 1)
        End If
    Next I

    Return RestText
End Function

Function CompArrayBoundName(ByRef CodeUpper As String, ByRef BoundName As String) As String
    Dim As Integer StartPos
    Dim As Integer EndPos
    Dim As String NameText

    StartPos = InStr(CodeUpper, BoundName + "(")
    If StartPos = 0 Then StartPos = InStr(CodeUpper, BoundName + " (")
    If StartPos = 0 Then Return ""

    StartPos = InStr(StartPos, CodeUpper, "(")
    If StartPos = 0 Then Return ""
    StartPos += 1

    Do While StartPos <= Len(CodeUpper) And Mid(CodeUpper, StartPos, 1) = " "
        StartPos += 1
    Loop

    EndPos = StartPos
    Do While EndPos <= Len(CodeUpper)
        Select Case Mid(CodeUpper, EndPos, 1)
        Case " ", ")", ","
            Exit Do
        End Select
        EndPos += 1
    Loop

    NameText = Trim(Mid(CodeUpper, StartPos, EndPos - StartPos))
    Return NameText
End Function

Function CompLastTokenBeforeArrayParen(ByRef PrefixText As String) As String
    Dim As Integer TokenPos
    Dim As Integer EndPos
    Dim As String Work

    Work = RTrim(PrefixText)
    EndPos = Len(Work)
    TokenPos = EndPos

    Do While TokenPos > 0
        Select Case Mid(Work, TokenPos, 1)
        Case " ", Chr(9)
            Exit Do
        End Select
        TokenPos -= 1
    Loop

    Return Trim(Mid(Work, TokenPos + 1, EndPos - TokenPos))
End Function

Function CompArrayDeclaredZeroBasedName(ByRef CodeUpper As String) As String
    Dim As String Work
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As String BoundText
    Dim As String ArrayName

    Work = Trim(CodeUpper)

    If CompStarts(Work, "DIM ") = 0 AndAlso _
       CompStarts(Work, "STATIC ") = 0 AndAlso _
       CompStarts(Work, "REDIM ") = 0 AndAlso _
       CompStarts(Work, "COMMON SHARED ") = 0 Then
        Return ""
    End If

    OpenPos = InStr(Work, "(")
    If OpenPos = 0 Then Return ""

    ClosePos = InStr(OpenPos + 1, Work, ")")
    If ClosePos = 0 Then Return ""

    BoundText = Trim(Mid(Work, OpenPos + 1, ClosePos - OpenPos - 1))

    If InStr(BoundText, "0 TO ") = 0 AndAlso _
       InStr(BoundText, "0TO ") = 0 AndAlso _
       BoundText <> "..." Then
        Return ""
    End If

    ArrayName = CompLastTokenBeforeArrayParen(Left(Work, OpenPos - 1))
    If Len(ArrayName) = 0 Then Return ""
    If ArrayName = "AS" Then Return ""

    Return ArrayName
End Function

' A bound expression that is not a literal changes DIM into a variable-length
' array, even when OPTION STATIC is active. Keep this deliberately narrow:
' named constants can be proven by the compiler, but require symbol tracking
' that this line-oriented rule does not have.
' -------------------------------------------------------------------------
' Array bounds and indexing
' -------------------------------------------------------------------------

Function CompArrayBoundsAreIntegerLiterals(ByRef BoundText As String) As Integer
    Dim As Integer PartStart
    Dim As Integer CommaPos
    Dim As Integer ToPos
    Dim As String PartText

    PartStart = 1

    Do
        CommaPos = InStr(PartStart, BoundText, ",")
        If CommaPos = 0 Then
            PartText = Trim(Mid(BoundText, PartStart))
        Else
            PartText = Trim(Mid(BoundText, PartStart, CommaPos - PartStart))
        End If

        ToPos = InStr(PartText, " TO ")
        If ToPos = 0 Then
            If ParserIsIntegerLiteral(PartText) = 0 Then Return 0
        Else
            If ParserIsIntegerLiteral(Left(PartText, ToPos - 1)) = 0 Then Return 0
            If ParserIsIntegerLiteral(Mid(PartText, ToPos + 4)) = 0 Then Return 0
        End If

        If CommaPos = 0 Then Exit Do
        PartStart = CommaPos + 1
    Loop

    Return -1
End Function

' Fixed arrays retain their declared bounds for their complete scope. A DIM
' declaration is fixed only when every bound is literal and OPTION DYNAMIC is
' not active; every other declaration remains subject to its runtime bounds.
Function CompArrayDeclaredFixedName(ByRef CodeUpper As String, _
    ByVal DynamicArraysEnabled As Integer) As String
    Dim As String Work
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As String BoundText
    Dim As String ArrayName

    Work = Trim(CodeUpper)

    If DynamicArraysEnabled <> 0 Then Return ""

    If CompStarts(Work, "DIM ") = 0 AndAlso _
       CompStarts(Work, "STATIC ") = 0 Then
        Return ""
    End If

    OpenPos = InStr(Work, "(")
    If OpenPos = 0 Then Return ""

    ClosePos = InStr(OpenPos + 1, Work, ")")
    If ClosePos = 0 Then Return ""

    BoundText = Trim(Mid(Work, OpenPos + 1, ClosePos - OpenPos - 1))
    If Len(BoundText) = 0 OrElse BoundText = "..." Then Return ""
    If CompArrayBoundsAreIntegerLiterals(BoundText) = 0 Then Return ""

    ArrayName = CompLastTokenBeforeArrayParen(Left(Work, OpenPos - 1))
    If Len(ArrayName) = 0 Then Return ""
    If ArrayName = "AS" Then Return ""

    Return ArrayName
End Function

Function CompArrayRedimName(ByRef CodeUpper As String) As String
    If CompStarts(CodeUpper, "REDIM PRESERVE ") Then
        Return CompArrayNameAfterKeyword(CodeUpper, "REDIM PRESERVE ")
    End If

    If CompStarts(CodeUpper, "REDIM SHARED ") Then
        Return CompArrayNameAfterKeyword(CodeUpper, "REDIM SHARED ")
    End If

    If CompStarts(CodeUpper, "REDIM ") Then
        Return CompArrayNameAfterKeyword(CodeUpper, "REDIM ")
    End If

    Return ""
End Function


Function CompArrayNameInSet(ByRef ArraySet As String, ByRef ArrayName As String) As Integer
    If Len(ArrayName) = 0 Then Return 0
    If InStr(ArraySet, ";" + ArrayName + ";") <> 0 Then Return -1
    Return 0
End Function

Sub CompArrayAddName(ByRef ArraySet As String, ByRef ArrayName As String)
    If Len(ArrayName) = 0 Then Exit Sub
    If CompArrayNameInSet(ArraySet, ArrayName) Then Exit Sub
    ArraySet += ArrayName + ";"
End Sub

Sub CompArrayRemoveName(ByRef ArraySet As String, ByRef ArrayName As String)
    Dim As String NeedleText
    Dim As Integer HitPos

    If Len(ArrayName) = 0 Then Exit Sub

    NeedleText = ";" + ArrayName + ";"
    HitPos = InStr(ArraySet, NeedleText)

    If HitPos = 0 Then Exit Sub

    ArraySet = Left(ArraySet, HitPos - 1) + ";" + _
        Mid(ArraySet, HitPos + Len(NeedleText))
End Sub















Function CompBoolIfLine(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "IF ") Then Return -1
    If CompStarts(CodeUpper, "ELSEIF ") Then Return -1
    Return 0
End Function


' Distinguish unary pointer dereference from multiplication before pointer rules inspect it.
Function CompPtrStarIsUnary(ByRef CodeUpper As String, ByVal StarPos As Integer) As Integer
    Dim As String BeforeText
    Dim As String PreviousChar

    BeforeText = RTrim(Left(CodeUpper, StarPos - 1))
    If Len(BeforeText) = 0 Then Return -1

    PreviousChar = Right(BeforeText, 1)

    If PreviousChar = "(" Or PreviousChar = "," Or PreviousChar = "=" Or _
       PreviousChar = "<" Or PreviousChar = ">" Or PreviousChar = ":" Or _
       PreviousChar = "+" Or PreviousChar = "-" Or PreviousChar = "&" Then
        Return -1
    End If

    Select Case LastIdentifierToken(BeforeText)
    Case "AND", "OR", "XOR", "NOT", "IF", "ELSEIF", "WHILE", "UNTIL", _
         "PRINT", "CLEAR", "RETURN", "CASE", "SELECT", "THEN", "TO", "STEP"
        Return -1
    End Select

    Return 0
End Function

Function CompFamilyNumericHit(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "INTEGER") Then Return -1
    If CompHas(CodeUpper, "UINTEGER") Then Return -1
    If CompHas(CodeUpper, "SINGLE") Then Return -1
    If CompHas(CodeUpper, "DOUBLE") Then Return -1
    If CompHas(CodeUpper, "TIMER") Then Return -1
    If ContainsCodeToken(CodeUpper, "RND") Then Return -1
    If CompHas(CodeUpper, " SHL ") Then Return -1
    If CompHas(CodeUpper, " MOD ") Then Return -1
    Return 0
End Function

Function CompNumConstOverflow(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "2147483647 + 1") Then Return -1
    If CompHas(CodeUpper, "32767 + 1") Then Return -1
    Return 0
End Function

Function CompNumWidenHasMultiplication(ByRef CodeUpper As String) As Integer
    Dim As Integer I
    Dim As Integer PreviousPosition
    Dim As Integer NextPosition
    Dim As Integer OperandPosition
    Dim As String PreviousChar
    Dim As String NextChar

    For I = 1 To Len(CodeUpper)
        If Mid(CodeUpper, I, 1) <> "*" Then Continue For

        PreviousPosition = I - 1
        Do While PreviousPosition > 0
            PreviousChar = Mid(CodeUpper, PreviousPosition, 1)
            If PreviousChar <> " " AndAlso PreviousChar <> Chr(9) Then Exit Do
            PreviousPosition -= 1
        Loop
        If PreviousPosition < 1 Then Continue For

        PreviousChar = Mid(CodeUpper, PreviousPosition, 1)
        If InStr("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_)]}%$!#&", _
                 PreviousChar) = 0 Then
            Continue For
        End If

        NextPosition = I + 1
        Do While NextPosition <= Len(CodeUpper)
            NextChar = Mid(CodeUpper, NextPosition, 1)
            If NextChar <> " " AndAlso NextChar <> Chr(9) Then Exit Do
            NextPosition += 1
        Loop
        If NextPosition > Len(CodeUpper) Then Continue For

        NextChar = Mid(CodeUpper, NextPosition, 1)
        If InStr("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_([{", _
                 NextChar) <> 0 Then
            Return -1
        End If

        If NextChar = "-" OrElse NextChar = "+" Then
            OperandPosition = NextPosition + 1
            Do While OperandPosition <= Len(CodeUpper)
                NextChar = Mid(CodeUpper, OperandPosition, 1)
                If NextChar <> " " AndAlso NextChar <> Chr(9) Then Exit Do
                OperandPosition += 1
            Loop
            If OperandPosition <= Len(CodeUpper) Then
                NextChar = Mid(CodeUpper, OperandPosition, 1)
                If InStr("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_([{", _
                         NextChar) <> 0 Then
                    Return -1
                End If
            End If
        ElseIf NextChar = "&" AndAlso _
               NextPosition < Len(CodeUpper) AndAlso _
               InStr("HBO", Mid(CodeUpper, NextPosition + 1, 1)) <> 0 Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function CompNumWidenAfterExpression(ByRef CodeUpper As String) As Integer
    ' Operator declarations describe an expression; they do not evaluate one.
    If StartsWithText(CodeUpper, "DECLARE ") Then Return 0

    If CompHas(CodeUpper, "WIDERESULT") AndAlso _
       CompNumWidenHasMultiplication(CodeUpper) Then Return -1
    If CompHas(CodeUpper, " AS LONGINT") AndAlso _
       CompNumWidenHasMultiplication(CodeUpper) Then Return -1
    Return 0
End Function

Function CompNumNarrowingTypeWidth(ByVal TypeCode As Integer) As Integer
    ' Widths are in bits; only fixed-width FreeBASIC types are classified.
    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_BYTE, FBLINT_SEMANTIC_TYPE_UBYTE
        Return 8
    Case FBLINT_SEMANTIC_TYPE_SHORT, FBLINT_SEMANTIC_TYPE_USHORT
        Return 16
    Case FBLINT_SEMANTIC_TYPE_LONG, FBLINT_SEMANTIC_TYPE_ULONG
        Return 32
    Case FBLINT_SEMANTIC_TYPE_LONGINT, FBLINT_SEMANTIC_TYPE_ULONGINT
        Return 64
    Case FBLINT_SEMANTIC_TYPE_SINGLE
        Return 32
    Case FBLINT_SEMANTIC_TYPE_DOUBLE
        Return 64
    End Select

    ' INTEGER and UINTEGER depend on the program target.
    Return 0
End Function

Function CompNumNarrowingIsFloatingType(ByVal TypeCode As Integer) As Integer
    If TypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
       TypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE Then
        Return -1
    End If

    Return 0
End Function

Function CompNumNarrowingIsUnsignedType(ByVal TypeCode As Integer) As Integer
    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_UBYTE, FBLINT_SEMANTIC_TYPE_USHORT, _
         FBLINT_SEMANTIC_TYPE_ULONG, FBLINT_SEMANTIC_TYPE_ULONGINT, _
         FBLINT_SEMANTIC_TYPE_UINTEGER
        Return -1
    End Select

    Return 0
End Function

Function CompNumNarrowingFloatPrecision(ByVal TypeCode As Integer) As Integer
    ' IEEE binary32 and binary64 have 24 and 53 significant bits.
    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_SINGLE
        Return 24
    Case FBLINT_SEMANTIC_TYPE_DOUBLE
        Return 53
    End Select

    Return 0
End Function

Function CompNumNarrowingConversionHit(ByVal SourceTypeCode As Integer, _
    ByVal TargetTypeCode As Integer) As Integer

    Dim As Integer SourceIsFloating
    Dim As Integer TargetIsFloating
    Dim As Integer SourceWidth
    Dim As Integer TargetWidth
    Dim As Integer SourceIsUnsigned
    Dim As Integer TargetIsUnsigned
    Dim As Integer SourceValueBits
    Dim As Integer TargetPrecision

    SourceIsFloating = _
        CompNumNarrowingIsFloatingType(SourceTypeCode)
    TargetIsFloating = _
        CompNumNarrowingIsFloatingType(TargetTypeCode)
    SourceWidth = CompNumNarrowingTypeWidth(SourceTypeCode)
    TargetWidth = CompNumNarrowingTypeWidth(TargetTypeCode)

    If SourceIsFloating <> 0 Then
        If TargetIsFloating <> 0 Then
            If SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE AndAlso _
               TargetTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE Then
                Return -1
            End If
            Return 0
        End If

        If TargetWidth <> 0 Then Return -1
        Return 0
    End If

    If TargetIsFloating <> 0 Then
        If SourceWidth = 0 Then Return 0

        TargetPrecision = _
            CompNumNarrowingFloatPrecision(TargetTypeCode)
        SourceValueBits = SourceWidth
        If CompNumNarrowingIsUnsignedType(SourceTypeCode) = 0 Then
            SourceValueBits -= 1
        End If

        If SourceValueBits > TargetPrecision Then Return -1
        Return 0
    End If

    If SourceWidth = 0 OrElse TargetWidth = 0 Then Return 0
    SourceIsUnsigned = _
        CompNumNarrowingIsUnsignedType(SourceTypeCode)
    TargetIsUnsigned = _
        CompNumNarrowingIsUnsignedType(TargetTypeCode)

    If TargetWidth < SourceWidth Then Return -1
    If SourceIsUnsigned = 0 AndAlso TargetIsUnsigned <> 0 Then
        Return -1
    End If
    If SourceIsUnsigned <> 0 AndAlso TargetIsUnsigned = 0 AndAlso _
       TargetWidth <= SourceWidth Then
        Return -1
    End If

    Return 0
End Function

Function CompNumNarrowingSimpleIdentifier( _
    ByRef IdentifierText As String) As Integer

    Dim As Integer I
    Dim As String Ch

    If Len(IdentifierText) = 0 Then Return 0

    For I = 1 To Len(IdentifierText)
        Ch = UCase(Mid(IdentifierText, I, 1))
        If I = 1 Then
            If (Ch < "A" OrElse Ch > "Z") AndAlso Ch <> "_" Then
                Return 0
            End If
        ElseIf (Ch < "A" OrElse Ch > "Z") AndAlso _
               (Ch < "0" OrElse Ch > "9") AndAlso Ch <> "_" Then
            Return 0
        End If
    Next I

    Return -1
End Function

Function CompNumNarrowingTargetName(ByRef LeftText As String) As String
    Dim As String Work
    Dim As String TargetName

    Work = Trim(LeftText)
    If StartsWithText(Work, "DIM ") OrElse _
       StartsWithText(Work, "STATIC ") OrElse _
       StartsWithText(Work, "VAR ") Then
        TargetName = AllocationTargetFromDeclaration(Work)
    Else
        TargetName = Work
    End If

    TargetName = Trim(TargetName)
    If CompNumNarrowingSimpleIdentifier(TargetName) = 0 Then Return ""

    Return UCase(TargetName)
End Function

Function CompNumWideningIntegerWidth(ByVal TypeCode As Integer, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    ' The default Windows semantic target is explicitly win32.
    Return FblintSemanticIntegerTypeWidth( _
        TypeCode, IIf(TargetIntegerWidthKnown <> 0, 32, 0))
End Function

Function CompNumWidenAfterExpressionSemantic(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef CodeUpper As String, ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer I
    Dim As Integer EqualPosition
    Dim As Integer RightStartPosition
    Dim As Integer TargetTypeCode
    Dim As Integer TargetWidth
    Dim As Integer TargetIntegerWidth
    Dim As String AssignmentText
    Dim As String LeftText
    Dim As String TargetName
    Dim As String PreviousChar
    Dim As String RightCodeUpper

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse Len(CodeUpper) = 0 Then
        Return 0
    End If

    ' Compiler columns are byte-based; skip lines where source mapping may drift.
    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 OrElse _
       InStr(SourceLine, ":") <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    AssignmentText = UCase(SourceLine)
    For I = 1 To Len(AssignmentText) - 1
        If Mid(AssignmentText, I, 2) = "=>" Then
            Mid(AssignmentText, I + 1, 1) = " "
        End If
    Next I

    EqualPosition = ParserFindTopLevelAssignmentEqual(AssignmentText)
    If EqualPosition <= 1 Then Return 0

    PreviousChar = Mid(AssignmentText, EqualPosition - 1, 1)
    If InStr("+-*/\^&", PreviousChar) <> 0 Then Return 0

    LeftText = Trim(Left(AssignmentText, EqualPosition - 1))
    If EndsWithText(LeftText, " MOD") OrElse _
       EndsWithText(LeftText, " SHL") OrElse _
       EndsWithText(LeftText, " SHR") OrElse _
       EndsWithText(LeftText, " AND") OrElse _
       EndsWithText(LeftText, " OR") OrElse _
       EndsWithText(LeftText, " XOR") OrElse _
       EndsWithText(LeftText, " EQV") OrElse _
       EndsWithText(LeftText, " IMP") Then
        Return 0
    End If

    TargetName = CompNumNarrowingTargetName(LeftText)
    If Len(TargetName) = 0 Then Return 0

    RightStartPosition = EqualPosition + 1
    Do While RightStartPosition <= Len(AssignmentText)
        PreviousChar = Mid(AssignmentText, RightStartPosition, 1)
        If PreviousChar <> " " AndAlso PreviousChar <> Chr(9) Then Exit Do
        RightStartPosition += 1
    Loop
    If RightStartPosition > Len(AssignmentText) Then Return 0

    RightCodeUpper = TrimUpperCode( _
        Mid(AssignmentText, RightStartPosition))
    If CompNumWidenHasMultiplication(RightCodeUpper) = 0 Then Return 0

    TargetTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, TargetName)
    If TargetTypeCode = 0 Then Return 0

    TargetWidth = CompNumWideningIntegerWidth( _
        TargetTypeCode, TargetIntegerWidthKnown)
    If TargetWidth = 0 Then Return 0

    TargetIntegerWidth = 0
    If TargetIntegerWidthKnown <> 0 Then TargetIntegerWidth = 32

    Return FblintSemanticExpressionHasNarrowIntegerMultiplicationInRange( _
        FilePath, LineNumber, RightStartPosition - 1, Len(SourceLine), _
        TargetWidth, TargetIntegerWidth)
End Function

' -------------------------------------------------------------------------
' Numeric conversion and range checks
' -------------------------------------------------------------------------

Function CompNumNarrowing(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer I
    Dim As Integer EqualPosition
    Dim As Integer RightStartPosition
    Dim As Integer TargetTypeCode
    Dim As Integer ExpressionTypeCode
    Dim As Integer HasVariableReference
    Dim As String AssignmentText
    Dim As String LeftText
    Dim As String TargetName
    Dim As String PreviousChar
    Dim As String RightCodeUpper

    If CompHas(CodeUpper, " AS BYTE ") And CompHas(CodeUpper, "1000") Then Return -1
    If CompHas(CodeUpper, " AS SHORT ") And CompHas(CodeUpper, "100000") Then Return -1
    If FblintCompilerIsAuthoritative() = 0 OrElse Len(CodeUpper) = 0 Then _
        Return 0

    ' E-record columns are exact only while source bytes and visible code align.
    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 OrElse _
       InStr(SourceLine, ":") <> 0 Then
        Return 0
    End If
    If Right(Trim(SourceLine), 1) = "_" Then Return 0

    AssignmentText = UCase(SourceLine)
    For I = 1 To Len(AssignmentText) - 1
        If Mid(AssignmentText, I, 2) = "=>" Then
            Mid(AssignmentText, I + 1, 1) = " "
        End If
    Next I

    EqualPosition = ParserFindTopLevelAssignmentEqual(AssignmentText)
    If EqualPosition <= 1 Then Return 0

    PreviousChar = Mid(AssignmentText, EqualPosition - 1, 1)
    If InStr("+-*/\^&", PreviousChar) <> 0 Then Return 0

    LeftText = Trim(Left(AssignmentText, EqualPosition - 1))
    If EndsWithText(LeftText, " MOD") OrElse _
       EndsWithText(LeftText, " SHL") OrElse _
       EndsWithText(LeftText, " SHR") OrElse _
       EndsWithText(LeftText, " AND") OrElse _
       EndsWithText(LeftText, " OR") OrElse _
       EndsWithText(LeftText, " XOR") OrElse _
       EndsWithText(LeftText, " EQV") OrElse _
       EndsWithText(LeftText, " IMP") Then
        Return 0
    End If

    TargetName = CompNumNarrowingTargetName(LeftText)
    If Len(TargetName) = 0 Then Return 0

    RightStartPosition = EqualPosition + 1
    Do While RightStartPosition <= Len(AssignmentText)
        PreviousChar = Mid(AssignmentText, RightStartPosition, 1)
        If PreviousChar <> " " AndAlso PreviousChar <> Chr(9) Then Exit Do
        RightStartPosition += 1
    Loop
    If RightStartPosition > Len(AssignmentText) Then Return 0

    TargetTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, TargetName)
    If TargetTypeCode = 0 Then Return 0

    ExpressionTypeCode = _
        FblintSemanticExpressionNumericTypeCodeAtStart( _
            FilePath, LineNumber, RightStartPosition - 1, _
            HasVariableReference)
    If ExpressionTypeCode = 0 OrElse HasVariableReference = 0 Then Return 0

    RightCodeUpper = TrimUpperCode( _
        Mid(AssignmentText, RightStartPosition))
    If Len(RightCodeUpper) = 0 Then Return 0

    Return CompNumNarrowingConversionHit( _
        ExpressionTypeCode, TargetTypeCode)
End Function

Function CompNumAbsToUnsignedAbsOperand(ByRef SourceUpper As String, _
    ByVal AbsStartPosition As Integer, _
    ByRef AbsStartColumn As LongInt, ByRef AbsEndColumn As LongInt, _
    ByRef OperandStartColumn As LongInt, _
    ByRef OperandEndColumn As LongInt) As Integer

    Dim As Integer AbsTokenEndPosition
    Dim As Integer OpenPosition
    Dim As Integer OperandStartPosition
    Dim As Integer OperandEndPosition
    Dim As Integer AbsClosePosition
    Dim As String Ch

    AbsStartColumn = 0
    AbsEndColumn = 0
    OperandStartColumn = 0
    OperandEndColumn = 0

    If AbsStartPosition < 1 OrElse _
       AbsStartPosition > Len(SourceUpper) OrElse _
       Mid(SourceUpper, AbsStartPosition, 3) <> "ABS" Then
        Return 0
    End If

    If AbsStartPosition > 1 AndAlso _
       IsCodeIdentifierChar(Mid(SourceUpper, AbsStartPosition - 1, 1)) Then
        Return 0
    End If

    AbsTokenEndPosition = AbsStartPosition + 3
    If AbsTokenEndPosition <= Len(SourceUpper) AndAlso _
       IsCodeIdentifierChar(Mid(SourceUpper, AbsTokenEndPosition, 1)) Then
        Return 0
    End If

    OpenPosition = AbsTokenEndPosition
    Do While OpenPosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, OpenPosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        OpenPosition += 1
    Loop
    If OpenPosition > Len(SourceUpper) OrElse _
       Mid(SourceUpper, OpenPosition, 1) <> "(" Then Return 0

    OperandStartPosition = OpenPosition + 1
    Do While OperandStartPosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, OperandStartPosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        OperandStartPosition += 1
    Loop
    If OperandStartPosition > Len(SourceUpper) Then Return 0

    OperandEndPosition = OperandStartPosition
    Do While OperandEndPosition <= Len(SourceUpper)
        If IsCodeIdentifierChar( _
            Mid(SourceUpper, OperandEndPosition, 1)) = 0 Then Exit Do
        OperandEndPosition += 1
    Loop
    If OperandEndPosition = OperandStartPosition OrElse _
       CompNumNarrowingSimpleIdentifier(Mid(SourceUpper, _
           OperandStartPosition, OperandEndPosition - _
               OperandStartPosition)) = 0 Then
        Return 0
    End If

    AbsClosePosition = OperandEndPosition
    Do While AbsClosePosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, AbsClosePosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        AbsClosePosition += 1
    Loop
    If AbsClosePosition > Len(SourceUpper) OrElse _
       Mid(SourceUpper, AbsClosePosition, 1) <> ")" Then Return 0

    AbsStartColumn = AbsStartPosition - 1
    AbsEndColumn = AbsClosePosition
    OperandStartColumn = OperandStartPosition - 1
    OperandEndColumn = OperandEndPosition - 1
    Return -1
End Function

Function CompNumAbsToUnsignedCastOperand(ByRef SourceUpper As String, _
    ByVal CastStartPosition As Integer, _
    ByRef CastEndColumn As LongInt, _
    ByRef AbsStartColumn As LongInt, _
    ByRef AbsEndColumn As LongInt, _
    ByRef OperandStartColumn As LongInt, _
    ByRef OperandEndColumn As LongInt) As Integer

    Dim As Integer TokenEndPosition
    Dim As Integer OpenPosition
    Dim As Integer CommaPosition
    Dim As Integer OperandStartPosition
    Dim As Integer CastClosePosition
    Dim As String CastName
    Dim As String Ch

    CastEndColumn = 0
    AbsStartColumn = 0
    AbsEndColumn = 0
    OperandStartColumn = 0
    OperandEndColumn = 0

    If CastStartPosition < 1 OrElse _
       CastStartPosition > Len(SourceUpper) Then Return 0

    If CastStartPosition > 1 AndAlso _
       IsCodeIdentifierChar(Mid(SourceUpper, CastStartPosition - 1, 1)) Then
        Return 0
    End If

    TokenEndPosition = CastStartPosition
    Do While TokenEndPosition <= Len(SourceUpper)
        If IsCodeIdentifierChar( _
            Mid(SourceUpper, TokenEndPosition, 1)) = 0 Then Exit Do
        TokenEndPosition += 1
    Loop
    If TokenEndPosition = CastStartPosition Then Return 0

    CastName = Mid(SourceUpper, CastStartPosition, _
        TokenEndPosition - CastStartPosition)
    Select Case CastName
    Case "CAST", "CUBYTE", "CUSHORT", "CUINT", "CULNG", _
         "CULNGINT", "CUNSG"
        ' Semantic type facts below confirm the resulting unsigned type.
    Case Else
        Return 0
    End Select

    OpenPosition = TokenEndPosition
    Do While OpenPosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, OpenPosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        OpenPosition += 1
    Loop
    If OpenPosition > Len(SourceUpper) OrElse _
       Mid(SourceUpper, OpenPosition, 1) <> "(" Then Return 0

    If CastName = "CAST" Then
        CommaPosition = OpenPosition + 1
        Do While CommaPosition <= Len(SourceUpper)
            Ch = Mid(SourceUpper, CommaPosition, 1)
            If Ch = "(" OrElse Ch = ")" Then Return 0
            If Ch = "," Then Exit Do
            CommaPosition += 1
        Loop
        If CommaPosition > Len(SourceUpper) Then Return 0
        OperandStartPosition = CommaPosition + 1
    Else
        OperandStartPosition = OpenPosition + 1
    End If

    Do While OperandStartPosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, OperandStartPosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        OperandStartPosition += 1
    Loop
    If OperandStartPosition > Len(SourceUpper) Then Return 0

    If CompNumAbsToUnsignedAbsOperand(SourceUpper, _
        OperandStartPosition, AbsStartColumn, AbsEndColumn, _
        OperandStartColumn, OperandEndColumn) = 0 Then
        Return 0
    End If

    CastClosePosition = AbsEndColumn + 1
    Do While CastClosePosition <= Len(SourceUpper)
        Ch = Mid(SourceUpper, CastClosePosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        CastClosePosition += 1
    Loop
    If CastClosePosition > Len(SourceUpper) OrElse _
       Mid(SourceUpper, CastClosePosition, 1) <> ")" Then Return 0

    ' Source columns are zero-based and end-exclusive; the close-paren's
    ' one-based position is therefore also the expression's end column.
    CastEndColumn = CastClosePosition
    Return -1
End Function

Function CompNumAbsToUnsignedHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer I
    Dim As LongInt CastNodeClass
    Dim As LongInt AbsNodeClass
    Dim As LongInt OperandNodeClass
    Dim As Integer CastTypeCode
    Dim As Integer AbsTypeCode
    Dim As Integer SourceTypeCode
    Dim As Integer SourceWidth
    Dim As Integer AbsWidth
    Dim As LongInt CastEndColumn
    Dim As LongInt AbsStartColumn
    Dim As LongInt AbsEndColumn
    Dim As LongInt OperandStartColumn
    Dim As LongInt OperandEndColumn
    Dim As LongInt CastOperatorCode
    Dim As LongInt AbsOperatorCode
    Dim As LongInt OperandOperatorCode
    Dim As String SourceUpper

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse Len(SourceLine) = 0 Then
        Return 0
    End If

    ' Keep source and semantic-model columns aligned and avoid comment/string text.
    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, Chr(34)) <> 0 OrElse _
       InStr(SourceLine, "'") <> 0 OrElse _
       InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 OrElse _
       InStr(SourceLine, ":") <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    SourceUpper = UCase(SourceLine)
    For I = 1 To Len(SourceUpper)
        If IsCodeIdentifierChar(Mid(SourceUpper, I, 1)) = 0 Then _
            Continue For
        If I > 1 AndAlso IsCodeIdentifierChar( _
            Mid(SourceUpper, I - 1, 1)) Then Continue For

        If CompNumAbsToUnsignedCastOperand(SourceUpper, I, _
            CastEndColumn, AbsStartColumn, AbsEndColumn, _
            OperandStartColumn, OperandEndColumn) = 0 Then
            Continue For
        End If

        If FblintSemanticExpressionNodeAtRange( _
            FilePath, LineNumber, I - 1, CastEndColumn, _
            CastNodeClass, CastOperatorCode, CastTypeCode) = 0 OrElse _
           CastNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_CONV OrElse _
           CompNumNarrowingIsUnsignedType(CastTypeCode) = 0 Then
            Continue For
        End If

        If FblintSemanticExpressionNodeAtRange( _
            FilePath, LineNumber, AbsStartColumn, AbsEndColumn, _
            AbsNodeClass, AbsOperatorCode, AbsTypeCode) = 0 OrElse _
           AbsNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_UOP OrElse _
           AbsOperatorCode <> FBLINT_SEMANTIC_OPERATOR_ABS Then
            Continue For
        End If

        If FblintSemanticExpressionNodeAtRange( _
            FilePath, LineNumber, OperandStartColumn, OperandEndColumn, _
            OperandNodeClass, OperandOperatorCode, SourceTypeCode) = 0 OrElse _
           OperandNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           CompNumNarrowingIsUnsignedType(SourceTypeCode) <> 0 OrElse _
           CompNumNarrowingIsFloatingType(SourceTypeCode) <> 0 OrElse _
           CompNumNarrowingIsUnsignedType(AbsTypeCode) <> 0 OrElse _
           CompNumNarrowingIsFloatingType(AbsTypeCode) <> 0 Then
            Continue For
        End If

        SourceWidth = FblintSemanticIntegerTypeWidth( _
            SourceTypeCode, TargetIntegerWidth)
        AbsWidth = FblintSemanticIntegerTypeWidth( _
            AbsTypeCode, TargetIntegerWidth)
        If SourceWidth = 0 OrElse AbsWidth = 0 OrElse _
           AbsWidth > SourceWidth Then
            Continue For
        End If

        Return -1
    Next I

    Return 0
End Function

Function CompNumSignedUnsignedIntegerTypeRank( _
    ByVal TypeCode As Integer, ByVal NativeIntegerWidth As Integer) As Integer

    ' These ranks mirror FBC 1.20.4 symb-data.bas. Their order, not the
    ' numeric values themselves, determines the common integer type.
    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_BYTE
        Return 10
    Case FBLINT_SEMANTIC_TYPE_UBYTE
        Return 15
    Case FBLINT_SEMANTIC_TYPE_SHORT
        Return 20
    Case FBLINT_SEMANTIC_TYPE_USHORT
        Return 25
    Case FBLINT_SEMANTIC_TYPE_LONG
        Return 40
    Case FBLINT_SEMANTIC_TYPE_ULONG
        Return 45
    Case FBLINT_SEMANTIC_TYPE_LONGINT
        Return 80
    Case FBLINT_SEMANTIC_TYPE_ULONGINT
        Return 85
    Case FBLINT_SEMANTIC_TYPE_INTEGER
        If NativeIntegerWidth = 32 Then Return 41
        If NativeIntegerWidth = 64 Then Return 81
    Case FBLINT_SEMANTIC_TYPE_UINTEGER
        If NativeIntegerWidth = 32 Then Return 46
        If NativeIntegerWidth = 64 Then Return 86
    End Select

    Return 0
End Function

Function CompNumSignedUnsignedPromotedType( _
    ByVal TypeCode As Integer, ByVal NativeIntegerWidth As Integer) As Integer

    Dim As Integer TypeRank
    Dim As Integer IntegerRank
    Dim As Integer UnsignedIntegerRank

    TypeRank = CompNumSignedUnsignedIntegerTypeRank( _
        TypeCode, NativeIntegerWidth)
    IntegerRank = CompNumSignedUnsignedIntegerTypeRank( _
        FBLINT_SEMANTIC_TYPE_INTEGER, NativeIntegerWidth)
    UnsignedIntegerRank = CompNumSignedUnsignedIntegerTypeRank( _
        FBLINT_SEMANTIC_TYPE_UINTEGER, NativeIntegerWidth)
    If TypeRank = 0 OrElse IntegerRank = 0 OrElse _
       UnsignedIntegerRank = 0 Then
        Return 0
    End If

    ' FBC promotes ranks below INTEGER to INTEGER, and ranks strictly between
    ' INTEGER and UINTEGER to UINTEGER, before choosing a common BOP type.
    If TypeRank < IntegerRank Then
        Return FBLINT_SEMANTIC_TYPE_INTEGER
    End If
    If TypeRank > IntegerRank AndAlso _
       TypeRank < UnsignedIntegerRank Then
        Return FBLINT_SEMANTIC_TYPE_UINTEGER
    End If

    Return TypeCode
End Function

Function CompNumSignedUnsignedPairNeedsReviewAtWidth( _
    ByVal SignedTypeCode As Integer, ByVal UnsignedTypeCode As Integer, _
    ByVal NativeIntegerWidth As Integer) As Integer

    Dim As Integer PromotedSignedType
    Dim As Integer PromotedUnsignedType
    Dim As Integer PromotedSignedRank
    Dim As Integer PromotedUnsignedRank

    PromotedSignedType = CompNumSignedUnsignedPromotedType( _
        SignedTypeCode, NativeIntegerWidth)
    PromotedUnsignedType = CompNumSignedUnsignedPromotedType( _
        UnsignedTypeCode, NativeIntegerWidth)
    If PromotedSignedType = 0 OrElse PromotedUnsignedType = 0 OrElse _
       CompNumNarrowingIsUnsignedType(PromotedSignedType) <> 0 OrElse _
       CompNumNarrowingIsUnsignedType(PromotedUnsignedType) = 0 Then
        Return 0
    End If

    PromotedSignedRank = CompNumSignedUnsignedIntegerTypeRank( _
        PromotedSignedType, NativeIntegerWidth)
    PromotedUnsignedRank = CompNumSignedUnsignedIntegerTypeRank( _
        PromotedUnsignedType, NativeIntegerWidth)
    If PromotedSignedRank = 0 OrElse PromotedUnsignedRank = 0 Then
        Return 0
    End If

    ' FBC chooses the higher-ranked integer type for the comparison. A
    ' signed operand is converted to unsigned only when the unsigned rank
    ' wins; comparisons resolved to a signed common type stay quiet.
    If PromotedSignedRank < PromotedUnsignedRank Then Return -1
    Return 0
End Function

Function CompNumSignedUnsignedPairNeedsReview( _
    ByVal SignedTypeCode As Integer, ByVal UnsignedTypeCode As Integer, _
    ByVal NativeIntegerWidth As Integer, _
    ByVal QbDialect As Integer) As Integer

    Dim As Integer NeedsReview32
    Dim As Integer NeedsReview64

    If QbDialect <> 0 Then Return 0

    If NativeIntegerWidth = 32 OrElse NativeIntegerWidth = 64 Then
        Return CompNumSignedUnsignedPairNeedsReviewAtWidth( _
            SignedTypeCode, UnsignedTypeCode, NativeIntegerWidth)
    End If
    If NativeIntegerWidth <> 0 Then Return 0

    ' Without a known target, report only pairs that FBC promotes the same
    ' way on both supported native widths. This avoids guessing for Long and
    ' ULong when 64-bit promotion changes their effective signedness.
    NeedsReview32 = CompNumSignedUnsignedPairNeedsReviewAtWidth( _
        SignedTypeCode, UnsignedTypeCode, 32)
    NeedsReview64 = CompNumSignedUnsignedPairNeedsReviewAtWidth( _
        SignedTypeCode, UnsignedTypeCode, 64)
    If NeedsReview32 <> 0 AndAlso NeedsReview64 <> 0 Then Return -1

    Return 0
End Function

' -------------------------------------------------------------------------
' Integer width and signedness
' -------------------------------------------------------------------------

Function CompNumSignedUnsigned(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal NativeIntegerWidth As Integer, _
    ByVal QbDialect As Integer) As Integer

    Dim As Integer I
    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As LongInt ComparisonStartColumn
    Dim As LongInt ComparisonEndColumn
    Dim As LongInt RootNodeClass
    Dim As LongInt RootOperator
    Dim As LongInt RootSymbolId
    Dim As LongInt RootDataTypeId
    Dim As LongInt RootSubTypeId
    Dim As LongInt Cursor
    Dim As LongInt SemanticOperator
    Dim As LongInt LeftSymbolId
    Dim As LongInt RightSymbolId
    Dim As LongInt LeftClassId
    Dim As LongInt RightClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer RootSourceType
    Dim As Integer RootOperatorKind
    Dim As Integer NodeFound
    Dim As Integer LeftTypeCode
    Dim As Integer RightTypeCode
    Dim As Integer IsMixedPair
    Dim As String CodeWithoutStrings
    Dim As String LeftOperandText
    Dim As String RightOperandText

    If RuleIsEnabled("FBL-NUM-004", "num") = 0 OrElse _
       FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse Len(SourceLine) > 32766 OrElse _
       InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    CodeWithoutStrings = StripStringsAndComments(SourceLine)
    If InStr(CodeWithoutStrings, ":") <> 0 OrElse _
       Right(Trim(CodeWithoutStrings), 1) = "_" Then
        Return 0
    End If

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, ComparisonStartColumn, _
        ComparisonEndColumn, SemanticOperator) <> 0
        If SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_EQ AndAlso _
           SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_NE AndAlso _
           SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_LT AndAlso _
           SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_LE AndAlso _
           SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_GT AndAlso _
           SemanticOperator <> FBLINT_SEMANTIC_OPERATOR_GE Then
            Continue Do
        End If

        NodeFound = FblintSemanticExpressionInfoAtRange( _
            FilePath, LineNumber, ComparisonStartColumn, _
            ComparisonEndColumn, RootNodeClass, RootOperator, _
            RootSourceType, RootSymbolId, RootDataTypeId, _
            RootSubTypeId, RootOperatorKind)
        If NodeFound = 0 OrElse _
           RootNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           RootOperator <> SemanticOperator OrElse _
           RootOperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
           RootSourceType <> FBLINT_SEMANTIC_TYPE_INTEGER Then
            Continue Do
        End If

        ComparisonStart = ComparisonStartColumn + 1
        ComparisonEnd = ComparisonEndColumn + 1
        CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
        CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
        If CompNumFindSingleComparison(SourceLine, ComparisonStart, _
           ComparisonEnd, OperatorStart, OperatorEnd) <> SemanticOperator Then
            Continue Do
        End If

        LeftStart = ComparisonStart
        LeftEnd = OperatorStart
        RightStart = OperatorEnd
        RightEnd = ComparisonEnd
        CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
        CompNumStripOuterParens SourceLine, LeftStart, LeftEnd
        CompNumTrimSourceRange SourceLine, RightStart, RightEnd
        CompNumStripOuterParens SourceLine, RightStart, RightEnd
        If LeftStart >= LeftEnd OrElse RightStart >= RightEnd Then _
            Continue Do

        LeftOperandText = Mid(SourceLine, LeftStart, LeftEnd - LeftStart)
        RightOperandText = Mid(SourceLine, RightStart, RightEnd - RightStart)
        If CompNumNarrowingSimpleIdentifier(LeftOperandText) = 0 OrElse _
           CompNumNarrowingSimpleIdentifier(RightOperandText) = 0 Then
            Continue Do
        End If

        LeftSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
            FilePath, LineNumber, LeftStart - 1, LeftEnd - 1)
        RightSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
            FilePath, LineNumber, RightStart - 1, RightEnd - 1)
        If LeftSymbolId <= 0 OrElse RightSymbolId <= 0 Then Continue Do

        If FblintSemanticSymbolCompilerAttributesForId( _
            LeftSymbolId, LeftClassId, SymbolAttributes, _
            ProcedureAttributes, DataTypeId, SubTypeId) = 0 OrElse _
           (LeftClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            LeftClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM) Then
            Continue Do
        End If
        LeftTypeCode = FblintSemanticCompilerNumericTypeCode(DataTypeId)
        If FblintSemanticSymbolCompilerAttributesForId( _
            RightSymbolId, RightClassId, SymbolAttributes, _
            ProcedureAttributes, DataTypeId, SubTypeId) = 0 OrElse _
           (RightClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            RightClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM) Then
            Continue Do
        End If
        RightTypeCode = FblintSemanticCompilerNumericTypeCode(DataTypeId)
        If LeftTypeCode = 0 OrElse RightTypeCode = 0 Then Continue Do

        If CompNumNarrowingIsUnsignedType(LeftTypeCode) <> 0 Then
            IsMixedPair = CompNumSignedUnsignedPairNeedsReview( _
                RightTypeCode, LeftTypeCode, NativeIntegerWidth, _
                QbDialect)
        ElseIf CompNumNarrowingIsUnsignedType(RightTypeCode) <> 0 Then
            IsMixedPair = CompNumSignedUnsignedPairNeedsReview( _
                LeftTypeCode, RightTypeCode, NativeIntegerWidth, _
                QbDialect)
        Else
            IsMixedPair = 0
        End If
        If IsMixedPair <> 0 Then Return -1
    Loop

    Return 0
End Function

Function CompNumNegativeUnsigned(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, " AS UINTEGER") And CompHas(CodeUpper, "= -") Then Return -1
    If CompHas(CodeUpper, "CUINT(-") Then Return -1
    Return 0
End Function

Function CompNumBooleanSafeIdentifierAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer) As Integer

    Dim As Integer CharacterIndex
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt BoundSymbolId
    Dim As LongInt ClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt ExcludedAttributes
    Dim As String IdentifierCharacter

    If StartPosition < 1 OrElse EndPosition <= StartPosition OrElse _
       EndPosition > Len(SourceLine) + 1 Then
        Return 0
    End If

    If ParserIsIdentStart(Mid(SourceLine, StartPosition, 1)) = 0 Then
        Return 0
    End If

    CharacterIndex = StartPosition + 1
    Do While CharacterIndex < EndPosition
        IdentifierCharacter = Mid(SourceLine, CharacterIndex, 1)
        If ParserIsIdentChar(IdentifierCharacter) = 0 Then Return 0
        CharacterIndex += 1
    Loop

    BoundSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, LineNumber, StartPosition - 1, EndPosition - 1)
    If BoundSymbolId <= 0 Then Return 0

    If FblintSemanticSymbolCompilerAttributesForId( _
       BoundSymbolId, ClassId, SymbolAttributes, ProcedureAttributes, _
       DataTypeId, SubTypeId) = 0 Then
        Return 0
    End If

    If FblintSemanticCompilerNumericTypeCode(DataTypeId) <> _
       FBLINT_SEMANTIC_TYPE_BOOLEAN Then
        Return 0
    End If

    If ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then Return -1

    ExcludedAttributes = _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF

    If (SymbolAttributes And ExcludedAttributes) <> 0 Then Return 0

    If ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
       (SymbolAttributes And _
           FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) <> 0 Then
        Return -1
    End If

    If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (SymbolAttributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
       (SymbolAttributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) <> 0 Then
        Return 0
    End If

    Return -1
End Function

' -------------------------------------------------------------------------
' Boolean arithmetic and bitwise operations
' -------------------------------------------------------------------------

Function CompNumBitwiseBoolean(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String) As Integer

    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SemanticNodeClass
    Dim As LongInt SemanticOperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer SourceTypeCode
    Dim As Integer OperatorKind
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As LongInt ActualOperator

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       Len(SourceLine) > 32766 Then
        Return 0
    End If

    Cursor = 0
    Do While FblintSemanticNextExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        NodeClass, OperatorCode, SourceTypeCode) <> 0
        If NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (OperatorCode <> FBLINT_SEMANTIC_OPERATOR_AND AndAlso _
            OperatorCode <> FBLINT_SEMANTIC_OPERATOR_OR) OrElse _
           SourceTypeCode <> FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
           StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
           EndColumn > Len(SourceLine) Then
            Continue Do
        End If

        If FblintSemanticExpressionInfoAtRange( _
           FilePath, LineNumber, StartColumn, EndColumn, _
           SemanticNodeClass, SemanticOperatorCode, SourceTypeCode, _
           SymbolId, DataTypeId, SubTypeId, OperatorKind) = 0 OrElse _
           SemanticNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           SemanticOperatorCode <> OperatorCode OrElse _
           OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
           SourceTypeCode <> FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
           FblintSemanticCompilerNumericTypeCode(DataTypeId) <> _
               FBLINT_SEMANTIC_TYPE_BOOLEAN Then
            Continue Do
        End If

        ExpressionStart = StartColumn + 1
        ExpressionEnd = EndColumn + 1
        CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
        CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
        ActualOperator = CompBoolFindSingleLogicalOperator( _
            SourceLine, ExpressionStart, ExpressionEnd, _
            OperatorStart, OperatorEnd)
        If ActualOperator <> OperatorCode Then Continue Do

        LeftStart = ExpressionStart
        LeftEnd = OperatorStart
        RightStart = OperatorEnd
        RightEnd = ExpressionEnd
        CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
        CompNumStripOuterParens SourceLine, LeftStart, LeftEnd
        CompNumTrimSourceRange SourceLine, RightStart, RightEnd
        CompNumStripOuterParens SourceLine, RightStart, RightEnd

        If CompNumBooleanSafeIdentifierAtRange( _
           FilePath, LineNumber, SourceLine, LeftStart, LeftEnd) = 0 Then
            Continue Do
        End If

        If CompNumBooleanSafeIdentifierAtRange( _
           FilePath, LineNumber, SourceLine, RightStart, RightEnd) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumLogicalOnFlags(ByRef CodeUpper As String) As Integer
    Dim As String ConditionText
    Dim As Integer AndPos
    Dim As Integer OrPos
    Dim As Integer OpPos
    Dim As Integer EqPos
    Dim As Integer NePos
    Dim As Integer CmpPos
    Dim As Integer ClosePos
    Dim As Integer ThenPos

    ConditionText = Trim(CodeUpper)

    If CompStarts(ConditionText, "IF ") Then
        ConditionText = Trim(Mid(ConditionText, 3))
    ' This condition parser distinguishes the no-space form explicitly. FB-LINTER: DISABLE-NEXT-LINE FBL-BOOL-008
    ElseIf CompStarts(ConditionText, "IF(") Then
        ConditionText = Trim(Mid(ConditionText, 3))
    ElseIf CompStarts(ConditionText, "ELSEIF ") Then
        ConditionText = Trim(Mid(ConditionText, 7))
    ' This condition parser distinguishes the no-space form explicitly. FB-LINTER: DISABLE-NEXT-LINE FBL-BOOL-008
    ElseIf CompStarts(ConditionText, "ELSEIF(") Then
        ConditionText = Trim(Mid(ConditionText, 7))
    Else
        Return 0
    End If

    ThenPos = InStr(ConditionText, " THEN")
    If ThenPos > 0 Then
        ConditionText = Trim(Left(ConditionText, ThenPos - 1))
    End If

    If CompHas(ConditionText, "FLAG") = 0 And _
       CompHas(ConditionText, "MASK") = 0 Then
        Return 0
    End If

    AndPos = InStr(ConditionText, " AND ")
    OrPos = InStr(ConditionText, " OR ")

    If AndPos > 0 Then OpPos = AndPos
    If OrPos > 0 And (OpPos = 0 Or OrPos < OpPos) Then OpPos = OrPos
    If OpPos = 0 Then Return 0

    EqPos = InStr(ConditionText, "=")
    NePos = InStr(ConditionText, "<>")

    If EqPos > 0 Then CmpPos = EqPos
    If NePos > 0 And (CmpPos = 0 Or NePos < CmpPos) Then CmpPos = NePos
    If CmpPos = 0 Then Return 0

    If OpPos > CmpPos Then Return 0

    /'
        FreeBASIC uses And/Or for bitwise work, so mask operations are not
        automatically suspicious. The dangerous form is the one where the
        bitwise expression and the comparison are left in the same ungrouped
        condition, for example:

            If Flags And Mask = Mask Then

        Site code should spell the intended test as:

            If (Flags And Mask) = Mask Then

        That keeps the linter focused on the review hazard instead of
        flagging normal compiler-style mask math.
    '/
    ClosePos = InStr(OpPos, ConditionText, ")")
    If ClosePos > 0 And ClosePos < CmpPos Then Return 0

    Return -1
End Function

Function CompNumBraceDelta(ByRef CodeUpper As String) As Integer
    Dim As Integer I
    Dim As Integer Delta
    Dim As String Ch

    For I = 1 To Len(CodeUpper)
        Ch = Mid(CodeUpper, I, 1)

        If Ch = "{" Then
            Delta += 1
        ElseIf Ch = "}" Then
            Delta -= 1
        End If
    Next I

    Return Delta
End Function

Function CompNumRndWithoutRandomize(ByRef CodeUpper As String) As Integer
    If ContainsCodeToken(CodeUpper, "RND") Then Return -1
    Return 0
End Function

Function CompNumRandomSeedBoundary(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "RANDOMIZE") Then Return -1
    If CompHas(CodeUpper, "RANDOM") AndAlso _
       CompHas(CodeUpper, "SEED") AndAlso _
       (CompHas(CodeUpper, "ENSURE") Or CompStarts(CodeUpper, "SEED")) Then
        Return -1
    End If

    Return 0
End Function

Function CompNumRandomizeTimer(ByRef CodeUpper As String) As Integer
    If CompStarts(CodeUpper, "RANDOMIZE TIMER") Then Return -1
    Return 0
End Function

Function CompExactEqualityTermUsesFloatLiteral(ByRef CodeUpper As String) As Integer
    Dim As Integer EqualityPos
    Dim As Integer TermStart
    Dim As Integer TermEnd
    Dim As Integer BoundaryPos
    Dim As Integer ConditionEnd
    Dim As String PrevEqualityChar
    Dim As String NextEqualityChar
    Dim As String LeftText
    Dim As String TermText

    ConditionEnd = InStr(CodeUpper, " THEN")

    For EqualityPos = 1 To Len(CodeUpper)
        If Mid(CodeUpper, EqualityPos, 1) = "=" Then
            If ConditionEnd <> 0 And EqualityPos >= ConditionEnd Then
                Continue For
            End If

            PrevEqualityChar = ""
            NextEqualityChar = ""

            If EqualityPos > 1 Then
                PrevEqualityChar = Mid(CodeUpper, EqualityPos - 1, 1)
            End If

            If EqualityPos < Len(CodeUpper) Then
                NextEqualityChar = Mid(CodeUpper, EqualityPos + 1, 1)
            End If

            If PrevEqualityChar = "<" Or PrevEqualityChar = ">" Or _
               NextEqualityChar = "<" Or NextEqualityChar = ">" Then

                Continue For
            End If

            TermStart = 1
            LeftText = Left(CodeUpper, EqualityPos - 1)

            BoundaryPos = InStrRev(LeftText, " AND ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" AND ") > TermStart Then
                TermStart = BoundaryPos + Len(" AND ")
            End If

            BoundaryPos = InStrRev(LeftText, " ANDALSO ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" ANDALSO ") > TermStart Then
                TermStart = BoundaryPos + Len(" ANDALSO ")
            End If

            BoundaryPos = InStrRev(LeftText, " OR ")
            If BoundaryPos <> 0 And BoundaryPos + 4 > TermStart Then
                TermStart = BoundaryPos + 4
            End If

            BoundaryPos = InStrRev(LeftText, " ORELSE ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" ORELSE ") > TermStart Then
                TermStart = BoundaryPos + Len(" ORELSE ")
            End If

            BoundaryPos = InStrRev(LeftText, " THEN ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" THEN ") > TermStart Then
                TermStart = BoundaryPos + Len(" THEN ")
            End If

            TermEnd = Len(CodeUpper)

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " AND ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " ANDALSO ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " OR ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " ORELSE ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " THEN")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            If TermEnd >= TermStart Then
                TermText = Mid(CodeUpper, TermStart, TermEnd - TermStart + 1)

                If HasFloatLiteral(TermText) Then
                    Return -1
                End If
            End If
        End If
    Next EqualityPos

    Return 0
End Function

Function CompNumFixIntNegative(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "INT") And _
       (CompHas(CodeUpper, "INT(-") Or CompHas(CodeUpper, "INT (-")) Then
        Return -1
    End If
    If ContainsCallToken(CodeUpper, "FIX") And _
       (CompHas(CodeUpper, "FIX(-") Or CompHas(CodeUpper, "FIX (-")) Then
        Return -1
    End If
    Return 0
End Function

Function CompNumSourceRangeHasBackslash(ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As Integer I
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer StartPosition
    Dim As Integer EndPosition
    Dim As String Ch
    Dim As String PreviousChar
    Dim As String NextChar

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 Then
        Return 0
    End If

    StartPosition = StartColumn + 1
    EndPosition = EndColumn

    For I = 1 To Len(SourceLine)
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 1
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 1
                Else
                    InString = 0
                    EscapedString = 0
                End If
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "'" Then
            Return 0
        ElseIf I <= Len(SourceLine) - 2 AndAlso _
               UCase(Mid(SourceLine, I, 3)) = "REM" Then
            PreviousChar = ""
            NextChar = ""
            If I > 1 Then PreviousChar = Mid(SourceLine, I - 1, 1)
            If I + 3 <= Len(SourceLine) Then _
                NextChar = Mid(SourceLine, I + 3, 1)

            If (I = 1 OrElse PreviousChar = " " OrElse _
                PreviousChar = Chr(ASCII_HORIZONTAL_TAB) OrElse _
                PreviousChar = ":") AndAlso _
               (Len(NextChar) = 0 OrElse NextChar = " " OrElse _
                NextChar = Chr(ASCII_HORIZONTAL_TAB) OrElse _
                NextChar = ":") Then
                Return 0
            End If
        ElseIf I >= StartPosition AndAlso I <= EndPosition AndAlso _
               Ch = "\" Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function CompNumIntegerDivisionHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    ' Schema 20 uses exact operator/operand facts across roots and headers.
    If FblintSemanticAuthoritative <> 0 AndAlso FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then Return 0
    If FblintSemanticAuthoritative = 0 OrElse _
       LineStartedInBlockComment <> 0 Then
        Return 0
    End If

    Cursor = 0
    Do While FblintSemanticNextIntegerDivisionExpression( _
       FilePath, LineNumber, Cursor, StartColumn, EndColumn) <> 0
        Return -1
    Loop

    ' Compound assignments can lack an exact E operator span. A physical
    ' expression on the same line anchors the N-node line to source text; the
    ' scan ignores strings and comments.
    If FblintSemanticIntegerDivisionNodeAtLine(FilePath, LineNumber) <> 0 AndAlso _
       FblintSemanticExpressionSpansComplete <> 0 AndAlso _
       FblintSemanticExpressionSpanHead(LineNumber) >= 0 AndAlso _
       CompNumSourceRangeHasBackslash(SourceLine, 0, Len(SourceLine)) Then
        Return -1
    End If

    ' Constant folding removes the BOP node. Accept only the exact, physical
    ' integer constant range when its original source still contains a token.
    Cursor = 0
    Do While FblintSemanticNextConstantExpression( _
       FilePath, LineNumber, Cursor, StartColumn, EndColumn) <> 0
        If FblintSemanticExpressionNodeAtRange(FilePath, LineNumber, _
           StartColumn, EndColumn, NodeClass, OperatorCode, _
           SourceTypeCode) <> 0 AndAlso _
           NodeClass = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
           FblintSemanticIntegerTypeWidth(SourceTypeCode, 32) > 0 AndAlso _
           CompNumSourceRangeHasBackslash(SourceLine, StartColumn, _
               EndColumn) Then
            Return -1
        End If
    Loop

    Return 0
End Function

Sub CompNumTrimSourceRange(ByRef SourceLine As String, _
    ByRef StartPosition As Integer, ByRef EndPosition As Integer)

    Do While StartPosition < EndPosition
        If Mid(SourceLine, StartPosition, 1) <> " " AndAlso _
           Mid(SourceLine, StartPosition, 1) <> Chr(9) Then
            Exit Do
        End If
        StartPosition += 1
    Loop

    Do While EndPosition > StartPosition
        If Mid(SourceLine, EndPosition - 1, 1) <> " " AndAlso _
           Mid(SourceLine, EndPosition - 1, 1) <> Chr(9) Then
            Exit Do
        End If
        EndPosition -= 1
    Loop
End Sub

Function CompNumMatchingCloseParen(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer) As Integer

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Ch

    If StartPosition < 1 OrElse StartPosition >= EndPosition OrElse _
       Mid(SourceLine, StartPosition, 1) <> "(" Then
        Return 0
    End If

    For I = StartPosition To EndPosition - 1
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 1
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 1
                Else
                    InString = 0
                    EscapedString = 0
                End If
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            ParenthesisDepth -= 1
            If ParenthesisDepth = 0 Then Return I
        End If
    Next I

    Return 0
End Function

Sub CompNumStripOuterParens(ByRef SourceLine As String, _
    ByRef StartPosition As Integer, ByRef EndPosition As Integer)

    Dim As Integer ClosingPosition

    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition

    Do While EndPosition - StartPosition >= 2 AndAlso _
             Mid(SourceLine, StartPosition, 1) = "("
        ClosingPosition = CompNumMatchingCloseParen( _
            SourceLine, StartPosition, EndPosition)
        If ClosingPosition <> EndPosition - 1 Then Exit Do

        StartPosition += 1
        EndPosition -= 1
        CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    Loop
End Sub

Function CompNumMisplacedWideningCastHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef CodeUpper As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer I
    Dim As Integer TokenEndPosition
    Dim As Integer OpenPosition
    Dim As Integer ClosingPosition
    Dim As Integer CommaPosition
    Dim As Integer ArgumentStartPosition
    Dim As Integer ArgumentEndPosition
    Dim As Integer OuterTypeCode
    Dim As Integer InnerTypeCode
    Dim As Integer OuterWidth
    Dim As Integer InnerWidth
    Dim As Integer OuterOperatorKind
    Dim As Integer InnerOperatorKind
    Dim As Integer IgnoredConceptOperator
    Dim As Integer OuterFound
    Dim As Integer InnerFound
    Dim As LongInt OuterEndColumn
    Dim As LongInt InnerEndColumn
    Dim As LongInt OuterNodeClass
    Dim As LongInt InnerNodeClass
    Dim As LongInt OuterOperatorCode
    Dim As LongInt InnerOperatorCode
    Dim As LongInt IgnoredSymbolId
    Dim As LongInt IgnoredDataTypeId
    Dim As LongInt IgnoredSubTypeId
    Dim As String SourceUpper
    Dim As String CastName
    Dim As String Ch

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse Len(SourceLine) = 0 OrElse _
       CodeLineEndsWithContinuation(CodeUpper) <> 0 Then
        Return 0
    End If

    ' Semantic columns are byte-based, so keep only ordinary ASCII source.
    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 Then
        Return 0
    End If

    ' Restore trailing comment spaces so compiler columns still match the source.
    SourceUpper = UCase(StripStringsAndComments(SourceLine))
    If Len(SourceUpper) > Len(SourceLine) Then Return 0
    If Len(SourceUpper) < Len(SourceLine) Then
        SourceUpper += Space(Len(SourceLine) - Len(SourceUpper))
    End If
    If InStr(SourceUpper, ":") <> 0 Then
        Return 0
    End If

    For I = 1 To Len(SourceUpper)
        If IsCodeIdentifierChar(Mid(SourceUpper, I, 1)) = 0 Then _
            Continue For
        If I > 1 AndAlso _
           IsCodeIdentifierChar(Mid(SourceUpper, I - 1, 1)) <> 0 Then
            Continue For
        End If

        TokenEndPosition = I
        Do While TokenEndPosition <= Len(SourceUpper)
            If IsCodeIdentifierChar( _
                Mid(SourceUpper, TokenEndPosition, 1)) = 0 Then Exit Do
            TokenEndPosition += 1
        Loop
        If TokenEndPosition = I Then Continue For

        CastName = Mid(SourceUpper, I, TokenEndPosition - I)
        Select Case CastName
        Case "CAST", "CBYTE", "CUBYTE", "CSHORT", "CUSHORT", _
             "CINT", "CUINT", "CLNG", "CULNG", "CLNGINT", _
             "CULNGINT"
            ' Only explicit conversions to compiler-confirmed integer types qualify.
        Case Else
            Continue For
        End Select

        OpenPosition = TokenEndPosition
        Do While OpenPosition <= Len(SourceUpper)
            Ch = Mid(SourceUpper, OpenPosition, 1)
            If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
            OpenPosition += 1
        Loop
        If OpenPosition > Len(SourceUpper) OrElse _
           Mid(SourceUpper, OpenPosition, 1) <> "(" Then Continue For

        ClosingPosition = CompNumMatchingCloseParen( _
            SourceUpper, OpenPosition, Len(SourceUpper) + 1)
        If ClosingPosition = 0 Then Continue For

        If CastName = "CAST" Then
            CommaPosition = OpenPosition + 1
            Do While CommaPosition < ClosingPosition
                If Mid(SourceUpper, CommaPosition, 1) = "," Then Exit Do
                CommaPosition += 1
            Loop
            If CommaPosition >= ClosingPosition Then Continue For
            ArgumentStartPosition = CommaPosition + 1
        Else
            ArgumentStartPosition = OpenPosition + 1
        End If
        ArgumentEndPosition = ClosingPosition
        CompNumTrimSourceRange SourceUpper, _
            ArgumentStartPosition, ArgumentEndPosition
        CompNumStripOuterParens SourceUpper, _
            ArgumentStartPosition, ArgumentEndPosition
        If ArgumentStartPosition >= ArgumentEndPosition Then Continue For

        OuterFound = FblintSemanticExpressionInfoAtStart( _
            FilePath, LineNumber, I - 1, OuterEndColumn, _
            OuterNodeClass, OuterOperatorCode, OuterTypeCode, _
            IgnoredSymbolId, IgnoredDataTypeId, IgnoredSubTypeId, _
            IgnoredConceptOperator, OuterOperatorKind)
        If OuterFound = 0 OrElse _
           OuterEndColumn <> ClosingPosition OrElse _
           OuterNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            Continue For
        End If

        OuterWidth = CompNumWideningIntegerWidth( _
            OuterTypeCode, TargetIntegerWidthKnown)
        If OuterWidth = 0 Then Continue For

        InnerFound = FblintSemanticExpressionInfoAtStart( _
            FilePath, LineNumber, ArgumentStartPosition - 1, _
            InnerEndColumn, InnerNodeClass, InnerOperatorCode, _
            InnerTypeCode, IgnoredSymbolId, IgnoredDataTypeId, _
            IgnoredSubTypeId, IgnoredConceptOperator, _
            InnerOperatorKind)
        If InnerFound = 0 OrElse _
           InnerEndColumn <> ArgumentEndPosition - 1 OrElse _
           InnerNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           InnerOperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
            Continue For
        End If

        Select Case InnerOperatorCode
        Case FBLINT_SEMANTIC_OPERATOR_ADD, FBLINT_SEMANTIC_OPERATOR_SUB, _
             FBLINT_SEMANTIC_OPERATOR_MUL, FBLINT_SEMANTIC_OPERATOR_DIV, _
             FBLINT_SEMANTIC_OPERATOR_INTDIV, FBLINT_SEMANTIC_OPERATOR_MOD, _
             FBLINT_SEMANTIC_OPERATOR_AND, FBLINT_SEMANTIC_OPERATOR_OR, _
             FBLINT_SEMANTIC_OPERATOR_XOR, FBLINT_SEMANTIC_OPERATOR_EQV, _
             FBLINT_SEMANTIC_OPERATOR_IMP, FBLINT_SEMANTIC_OPERATOR_SHL, _
             FBLINT_SEMANTIC_OPERATOR_SHR, FBLINT_SEMANTIC_OPERATOR_POW
        Case Else
            Continue For
        End Select

        InnerWidth = CompNumWideningIntegerWidth( _
            InnerTypeCode, TargetIntegerWidthKnown)
        If InnerWidth <> 0 AndAlso OuterWidth > InnerWidth Then Return -1
    Next I

    Return 0
End Function

' -------------------------------------------------------------------------
' Integer identity and operator policy
' -------------------------------------------------------------------------

Function CompNumFindIdentityOperator(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, _
    ByRef OperatorEndOut As Integer) As LongInt

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As String Ch
    Dim As LongInt ActualOperator
    Dim As LongInt FoundOperator

    OperatorStartOut = 0
    OperatorEndOut = 0
    I = StartPosition

    Do While I < EndPosition
        Ch = Mid(SourceLine, I, 1)
        ActualOperator = 0

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 2
                Continue Do
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 2
                    Continue Do
                End If
                InString = 0
                EscapedString = 0
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "'" Then
            Return 0
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 Then
            Select Case Ch
            Case "+"
                ActualOperator = FBLINT_SEMANTIC_OPERATOR_ADD
            Case "-"
                ActualOperator = FBLINT_SEMANTIC_OPERATOR_SUB
            Case "*"
                ActualOperator = FBLINT_SEMANTIC_OPERATOR_MUL
            Case "\"
                ActualOperator = FBLINT_SEMANTIC_OPERATOR_INTDIV
            End Select

            If ActualOperator <> 0 Then
                If OperatorSeen <> 0 Then Return 0
                OperatorSeen = -1
                FoundOperator = ActualOperator
                OperatorStartOut = I
                OperatorEndOut = I + 1
            End If
        End If

        I += 1
    Loop

    If ParenthesisDepth <> 0 OrElse OperatorSeen = 0 Then Return 0
    Return FoundOperator
End Function

Function CompNumIdentityIsIntegerType(ByVal TypeCode As Integer) As Integer

    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_BYTE, FBLINT_SEMANTIC_TYPE_UBYTE, _
         FBLINT_SEMANTIC_TYPE_SHORT, FBLINT_SEMANTIC_TYPE_USHORT, _
         FBLINT_SEMANTIC_TYPE_LONG, FBLINT_SEMANTIC_TYPE_ULONG, _
         FBLINT_SEMANTIC_TYPE_LONGINT, _
         FBLINT_SEMANTIC_TYPE_ULONGINT, _
         FBLINT_SEMANTIC_TYPE_INTEGER, _
         FBLINT_SEMANTIC_TYPE_UINTEGER
        Return -1
    End Select

    Return 0
End Function

Function CompNumIdentityIntegerVariableAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer, ByRef SourceTypeCodeOut As Integer) _
    As Integer

    Dim As Integer I
    Dim As Integer NodeTypeCode
    Dim As String NameText
    Dim As String Ch

    SourceTypeCodeOut = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    NameText = Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition)
    If CompNumNarrowingSimpleIdentifier(UCase(NameText)) = 0 Then Return 0

    For I = 1 To Len(NameText)
        Ch = Mid(NameText, I, 1)
        If I = 1 Then
            If (Ch < "A" OrElse Ch > "Z") AndAlso _
               (Ch < "a" OrElse Ch > "z") AndAlso Ch <> "_" Then
                Return 0
            End If
        ElseIf IsCodeIdentifierChar(Ch) = 0 Then
            Return 0
        End If
    Next I

    NodeTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, NameText)
    If CompNumIdentityIsIntegerType(NodeTypeCode) = 0 Then
        Return 0
    End If

    SourceTypeCodeOut = NodeTypeCode
    Return -1
End Function

Function CompNumIdentityIntegerConstantAtRange( _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer, ByRef IsZeroOut As Integer, _
    ByRef IsOneOut As Integer) As Integer

    Dim As String LiteralText

    IsZeroOut = 0
    IsOneOut = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    LiteralText = Trim(Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition))
    If LiteralText <> "0" AndAlso LiteralText <> "1" Then Return 0

    If LiteralText = "0" Then
        IsZeroOut = -1
    Else
        IsOneOut = -1
    End If

    Return -1
End Function

Function CompNumIdentityIntegerTypesMatch( _
    ByVal FirstTypeCode As Integer, ByVal SecondTypeCode As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer FirstWidth
    Dim As Integer SecondWidth

    If CompNumIdentityIsIntegerType(FirstTypeCode) = 0 OrElse _
       CompNumIdentityIsIntegerType(SecondTypeCode) = 0 Then
        Return 0
    End If

    FirstWidth = FblintSemanticIntegerTypeWidth( _
        FirstTypeCode, TargetIntegerWidth)
    SecondWidth = FblintSemanticIntegerTypeWidth( _
        SecondTypeCode, TargetIntegerWidth)
    If FirstWidth <= 0 OrElse FirstWidth <> SecondWidth OrElse _
       CompNumNarrowingIsUnsignedType(FirstTypeCode) <> _
           CompNumNarrowingIsUnsignedType(SecondTypeCode) Then
        Return 0
    End If

    Return -1
End Function

Function CompNumIdentityOperationAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal OperatorCode As LongInt, ByVal SourceTypeCode As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt AstOperatorCode
    Dim As LongInt ActualOperator
    Dim As Integer AstTypeCode
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftTypeCode
    Dim As Integer RightTypeCode
    Dim As Integer LeftIsZero
    Dim As Integer LeftIsOne
    Dim As Integer RightIsZero
    Dim As Integer RightIsOne

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) OrElse _
       CompNumIdentityIsIntegerType(SourceTypeCode) = 0 Then
        Return 0
    End If

    If FblintSemanticExpressionNodeAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClass, AstOperatorCode, _
        AstTypeCode) = 0 OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       AstOperatorCode <> OperatorCode OrElse _
       AstTypeCode <> SourceTypeCode Then
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd Then Return 0

    ActualOperator = CompNumFindIdentityOperator(SourceLine, _
        ExpressionStart, ExpressionEnd, OperatorStart, OperatorEnd)
    ' FBC can normalize source `x - 0` to an addition node. Keep the physical
    ' operator spelling when deciding which identity is present.
    If ActualOperator = 0 OrElse _
       (ActualOperator <> OperatorCode AndAlso _
        (ActualOperator <> FBLINT_SEMANTIC_OPERATOR_SUB OrElse _
         OperatorCode <> FBLINT_SEMANTIC_OPERATOR_ADD)) Then
        Return 0
    End If

    If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
        SourceLine, ExpressionStart, OperatorStart, LeftTypeCode) = 0 Then
        LeftTypeCode = 0
    End If
    If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
        SourceLine, OperatorEnd, ExpressionEnd, RightTypeCode) = 0 Then
        RightTypeCode = 0
    End If

    CompNumIdentityIntegerConstantAtRange SourceLine, _
        ExpressionStart, OperatorStart, _
        LeftIsZero, LeftIsOne
    CompNumIdentityIntegerConstantAtRange SourceLine, _
        OperatorEnd, ExpressionEnd, _
        RightIsZero, RightIsOne

    Select Case ActualOperator
    Case FBLINT_SEMANTIC_OPERATOR_ADD
        If (LeftIsZero <> 0 AndAlso _
            CompNumIdentityIntegerTypesMatch( _
                RightTypeCode, SourceTypeCode, TargetIntegerWidth)) OrElse _
           (RightIsZero <> 0 AndAlso _
            CompNumIdentityIntegerTypesMatch( _
                LeftTypeCode, SourceTypeCode, TargetIntegerWidth)) Then
            Return -1
        End If
    Case FBLINT_SEMANTIC_OPERATOR_SUB
        If RightIsZero <> 0 AndAlso _
           CompNumIdentityIntegerTypesMatch( _
               LeftTypeCode, SourceTypeCode, TargetIntegerWidth) Then
            Return -1
        End If
    Case FBLINT_SEMANTIC_OPERATOR_MUL
        If (LeftIsOne <> 0 AndAlso _
            CompNumIdentityIntegerTypesMatch( _
                RightTypeCode, SourceTypeCode, TargetIntegerWidth)) OrElse _
           (RightIsOne <> 0 AndAlso _
            CompNumIdentityIntegerTypesMatch( _
                LeftTypeCode, SourceTypeCode, TargetIntegerWidth)) Then
            Return -1
        End If
    Case FBLINT_SEMANTIC_OPERATOR_INTDIV
        If RightIsOne <> 0 AndAlso _
           CompNumIdentityIntegerTypesMatch( _
               LeftTypeCode, SourceTypeCode, TargetIntegerWidth) Then
            Return -1
        End If
    End Select

    Return 0
End Function

Function CompNumIdentityOperationHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0
        If OperatorCode = FBLINT_SEMANTIC_OPERATOR_ADD OrElse _
           OperatorCode = FBLINT_SEMANTIC_OPERATOR_SUB OrElse _
           OperatorCode = FBLINT_SEMANTIC_OPERATOR_MUL OrElse _
           OperatorCode = FBLINT_SEMANTIC_OPERATOR_INTDIV Then
            If CompNumIdentityOperationAtRange(FilePath, LineNumber, _
                SourceLine, StartColumn, EndColumn, OperatorCode, _
                SourceTypeCode, TargetIntegerWidth) <> 0 Then
                Return -1
            End If
        End If
    Loop

    Return 0
End Function

Function CompNumFindNegMultiplyOperator(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, _
    ByRef OperatorEndOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As String Ch

    OperatorStartOut = 0
    OperatorEndOut = 0

    For I = StartPosition To EndPosition - 1
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 1
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 1
                Else
                    InString = 0
                    EscapedString = 0
                End If
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "'" Then
            Return 0
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf Ch = "*" AndAlso ParenthesisDepth = 0 Then
            If OperatorSeen <> 0 Then Return 0
            OperatorSeen = -1
            OperatorStartOut = I
            OperatorEndOut = I + 1
        End If
    Next I

    If ParenthesisDepth <> 0 OrElse OperatorSeen = 0 Then Return 0
    Return -1
End Function

Function CompNumNegativeOneLiteralAtRange( _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer) As Integer

    Dim As String LiteralText

    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    LiteralText = Trim(Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition))
    If LiteralText <> "-1" Then Return 0

    Return -1
End Function

Function CompNumNegativeMultiplyAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt AstOperatorCode
    Dim As Integer AstTypeCode
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftTypeCode
    Dim As Integer RightTypeCode
    Dim As Integer LeftIsNegativeOne
    Dim As Integer RightIsNegativeOne

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If FblintSemanticExpressionNodeAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClass, AstOperatorCode, _
        AstTypeCode) = 0 OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       AstOperatorCode <> FBLINT_SEMANTIC_OPERATOR_MUL OrElse _
       CompNumIdentityIsIntegerType(AstTypeCode) = 0 OrElse _
       CompNumNarrowingIsUnsignedType(AstTypeCode) <> 0 Then
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd Then Return 0

    If CompNumFindNegMultiplyOperator(SourceLine, ExpressionStart, _
        ExpressionEnd, OperatorStart, OperatorEnd) = 0 Then
        Return 0
    End If

    LeftIsNegativeOne = CompNumNegativeOneLiteralAtRange( _
        SourceLine, ExpressionStart, OperatorStart)
    RightIsNegativeOne = CompNumNegativeOneLiteralAtRange( _
        SourceLine, OperatorEnd, ExpressionEnd)

    If LeftIsNegativeOne <> 0 Then
        If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
            SourceLine, OperatorEnd, ExpressionEnd, RightTypeCode) = 0 Then
            Return 0
        End If
        If CompNumNarrowingIsUnsignedType(RightTypeCode) <> 0 OrElse _
           CompNumIdentityIntegerTypesMatch(RightTypeCode, AstTypeCode, _
               TargetIntegerWidth) = 0 Then
            Return 0
        End If
        Return -1
    End If

    If RightIsNegativeOne <> 0 Then
        If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
            SourceLine, ExpressionStart, OperatorStart, LeftTypeCode) = 0 Then
            Return 0
        End If
        If CompNumNarrowingIsUnsignedType(LeftTypeCode) <> 0 OrElse _
           CompNumIdentityIntegerTypesMatch(LeftTypeCode, AstTypeCode, _
               TargetIntegerWidth) = 0 Then
            Return 0
        End If
        Return -1
    End If

    Return 0
End Function

Function CompNumNegativeMultiplyHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0
        If OperatorCode = FBLINT_SEMANTIC_OPERATOR_MUL AndAlso _
           CompNumNegativeMultiplyAtRange(FilePath, LineNumber, _
               SourceLine, StartColumn, EndColumn, _
               TargetIntegerWidth) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Type CompNumIntegerOperand
    TypeMinimum As CompNumIntegerValue
    TypeMaximum As CompNumIntegerValue
    ConstantValue As CompNumIntegerValue
    SourceTypeCode As Integer
    IsConstant As Integer
    IsUnsigned As Integer
    IsBoolean As Integer
End Type

Function CompNumFindSingleComparison(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, ByRef OperatorEndOut As Integer) _
    As LongInt

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer ComparisonSeen
    Dim As String Ch
    Dim As String FollowingChar
    Dim As LongInt OperatorCode

    OperatorStartOut = 0
    OperatorEndOut = 0
    For I = StartPosition To EndPosition - 1
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 1
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 1
                Else
                    InString = 0
                    EscapedString = 0
                End If
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 AndAlso _
               (Ch = "=" OrElse Ch = "<" OrElse Ch = ">") Then
            If ComparisonSeen <> 0 Then Return 0

            OperatorStartOut = I
            OperatorEndOut = I + 1
            FollowingChar = ""
            If OperatorEndOut < EndPosition Then
                FollowingChar = Mid(SourceLine, OperatorEndOut, 1)
            End If

            If Ch = "<" AndAlso FollowingChar = ">" Then
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_NE
                OperatorEndOut += 1
            ElseIf Ch = "<" AndAlso FollowingChar = "=" Then
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_LE
                OperatorEndOut += 1
            ElseIf Ch = ">" AndAlso FollowingChar = "=" Then
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_GE
                OperatorEndOut += 1
            ElseIf Ch = "=" Then
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_EQ
            ElseIf Ch = "<" Then
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_LT
            Else
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_GT
            End If

            ComparisonSeen = -1
            I = OperatorEndOut - 1
        End If
    Next I

    If ParenthesisDepth <> 0 OrElse ComparisonSeen = 0 Then Return 0
    Return OperatorCode
End Function

Function CompNumFindSingleBitwiseOperator(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, ByRef OperatorEndOut As Integer) _
    As LongInt

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As Integer TokenStart
    Dim As Integer TokenEnd
    Dim As LongInt OperatorCode
    Dim As String Ch
    Dim As String TokenText

    OperatorStartOut = 0
    OperatorEndOut = 0
    I = StartPosition

    Do While I < EndPosition
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 2
                Continue Do
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 2
                    Continue Do
                End If
                InString = 0
                EscapedString = 0
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 AndAlso ParserIsIdentStart(Ch) Then
            TokenStart = I
            I += 1
            Do While I < EndPosition
                If ParserIsIdentChar(Mid(SourceLine, I, 1)) = 0 Then Exit Do
                I += 1
            Loop
            TokenEnd = I
            TokenText = UCase(Mid(SourceLine, TokenStart, TokenEnd - TokenStart))

            If TokenText = "AND" OrElse TokenText = "OR" OrElse _
               TokenText = "XOR" Then
                If OperatorSeen <> 0 Then Return 0
                OperatorSeen = -1
                OperatorStartOut = TokenStart
                OperatorEndOut = TokenEnd
                If TokenText = "AND" Then
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_AND
                ElseIf TokenText = "OR" Then
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_OR
                Else
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_XOR
                End If
            End If

            Continue Do
        End If

        I += 1
    Loop

    If ParenthesisDepth <> 0 OrElse OperatorSeen = 0 Then Return 0
    Return OperatorCode
End Function

Function CompBoolFindSingleLogicalOperator(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, ByRef OperatorEndOut As Integer) _
    As LongInt

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As Integer TokenStart
    Dim As Integer TokenEnd
    Dim As String Ch
    Dim As String TokenText
    Dim As LongInt OperatorCode

    OperatorStartOut = 0
    OperatorEndOut = 0
    I = StartPosition

    Do While I < EndPosition
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 2
                Continue Do
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 2
                    Continue Do
                End If
                InString = 0
                EscapedString = 0
            End If
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 AndAlso ParserIsIdentStart(Ch) Then
            TokenStart = I
            I += 1
            Do While I < EndPosition
                If ParserIsIdentChar(Mid(SourceLine, I, 1)) = 0 Then Exit Do
                I += 1
            Loop
            TokenEnd = I
            TokenText = UCase(Mid(SourceLine, TokenStart, TokenEnd - TokenStart))

            Select Case TokenText
            Case "AND", "OR", "ANDALSO", "ORELSE"
                If OperatorSeen <> 0 Then Return 0
                OperatorSeen = -1
                OperatorStartOut = TokenStart
                OperatorEndOut = TokenEnd
                Select Case TokenText
                Case "AND"
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_AND
                Case "OR"
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_OR
                Case "ANDALSO"
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_ANDALSO
                Case "ORELSE"
                    OperatorCode = FBLINT_SEMANTIC_OPERATOR_ORELSE
                End Select
            End Select

            Continue Do
        End If

        I += 1
    Loop

    If ParenthesisDepth <> 0 OrElse OperatorSeen = 0 Then Return 0
    Return OperatorCode
End Function

Function CompNumParseBitMaskLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef ValueOut As LongInt) As Integer

    Dim As Integer I
    Dim As Integer Digit
    Dim As Integer Radix
    Dim As String Work
    Dim As String Ch
    Dim As LongInt Value

    ValueOut = 0
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    Work = UCase(Mid(SourceLine, StartPosition, EndPosition - StartPosition))

    If Right(Work, 3) = "ULL" Then
        Work = Left(Work, Len(Work) - 3)
    ElseIf Right(Work, 2) = "UL" OrElse Right(Work, 2) = "LL" Then
        Work = Left(Work, Len(Work) - 2)
    ElseIf Right(Work, 1) = "U" OrElse Right(Work, 1) = "L" OrElse _
           Right(Work, 1) = "%" OrElse Right(Work, 1) = "&" Then
        Work = Left(Work, Len(Work) - 1)
    End If

    If Len(Work) = 0 Then Return 0
    Radix = 10
    If Len(Work) >= 2 AndAlso Left(Work, 2) = "&H" Then
        Radix = 16
        Work = Mid(Work, 3)
    ElseIf Len(Work) >= 2 AndAlso Left(Work, 2) = "&B" Then
        Radix = 2
        Work = Mid(Work, 3)
    ElseIf Len(Work) >= 2 AndAlso Left(Work, 2) = "&O" Then
        Radix = 8
        Work = Mid(Work, 3)
    ElseIf Len(Work) >= 2 AndAlso Left(Work, 1) = "&" Then
        Radix = 8
        Work = Mid(Work, 2)
    End If
    If Len(Work) = 0 Then Return 0

    ' Keep parsed literal arithmetic inside the unsigned 32-bit model bound.
    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)
        If Ch >= "0" AndAlso Ch <= "9" Then
            Digit = Asc(Ch) - Asc("0")
        ElseIf Ch >= "A" AndAlso Ch <= "F" Then
            Digit = Asc(Ch) - Asc("A") + 10
        Else
            Return 0
        End If

        If Digit >= Radix OrElse _
           Value > ((FBLINT_SEMANTIC_MAX_INTEGER - Digit) \ Radix) Then
            Return 0
        End If

        Value = (Value * Radix) + Digit
    Next I

    ValueOut = Value
    Return -1
End Function

Function CompNumSemanticIntegerTypeIsUnsigned( _
    ByVal SourceTypeCode As Integer) As Integer

    Select Case SourceTypeCode
    Case FBLINT_SEMANTIC_TYPE_UBYTE, FBLINT_SEMANTIC_TYPE_USHORT, _
         FBLINT_SEMANTIC_TYPE_ULONG, FBLINT_SEMANTIC_TYPE_ULONGINT, _
         FBLINT_SEMANTIC_TYPE_UINTEGER
        Return -1
    End Select

    Return 0
End Function

Function CompNumSemanticTypeIsInteger(ByVal SourceTypeCode As Integer) _
    As Integer

    If FblintSemanticIntegerTypeWidth(SourceTypeCode, 32) > 0 Then Return -1
    Return 0
End Function

Function CompNumIntegerValueCompare(ByRef LeftValue As CompNumIntegerValue, _
    ByRef RightValue As CompNumIntegerValue) As Integer

    If LeftValue.IsNegative <> RightValue.IsNegative Then
        If LeftValue.IsNegative <> 0 Then Return -1
        Return 1
    End If

    If LeftValue.Magnitude = RightValue.Magnitude Then Return 0

    If LeftValue.IsNegative <> 0 Then
        If LeftValue.Magnitude > RightValue.Magnitude Then Return -1
        Return 1
    End If

    If LeftValue.Magnitude < RightValue.Magnitude Then Return -1
    Return 1
End Function

Function CompNumIntegerTypeRange(ByVal SourceTypeCode As Integer, _
    ByVal TargetIntegerWidth As Integer, _
    ByRef Operand As CompNumIntegerOperand) As Integer

    Dim As Integer IntegerWidth
    Dim As Integer I
    Dim As ULongInt HighBit

    Operand.SourceTypeCode = SourceTypeCode
    Operand.IsUnsigned = 0
    Operand.IsBoolean = 0
    Operand.IsConstant = 0
    Operand.ConstantValue.Magnitude = 0
    Operand.ConstantValue.IsNegative = 0
    Operand.TypeMinimum.Magnitude = 0
    Operand.TypeMinimum.IsNegative = 0
    Operand.TypeMaximum.Magnitude = 0
    Operand.TypeMaximum.IsNegative = 0

    If SourceTypeCode = FBLINT_SEMANTIC_TYPE_BOOLEAN Then
        ' FreeBASIC converts Boolean values to only 0 or -1.
        Operand.TypeMinimum.Magnitude = 1
        Operand.TypeMinimum.IsNegative = -1
        Operand.TypeMaximum.Magnitude = 0
        Operand.TypeMaximum.IsNegative = 0
        Operand.IsBoolean = -1
        Return -1
    End If

    IntegerWidth = FblintSemanticIntegerTypeWidth( _
        SourceTypeCode, TargetIntegerWidth)
    If IntegerWidth < 1 OrElse IntegerWidth > 64 Then Return 0

    Operand.IsUnsigned = CompNumSemanticIntegerTypeIsUnsigned( _
        SourceTypeCode)
    If Operand.IsUnsigned <> 0 Then
        If IntegerWidth = 64 Then
            Operand.TypeMaximum.Magnitude = Cast(ULongInt, -1)
        Else
            HighBit = 1
            I = 0
            Do While I < IntegerWidth
                HighBit *= 2
                I += 1
            Loop
            Operand.TypeMaximum.Magnitude = HighBit - 1
        End If
        Return -1
    End If

    HighBit = 1
    I = 1
    Do While I < IntegerWidth
        HighBit *= 2
        I += 1
    Loop

    Operand.TypeMinimum.Magnitude = HighBit
    Operand.TypeMinimum.IsNegative = -1
    Operand.TypeMaximum.Magnitude = HighBit - 1
    Return -1
End Function

Function CompNumParseIntegerValueLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef ValueOut As CompNumIntegerValue) As Integer

    Dim As Integer I
    Dim As Integer Digit
    Dim As Integer Radix
    Dim As Integer IsNegative
    Dim As String Work
    Dim As String Ch
    Dim As ULongInt Value
    Dim As ULongInt MaximumMagnitude

    ValueOut.Magnitude = 0
    ValueOut.IsNegative = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    If Mid(SourceLine, StartPosition, 1) = "-" OrElse _
       Mid(SourceLine, StartPosition, 1) = "+" Then
        If Mid(SourceLine, StartPosition, 1) = "-" Then IsNegative = -1
        StartPosition += 1
        CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
        CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    End If
    If StartPosition >= EndPosition Then Return 0

    Work = UCase(Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition))

    If Right(Work, 3) = "ULL" Then
        Work = Left(Work, Len(Work) - 3)
    ElseIf Right(Work, 2) = "UL" OrElse Right(Work, 2) = "LL" Then
        Work = Left(Work, Len(Work) - 2)
    ElseIf Right(Work, 1) = "U" OrElse Right(Work, 1) = "L" OrElse _
           Right(Work, 1) = "%" OrElse Right(Work, 1) = "&" Then
        Work = Left(Work, Len(Work) - 1)
    End If
    If Len(Work) = 0 Then Return 0

    Radix = 10
    If Len(Work) >= 2 AndAlso Left(Work, 2) = "&H" Then
        Radix = 16
        Work = Mid(Work, 3)
    ElseIf Len(Work) >= 2 AndAlso Left(Work, 2) = "&B" Then
        Radix = 2
        Work = Mid(Work, 3)
    ElseIf Len(Work) >= 2 AndAlso Left(Work, 2) = "&O" Then
        Radix = 8
        Work = Mid(Work, 3)
    ElseIf Left(Work, 1) = "&" Then
        Radix = 8
        Work = Mid(Work, 2)
    End If
    If Len(Work) = 0 Then Return 0

    MaximumMagnitude = Cast(ULongInt, -1)
    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)
        If Ch >= "0" AndAlso Ch <= "9" Then
            Digit = Asc(Ch) - Asc("0")
        ElseIf Ch >= "A" AndAlso Ch <= "F" Then
            Digit = Asc(Ch) - Asc("A") + 10
        Else
            Return 0
        End If

        If Digit >= Radix OrElse _
           Value > ((MaximumMagnitude - Cast(ULongInt, Digit)) _
               \ Cast(ULongInt, Radix)) Then
            Return 0
        End If

        Value = (Value * Cast(ULongInt, Radix)) + _
            Cast(ULongInt, Digit)
    Next I

    ValueOut.Magnitude = Value
    If IsNegative <> 0 AndAlso Value <> 0 Then
        ValueOut.IsNegative = -1
    End If
    Return -1
End Function

Function CompNumLowercaseLongSuffix(ByRef SourceLine As String, _
    ByRef CodeUpper As String, ByRef SuffixColumnOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer LiteralStart
    Dim As Integer Radix
    Dim As Integer HasDigit
    Dim As Integer IsFloating
    Dim As Integer SuffixStart
    Dim As Integer SuffixEnd
    Dim As Integer SuffixIndex
    Dim As String Ch

    SuffixColumnOut = 0
    I = 1

    Do While I <= Len(CodeUpper)
        LiteralStart = I
        Radix = 10

        If Mid(CodeUpper, I, 1) = "&" Then
            If I > 1 AndAlso _
               IsCodeIdentifierChar(Mid(CodeUpper, I - 1, 1)) Then
                I += 1
                Continue Do
            End If

            Ch = Mid(CodeUpper, I + 1, 1)
            If Ch = "H" OrElse Ch = "B" OrElse Ch = "O" Then
                Select Case Ch
                Case "H": Radix = 16
                Case "B": Radix = 2
                Case "O": Radix = 8
                End Select
                I += 2
            ElseIf Ch >= "0" AndAlso Ch <= "7" Then
                Radix = 8
                I += 1
            Else
                I += 1
                Continue Do
            End If
        ElseIf Mid(CodeUpper, I, 1) >= "0" AndAlso _
               Mid(CodeUpper, I, 1) <= "9" Then
            If I > 1 AndAlso _
               IsCodeIdentifierChar(Mid(CodeUpper, I - 1, 1)) Then
                I += 1
                Continue Do
            End If
        Else
            I += 1
            Continue Do
        End If

        HasDigit = 0
        Do While I <= Len(CodeUpper)
            Ch = Mid(CodeUpper, I, 1)
            If Ch >= "0" AndAlso Ch <= "9" Then
                If (Radix = 2 AndAlso Ch > "1") OrElse _
                   (Radix = 8 AndAlso Ch > "7") Then
                    Exit Do
                End If
                HasDigit = -1
                I += 1
            ElseIf Radix = 16 AndAlso Ch >= "A" AndAlso Ch <= "F" Then
                HasDigit = -1
                I += 1
            Else
                Exit Do
            End If
        Loop

        If HasDigit = 0 Then
            I = LiteralStart + 1
            Continue Do
        End If

        IsFloating = 0
        If Radix = 10 Then
            If Mid(CodeUpper, I, 1) = "." Then
                IsFloating = -1
                I += 1
                Do While Mid(CodeUpper, I, 1) >= "0" AndAlso _
                         Mid(CodeUpper, I, 1) <= "9"
                    I += 1
                Loop
            End If

            Ch = Mid(CodeUpper, I, 1)
            If Ch = "E" OrElse Ch = "D" Then
                IsFloating = -1
                I += 1
                Ch = Mid(CodeUpper, I, 1)
                If Ch = "+" OrElse Ch = "-" Then I += 1
                Do While Mid(CodeUpper, I, 1) >= "0" AndAlso _
                         Mid(CodeUpper, I, 1) <= "9"
                    I += 1
                Loop
            End If
        End If

        If IsFloating <> 0 Then
            Ch = Mid(CodeUpper, I, 1)
            If Ch = "F" OrElse Ch = "D" Then I += 1
            Continue Do
        End If

        SuffixStart = I
        If Mid(CodeUpper, I, 1) = "U" Then
            I += 1
            If Mid(CodeUpper, I, 1) = "L" Then
                I += 1
                If Mid(CodeUpper, I, 1) = "L" Then I += 1
            End If
            Continue Do
        End If

        If Mid(CodeUpper, I, 1) = "L" Then
            SuffixEnd = I
            Do While Mid(CodeUpper, SuffixEnd, 1) = "L"
                SuffixEnd += 1
            Loop

            For SuffixIndex = SuffixStart To SuffixEnd - 1
                If Mid(SourceLine, SuffixIndex, 1) = "l" Then
                    SuffixColumnOut = SuffixIndex
                    Return -1
                End If
            Next SuffixIndex

            I = SuffixEnd
            Continue Do
        End If

        Ch = Mid(CodeUpper, I, 1)
        If Ch = "F" OrElse Ch = "D" Then I += 1
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' Modulo and remainder policy
' -------------------------------------------------------------------------

Function CompNumFindSingleModOperator(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, _
    ByRef OperatorEndOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer BlockCommentDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As Integer TokenStart
    Dim As Integer TokenEnd
    Dim As String Ch
    Dim As String TokenText
    Dim As String FollowingChar

    OperatorStartOut = 0
    OperatorEndOut = 0
    If StartPosition < 1 OrElse _
       EndPosition > Len(SourceLine) + 1 OrElse _
       StartPosition >= EndPosition Then
        Return 0
    End If

    I = StartPosition
    Do While I < EndPosition
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 2
                Continue Do
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 2
                    Continue Do
                End If
                InString = 0
                EscapedString = 0
            End If
        ElseIf BlockCommentDepth > 0 Then
            If Mid(SourceLine, I, 2) = "/'" Then
                BlockCommentDepth += 1
                I += 2
                Continue Do
            ElseIf Mid(SourceLine, I, 2) = "'/" Then
                BlockCommentDepth -= 1
                I += 2
                Continue Do
            End If
        ElseIf Mid(SourceLine, I, 2) = "/'" Then
            BlockCommentDepth = 1
            I += 2
            Continue Do
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "'" Then
            Return 0
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 AndAlso _
               ParserIsIdentStart(Ch) <> 0 Then
            TokenStart = I
            I += 1
            Do While I < EndPosition
                If ParserIsIdentChar(Mid(SourceLine, I, 1)) = 0 Then _
                    Exit Do
                I += 1
            Loop
            TokenEnd = I
            TokenText = UCase(Mid(SourceLine, TokenStart, _
                TokenEnd - TokenStart))
            FollowingChar = Mid(SourceLine, TokenEnd, 1)

            If TokenText = "MOD" AndAlso _
               FollowingChar <> "%" AndAlso FollowingChar <> "&" AndAlso _
               FollowingChar <> "!" AndAlso FollowingChar <> "#" AndAlso _
               FollowingChar <> "$" Then
                If OperatorSeen <> 0 Then Return 0
                OperatorSeen = -1
                OperatorStartOut = TokenStart
                OperatorEndOut = TokenEnd
            End If

            Continue Do
        End If

        I += 1
    Loop

    If ParenthesisDepth <> 0 OrElse BlockCommentDepth <> 0 OrElse _
       InString <> 0 OrElse OperatorSeen = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumMaskCommentsPreservingColumns(ByRef SourceLine As String) _
    As String

    Dim As Integer I
    Dim As Integer BlockCommentDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Ch
    Dim As String PairText
    Dim As String Result

    I = 1
    Do While I <= Len(SourceLine)
        Ch = Mid(SourceLine, I, 1)
        PairText = ""
        If I < Len(SourceLine) Then
            PairText = Mid(SourceLine, I, 2)
        End If

        If BlockCommentDepth > 0 Then
            If PairText = "/'" Then
                Result += "  "
                BlockCommentDepth += 1
                I += 2
            ElseIf PairText = "'/" Then
                Result += "  "
                BlockCommentDepth -= 1
                I += 2
            Else
                Result += " "
                I += 1
            End If
        ElseIf InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                Result += " "
                I += 1
                If I <= Len(SourceLine) Then
                    Result += " "
                    I += 1
                End If
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   PairText = Chr(ASCII_DOUBLE_QUOTE) + _
                       Chr(ASCII_DOUBLE_QUOTE) Then
                    Result += "  "
                    I += 2
                Else
                    Result += " "
                    InString = 0
                    EscapedString = 0
                    I += 1
                End If
            Else
                Result += " "
                I += 1
            End If
        ElseIf PairText = "/'" Then
            Result += "  "
            BlockCommentDepth = 1
            I += 2
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            Result += " "
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
            I += 1
        ElseIf Ch = "'" Then
            Result += String(Len(SourceLine) - I + 1, " ")
            Exit Do
        Else
            Result += Ch
            I += 1
        End If
    Loop

    Return Result
End Function

Function CompNumIntegerExpressionTypeAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef SourceTypeCodeOut As Integer) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer OperatorKind
    Dim As String SourceWithoutComments

    SourceTypeCodeOut = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition < 1 OrElse StartPosition >= EndPosition OrElse _
       EndPosition > Len(SourceLine) + 1 Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
        StartPosition - 1, EndPosition - 1, NodeClass, OperatorCode, _
        SourceTypeCodeOut, SymbolId, DataTypeId, SubTypeId, _
        OperatorKind) = 0 Then
        If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
            SourceLine, StartPosition, EndPosition, SourceTypeCodeOut) <> 0 Then
            Return -1
        End If

        SourceWithoutComments = _
            CompNumMaskCommentsPreservingColumns(SourceLine)
        If Len(SourceWithoutComments) = Len(SourceLine) Then
            Return CompNumIdentityIntegerVariableAtRange(FilePath, _
                LineNumber, SourceWithoutComments, StartPosition, _
                EndPosition, SourceTypeCodeOut)
        End If
        Return 0
    End If

    If CompNumIdentityIsIntegerType(SourceTypeCodeOut) = 0 Then
        SourceTypeCodeOut = 0
        Return 0
    End If

    Return -1
End Function

Function CompNumBuiltinModuloAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal AllowLoweredCall As Integer, _
    ByRef SourceTypeCodeOut As Integer) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer OperatorKind
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftTypeCode
    Dim As CompNumIntegerValue LeftConstant
    Dim As CompNumIntegerValue RightConstant

    SourceTypeCodeOut = 0
    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClass, OperatorCode, SourceTypeCodeOut, _
        SymbolId, DataTypeId, SubTypeId, OperatorKind) = 0 OrElse _
       CompNumIdentityIsIntegerType(SourceTypeCodeOut) = 0 Then
        SourceTypeCodeOut = 0
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If CompNumFindSingleModOperator(SourceLine, ExpressionStart, _
        ExpressionEnd, OperatorStart, OperatorEnd) = 0 Then
        SourceTypeCodeOut = 0
        Return 0
    End If

    If NodeClass = FBLINT_SEMANTIC_NODE_CLASS_BOP Then
        If OperatorCode <> FBLINT_SEMANTIC_OPERATOR_MOD OrElse _
           OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
            SourceTypeCodeOut = 0
            Return 0
        End If
    ElseIf NodeClass = FBLINT_SEMANTIC_NODE_CLASS_CONST Then
        If CompNumParseIntegerValueLiteral(SourceLine, ExpressionStart, _
               OperatorStart, LeftConstant) = 0 OrElse _
           CompNumParseIntegerValueLiteral(SourceLine, OperatorEnd, _
               ExpressionEnd, RightConstant) = 0 Then
            SourceTypeCodeOut = 0
            Return 0
        End If
    ElseIf NodeClass = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
        ' On 32-bit targets FBC can lower LongInt Mod to a helper call before
        ' exporting the expression. Only the Mod-one rule accepts this form,
        ' after both operands are compiler-confirmed built-in integers.
        If AllowLoweredCall = 0 OrElse _
           OperatorKind = FBLINT_SEMANTIC_OPERATOR_KIND_OVERLOADED OrElse _
           CompNumIntegerExpressionTypeAtRange(FilePath, LineNumber, _
               SourceLine, ExpressionStart, OperatorStart, LeftTypeCode) = 0 OrElse _
           CompNumParseIntegerValueLiteral(SourceLine, OperatorEnd, _
               ExpressionEnd, RightConstant) = 0 Then
            SourceTypeCodeOut = 0
            Return 0
        End If
    Else
        SourceTypeCodeOut = 0
        Return 0
    End If

    Return -1
End Function

Function CompNumModuloOneAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal TargetIntegerWidth As Integer, _
    ByRef MayOverflowOut As Integer) As Integer

    Dim As Integer ResultTypeCode
    Dim As Integer LeftTypeCode
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftWidth
    Dim As Integer ResultWidth
    Dim As CompNumIntegerValue DivisorValue
    Dim As CompNumIntegerValue LeftConstant

    MayOverflowOut = 0
    If CompNumBuiltinModuloAtRange(FilePath, LineNumber, SourceLine, _
        StartColumn, EndColumn, -1, ResultTypeCode) = 0 Then
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If CompNumFindSingleModOperator(SourceLine, ExpressionStart, _
           ExpressionEnd, OperatorStart, OperatorEnd) = 0 OrElse _
       CompNumParseIntegerValueLiteral(SourceLine, OperatorEnd, _
           ExpressionEnd, DivisorValue) = 0 OrElse _
       DivisorValue.Magnitude <> 1 Then
        Return 0
    End If

    If CompNumIntegerExpressionTypeAtRange(FilePath, LineNumber, _
        SourceLine, ExpressionStart, OperatorStart, LeftTypeCode) = 0 Then
        If DivisorValue.IsNegative <> 0 OrElse _
           CompNumParseIntegerValueLiteral(SourceLine, ExpressionStart, _
               OperatorStart, LeftConstant) = 0 Then
            Return 0
        End If
        Return -1
    End If


    If DivisorValue.IsNegative <> 0 Then
        If CompNumNarrowingIsUnsignedType(ResultTypeCode) <> 0 OrElse _
           CompNumNarrowingIsUnsignedType(LeftTypeCode) <> 0 Then
            Return 0
        End If

        LeftWidth = FblintSemanticIntegerTypeWidth(LeftTypeCode, _
            TargetIntegerWidth)
        ResultWidth = FblintSemanticIntegerTypeWidth(ResultTypeCode, _
            TargetIntegerWidth)
        If LeftWidth <= 0 OrElse ResultWidth <= 0 OrElse _
           LeftWidth > ResultWidth Then
            Return 0
        End If

        If LeftWidth = ResultWidth Then MayOverflowOut = -1
    End If

    Return -1
End Function

Function CompNumModuloOneHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidth As Integer, _
    ByRef MayOverflowOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer CandidateMayOverflow
    Dim As Integer Found
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    MayOverflowOut = 0
    If FblintSemanticAuthoritative <> 0 AndAlso FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then Return 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextExpression(FilePath, LineNumber, Cursor, _
        StartColumn, EndColumn, NodeClass, OperatorCode, _
        SourceTypeCode) <> 0
        If CompNumModuloOneAtRange(FilePath, LineNumber, SourceLine, _
            StartColumn, EndColumn, TargetIntegerWidth, _
            CandidateMayOverflow) <> 0 Then
            Found = -1
            If CandidateMayOverflow <> 0 Then MayOverflowOut = -1
        End If
    Loop

    Return Found
End Function

Function CompNumModuloComparisonContainsZero( _
    ByRef SourceLine As String, _
    ByVal ComparisonStartColumn As LongInt, _
    ByVal ComparisonEndColumn As LongInt, _
    ByVal ModStartColumn As LongInt, ByVal ModEndColumn As LongInt, _
    ByVal ExpectedOperator As LongInt) As Integer

    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As LongInt ActualOperator
    Dim As CompNumIntegerValue LiteralValue

    ExpressionStart = ComparisonStartColumn + 1
    ExpressionEnd = ComparisonEndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    ActualOperator = CompNumFindSingleComparison(SourceLine, _
        ExpressionStart, ExpressionEnd, ComparisonStart, ComparisonEnd)
    If ActualOperator = 0 OrElse _
       (ExpectedOperator <> 0 AndAlso _
        ActualOperator <> ExpectedOperator) Then
        Return 0
    End If

    LeftStart = ExpressionStart
    LeftEnd = ComparisonStart
    RightStart = ComparisonEnd
    RightEnd = ExpressionEnd
    CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
    CompNumStripOuterParens SourceLine, LeftStart, LeftEnd
    CompNumTrimSourceRange SourceLine, RightStart, RightEnd
    CompNumStripOuterParens SourceLine, RightStart, RightEnd

    If LeftStart - 1 = ModStartColumn AndAlso _
       LeftEnd - 1 = ModEndColumn AndAlso _
       CompNumParseIntegerValueLiteral(SourceLine, RightStart, _
           RightEnd, LiteralValue) <> 0 AndAlso _
       LiteralValue.Magnitude = 0 Then
        Return -1
    End If

    If RightStart - 1 = ModStartColumn AndAlso _
       RightEnd - 1 = ModEndColumn AndAlso _
       CompNumParseIntegerValueLiteral(SourceLine, LeftStart, _
           LeftEnd, LiteralValue) <> 0 AndAlso _
       LiteralValue.Magnitude = 0 Then
        Return -1
    End If

    Return 0
End Function

Function CompNumModuloComparedWithZeroAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal ModStartColumn As LongInt, ByVal ModEndColumn As LongInt) _
    As Integer

    Dim As LongInt Cursor
    Dim As LongInt ParentStartColumn
    Dim As LongInt ParentEndColumn
    Dim As LongInt ParentOperator
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer ParentTypeCode
    Dim As Integer ParentOperatorKind
    Dim As LongInt ParentNodeClass

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, ParentStartColumn, ParentEndColumn, ParentOperator, _
        ParentTypeCode) <> 0
        If ParentStartColumn <= ModStartColumn AndAlso _
           ParentEndColumn >= ModEndColumn AndAlso _
           (ParentStartColumn < ModStartColumn OrElse _
            ParentEndColumn > ModEndColumn) AndAlso _
           (ParentOperator = FBLINT_SEMANTIC_OPERATOR_EQ OrElse _
            ParentOperator = FBLINT_SEMANTIC_OPERATOR_NE OrElse _
            ParentOperator = FBLINT_SEMANTIC_OPERATOR_LT OrElse _
            ParentOperator = FBLINT_SEMANTIC_OPERATOR_GT OrElse _
            ParentOperator = FBLINT_SEMANTIC_OPERATOR_LE OrElse _
            ParentOperator = FBLINT_SEMANTIC_OPERATOR_GE) AndAlso _
           FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
               ParentStartColumn, ParentEndColumn, ParentNodeClass, _
               OperatorCode, ParentTypeCode, SymbolId, DataTypeId, _
               SubTypeId, ParentOperatorKind) <> 0 AndAlso _
           ParentNodeClass = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           ParentOperatorKind = FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN AndAlso _
           CompNumModuloComparisonContainsZero(SourceLine, _
               ParentStartColumn, ParentEndColumn, ModStartColumn, _
               ModEndColumn, ParentOperator) <> 0 Then
            Return -1
        End If
    Loop

    ' A constant comparison can be folded before the parent BOP is exported.
    Cursor = 0
    Do While FblintSemanticNextConstantExpression( _
        FilePath, LineNumber, Cursor, ParentStartColumn, _
        ParentEndColumn) <> 0
        If ParentStartColumn <= ModStartColumn AndAlso _
           ParentEndColumn >= ModEndColumn AndAlso _
           (ParentStartColumn < ModStartColumn OrElse _
            ParentEndColumn > ModEndColumn) AndAlso _
           FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
               ParentStartColumn, ParentEndColumn, ParentNodeClass, _
               OperatorCode, ParentTypeCode, SymbolId, DataTypeId, _
               SubTypeId, ParentOperatorKind) <> 0 AndAlso _
           ParentNodeClass = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
           CompNumModuloComparisonContainsZero(SourceLine, _
               ParentStartColumn, ParentEndColumn, ModStartColumn, _
               ModEndColumn, 0) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumModuloPortabilityHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As Integer SourceTypeCode
    Dim As Integer ResultTypeCode
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextExpression(FilePath, LineNumber, Cursor, _
        StartColumn, EndColumn, NodeClass, OperatorCode, _
        SourceTypeCode) <> 0
        If CompNumBuiltinModuloAtRange(FilePath, LineNumber, SourceLine, _
            StartColumn, EndColumn, 0, ResultTypeCode) <> 0 AndAlso _
           CompNumModuloComparedWithZeroAtRange(FilePath, LineNumber, _
               SourceLine, StartColumn, EndColumn) = 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumErasingOperationAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ExpectedOperator As LongInt, _
    ByVal SourceTypeCode As Integer) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer NodeTypeCode
    Dim As Integer OperatorKind
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer VariableTypeCode
    Dim As Integer DirectZero
    Dim As CompNumIntegerValue LiteralValue

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) OrElse _
       CompNumIdentityIsIntegerType(SourceTypeCode) = 0 Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClass, OperatorCode, NodeTypeCode, _
        SymbolId, DataTypeId, SubTypeId, OperatorKind) = 0 OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       OperatorCode <> ExpectedOperator OrElse _
       NodeTypeCode <> SourceTypeCode OrElse _
       OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd Then Return 0

    Select Case ExpectedOperator
    Case FBLINT_SEMANTIC_OPERATOR_MUL
        If CompNumFindIdentityOperator(SourceLine, ExpressionStart, _
            ExpressionEnd, OperatorStart, OperatorEnd) <> ExpectedOperator Then
            Return 0
        End If
    Case FBLINT_SEMANTIC_OPERATOR_AND
        If CompNumFindSingleBitwiseOperator(SourceLine, ExpressionStart, _
            ExpressionEnd, OperatorStart, OperatorEnd) <> ExpectedOperator Then
            Return 0
        End If
    Case Else
        Return 0
    End Select

    DirectZero = 0
    If CompNumParseIntegerValueLiteral(SourceLine, ExpressionStart, _
        OperatorStart, LiteralValue) <> 0 AndAlso _
       LiteralValue.Magnitude = 0 Then
        If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
            SourceLine, OperatorEnd, ExpressionEnd, VariableTypeCode) <> 0 Then
            DirectZero = -1
        End If
    End If

    If DirectZero = 0 AndAlso _
       CompNumParseIntegerValueLiteral(SourceLine, OperatorEnd, _
           ExpressionEnd, LiteralValue) <> 0 AndAlso _
       LiteralValue.Magnitude = 0 Then
        If CompNumIdentityIntegerVariableAtRange(FilePath, LineNumber, _
            SourceLine, ExpressionStart, OperatorStart, VariableTypeCode) <> 0 Then
            DirectZero = -1
        End If
    End If

    Return DirectZero
End Function

Function CompNumErasingOperationHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0
        If (OperatorCode = FBLINT_SEMANTIC_OPERATOR_MUL OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_AND) AndAlso _
           CompNumErasingOperationAtRange(FilePath, LineNumber, SourceLine, _
               StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompPtrSuspiciousClearUsage(ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer ArgumentCount
    Dim As Integer ArgumentStart(0 To 2)
    Dim As Integer ArgumentEnd(0 To 2)
    Dim As Integer ScanPosition
    Dim As Integer ArgumentListStart
    Dim As Integer ArgumentListEnd
    Dim As Integer OuterClosePosition
    Dim As Integer ParenthesisDepth
    Dim As Integer GroupDepth
    Dim As String GroupStack(0 To MAX_STACK_DEPTH - 1)
    Dim As Integer FillValueIsTruncated
    Dim As Integer ByteCountIsZero
    Dim As Integer UsageFlags
    Dim As String MaskedSource
    Dim As String WorkText
    Dim As String Character
    Dim As CompNumIntegerValue FillValue
    Dim As CompNumIntegerValue ByteCount

    UsageFlags = 0
    FillValueIsTruncated = 0
    ByteCountIsZero = 0
    GroupDepth = 0

    If ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       CodeLineEndsWithContinuation(CodeUpper) Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    WorkText = UCase(TrimCodeWhitespace(MaskedSource))
    If WorkText <> CodeUpper OrElse _
       CodeStartsWithKeyword(WorkText, "CLEAR") = 0 Then
        Return 0
    End If

    ArgumentListStart = Len("CLEAR") + 1
    Do While ArgumentListStart <= Len(WorkText)
        Character = Mid(WorkText, ArgumentListStart, 1)
        If Character <> " " AndAlso Character <> Chr(9) Then Exit Do
        ArgumentListStart += 1
    Loop
    If ArgumentListStart > Len(WorkText) Then Return 0

    ArgumentListEnd = Len(WorkText)

    ' Function-style Clear(...) is accepted, but a parenthesized first
    ' argument in statement syntax remains part of that argument.
    If Mid(WorkText, ArgumentListStart, 1) = "(" Then
        ParenthesisDepth = 0
        OuterClosePosition = 0
        For ScanPosition = ArgumentListStart To Len(WorkText)
            Character = Mid(WorkText, ScanPosition, 1)
            If Character = "(" Then
                ParenthesisDepth += 1
            ElseIf Character = ")" Then
                ParenthesisDepth -= 1
                If ParenthesisDepth < 0 Then Return 0
                If ParenthesisDepth = 0 Then
                    OuterClosePosition = ScanPosition
                    Exit For
                End If
            End If
        Next ScanPosition

        If OuterClosePosition = Len(WorkText) Then
            ArgumentListStart += 1
            ArgumentListEnd -= 1
        End If
    End If

    ArgumentCount = 1
    ArgumentStart(0) = ArgumentListStart
    For ScanPosition = ArgumentListStart To ArgumentListEnd
        Character = Mid(WorkText, ScanPosition, 1)
        Select Case Character
        Case "(", "[", "{"
            If GroupDepth >= MAX_STACK_DEPTH Then Return 0
            GroupStack(GroupDepth) = Character
            GroupDepth += 1
        Case ")", "]", "}"
            If GroupDepth = 0 Then Return 0
            If (Character = ")" AndAlso _
                GroupStack(GroupDepth - 1) <> "(") OrElse _
               (Character = "]" AndAlso _
                GroupStack(GroupDepth - 1) <> "[") OrElse _
               (Character = "}" AndAlso _
                GroupStack(GroupDepth - 1) <> "{") Then
                Return 0
            End If
            GroupDepth -= 1
        Case ":"
            If GroupDepth = 0 Then Return 0
        Case ","
            If GroupDepth = 0 Then
                If ArgumentCount > 3 Then Return 0
                ArgumentEnd(ArgumentCount - 1) = ScanPosition - 1
                ArgumentCount += 1
                If ArgumentCount > 3 Then Return 0
                ArgumentStart(ArgumentCount - 1) = ScanPosition + 1
            End If
        End Select
    Next ScanPosition

    If GroupDepth <> 0 OrElse ArgumentCount <> 3 Then Return 0
    ArgumentEnd(2) = ArgumentListEnd

    If ArgumentStart(2) <= ArgumentEnd(2) Then
        If CompNumParseIntegerValueLiteral(WorkText, ArgumentStart(2), _
            ArgumentEnd(2) + 1, ByteCount) <> 0 Then
            If ByteCount.Magnitude = 0 Then ByteCountIsZero = -1
        End If
    End If

    If ArgumentStart(1) <= ArgumentEnd(1) Then
        If CompNumParseIntegerValueLiteral(WorkText, ArgumentStart(1), _
            ArgumentEnd(1) + 1, FillValue) <> 0 Then
            If FillValue.IsNegative = 0 AndAlso _
               FillValue.Magnitude > 255 Then
                FillValueIsTruncated = -1
            End If
        End If
    End If

    If ByteCountIsZero <> 0 Then
        UsageFlags Or= COMP_CLEAR_FLAG_ZERO_BYTE_COUNT
    End If
    If FillValueIsTruncated <> 0 Then
        UsageFlags Or= COMP_CLEAR_FLAG_FILL_TRUNCATION
    End If

    Return UsageFlags
End Function

Function CompNumParseWholeFloatLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef ValueOut As ULongInt, ByRef LiteralTypeCodeOut As Integer) _
    As Integer

    Dim As Integer I
    Dim As Integer HasDecimalPoint
    Dim As Integer IntegerDigitCount
    Dim As Integer FractionDigitCount
    Dim As Integer LastWasDigit
    Dim As Integer Digit
    Dim As ULongInt MaximumMagnitude
    Dim As String Ch

    ValueOut = 0
    LiteralTypeCodeOut = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    If Mid(SourceLine, StartPosition, 1) = "+" OrElse _
       Mid(SourceLine, StartPosition, 1) = "-" Then
        StartPosition += 1
        CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    End If
    If StartPosition >= EndPosition Then Return 0

    Ch = UCase(Mid(SourceLine, EndPosition - 1, 1))
    If Ch = "F" OrElse Ch = "!" Then
        LiteralTypeCodeOut = FBLINT_SEMANTIC_TYPE_SINGLE
        EndPosition -= 1
    ElseIf Ch = "#" Then
        LiteralTypeCodeOut = FBLINT_SEMANTIC_TYPE_DOUBLE
        EndPosition -= 1
    End If
    If StartPosition >= EndPosition Then Return 0

    MaximumMagnitude = Cast(ULongInt, -1)
    For I = StartPosition To EndPosition - 1
        Ch = Mid(SourceLine, I, 1)

        If Ch >= "0" AndAlso Ch <= "9" Then
            Digit = Asc(Ch) - Asc("0")
            If HasDecimalPoint <> 0 Then
                FractionDigitCount += 1
                If Digit <> 0 Then Return 0
            Else
                IntegerDigitCount += 1
                If ValueOut > ((MaximumMagnitude - Cast(ULongInt, Digit)) _
                    \ Cast(ULongInt, 10)) Then
                    Return 0
                End If
                ValueOut = (ValueOut * Cast(ULongInt, 10)) + _
                    Cast(ULongInt, Digit)
            End If
            LastWasDigit = -1
        ElseIf Ch = "_" Then
            If LastWasDigit = 0 OrElse I >= EndPosition - 1 Then Return 0
            Ch = Mid(SourceLine, I + 1, 1)
            If Ch < "0" OrElse Ch > "9" Then Return 0
            LastWasDigit = 0
        ElseIf Ch = "." AndAlso HasDecimalPoint = 0 Then
            HasDecimalPoint = -1
            LastWasDigit = 0
        Else
            Return 0
        End If
    Next I

    If (HasDecimalPoint = 0 AndAlso LiteralTypeCodeOut = 0) OrElse _
       (HasDecimalPoint <> 0 AndAlso FractionDigitCount = 0) OrElse _
       (IntegerDigitCount = 0 AndAlso FractionDigitCount = 0) Then
        Return 0
    End If

    Return -1
End Function

Function CompNumIntegerValueLosesFloatPrecision(ByVal Value As ULongInt, _
    ByVal PrecisionBits As Integer) As Integer

    Dim As Integer BitLength
    Dim As Integer RequiredZeroBits
    Dim As Integer TrailingZeroBits
    Dim As ULongInt RemainingValue

    If Value = 0 OrElse PrecisionBits <= 0 Then Return 0

    RemainingValue = Value
    Do While RemainingValue > 0
        BitLength += 1
        RemainingValue = RemainingValue \ 2
    Loop

    If BitLength <= PrecisionBits Then Return 0

    RequiredZeroBits = BitLength - PrecisionBits
    RemainingValue = Value
    Do While (RemainingValue And Cast(ULongInt, 1)) = 0
        TrailingZeroBits += 1
        RemainingValue = RemainingValue \ 2
    Loop

    If TrailingZeroBits < RequiredZeroBits Then Return -1
    Return 0
End Function

Function CompNumLossyFloatLiteralAtRange(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByVal TargetTypeCode As Integer) As Integer

    Dim As Integer TargetPrecision
    Dim As Integer LiteralPrecision
    Dim As Integer LiteralTypeCode
    Dim As ULongInt LiteralValue

    TargetPrecision = CompNumNarrowingFloatPrecision(TargetTypeCode)
    If TargetPrecision = 0 Then Return 0

    If CompNumParseWholeFloatLiteral(SourceLine, StartPosition, _
        EndPosition, LiteralValue, LiteralTypeCode) = 0 Then
        Return 0
    End If

    LiteralPrecision = CompNumNarrowingFloatPrecision(LiteralTypeCode)
    If LiteralPrecision > 0 AndAlso LiteralPrecision < TargetPrecision Then
        TargetPrecision = LiteralPrecision
    End If

    ' A binary float with p significant bits exactly holds integers whose
    ' low bits are zero wherever its spacing grows beyond one.
    Return CompNumIntegerValueLosesFloatPrecision( _
        LiteralValue, TargetPrecision)
End Function

Function CompNumLossyFloatLiteralAssignment(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As Integer EqualPosition
    Dim As Integer RightStartPosition
    Dim As Integer TargetTypeCode
    Dim As String AssignmentText
    Dim As String LeftText
    Dim As String TargetName
    Dim As String PreviousChar

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse Len(Trim(SourceLine)) = 0 Then
        Return 0
    End If

    ' Require one ASCII statement so the assignment and literal boundaries stay clear.
    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I
    If InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 OrElse _
       InStr(SourceLine, ":") <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    AssignmentText = UCase(SourceLine)
    EqualPosition = ParserFindTopLevelAssignmentEqual(AssignmentText)
    If EqualPosition <= 1 Then Return 0

    PreviousChar = Mid(AssignmentText, EqualPosition - 1, 1)
    If InStr("+-*/\^&", PreviousChar) <> 0 Then Return 0

    LeftText = Trim(Left(AssignmentText, EqualPosition - 1))
    If EndsWithText(LeftText, " MOD") OrElse _
       EndsWithText(LeftText, " SHL") OrElse _
       EndsWithText(LeftText, " SHR") OrElse _
       EndsWithText(LeftText, " AND") OrElse _
       EndsWithText(LeftText, " OR") OrElse _
       EndsWithText(LeftText, " XOR") OrElse _
       EndsWithText(LeftText, " EQV") OrElse _
       EndsWithText(LeftText, " IMP") Then
        Return 0
    End If

    TargetName = CompNumNarrowingTargetName(LeftText)
    If Len(TargetName) = 0 Then Return 0

    RightStartPosition = EqualPosition + 1
    Do While RightStartPosition <= Len(AssignmentText)
        PreviousChar = Mid(AssignmentText, RightStartPosition, 1)
        If PreviousChar <> " " AndAlso PreviousChar <> Chr(9) Then Exit Do
        RightStartPosition += 1
    Loop
    If RightStartPosition > Len(AssignmentText) Then Return 0

    TargetTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, TargetName)
    If TargetTypeCode <> FBLINT_SEMANTIC_TYPE_SINGLE AndAlso _
       TargetTypeCode <> FBLINT_SEMANTIC_TYPE_DOUBLE Then
        Return 0
    End If

    Return CompNumLossyFloatLiteralAtRange( _
        SourceLine, RightStartPosition, Len(SourceLine) + 1, TargetTypeCode)
End Function

Function CompNumParseFloatingLiteral(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef IsZeroOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer MantissaDigitCount
    Dim As Integer ExponentDigitCount
    Dim As Integer ExponentStart
    Dim As Integer HasDecimalPoint
    Dim As Integer HasExponent
    Dim As Integer MantissaIsZero
    Dim As String Work
    Dim As String Ch

    IsZeroOut = 0
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    If Mid(SourceLine, StartPosition, 1) = "-" OrElse _
       Mid(SourceLine, StartPosition, 1) = "+" Then
        StartPosition += 1
        CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
        CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    End If
    If StartPosition >= EndPosition Then Return 0

    Work = UCase(Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition))
    If Len(Work) = 0 Then Return 0

    Ch = Right(Work, 1)
    If Ch = "F" OrElse Ch = "!" OrElse Ch = "#" Then
        Work = Left(Work, Len(Work) - 1)
    End If
    If Len(Work) = 0 Then Return 0

    MantissaIsZero = -1
    ExponentStart = 0
    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)
        If Ch >= "0" AndAlso Ch <= "9" Then
            MantissaDigitCount += 1
            If Ch <> "0" Then MantissaIsZero = 0
        ElseIf Ch = "." AndAlso HasDecimalPoint = 0 AndAlso _
               HasExponent = 0 Then
            HasDecimalPoint = -1
        ElseIf (Ch = "E" OrElse Ch = "D") AndAlso HasExponent = 0 Then
            HasExponent = -1
            ExponentStart = I + 1
            Exit For
        Else
            Return 0
        End If
    Next I

    If MantissaDigitCount = 0 Then Return 0
    If HasDecimalPoint = 0 AndAlso HasExponent = 0 AndAlso _
       (Right(UCase(Mid(SourceLine, StartPosition, _
            EndPosition - StartPosition)), 1) <> "F" AndAlso _
        Right(Mid(SourceLine, StartPosition, _
            EndPosition - StartPosition), 1) <> "!" AndAlso _
        Right(Mid(SourceLine, StartPosition, _
            EndPosition - StartPosition), 1) <> "#") Then
        Return 0
    End If

    If HasExponent <> 0 Then
        I = ExponentStart
        If I <= Len(Work) AndAlso _
           (Mid(Work, I, 1) = "+" OrElse Mid(Work, I, 1) = "-") Then
            I += 1
        End If
        Do While I <= Len(Work)
            Ch = Mid(Work, I, 1)
            If Ch < "0" OrElse Ch > "9" Then Return 0
            ExponentDigitCount += 1
            I += 1
        Loop
        If ExponentDigitCount = 0 Then Return 0
    End If

    If MantissaIsZero <> 0 Then IsZeroOut = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Random seeds and floating-point policy
' -------------------------------------------------------------------------

Function CompNumRandomizeLiteralSeed(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer
    Dim As Integer SeedStart
    Dim As Integer SeedEnd
    Dim As Integer IsZero
    Dim As Integer HasLiteralSeed
    Dim As Integer SourceDeclarationState
    Dim As Integer FollowingPosition
    Dim As LongInt StartColumn
    Dim As LongInt SymbolId
    Dim As LongInt SymbolClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt SymbolDataTypeId
    Dim As LongInt SymbolSubTypeId
    Dim As CompNumIntegerValue IntegerSeed
    Dim As String WorkText
    Dim As String FollowingCharacter
    Dim As String TrimmedSourceLine

    WorkText = Trim(CodeUpper)
    If Len(WorkText) <= Len("RANDOMIZE") OrElse _
       Left(WorkText, Len("RANDOMIZE")) <> "RANDOMIZE" Then
        Return 0
    End If

    FollowingPosition = Len("RANDOMIZE") + 1
    FollowingCharacter = Mid(WorkText, FollowingPosition, 1)
    If FollowingCharacter <> " " AndAlso _
       FollowingCharacter <> Chr(ASCII_HORIZONTAL_TAB) AndAlso _
       FollowingCharacter <> "(" Then
        Return 0
    End If

    ' An explicit algorithm can ignore or transform the seed, including the
    ' cryptographic generator, so this subset only diagnoses the default one.
    If InStr(WorkText, ",") <> 0 Then Return 0

    SeedStart = FollowingPosition
    SeedEnd = Len(WorkText) + 1
    If CompNumParseIntegerValueLiteral(WorkText, SeedStart, SeedEnd, _
        IntegerSeed) <> 0 Then
        HasLiteralSeed = -1
    End If

    If HasLiteralSeed = 0 Then
        SeedStart = FollowingPosition
        SeedEnd = Len(WorkText) + 1
        If CompNumParseFloatingLiteral(WorkText, SeedStart, SeedEnd, _
            IsZero) <> 0 Then
            HasLiteralSeed = -1
        End If
    End If
    If HasLiteralSeed = 0 Then Return 0

    ' The token text alone cannot distinguish FBC's Randomize from a
    ' declaration that shadows it. Require the compiler's exact binding.
    TrimmedSourceLine = TrimCodeWhitespace(SourceLine)
    StartColumn = Len(SourceLine) - Len(TrimmedSourceLine)
    SymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, LineNumber, StartColumn, _
        StartColumn + Len("RANDOMIZE"))
    If SymbolId <= 0 OrElse _
       FblintSemanticSymbolCompilerAttributesForId(SymbolId, _
           SymbolClassId, SymbolAttributes, ProcedureAttributes, _
           SymbolDataTypeId, SymbolSubTypeId) = 0 OrElse _
       SymbolClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        Return 0
    End If

    SourceDeclarationState = _
        FblintSemanticSymbolRootDeclarationState(SymbolId)
    If SourceDeclarationState <> 0 Then Return 0

    Return -1
End Function

Function CompNumFloatingOperandAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef IsFloatingOut As Integer, ByRef IsZeroLiteralOut As Integer) _
    As Integer

    Dim As Integer OperandStart
    Dim As Integer OperandEnd
    Dim As Integer SourceTypeCode
    Dim As CompNumIntegerValue IntegerValue
    Dim As String OperandText

    IsFloatingOut = 0
    IsZeroLiteralOut = 0
    OperandStart = StartPosition
    OperandEnd = EndPosition
    CompNumTrimSourceRange SourceLine, OperandStart, OperandEnd
    CompNumStripOuterParens SourceLine, OperandStart, OperandEnd
    If OperandStart >= OperandEnd Then Return 0

    If CompNumParseIntegerValueLiteral(SourceLine, OperandStart, _
        OperandEnd, IntegerValue) <> 0 Then
        If IntegerValue.Magnitude = 0 Then IsZeroLiteralOut = -1
        Return -1
    End If

    If CompNumParseFloatingLiteral(SourceLine, OperandStart, _
        OperandEnd, IsZeroLiteralOut) <> 0 Then
        IsFloatingOut = -1
        Return -1
    End If

    OperandText = Mid(SourceLine, OperandStart, OperandEnd - OperandStart)
    If CompNumNarrowingSimpleIdentifier(OperandText) = 0 Then Return 0

    SourceTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, OperandText)
    If CompNumSemanticTypeIsInteger(SourceTypeCode) <> 0 Then Return -1
    If SourceTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
       SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE Then
        IsFloatingOut = -1
        Return -1
    End If

    Return 0
End Function

Function CompNumFindSingleFloatDivision(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByRef OperatorStartOut As Integer, _
    ByRef OperatorEndOut As Integer) As Integer

    Dim As Integer I
    Dim As Integer ParenthesisDepth
    Dim As Integer BlockCommentDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorSeen
    Dim As String Ch

    OperatorStartOut = 0
    OperatorEndOut = 0
    If StartPosition < 1 OrElse EndPosition > Len(SourceLine) + 1 OrElse _
       StartPosition >= EndPosition Then
        Return 0
    End If

    I = StartPosition
    Do While I < EndPosition
        Ch = Mid(SourceLine, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                I += 2
                Continue Do
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                If EscapedString = 0 AndAlso _
                   Mid(SourceLine, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                    I += 2
                    Continue Do
                End If
                InString = 0
                EscapedString = 0
            End If
        ElseIf BlockCommentDepth > 0 Then
            If Mid(SourceLine, I, 2) = "/'" Then
                BlockCommentDepth += 1
                I += 2
                Continue Do
            ElseIf Mid(SourceLine, I, 2) = "'/" Then
                BlockCommentDepth -= 1
                I += 2
                Continue Do
            End If
        ElseIf Mid(SourceLine, I, 2) = "/'" Then
            BlockCommentDepth = 1
            I += 2
            Continue Do
        ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            InString = -1
            If I > 1 AndAlso Mid(SourceLine, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
        ElseIf Ch = "'" Then
            Return 0
        ElseIf Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" Then
            If ParenthesisDepth = 0 Then Return 0
            ParenthesisDepth -= 1
        ElseIf Ch = "/" AndAlso ParenthesisDepth = 0 Then
            If OperatorSeen <> 0 Then Return 0
            OperatorSeen = -1
            OperatorStartOut = I
            OperatorEndOut = I + 1
        End If

        I += 1
    Loop

    If ParenthesisDepth <> 0 OrElse BlockCommentDepth <> 0 OrElse _
       InString <> 0 OrElse OperatorSeen = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumLiteralZeroAtRange(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer) _
    As Integer

    Dim As Integer IsZero
    Dim As CompNumIntegerValue IntegerValue

    If CompNumParseIntegerValueLiteral(SourceLine, StartPosition, _
        EndPosition, IntegerValue) <> 0 Then
        If IntegerValue.Magnitude = 0 Then Return -1
        Return 0
    End If

    If CompNumParseFloatingLiteral(SourceLine, StartPosition, _
        EndPosition, IsZero) = 0 Then
        Return 0
    End If

    Return IsZero
End Function

Function CompNumZeroDividedByZeroAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer SourceTypeCode
    Dim As Integer OperatorKind
    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClass, OperatorCode, SourceTypeCode, _
        SymbolId, DataTypeId, SubTypeId, OperatorKind) = 0 OrElse _
       (SourceTypeCode <> FBLINT_SEMANTIC_TYPE_SINGLE AndAlso _
        SourceTypeCode <> FBLINT_SEMANTIC_TYPE_DOUBLE) Then
        Return 0
    End If

    If NodeClass = FBLINT_SEMANTIC_NODE_CLASS_BOP Then
        If OperatorCode <> FBLINT_SEMANTIC_OPERATOR_DIV OrElse _
           OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
            Return 0
        End If
    ElseIf NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then
        Return 0
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd OrElse _
       CompNumFindSingleFloatDivision(SourceLine, ExpressionStart, _
           ExpressionEnd, OperatorStart, OperatorEnd) = 0 Then
        Return 0
    End If

    If CompNumLiteralZeroAtRange(SourceLine, ExpressionStart, _
           OperatorStart) = 0 OrElse _
       CompNumLiteralZeroAtRange(SourceLine, OperatorEnd, _
           ExpressionEnd) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumZeroDividedByZeroHit(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    If FblintSemanticAuthoritative <> 0 AndAlso FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then Return 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0
        If OperatorCode = FBLINT_SEMANTIC_OPERATOR_DIV AndAlso _
           (SourceTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
            SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE) AndAlso _
           CompNumZeroDividedByZeroAtRange(FilePath, LineNumber, _
               SourceLine, StartColumn, EndColumn) <> 0 Then
            Return -1
        End If
    Loop

    ' Literal division can be constant-folded before the compiler records BOP spans.
    Cursor = 0
    Do While FblintSemanticNextConstantExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn) <> 0
        If CompNumZeroDividedByZeroAtRange(FilePath, LineNumber, _
            SourceLine, StartColumn, EndColumn) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumFloatingEqualityAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As Integer ComparisonTypeCode
    Dim As Integer LeftIsFloating
    Dim As Integer RightIsFloating
    Dim As Integer LeftIsZeroLiteral
    Dim As Integer RightIsZeroLiteral
    Dim As LongInt AstComparisonOperator
    Dim As LongInt ActualComparisonOperator

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If ComparisonOperator <> FBLINT_SEMANTIC_OPERATOR_EQ AndAlso _
       ComparisonOperator <> FBLINT_SEMANTIC_OPERATOR_NE Then
        Return 0
    End If

    AstComparisonOperator = FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, StartColumn, EndColumn, ComparisonTypeCode)
    ' FreeBASIC comparison expressions produce integer truth values; the
    ' compiler's exact operator binding is the authoritative evidence here.
    If AstComparisonOperator <> ComparisonOperator Then Return 0

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator <> ComparisonOperator Then Return 0

    LeftStart = ComparisonStart
    LeftEnd = OperatorStart
    RightStart = OperatorEnd
    RightEnd = ComparisonEnd

    If CompNumFloatingOperandAtRange(FilePath, LineNumber, SourceLine, _
        LeftStart, LeftEnd, LeftIsFloating, LeftIsZeroLiteral) = 0 OrElse _
       CompNumFloatingOperandAtRange(FilePath, LineNumber, SourceLine, _
        RightStart, RightEnd, RightIsFloating, RightIsZeroLiteral) = 0 Then
        Return 0
    End If

    If LeftIsFloating = 0 AndAlso RightIsFloating = 0 Then Return 0
    If LeftIsZeroLiteral <> 0 OrElse RightIsZeroLiteral <> 0 Then Return 0

    Return -1
End Function

Function CompNumFoldedFloatLiteralEqualityAtRange( _
    ByRef SourceLine As String, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As Integer LeftIsZero
    Dim As Integer RightIsZero
    Dim As LongInt ActualComparisonOperator

    ' Re-check literals only inside the compiler's folded physical span.
    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator <> FBLINT_SEMANTIC_OPERATOR_EQ AndAlso _
       ActualComparisonOperator <> FBLINT_SEMANTIC_OPERATOR_NE Then
        Return 0
    End If

    LeftStart = ComparisonStart
    LeftEnd = OperatorStart
    RightStart = OperatorEnd
    RightEnd = ComparisonEnd
    If CompNumParseFloatingLiteral(SourceLine, LeftStart, LeftEnd, _
        LeftIsZero) = 0 OrElse _
       CompNumParseFloatingLiteral(SourceLine, RightStart, RightEnd, _
        RightIsZero) = 0 Then
        Return 0
    End If

    If LeftIsZero <> 0 OrElse RightIsZero <> 0 Then Return 0
    Return -1
End Function

Function CompNumFloatingEquality(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt ComparisonOperator
    Dim As String ProcedureName

    If FblintCompilerIsAuthoritative() = 0 Then
        If CompBoolIfLine(CodeUpper) = 0 Then Return 0
        If CompExactEqualityTermUsesFloatLiteral(CodeUpper) Then Return -1
        Return 0
    End If

    If LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If InStr(UCase(ProcedureName), "EQ") <> 0 Then Return 0

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        ComparisonOperator) <> 0
        If CompNumFloatingEqualityAtRange(FilePath, LineNumber, _
            SourceLine, StartColumn, EndColumn, ComparisonOperator) <> 0 Then
            Return -1
        End If
    Loop

    Cursor = 0
    Do While FblintSemanticNextConstantExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn) <> 0
        If CompNumFoldedFloatLiteralEqualityAtRange( _
            SourceLine, StartColumn, EndColumn) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumFloatingExpressionAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer) _
    As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer SourceTypeCode
    Dim As Integer OperatorKind
    Dim As Integer IsFloating
    Dim As Integer IsZeroLiteral

    If StartPosition < 1 OrElse EndPosition > Len(SourceLine) + 1 OrElse _
       StartPosition >= EndPosition Then
        Return 0
    End If

    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    If FblintSemanticExpressionInfoAtRange( _
        FilePath, LineNumber, StartPosition - 1, EndPosition - 1, _
        NodeClass, OperatorCode, SourceTypeCode, SymbolId, _
        DataTypeId, SubTypeId, OperatorKind) <> 0 Then
        If SourceTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
           SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE Then
            Return -1
        End If
        Return 0
    End If

    If CompNumFloatingOperandAtRange(FilePath, LineNumber, SourceLine, _
        StartPosition, EndPosition, IsFloating, IsZeroLiteral) = 0 Then
        Return 0
    End If

    Return IsFloating
End Function

Function CompNumFloatingComparisonAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer ComparisonTypeCode
    Dim As Integer OperatorKind
    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt ActualComparisonOperator

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If ComparisonOperator < FBLINT_SEMANTIC_OPERATOR_EQ OrElse _
       ComparisonOperator > FBLINT_SEMANTIC_OPERATOR_LE Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange( _
        FilePath, LineNumber, StartColumn, EndColumn, NodeClass, _
        OperatorCode, ComparisonTypeCode, SymbolId, DataTypeId, _
        SubTypeId, OperatorKind) = 0 OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       OperatorCode <> ComparisonOperator OrElse _
       OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
        Return 0
    End If

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator <> ComparisonOperator Then Return 0

    If CompNumFloatingExpressionAtRange(FilePath, LineNumber, SourceLine, _
        ComparisonStart, OperatorStart) <> 0 OrElse _
       CompNumFloatingExpressionAtRange(FilePath, LineNumber, SourceLine, _
        OperatorEnd, ComparisonEnd) <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function CompNumFloatArithmetic(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextFloatingArithmeticExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        OperatorCode) <> 0
        If StartColumn >= 0 AndAlso EndColumn > StartColumn AndAlso _
           EndColumn <= Len(SourceLine) Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumIntegerValueFitsType(ByRef Value As CompNumIntegerValue, _
    ByRef Operand As CompNumIntegerOperand) As Integer

    If CompNumIntegerValueCompare(Value, Operand.TypeMinimum) < 0 OrElse _
       CompNumIntegerValueCompare(Value, Operand.TypeMaximum) > 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumBuildIntegerOperand(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal EndPosition As Integer, _
    ByVal TargetIntegerWidth As Integer, _
    ByRef OperandOut As CompNumIntegerOperand) As Integer

    Dim As Integer OperandStart
    Dim As Integer OperandEnd
    Dim As Integer SourceTypeCode
    Dim As String OperandText
    Dim As CompNumIntegerValue LiteralValue

    OperandStart = StartPosition
    OperandEnd = EndPosition
    CompNumTrimSourceRange SourceLine, OperandStart, OperandEnd
    CompNumStripOuterParens SourceLine, OperandStart, OperandEnd
    If OperandStart >= OperandEnd Then Return 0

    If CompNumParseIntegerValueLiteral(SourceLine, OperandStart, _
        OperandEnd, LiteralValue) <> 0 Then
        OperandOut.SourceTypeCode = 0
        OperandOut.IsUnsigned = 0
        OperandOut.IsBoolean = 0
        OperandOut.IsConstant = -1
        OperandOut.TypeMinimum.Magnitude = 0
        OperandOut.TypeMinimum.IsNegative = 0
        OperandOut.TypeMaximum.Magnitude = 0
        OperandOut.TypeMaximum.IsNegative = 0
        OperandOut.ConstantValue = LiteralValue
        Return -1
    End If

    OperandText = Mid(SourceLine, OperandStart, OperandEnd - OperandStart)
    If CompNumNarrowingSimpleIdentifier(OperandText) = 0 Then Return 0

    SourceTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, OperandText)
    If SourceTypeCode = 0 OrElse _
       CompNumIntegerTypeRange(SourceTypeCode, TargetIntegerWidth, _
            OperandOut) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumMagicValueAtComparison(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt, _
    ByVal TargetIntegerWidth As Integer, _
    ByRef LiteralColumnOut As Integer) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As Integer LeftLiteralStart
    Dim As Integer LeftLiteralEnd
    Dim As Integer RightLiteralStart
    Dim As Integer RightLiteralEnd
    Dim As LongInt NodeClass
    Dim As LongInt AstOperator
    Dim As LongInt ActualComparisonOperator
    Dim As LongInt SymbolId
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer SourceTypeCode
    Dim As Integer OperatorKind
    Dim As CompNumIntegerOperand LeftOperand
    Dim As CompNumIntegerOperand RightOperand
    Dim As CompNumIntegerValue LeftLiteral
    Dim As CompNumIntegerValue RightLiteral

    LiteralColumnOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
       StartColumn, EndColumn, NodeClass, AstOperator, SourceTypeCode, _
        SymbolId, DataTypeId, SubTypeId, OperatorKind) = 0 OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       OperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       AstOperator <> ComparisonOperator Then
        Return 0
    End If

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator = 0 Then
        Return 0
    End If

    LeftStart = ComparisonStart
    LeftEnd = OperatorStart
    RightStart = OperatorEnd
    RightEnd = ComparisonEnd
    CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
    CompNumTrimSourceRange SourceLine, RightStart, RightEnd
    If LeftStart >= LeftEnd OrElse RightStart >= RightEnd Then Return 0

    If CompNumBuildIntegerOperand(FilePath, LineNumber, SourceLine, _
        LeftStart, LeftEnd, TargetIntegerWidth, LeftOperand) = 0 OrElse _
       CompNumBuildIntegerOperand(FilePath, LineNumber, SourceLine, _
        RightStart, RightEnd, TargetIntegerWidth, RightOperand) = 0 Then
        Return 0
    End If

    If AstOperator <> ActualComparisonOperator Then
        If AstOperator <> _
               CompNumReverseComparisonOperator(ActualComparisonOperator) OrElse _
           LeftOperand.IsConstant = 0 OrElse _
           RightOperand.IsConstant <> 0 Then
            Return 0
        End If
    End If

    If LeftOperand.IsConstant <> 0 AndAlso _
       RightOperand.IsConstant = 0 Then
        If LeftOperand.ConstantValue.Magnitude <= 4 Then Return 0
        LeftLiteralStart = LeftStart
        LeftLiteralEnd = LeftEnd
        If CompNumParseIntegerValueLiteral(SourceLine, _
            LeftLiteralStart, LeftLiteralEnd, LeftLiteral) = 0 Then
            Return 0
        End If
        LiteralColumnOut = LeftLiteralStart
        Return -1
    End If

    If RightOperand.IsConstant <> 0 AndAlso _
       LeftOperand.IsConstant = 0 Then
        If RightOperand.ConstantValue.Magnitude <= 4 Then Return 0
        RightLiteralStart = RightStart
        RightLiteralEnd = RightEnd
        If CompNumParseIntegerValueLiteral(SourceLine, _
            RightLiteralStart, RightLiteralEnd, RightLiteral) = 0 Then
            Return 0
        End If
        LiteralColumnOut = RightLiteralStart
        Return -1
    End If

    Return 0
End Function

Function CompNumIntegerValueAtOrBeyondTypeBoundary( _
    ByRef Value As CompNumIntegerValue, _
    ByRef Operand As CompNumIntegerOperand) As Integer

    If CompNumIntegerValueCompare(Value, Operand.TypeMinimum) <= 0 OrElse _
       CompNumIntegerValueCompare(Value, Operand.TypeMaximum) >= 0 Then
        Return -1
    End If

    Return 0
End Function

Function CompNumIntegerComparisonDomainsCompatible( _
    ByRef LeftOperand As CompNumIntegerOperand, _
    ByRef RightOperand As CompNumIntegerOperand) As Integer

    Dim As CompNumIntegerOperand VariableOperand
    Dim As CompNumIntegerOperand ConstantOperand

    If LeftOperand.IsConstant <> 0 Then
        If RightOperand.IsConstant <> 0 Then Return 0
        VariableOperand = RightOperand
        ConstantOperand = LeftOperand
    Else
        If RightOperand.IsConstant = 0 Then Return 0
        VariableOperand = LeftOperand
        ConstantOperand = RightOperand
    End If

    If VariableOperand.IsBoolean <> 0 Then
        If ConstantOperand.ConstantValue.Magnitude <= 1 Then Return -1
        Return 0
    End If

    Return CompNumIntegerValueFitsType( _
        ConstantOperand.ConstantValue, VariableOperand)
End Function

Function CompNumIntegerComparisonHasExtremeOperand( _
    ByRef LeftOperand As CompNumIntegerOperand, _
    ByRef RightOperand As CompNumIntegerOperand) As Integer

    If LeftOperand.IsConstant <> 0 Then
        If RightOperand.IsConstant = 0 Then
            Return CompNumIntegerValueAtOrBeyondTypeBoundary( _
                LeftOperand.ConstantValue, RightOperand)
        End If
    End If

    If RightOperand.IsConstant <> 0 Then
        If LeftOperand.IsConstant = 0 Then
            Return CompNumIntegerValueAtOrBeyondTypeBoundary( _
                RightOperand.ConstantValue, LeftOperand)
        End If
    End If

    Return 0
End Function

Function CompNumIntegerComparisonAlwaysConstant( _
    ByRef LeftOperand As CompNumIntegerOperand, _
    ByRef RightOperand As CompNumIntegerOperand, _
    ByVal ComparisonOperator As LongInt) As Integer

    Dim As CompNumIntegerValue LeftMinimum
    Dim As CompNumIntegerValue LeftMaximum
    Dim As CompNumIntegerValue RightMinimum
    Dim As CompNumIntegerValue RightMaximum
    Dim As Integer MinimumComparison
    Dim As Integer MaximumComparison

    LeftMinimum = LeftOperand.TypeMinimum
    LeftMaximum = LeftOperand.TypeMaximum
    RightMinimum = RightOperand.TypeMinimum
    RightMaximum = RightOperand.TypeMaximum

    If LeftOperand.IsConstant <> 0 Then
        LeftMinimum = LeftOperand.ConstantValue
        LeftMaximum = LeftOperand.ConstantValue
    End If
    If RightOperand.IsConstant <> 0 Then
        RightMinimum = RightOperand.ConstantValue
        RightMaximum = RightOperand.ConstantValue
    End If

    Select Case ComparisonOperator
    Case FBLINT_SEMANTIC_OPERATOR_EQ, FBLINT_SEMANTIC_OPERATOR_NE
        If CompNumIntegerValueCompare(LeftMaximum, RightMinimum) < 0 OrElse _
           CompNumIntegerValueCompare(RightMaximum, LeftMinimum) < 0 Then
            Return -1
        End If
        If LeftOperand.IsConstant <> 0 AndAlso _
           RightOperand.IsConstant <> 0 AndAlso _
           CompNumIntegerValueCompare(LeftMinimum, RightMinimum) = 0 Then
            Return -1
        End If

    Case FBLINT_SEMANTIC_OPERATOR_LT
        MinimumComparison = CompNumIntegerValueCompare( _
            LeftMaximum, RightMinimum)
        If MinimumComparison < 0 Then Return -1
        MaximumComparison = CompNumIntegerValueCompare( _
            LeftMinimum, RightMaximum)
        If MaximumComparison >= 0 Then Return -1

    Case FBLINT_SEMANTIC_OPERATOR_LE
        MinimumComparison = CompNumIntegerValueCompare( _
            LeftMaximum, RightMinimum)
        If MinimumComparison <= 0 Then Return -1
        MaximumComparison = CompNumIntegerValueCompare( _
            LeftMinimum, RightMaximum)
        If MaximumComparison > 0 Then Return -1

    Case FBLINT_SEMANTIC_OPERATOR_GT
        MinimumComparison = CompNumIntegerValueCompare( _
            LeftMinimum, RightMaximum)
        If MinimumComparison > 0 Then Return -1
        MaximumComparison = CompNumIntegerValueCompare( _
            LeftMaximum, RightMinimum)
        If MaximumComparison <= 0 Then Return -1

    Case FBLINT_SEMANTIC_OPERATOR_GE
        MinimumComparison = CompNumIntegerValueCompare( _
            LeftMinimum, RightMaximum)
        If MinimumComparison >= 0 Then Return -1
        MaximumComparison = CompNumIntegerValueCompare( _
            LeftMaximum, RightMinimum)
        If MaximumComparison < 0 Then Return -1
    End Select

    Return 0
End Function

Function CompNumReverseComparisonOperator( _
    ByVal ComparisonOperator As LongInt) As LongInt

    Select Case ComparisonOperator
    Case FBLINT_SEMANTIC_OPERATOR_EQ
        Return FBLINT_SEMANTIC_OPERATOR_EQ
    Case FBLINT_SEMANTIC_OPERATOR_NE
        Return FBLINT_SEMANTIC_OPERATOR_NE
    Case FBLINT_SEMANTIC_OPERATOR_LT
        Return FBLINT_SEMANTIC_OPERATOR_GT
    Case FBLINT_SEMANTIC_OPERATOR_LE
        Return FBLINT_SEMANTIC_OPERATOR_GE
    Case FBLINT_SEMANTIC_OPERATOR_GT
        Return FBLINT_SEMANTIC_OPERATOR_LT
    Case FBLINT_SEMANTIC_OPERATOR_GE
        Return FBLINT_SEMANTIC_OPERATOR_LE
    End Select

    Return 0
End Function


























Function CompStylePrecedenceOperatorFamily( _
    ByVal OperatorCode As LongInt) As Integer

    Select Case OperatorCode
    Case FBLINT_SEMANTIC_OPERATOR_ADD, FBLINT_SEMANTIC_OPERATOR_SUB, _
         FBLINT_SEMANTIC_OPERATOR_MUL, FBLINT_SEMANTIC_OPERATOR_DIV, _
         FBLINT_SEMANTIC_OPERATOR_INTDIV, FBLINT_SEMANTIC_OPERATOR_MOD, _
         FBLINT_SEMANTIC_OPERATOR_POW
        Return 1
    Case FBLINT_SEMANTIC_OPERATOR_SHL, FBLINT_SEMANTIC_OPERATOR_SHR
        Return 2
    Case FBLINT_SEMANTIC_OPERATOR_AND, FBLINT_SEMANTIC_OPERATOR_OR, _
         FBLINT_SEMANTIC_OPERATOR_XOR, FBLINT_SEMANTIC_OPERATOR_EQV, _
         FBLINT_SEMANTIC_OPERATOR_IMP
        Return 3
    End Select

    Return 0
End Function

Function CompStylePrecedenceIsExponentSign( _
    ByRef SourceLine As String, ByVal Position As Integer, _
    ByVal ExpressionEnd As Integer) As Integer

    Dim As String BeforeMarker
    Dim As String Marker
    Dim As String FollowingCharacter

    If Position <= 2 OrElse Position + 1 >= ExpressionEnd Then Return 0

    BeforeMarker = Chr(Asc(SourceLine, Position - 2))
    Marker = UCase(Chr(Asc(SourceLine, Position - 1)))
    FollowingCharacter = Chr(Asc(SourceLine, Position + 1))

    If (Marker = "E" OrElse Marker = "D") AndAlso _
       BeforeMarker >= "0" AndAlso BeforeMarker <= "9" AndAlso _
       FollowingCharacter >= "0" AndAlso FollowingCharacter <= "9" Then
        Return -1
    End If

    Return 0
End Function

Function CompStylePrecedenceConsumeExponentSign( _
    ByRef SourceLine As String, ByVal ExpressionEnd As Integer, _
    ByRef ScanPosition As Integer, _
    ByRef PreviousCanEndExpression As Integer) As Integer

    Dim As String * 1 CharacterText

    If CompStylePrecedenceIsExponentSign( _
       SourceLine, ScanPosition, ExpressionEnd) = 0 Then
        Return 0
    End If

    ScanPosition += 1
    Do While ScanPosition < ExpressionEnd
        CharacterText = Chr(Asc(SourceLine, ScanPosition))
        If CharacterText < "0" OrElse CharacterText > "9" Then Exit Do
        ScanPosition += 1
    Loop
    PreviousCanEndExpression = -1
    Return -1
End Function

Function CompStylePrecedenceRecordOperator( _
    ByVal OperatorCode As LongInt, ByVal StartColumn As Integer, _
    ByVal EndColumn As Integer, ByVal ParenthesisDepth As Integer, _
    ByVal BracketDepth As Integer, ByVal BraceDepth As Integer, _
    ByVal OperatorCapacity As Integer, _
    OperatorStartPositions() As Integer, _
    OperatorEndPositions() As Integer, OperatorCodes() As LongInt, _
    ByRef OperatorCountOut As Integer, _
    ByRef HasArithmeticOut As Integer, ByRef HasShiftOut As Integer, _
    ByRef HasBitwiseOut As Integer) As Integer

    Dim As Integer OperatorFamily

    If ParenthesisDepth <> 0 OrElse BracketDepth <> 0 OrElse _
       BraceDepth <> 0 Then
        Return -1
    End If

    If OperatorCapacity <= 0 OrElse OperatorCountOut < 0 OrElse _
       OperatorCountOut >= OperatorCapacity Then
        Return 0
    End If

    OperatorFamily = CompStylePrecedenceOperatorFamily(OperatorCode)
    If OperatorFamily = 0 Then Return 0

    OperatorStartPositions(OperatorCountOut) = StartColumn
    OperatorEndPositions(OperatorCountOut) = EndColumn
    OperatorCodes(OperatorCountOut) = OperatorCode
    OperatorCountOut += 1

    Select Case OperatorFamily
    Case 1: HasArithmeticOut = -1
    Case 2: HasShiftOut = -1
    Case 3: HasBitwiseOut = -1
    End Select

    Return -1
End Function

Function CompStylePrecedenceConsumeIdentifier( _
    ByRef SourceLine As String, ByVal ExpressionEnd As Integer, _
    ByRef ScanPosition As Integer, ByVal ParenthesisDepth As Integer, _
    ByVal BracketDepth As Integer, ByVal BraceDepth As Integer, _
    ByVal OperatorCapacity As Integer, _
    OperatorStartPositions() As Integer, _
    OperatorEndPositions() As Integer, OperatorCodes() As LongInt, _
    ByRef OperatorCountOut As Integer, _
    ByRef HasArithmeticOut As Integer, ByRef HasShiftOut As Integer, _
    ByRef HasBitwiseOut As Integer, _
    ByRef PreviousCanEndExpression As Integer) As Integer

    Dim As Integer TokenStart
    Dim As Integer TokenLength
    Dim As LongInt OperatorCode
    Dim As String * 1 CharacterText
    Dim As String TokenText

    TokenStart = ScanPosition
    TokenLength = 0
    TokenText = ""

    Do While ScanPosition < ExpressionEnd
        CharacterText = Chr(Asc(SourceLine, ScanPosition))
        If ParserIsIdentChar(CharacterText) = 0 Then Exit Do

        TokenLength += 1
        If TokenLength <= 8 Then
            TokenText += UCase(CharacterText)
        Else
            TokenText = "#"
        End If
        ScanPosition += 1
    Loop

    OperatorCode = 0
    Select Case TokenText
    Case "SHL": OperatorCode = FBLINT_SEMANTIC_OPERATOR_SHL
    Case "SHR": OperatorCode = FBLINT_SEMANTIC_OPERATOR_SHR
    Case "AND": OperatorCode = FBLINT_SEMANTIC_OPERATOR_AND
    Case "OR": OperatorCode = FBLINT_SEMANTIC_OPERATOR_OR
    Case "XOR": OperatorCode = FBLINT_SEMANTIC_OPERATOR_XOR
    Case "EQV": OperatorCode = FBLINT_SEMANTIC_OPERATOR_EQV
    Case "IMP": OperatorCode = FBLINT_SEMANTIC_OPERATOR_IMP
    Case "MOD": OperatorCode = FBLINT_SEMANTIC_OPERATOR_MOD
    Case "ANDALSO", "ORELSE", "IS"
        If ParenthesisDepth = 0 AndAlso BracketDepth = 0 AndAlso _
           BraceDepth = 0 Then
            Return 0
        End If
    Case "NOT"
        PreviousCanEndExpression = 0
    End Select

    If OperatorCode <> 0 Then
        If PreviousCanEndExpression = 0 Then Return 0
        If CompStylePrecedenceRecordOperator(OperatorCode, TokenStart, _
           ScanPosition, ParenthesisDepth, BracketDepth, BraceDepth, _
           OperatorCapacity, OperatorStartPositions(), _
           OperatorEndPositions(), OperatorCodes(), OperatorCountOut, _
           HasArithmeticOut, HasShiftOut, HasBitwiseOut) = 0 Then
            Return 0
        End If
        PreviousCanEndExpression = 0
    ElseIf TokenText <> "NOT" Then
        PreviousCanEndExpression = -1
    End If

    Return -1
End Function

Function CompStylePrecedenceConsumeStringCharacter( _
    ByRef SourceLine As String, ByVal ExpressionEnd As Integer, _
    ByRef ScanPosition As Integer, ByRef InString As Integer, _
    ByRef EscapedString As Integer, _
    ByRef PreviousCanEndExpression As Integer) As Integer

    Dim As String * 1 CharacterText

    CharacterText = Chr(Asc(SourceLine, ScanPosition))
    If EscapedString <> 0 AndAlso CharacterText = "\" Then
        ScanPosition += 2
        Return -1
    ElseIf CharacterText = Chr(ASCII_DOUBLE_QUOTE) Then
        If EscapedString = 0 AndAlso _
           ScanPosition + 1 < ExpressionEnd AndAlso _
           Asc(SourceLine, ScanPosition + 1) = ASCII_DOUBLE_QUOTE Then
            ScanPosition += 2
            Return -1
        End If
        InString = 0
        EscapedString = 0
        PreviousCanEndExpression = -1
    End If

    ScanPosition += 1
    Return -1
End Function

Sub CompStylePrecedenceStartString( _
    ByRef SourceLine As String, ByVal ScanPosition As Integer, _
    ByRef InString As Integer, ByRef EscapedString As Integer, _
    ByRef PreviousCanEndExpression As Integer)

    InString = -1
    EscapedString = 0
    If ScanPosition > 1 AndAlso _
       Asc(SourceLine, ScanPosition - 1) = Asc("!") Then
        EscapedString = -1
    End If
    PreviousCanEndExpression = 0
End Sub

Function CompStylePrecedenceConsumeNumber( _
    ByRef SourceLine As String, ByVal ExpressionEnd As Integer, _
    ByRef ScanPosition As Integer, _
    ByRef PreviousCanEndExpression As Integer) As Integer

    Dim As String * 1 CharacterText

    ScanPosition += 1
    Do While ScanPosition < ExpressionEnd
        CharacterText = Chr(Asc(SourceLine, ScanPosition))
        If ParserIsIdentChar(CharacterText) = 0 AndAlso _
           CharacterText <> "." Then
            Exit Do
        End If
        ScanPosition += 1
    Loop
    PreviousCanEndExpression = -1
    Return -1
End Function

Function CompStyleCollectPrecedenceOperators( _
    ByRef SourceLine As String, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt, ByVal OperatorCapacity As Integer, _
    OperatorStartPositions() As Integer, _
    OperatorEndPositions() As Integer, OperatorCodes() As LongInt, _
    ByRef OperatorCountOut As Integer, _
    ByRef HasArithmeticOut As Integer, ByRef HasShiftOut As Integer, _
    ByRef HasBitwiseOut As Integer) As Integer

    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer ScanPosition
    Dim As Integer ParenthesisDepth
    Dim As Integer BracketDepth
    Dim As Integer BraceDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer PreviousCanEndExpression
    Dim As Integer OperatorCode
    Dim As String * 1 CharacterText

    OperatorCountOut = 0
    HasArithmeticOut = 0
    HasShiftOut = 0
    HasBitwiseOut = 0

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) OrElse Len(SourceLine) > 65536 Then
        Return 0
    End If

    ExpressionStart = CInt(StartColumn) + 1
    ExpressionEnd = CInt(EndColumn) + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd Then Return 0

    ScanPosition = ExpressionStart
    Do While ScanPosition < ExpressionEnd
        CharacterText = Chr(Asc(SourceLine, ScanPosition))

        If InString <> 0 Then
            If CompStylePrecedenceConsumeStringCharacter( _
               SourceLine, ExpressionEnd, ScanPosition, InString, _
               EscapedString, PreviousCanEndExpression) = 0 Then
                Return 0
            End If
            Continue Do
        End If

        If CharacterText = Chr(ASCII_DOUBLE_QUOTE) Then
            CompStylePrecedenceStartString SourceLine, ScanPosition, _
                InString, EscapedString, PreviousCanEndExpression
            ScanPosition += 1
            Continue Do
        End If

        Select Case CharacterText
        Case "(": ParenthesisDepth += 1
        Case ")"
            ParenthesisDepth -= 1
            If ParenthesisDepth < 0 Then Return 0
            PreviousCanEndExpression = -1
            ScanPosition += 1
            Continue Do
        Case "[": BracketDepth += 1
        Case "]"
            BracketDepth -= 1
            If BracketDepth < 0 Then Return 0
            PreviousCanEndExpression = -1
            ScanPosition += 1
            Continue Do
        Case "{": BraceDepth += 1
        Case "}"
            BraceDepth -= 1
            If BraceDepth < 0 Then Return 0
            PreviousCanEndExpression = -1
            ScanPosition += 1
            Continue Do
        Case "'"
            Return 0
        End Select

        If ParserIsIdentStart(CharacterText) <> 0 Then
            If CompStylePrecedenceConsumeIdentifier(SourceLine, _
               ExpressionEnd, ScanPosition, ParenthesisDepth, _
               BracketDepth, BraceDepth, OperatorCapacity, _
               OperatorStartPositions(), OperatorEndPositions(), _
               OperatorCodes(), OperatorCountOut, HasArithmeticOut, _
               HasShiftOut, HasBitwiseOut, PreviousCanEndExpression) = 0 Then
                Return 0
            End If
            Continue Do
        End If

        If CharacterText >= "0" AndAlso CharacterText <= "9" Then
            If CompStylePrecedenceConsumeNumber(SourceLine, _
               ExpressionEnd, ScanPosition, PreviousCanEndExpression) = 0 Then
                Return 0
            End If
            Continue Do
        End If

        If CharacterText = " " OrElse _
           CharacterText = Chr(ASCII_HORIZONTAL_TAB) Then
            ScanPosition += 1
            Continue Do
        End If

        If ParenthesisDepth = 0 AndAlso BracketDepth = 0 AndAlso _
           BraceDepth = 0 Then
            If CharacterText = "=" OrElse CharacterText = "<" OrElse _
               CharacterText = ">" OrElse CharacterText = "," OrElse _
               CharacterText = ":" Then
                Return 0
            End If
        End If

        OperatorCode = 0
        Select Case CharacterText
        Case "+"
            If CompStylePrecedenceConsumeExponentSign(SourceLine, _
               ExpressionEnd, ScanPosition, PreviousCanEndExpression) <> 0 Then _
                Continue Do
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_ADD
        Case "-"
            If CompStylePrecedenceConsumeExponentSign(SourceLine, _
               ExpressionEnd, ScanPosition, PreviousCanEndExpression) <> 0 Then _
                Continue Do
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_SUB
        Case "*"
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_MUL
        Case "/"
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_DIV
        Case "\"
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_INTDIV
        Case "^"
            If PreviousCanEndExpression <> 0 Then _
                OperatorCode = FBLINT_SEMANTIC_OPERATOR_POW
        End Select

        If OperatorCode <> 0 AndAlso _
           CompStylePrecedenceRecordOperator(OperatorCode, ScanPosition, _
               ScanPosition + 1, ParenthesisDepth, BracketDepth, _
               BraceDepth, OperatorCapacity, OperatorStartPositions(), _
               OperatorEndPositions(), OperatorCodes(), OperatorCountOut, _
               HasArithmeticOut, HasShiftOut, HasBitwiseOut) = 0 Then
                Return 0
        End If

        PreviousCanEndExpression = 0
        ScanPosition += 1
    Loop

    If InString <> 0 OrElse ParenthesisDepth <> 0 OrElse _
       BracketDepth <> 0 OrElse BraceDepth <> 0 Then
        Return 0
    End If

    Return -1
End Function

' -------------------------------------------------------------------------
' Operator precedence and expression style
' -------------------------------------------------------------------------

Function CompStylePrecedenceTokenHasBuiltinSpan( _
    ByVal TokenStartPosition As Integer, _
    ByVal TokenEndPosition As Integer, ByVal ExpectedOperator As LongInt, _
    ByVal ExpressionStartColumn As LongInt, _
    ByVal ExpressionEndColumn As LongInt, _
    ByVal BinarySpanCount As Integer, _
    SpanStartColumns() As LongInt, SpanEndColumns() As LongInt, _
    SpanOperatorCodes() As LongInt, SpanSourceTypeCodes() As Integer, _
    SpanOperatorKinds() As Integer) As Integer

    Dim As Integer I
    Dim As Integer BestSpanIndex
    Dim As Integer AmbiguousSpan
    Dim As LongInt TokenStartColumn
    Dim As LongInt TokenEndColumn
    Dim As LongInt SpanLength
    Dim As LongInt BestSpanLength

    BestSpanIndex = -1
    BestSpanLength = 2147483647
    TokenStartColumn = TokenStartPosition - 1
    TokenEndColumn = TokenEndPosition - 1

    For I = 0 To BinarySpanCount - 1
        If SpanOperatorCodes(I) <> ExpectedOperator OrElse _
           SpanStartColumns(I) < ExpressionStartColumn OrElse _
           SpanEndColumns(I) > ExpressionEndColumn OrElse _
           SpanStartColumns(I) > TokenStartColumn OrElse _
           SpanEndColumns(I) < TokenEndColumn Then
            Continue For
        End If

        SpanLength = SpanEndColumns(I) - SpanStartColumns(I)
        If SpanLength < BestSpanLength Then
            BestSpanIndex = I
            BestSpanLength = SpanLength
            AmbiguousSpan = 0
        ElseIf SpanLength = BestSpanLength AndAlso _
               (SpanSourceTypeCodes(I) <> _
                    SpanSourceTypeCodes(BestSpanIndex) OrElse _
                SpanOperatorKinds(I) <> _
                    SpanOperatorKinds(BestSpanIndex)) Then
            AmbiguousSpan = -1
        End If
    Next I

    If BestSpanIndex < 0 OrElse AmbiguousSpan <> 0 OrElse _
       SpanOperatorKinds(BestSpanIndex) <> _
           FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       CompNumSemanticTypeIsInteger( _
           SpanSourceTypeCodes(BestSpanIndex)) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompStyleMixedOperatorPrecedenceAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal SpanIndex As Integer, _
    ByVal BinarySpanCount As Integer, _
    SpanStartColumns() As LongInt, SpanEndColumns() As LongInt, _
    SpanOperatorCodes() As LongInt, SpanSourceTypeCodes() As Integer, _
    SpanOperatorKinds() As Integer) As Integer

    Dim As Integer OperatorCount
    Dim As Integer HasArithmetic
    Dim As Integer HasShift
    Dim As Integer HasBitwise
    Dim As Integer I
    Dim As LongInt RootNodeClass
    Dim As Integer RootSourceTypeCode
    Dim As Integer RootOperatorKind
    Dim As LongInt RootOperatorCode
    Dim As LongInt RootSymbolId
    Dim As LongInt RootDataTypeId
    Dim As LongInt RootSubTypeId
    Dim As Integer OperatorStartPositions( _
        0 To FBLINT_STYLE_PRECEDENCE_OPERATOR_CAPACITY - 1)
    Dim As Integer OperatorEndPositions( _
        0 To FBLINT_STYLE_PRECEDENCE_OPERATOR_CAPACITY - 1)
    Dim As LongInt OperatorCodes( _
        0 To FBLINT_STYLE_PRECEDENCE_OPERATOR_CAPACITY - 1)
    Dim As Integer RootOperatorSeen

    If SpanIndex < 0 OrElse SpanIndex >= BinarySpanCount Then Return 0

    If FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
       SpanStartColumns(SpanIndex), SpanEndColumns(SpanIndex), _
       RootNodeClass, RootOperatorCode, RootSourceTypeCode, _
       RootSymbolId, RootDataTypeId, RootSubTypeId, _
       RootOperatorKind) = 0 OrElse _
       RootNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       RootOperatorCode <> SpanOperatorCodes(SpanIndex) OrElse _
       RootOperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       CompNumSemanticTypeIsInteger(RootSourceTypeCode) = 0 Then
        Return 0
    End If

    If CompStyleCollectPrecedenceOperators(SourceLine, _
        SpanStartColumns(SpanIndex), SpanEndColumns(SpanIndex), _
        FBLINT_STYLE_PRECEDENCE_OPERATOR_CAPACITY, _
        OperatorStartPositions(), OperatorEndPositions(), OperatorCodes(), _
       OperatorCount, HasArithmetic, HasShift, HasBitwise) = 0 OrElse _
       OperatorCount < 2 Then
        Return 0
    End If

    If Not ((HasArithmetic <> 0 AndAlso _
             (HasShift <> 0 OrElse HasBitwise <> 0)) OrElse _
            (HasShift <> 0 AndAlso HasBitwise <> 0)) Then
        Return 0
    End If

    For I = 0 To OperatorCount - 1
        If OperatorCodes(I) = RootOperatorCode Then _
            RootOperatorSeen = -1

        If CompStylePrecedenceTokenHasBuiltinSpan( _
           OperatorStartPositions(I), OperatorEndPositions(I), _
           OperatorCodes(I), SpanStartColumns(SpanIndex), _
           SpanEndColumns(SpanIndex), BinarySpanCount, _
           SpanStartColumns(), SpanEndColumns(), SpanOperatorCodes(), _
           SpanSourceTypeCodes(), SpanOperatorKinds()) = 0 Then
            Return 0
        End If
    Next I

    If RootOperatorSeen = 0 Then Return 0
    Return -1
End Function

Function CompStyleMixedOperatorPrecedence(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As Integer BinarySpanCount
    Dim As Integer SourceTypeCode
    Dim As Integer OperatorKind
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode
    Dim As LongInt SpanStartColumns(0 To 255)
    Dim As LongInt SpanEndColumns(0 To 255)
    Dim As LongInt SpanOperatorCodes(0 To 255)
    Dim As Integer SpanSourceTypeCodes(0 To 255)
    Dim As Integer SpanOperatorKinds(0 To 255)

    If (SelectedRuleCount = 0 AndAlso Options.Profile <> "style") OrElse _
       RuleIsEnabled("FBL-STYLE-006", "style") = 0 OrElse _
       FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticPrecedenceExpressionFactsComplete = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Len(SourceLine) > 65536 OrElse ParserLineContinues(SourceLine) OrElse _
       InStr(SourceLine, "/'") <> 0 OrElse _
       InStr(SourceLine, "'/") <> 0 Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(SourceLine, I) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextPrecedenceBinaryExpression( _
       FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
       OperatorCode, SourceTypeCode, OperatorKind) <> 0
        If BinarySpanCount >= UBound(SpanStartColumns) + 1 Then Return 0

        SpanStartColumns(BinarySpanCount) = StartColumn
        SpanEndColumns(BinarySpanCount) = EndColumn
        SpanOperatorCodes(BinarySpanCount) = OperatorCode
        SpanSourceTypeCodes(BinarySpanCount) = SourceTypeCode
        SpanOperatorKinds(BinarySpanCount) = OperatorKind

        BinarySpanCount += 1
    Loop

    For I = 0 To BinarySpanCount - 1
        If CompStylePrecedenceOperatorFamily( _
           SpanOperatorCodes(I)) = 0 Then
            Continue For
        End If

        If CompStyleMixedOperatorPrecedenceAtRange( _
           FilePath, LineNumber, SourceLine, I, BinarySpanCount, _
           SpanStartColumns(), SpanEndColumns(), SpanOperatorCodes(), _
           SpanSourceTypeCodes(), SpanOperatorKinds()) <> 0 Then
            Return -1
        End If
    Next I

    Return 0
End Function












Function CompNumAbsurdComparisonAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As Integer ComparisonTypeCode
    Dim As LongInt AstComparisonOperator
    Dim As LongInt ActualComparisonOperator
    Dim As CompNumIntegerOperand LeftOperand
    Dim As CompNumIntegerOperand RightOperand

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    AstComparisonOperator = FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, StartColumn, EndColumn, _
        ComparisonTypeCode)
    If AstComparisonOperator <> ComparisonOperator Then Return 0

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator = 0 Then Return 0

    LeftStart = ComparisonStart
    LeftEnd = OperatorStart
    RightStart = OperatorEnd
    RightEnd = ComparisonEnd
    CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
    CompNumTrimSourceRange SourceLine, RightStart, RightEnd
    If LeftStart >= LeftEnd OrElse RightStart >= RightEnd Then Return 0

    If CompNumBuildIntegerOperand(FilePath, LineNumber, SourceLine, _
        LeftStart, LeftEnd, TargetIntegerWidth, LeftOperand) = 0 OrElse _
       CompNumBuildIntegerOperand(FilePath, LineNumber, SourceLine, _
        RightStart, RightEnd, TargetIntegerWidth, RightOperand) = 0 Then
        Return 0
    End If

    ' FBC normalizes some constant-left comparisons by swapping operands and
    ' reversing the AST operator. Keep the source operator for range analysis.
    If AstComparisonOperator <> ActualComparisonOperator Then
        If AstComparisonOperator <> _
               CompNumReverseComparisonOperator(ActualComparisonOperator) OrElse _
           LeftOperand.IsConstant = 0 OrElse _
           RightOperand.IsConstant <> 0 Then
            Return 0
        End If
    End If

    If CompNumIntegerComparisonHasExtremeOperand( _
        LeftOperand, RightOperand) = 0 OrElse _
       CompNumIntegerComparisonDomainsCompatible( _
        LeftOperand, RightOperand) = 0 Then
        Return 0
    End If

    Return CompNumIntegerComparisonAlwaysConstant( _
        LeftOperand, RightOperand, ActualComparisonOperator)
End Function

Function CompNumAbsurdExtremeComparisons(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt ComparisonOperator

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        ComparisonOperator) <> 0
        If CompNumAbsurdComparisonAtRange(FilePath, LineNumber, SourceLine, _
            StartColumn, EndColumn, ComparisonOperator, _
            TargetIntegerWidth) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumEqualIntegerOperandsAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftStart
    Dim As Integer LeftEnd
    Dim As Integer RightStart
    Dim As Integer RightEnd
    Dim As Integer SourceTypeCode
    Dim As LongInt AstComparisonOperator
    Dim As LongInt ActualComparisonOperator
    Dim As String LeftIdentifier
    Dim As String RightIdentifier

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    AstComparisonOperator = FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, StartColumn, EndColumn, SourceTypeCode)
    If AstComparisonOperator = 0 Then Return 0

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator = 0 Then Return 0

    If AstComparisonOperator <> ActualComparisonOperator AndAlso _
       AstComparisonOperator <> _
           CompNumReverseComparisonOperator(ActualComparisonOperator) Then
        Return 0
    End If

    LeftStart = ComparisonStart
    LeftEnd = OperatorStart
    RightStart = OperatorEnd
    RightEnd = ComparisonEnd
    CompNumTrimSourceRange SourceLine, LeftStart, LeftEnd
    CompNumTrimSourceRange SourceLine, RightStart, RightEnd
    CompNumStripOuterParens SourceLine, LeftStart, LeftEnd
    CompNumStripOuterParens SourceLine, RightStart, RightEnd
    If LeftStart >= LeftEnd OrElse RightStart >= RightEnd Then Return 0

    LeftIdentifier = UCase(Mid(SourceLine, LeftStart, LeftEnd - LeftStart))
    RightIdentifier = UCase(Mid(SourceLine, RightStart, RightEnd - RightStart))
    If LeftIdentifier <> RightIdentifier OrElse _
       CompNumNarrowingSimpleIdentifier(LeftIdentifier) = 0 Then
        Return 0
    End If

    SourceTypeCode = FblintSemanticVariableNumericTypeCodeAtLine( _
        FilePath, LineNumber, LeftIdentifier)
    If CompNumSemanticTypeIsInteger(SourceTypeCode) = 0 Then Return 0

    Return -1
End Function

' -------------------------------------------------------------------------
' Integer comparison policy
' -------------------------------------------------------------------------

Function CompNumEqualIntegerOperandComparisons(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt ComparisonOperator

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        ComparisonOperator) <> 0
        If CompNumEqualIntegerOperandsAtRange(FilePath, LineNumber, _
            SourceLine, StartColumn, EndColumn, ComparisonOperator) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumBitMaskComparisonIsConstant( _
    ByVal BitwiseOperator As LongInt, ByVal ComparisonOperator As LongInt, _
    ByVal SourceTypeCode As Integer, ByVal TargetIntegerWidthKnown As Integer, _
    ByVal MaskValue As LongInt, ByVal ComparisonValue As LongInt, _
    ByRef ResultIsTrueOut As Integer) As Integer

    Dim As Integer IntegerWidth
    Dim As Integer IsUnsigned
    Dim As LongInt SignedMaximum

    ResultIsTrueOut = 0
    If CompNumSemanticTypeIsInteger(SourceTypeCode) = 0 Then Return 0

    IsUnsigned = CompNumSemanticIntegerTypeIsUnsigned(SourceTypeCode)

    If ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_EQ OrElse _
       ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_NE Then
        If BitwiseOperator = FBLINT_SEMANTIC_OPERATOR_AND Then
            If (MaskValue And ComparisonValue) = ComparisonValue Then Return 0
        ElseIf BitwiseOperator = FBLINT_SEMANTIC_OPERATOR_OR Then
            If (MaskValue Or ComparisonValue) = ComparisonValue Then Return 0
        Else
            Return 0
        End If

        ResultIsTrueOut = _
            (ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_NE)
        Return -1
    End If

    ' Ordered AND bounds require a nonnegative result. OR ordering bounds are
    ' monotonic only when the bitwise result is unsigned.
    If BitwiseOperator = FBLINT_SEMANTIC_OPERATOR_AND Then
        If IsUnsigned = 0 Then
            IntegerWidth = FblintSemanticIntegerTypeWidth( _
                SourceTypeCode, IIf(TargetIntegerWidthKnown <> 0, 32, 0))
            If IntegerWidth = 0 Then Return 0

            Select Case IntegerWidth
            Case 8
                SignedMaximum = FBLINT_SEMANTIC_SIGNED_MAX_BYTE
            Case 16
                SignedMaximum = FBLINT_SEMANTIC_SIGNED_MAX_SHORT
            Case 32
                SignedMaximum = FBLINT_SEMANTIC_SIGNED_MAX_LONG
            Case Else
                SignedMaximum = FBLINT_SEMANTIC_MAX_INTEGER
            End Select

            If MaskValue > SignedMaximum Then Return 0
        End If

        Select Case ComparisonOperator
        Case FBLINT_SEMANTIC_OPERATOR_LT
            If MaskValue < ComparisonValue Then ResultIsTrueOut = -1
        Case FBLINT_SEMANTIC_OPERATOR_GE
            If MaskValue < ComparisonValue Then ResultIsTrueOut = 0 Else Return 0
        Case FBLINT_SEMANTIC_OPERATOR_GT
            If MaskValue <= ComparisonValue Then ResultIsTrueOut = 0 Else Return 0
        Case FBLINT_SEMANTIC_OPERATOR_LE
            If MaskValue <= ComparisonValue Then ResultIsTrueOut = -1 Else Return 0
        Case Else
            Return 0
        End Select

        If ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_LT OrElse _
           ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_LE Then
            If (ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_LT AndAlso _
                MaskValue >= ComparisonValue) OrElse _
               (ComparisonOperator = FBLINT_SEMANTIC_OPERATOR_LE AndAlso _
                MaskValue > ComparisonValue) Then
                Return 0
            End If
        End If
        Return -1
    End If

    If BitwiseOperator = FBLINT_SEMANTIC_OPERATOR_OR Then
        If IsUnsigned = 0 Then Return 0

        Select Case ComparisonOperator
        Case FBLINT_SEMANTIC_OPERATOR_LT
            If MaskValue >= ComparisonValue Then ResultIsTrueOut = 0 Else Return 0
        Case FBLINT_SEMANTIC_OPERATOR_GE
            If MaskValue >= ComparisonValue Then ResultIsTrueOut = -1 Else Return 0
        Case FBLINT_SEMANTIC_OPERATOR_GT
            If MaskValue > ComparisonValue Then ResultIsTrueOut = -1 Else Return 0
        Case FBLINT_SEMANTIC_OPERATOR_LE
            If MaskValue > ComparisonValue Then ResultIsTrueOut = 0 Else Return 0
        Case Else
            Return 0
        End Select
        Return -1
    End If

    Return 0
End Function

Function CompNumBadBitMaskAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer BitwiseStart
    Dim As Integer BitwiseEnd
    Dim As Integer BitwiseExpressionStart
    Dim As Integer BitwiseExpressionEnd
    Dim As Integer SourceTypeCode
    Dim As Integer ResultIsTrue
    Dim As LongInt AstComparisonStart
    Dim As LongInt AstComparisonEnd
    Dim As LongInt ActualComparisonOperator
    Dim As LongInt BitwiseOperator
    Dim As LongInt MaskValue
    Dim As LongInt ComparisonValue

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    AstComparisonStart = StartColumn
    AstComparisonEnd = EndColumn
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    If FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, AstComparisonStart, AstComparisonEnd, _
        SourceTypeCode) <> ComparisonOperator Then
        Return 0
    End If

    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator <> ComparisonOperator Then Return 0
    BitwiseStart = ComparisonStart
    BitwiseEnd = OperatorStart
    CompNumTrimSourceRange SourceLine, BitwiseStart, BitwiseEnd
    CompNumStripOuterParens SourceLine, BitwiseStart, BitwiseEnd
    If BitwiseStart >= BitwiseEnd Then Return 0

    BitwiseExpressionStart = BitwiseStart
    BitwiseExpressionEnd = BitwiseEnd
    BitwiseOperator = CompNumFindSingleBitwiseOperator( _
        SourceLine, BitwiseExpressionStart, BitwiseExpressionEnd, _
        BitwiseStart, BitwiseEnd)
    If BitwiseOperator <> FBLINT_SEMANTIC_OPERATOR_AND AndAlso _
       BitwiseOperator <> FBLINT_SEMANTIC_OPERATOR_OR Then
        Return 0
    End If

    If FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, BitwiseExpressionStart - 1, _
        BitwiseExpressionEnd - 1, SourceTypeCode) <> BitwiseOperator Then
        Return 0
    End If

    If CompNumParseBitMaskLiteral(SourceLine, _
        BitwiseEnd, BitwiseExpressionEnd, MaskValue) = 0 OrElse _
       CompNumParseBitMaskLiteral(SourceLine, OperatorEnd, _
        ComparisonEnd, ComparisonValue) = 0 Then
        Return 0
    End If

    If CompNumBitMaskComparisonIsConstant( _
        BitwiseOperator, ComparisonOperator, SourceTypeCode, _
        TargetIntegerWidthKnown, MaskValue, ComparisonValue, _
        ResultIsTrue) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompNumBadBitMask(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt ComparisonOperator

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        ComparisonOperator) <> 0
        If CompNumBadBitMaskAtRange(FilePath, LineNumber, SourceLine, _
            StartColumn, EndColumn, ComparisonOperator, _
            TargetIntegerWidthKnown) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumIneffectiveBitMaskBoundary( _
    ByVal ComparisonOperator As LongInt, _
    ByVal SourceTypeCode As Integer, _
    ByVal TargetIntegerWidthKnown As Integer, _
    ByVal MaskValue As LongInt, _
    ByVal ComparisonValue As LongInt) As Integer

    Dim As Integer I
    Dim As Integer IntegerWidth
    Dim As LongInt BoundaryValue
    Dim As LongInt SignedBoundary

    If CompNumSemanticTypeIsInteger(SourceTypeCode) = 0 OrElse _
       MaskValue <= 0 OrElse ComparisonValue < 0 Then
        Return 0
    End If

    BoundaryValue = ComparisonValue
    Select Case ComparisonOperator
    Case FBLINT_SEMANTIC_OPERATOR_LT, FBLINT_SEMANTIC_OPERATOR_GE
        If BoundaryValue <= 0 Then Return 0
    Case FBLINT_SEMANTIC_OPERATOR_GT, FBLINT_SEMANTIC_OPERATOR_LE
        BoundaryValue += 1
    Case Else
        Return 0
    End Select

    If BoundaryValue <= 0 OrElse _
       (BoundaryValue And (BoundaryValue - 1)) <> 0 OrElse _
       MaskValue >= BoundaryValue Then
        Return 0
    End If

    If CompNumSemanticIntegerTypeIsUnsigned(SourceTypeCode) = 0 Then
        IntegerWidth = FblintSemanticIntegerTypeWidth( _
            SourceTypeCode, IIf(TargetIntegerWidthKnown <> 0, 32, 0))
        If IntegerWidth < 1 OrElse IntegerWidth > 64 Then Return 0

        ' Low masks preserve signed ordering only below the sign bit.
        If IntegerWidth < 33 Then
            SignedBoundary = 1
            I = 1
            Do While I < IntegerWidth
                SignedBoundary *= 2
                I += 1
            Loop
            If BoundaryValue > SignedBoundary Then Return 0
        End If
    End If

    Return -1
End Function

Function CompNumIneffectiveBitMaskAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ComparisonOperator As LongInt, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer ComparisonStart
    Dim As Integer ComparisonEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer BitwiseStart
    Dim As Integer BitwiseEnd
    Dim As Integer BitwiseExpressionStart
    Dim As Integer BitwiseExpressionEnd
    Dim As Integer SourceTypeCode
    Dim As LongInt AstComparisonStart
    Dim As LongInt AstComparisonEnd
    Dim As LongInt ActualComparisonOperator
    Dim As LongInt BitwiseOperator
    Dim As LongInt MaskValue
    Dim As LongInt ComparisonValue

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    ComparisonStart = StartColumn + 1
    ComparisonEnd = EndColumn + 1
    AstComparisonStart = StartColumn
    AstComparisonEnd = EndColumn
    CompNumTrimSourceRange SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    If FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, AstComparisonStart, AstComparisonEnd, _
        SourceTypeCode) <> ComparisonOperator Then
        Return 0
    End If

    CompNumStripOuterParens SourceLine, ComparisonStart, ComparisonEnd
    If ComparisonStart >= ComparisonEnd Then Return 0

    OperatorStart = 0
    OperatorEnd = 0
    ActualComparisonOperator = CompNumFindSingleComparison( _
        SourceLine, ComparisonStart, ComparisonEnd, _
        OperatorStart, OperatorEnd)
    If ActualComparisonOperator <> ComparisonOperator Then Return 0

    BitwiseStart = ComparisonStart
    BitwiseEnd = OperatorStart
    CompNumTrimSourceRange SourceLine, BitwiseStart, BitwiseEnd
    CompNumStripOuterParens SourceLine, BitwiseStart, BitwiseEnd
    If BitwiseStart >= BitwiseEnd Then Return 0

    BitwiseExpressionStart = BitwiseStart
    BitwiseExpressionEnd = BitwiseEnd
    BitwiseOperator = CompNumFindSingleBitwiseOperator( _
        SourceLine, BitwiseExpressionStart, BitwiseExpressionEnd, _
        BitwiseStart, BitwiseEnd)
    If BitwiseOperator <> FBLINT_SEMANTIC_OPERATOR_OR AndAlso _
       BitwiseOperator <> FBLINT_SEMANTIC_OPERATOR_XOR Then
        Return 0
    End If

    If FblintSemanticExpressionBinaryOperatorAtRange( _
        FilePath, LineNumber, BitwiseExpressionStart - 1, _
        BitwiseExpressionEnd - 1, SourceTypeCode) <> BitwiseOperator Then
        Return 0
    End If

    If CompNumParseBitMaskLiteral(SourceLine, _
        BitwiseEnd, BitwiseExpressionEnd, MaskValue) = 0 OrElse _
       CompNumParseBitMaskLiteral(SourceLine, OperatorEnd, _
        ComparisonEnd, ComparisonValue) = 0 Then
        Return 0
    End If

    Return CompNumIneffectiveBitMaskBoundary( _
        ComparisonOperator, SourceTypeCode, TargetIntegerWidthKnown, _
        MaskValue, ComparisonValue)
End Function

Function CompNumIneffectiveBitMask(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByVal TargetIntegerWidthKnown As Integer) As Integer

    Dim As Integer I
    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt ComparisonOperator

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextComparisonExpression( _
        FilePath, LineNumber, Cursor, StartColumn, EndColumn, _
        ComparisonOperator) <> 0
        If CompNumIneffectiveBitMaskAtRange( _
            FilePath, LineNumber, SourceLine, StartColumn, EndColumn, _
            ComparisonOperator, TargetIntegerWidthKnown) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumDecimalIntegerLiteralAtRange( _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer) As Integer

    Dim As Integer I
    Dim As String LiteralText
    Dim As String Ch

    If StartPosition < 1 OrElse EndPosition <= StartPosition OrElse _
       EndPosition > Len(SourceLine) + 1 Then
        Return 0
    End If

    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    CompNumStripOuterParens SourceLine, StartPosition, EndPosition
    CompNumTrimSourceRange SourceLine, StartPosition, EndPosition
    If StartPosition >= EndPosition Then Return 0

    LiteralText = UCase(Mid(SourceLine, StartPosition, _
        EndPosition - StartPosition))
    If Left(LiteralText, 1) = "&" Then Return 0

    If Right(LiteralText, 3) = "ULL" Then
        LiteralText = Left(LiteralText, Len(LiteralText) - 3)
    ElseIf Right(LiteralText, 2) = "UL" OrElse _
           Right(LiteralText, 2) = "LL" Then
        LiteralText = Left(LiteralText, Len(LiteralText) - 2)
    ElseIf Right(LiteralText, 1) = "U" OrElse _
           Right(LiteralText, 1) = "L" OrElse _
           Right(LiteralText, 1) = "%" OrElse _
           Right(LiteralText, 1) = "&" Then
        LiteralText = Left(LiteralText, Len(LiteralText) - 1)
    End If
    If Len(LiteralText) = 0 Then Return 0

    For I = 1 To Len(LiteralText)
        Ch = Mid(LiteralText, I, 1)
        If Ch < "0" OrElse Ch > "9" Then Return 0
    Next I

    Return -1
End Function

Function CompNumDecimalBitwiseAtRange(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal ExpectedOperator As LongInt, ByVal SourceTypeCode As Integer, _
    ByVal HasBinaryNode As Integer) As Integer

    Dim As Integer ExpressionStart
    Dim As Integer ExpressionEnd
    Dim As Integer OperatorStart
    Dim As Integer OperatorEnd
    Dim As Integer LeftIsDecimal
    Dim As Integer RightIsDecimal
    Dim As LongInt NodeClass
    Dim As Integer NodeTypeCode
    Dim As LongInt AstOperator
    Dim As LongInt ActualOperatorCode

    If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > Len(SourceLine) Then
        Return 0
    End If

    If HasBinaryNode <> 0 Then
        If CompNumIdentityIsIntegerType(SourceTypeCode) = 0 OrElse _
           FblintSemanticExpressionNodeAtRange(FilePath, LineNumber, _
               StartColumn, EndColumn, NodeClass, AstOperator, _
               NodeTypeCode) = 0 OrElse _
           NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           AstOperator <> ExpectedOperator OrElse _
           NodeTypeCode <> SourceTypeCode Then
            Return 0
        End If
    End If

    ExpressionStart = StartColumn + 1
    ExpressionEnd = EndColumn + 1
    CompNumTrimSourceRange SourceLine, ExpressionStart, ExpressionEnd
    CompNumStripOuterParens SourceLine, ExpressionStart, ExpressionEnd
    If ExpressionStart >= ExpressionEnd Then Return 0

    ActualOperatorCode = CompNumFindSingleBitwiseOperator( _
        SourceLine, ExpressionStart, ExpressionEnd, _
        OperatorStart, OperatorEnd)
    If ActualOperatorCode <> FBLINT_SEMANTIC_OPERATOR_AND AndAlso _
       ActualOperatorCode <> FBLINT_SEMANTIC_OPERATOR_OR AndAlso _
       ActualOperatorCode <> FBLINT_SEMANTIC_OPERATOR_XOR Then
        Return 0
    End If
    If HasBinaryNode <> 0 AndAlso _
       ActualOperatorCode <> ExpectedOperator Then
        Return 0
    End If

    LeftIsDecimal = CompNumDecimalIntegerLiteralAtRange( _
        SourceLine, ExpressionStart, OperatorStart)
    RightIsDecimal = CompNumDecimalIntegerLiteralAtRange( _
        SourceLine, OperatorEnd, ExpressionEnd)

    If HasBinaryNode <> 0 Then
        If LeftIsDecimal <> 0 OrElse RightIsDecimal <> 0 Then Return -1
    ElseIf LeftIsDecimal <> 0 AndAlso RightIsDecimal <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function CompNumDecimalBitwiseOperands(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As LongInt Cursor
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode
    Dim As Integer I

    If FblintCompilerIsAuthoritative() = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Right(Trim(SourceLine), 1) = "_" Then
        Return 0
    End If

    For I = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, I, 1)) > 127 Then Return 0
    Next I

    Cursor = 0
    Do While FblintSemanticNextBinaryExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn, OperatorCode, SourceTypeCode) <> 0
        If (OperatorCode = FBLINT_SEMANTIC_OPERATOR_AND OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_OR OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_XOR) AndAlso _
           CompNumDecimalBitwiseAtRange(FilePath, LineNumber, SourceLine, _
               StartColumn, EndColumn, OperatorCode, SourceTypeCode, -1) <> 0 Then
            Return -1
        End If
    Loop

    Cursor = 0
    Do While FblintSemanticNextConstantExpression(FilePath, LineNumber, _
        Cursor, StartColumn, EndColumn) <> 0
        If CompNumDecimalBitwiseAtRange(FilePath, LineNumber, SourceLine, _
            StartColumn, EndColumn, 0, 0, 0) <> 0 Then
            Return -1
        End If
    Loop

    Return 0
End Function

Function CompNumAddsHalfLiteral(ByRef ExpressionText As String) As Integer
    Dim As String CompactText
    Dim As String PatternText
    Dim As String FollowingChar
    Dim As Integer PatternIndex
    Dim As Integer SearchPos
    Dim As Integer MatchPos
    Dim As Integer AfterPos

    CompactText = ReplaceAll(ExpressionText, " ", "")
    CompactText = ReplaceAll(CompactText, Chr(9), "")

    ' FreeBASIC floating literals can include or omit the leading zero.
    For PatternIndex = 0 To 1
        If PatternIndex = 0 Then
            PatternText = "+0.5"
        Else
            PatternText = "+.5"
        End If

        SearchPos = 1
        Do
            MatchPos = InStr(SearchPos, CompactText, PatternText)
            If MatchPos = 0 Then Exit Do

            AfterPos = MatchPos + Len(PatternText)
            FollowingChar = ""
            If AfterPos <= Len(CompactText) Then
                FollowingChar = Mid(CompactText, AfterPos, 1)
            End If

            Do While FollowingChar = "0"
                AfterPos += 1
                FollowingChar = ""
                If AfterPos <= Len(CompactText) Then
                    FollowingChar = Mid(CompactText, AfterPos, 1)
                End If
            Loop

            If FollowingChar = "#" OrElse FollowingChar = "!" OrElse _
               FollowingChar = "F" OrElse FollowingChar = "D" Then
                AfterPos += 1
                FollowingChar = ""
                If AfterPos <= Len(CompactText) Then
                    FollowingChar = Mid(CompactText, AfterPos, 1)
                End If
            End If

            If Len(FollowingChar) = 0 OrElse _
               (IsCodeIdentifierChar(FollowingChar) = 0 AndAlso _
                FollowingChar <> ".") Then
                Return -1
            End If

            SearchPos = MatchPos + Len(PatternText)
        Loop
    Next PatternIndex

    Return 0
End Function

Function CompNumArgumentIsAlreadyIntegral( _
    ByRef ExpressionText As String) As Integer

    Dim As String CompactText
    Dim As Integer OuterClosePos
    Dim As Integer ParenthesisDepth
    Dim As Integer I

    CompactText = ReplaceAll(ExpressionText, " ", "")
    CompactText = ReplaceAll(CompactText, Chr(9), "")

    ' Strip parentheses only when they wrap the complete argument.
    Do
        If Len(CompactText) < 2 OrElse _
           Left(CompactText, 1) <> "(" OrElse _
           Right(CompactText, 1) <> ")" Then
            Exit Do
        End If

        ParenthesisDepth = 0
        OuterClosePos = 0

        For I = 1 To Len(CompactText)
            Select Case Mid(CompactText, I, 1)
            Case "("
                ParenthesisDepth += 1
            Case ")"
                ParenthesisDepth -= 1
                If ParenthesisDepth = 0 Then
                    OuterClosePos = I
                    Exit For
                End If
            End Select
        Next I

        If OuterClosePos <> Len(CompactText) Then Exit Do
        CompactText = Mid(CompactText, 2, Len(CompactText) - 2)
    Loop

    If Left(CompactText, 4) <> "INT(" AndAlso _
       Left(CompactText, 4) <> "FIX(" Then
        Return 0
    End If

    ParenthesisDepth = 1

    For I = 5 To Len(CompactText)
        Select Case Mid(CompactText, I, 1)
        Case "("
            ParenthesisDepth += 1
        Case ")"
            ParenthesisDepth -= 1
            If ParenthesisDepth = 0 Then
                If I = Len(CompactText) Then Return -1
                Return 0
            End If
        End Select
    Next I

    Return 0
End Function

Function CompNumIncorrectRounding(ByRef CodeUpper As String) As Integer
    Dim As String BeforeChar
    Dim As String AfterChar
    Dim As String ArgumentText
    Dim As Integer SearchPos
    Dim As Integer CallPos
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer ParenthesisDepth
    Dim As Integer I

    SearchPos = 1
    Do
        CallPos = InStr(SearchPos, CodeUpper, "CINT")
        If CallPos = 0 Then Exit Do

        BeforeChar = ""
        BeforePos = CallPos - 1
        If BeforePos >= 1 Then BeforeChar = Mid(CodeUpper, BeforePos, 1)

        AfterPos = CallPos + Len("CINT")
        AfterChar = ""
        If AfterPos <= Len(CodeUpper) Then
            AfterChar = Mid(CodeUpper, AfterPos, 1)
        End If

        If (Len(BeforeChar) = 0 OrElse _
            IsCodeIdentifierChar(BeforeChar) = 0) AndAlso _
           (Len(AfterChar) = 0 OrElse _
            IsCodeIdentifierChar(AfterChar) = 0) Then

            Do While AfterPos <= Len(CodeUpper) AndAlso _
                (Mid(CodeUpper, AfterPos, 1) = " " OrElse _
                 Mid(CodeUpper, AfterPos, 1) = Chr(9))
                AfterPos += 1
            Loop

            If AfterPos <= Len(CodeUpper) AndAlso _
               Mid(CodeUpper, AfterPos, 1) = "(" Then
                OpenPos = AfterPos
                ClosePos = 0
                ' The CInt argument starts one level inside its opening parenthesis.
                ParenthesisDepth = 1

                For I = OpenPos + 1 To Len(CodeUpper)
                    Select Case Mid(CodeUpper, I, 1)
                    Case "("
                        ParenthesisDepth += 1
                    Case ")"
                        ParenthesisDepth -= 1
                        If ParenthesisDepth = 0 Then
                            ClosePos = I
                            Exit For
                        End If
                    End Select
                Next I

                If ClosePos > OpenPos Then
                    ArgumentText = Mid(CodeUpper, OpenPos + 1, _
                        ClosePos - OpenPos - 1)
                    If CompNumAddsHalfLiteral(ArgumentText) Then
                        ' Int() and Fix() already produce integer-valued results.
                        If CompNumArgumentIsAlreadyIntegral(ArgumentText) = 0 Then
                            Return -1
                        End If
                    End If
                End If
            End If
        End If

        SearchPos = CallPos + Len("CINT")
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' I/O, memory, and synchronization policy
' -------------------------------------------------------------------------

Function CompFamilyIoHit(ByRef RawUpper As String, ByRef CodeUpper As String) As Integer
    If CompIoOpenStatement(CodeUpper) Then Return -1
    If CompHasFileIoStatement(CodeUpper, "PUT") Then Return -1
    If CompHasFileIoStatement(CodeUpper, "GET") Then Return -1
    If CompStarts(CodeUpper, "KILL ") Then Return -1
    If CompHas(RawUpper, "TEMP") Then Return -1
    Return 0
End Function


Function CompIoLiteralUnitHasPlatformReason( _
    ByRef RawUpper As String, _
    ByRef HeaderUpper As String _
) As Integer

    Dim As String EvidenceText

    /'
        FBXL's packaged-file backend is the one known project dependency that
        requires literal file units. Accept that exception only when the
        source records both the affected API and the literal-unit constraint.
        A generic "workaround" comment is deliberately insufficient.
    '/
    EvidenceText = RawUpper + Chr(10) + HeaderUpper

    If CompHas(EvidenceText, "FBXL") = 0 Then Return 0

    If CompHas(EvidenceText, "LITERAL FILE UNIT") Then Return -1
    If CompHas(EvidenceText, "LITERAL FILE-UNIT") Then Return -1
    If CompHas(EvidenceText, "LITERAL-UNIT") Then Return -1
    If CompHas(EvidenceText, "LITERAL-HANDLE") Then Return -1
    If CompHas(EvidenceText, "LITERAL FILE-SLOT") Then Return -1

    Return 0
End Function












Function CompFamilyMemoryHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMCPY") Then Return -1
    If ContainsCallToken(CodeUpper, "MEMSET") Then Return -1
    If ContainsCallToken(CodeUpper, "MEMCMP") Then Return -1
    If CodeStartsWithKeyword(CodeUpper, "CLEAR") Then Return -1
    If CodeStartsWithKeyword(CodeUpper, "SWAP") Then Return -1
    Return 0
End Function

Function CompMemCopyHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMCPY") Then Return -1
    Return 0
End Function

Function CompMemCopyOrSetHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMCPY") Then Return -1
    If ContainsCallToken(CodeUpper, "MEMSET") Then Return -1
    Return 0
End Function

Function CompMemSizeOfHit(ByRef CodeUpper As String) As Integer
    Dim As Integer SizePos
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As String ExprText

    If CompFamilyMemoryHit(CodeUpper) = 0 Then Return 0
    If ContainsCallToken(CodeUpper, "SIZEOF") = 0 Then Return 0

    SizePos = InStr(CodeUpper, "SIZEOF")
    OpenPos = InStr(SizePos, CodeUpper, "(")
    If OpenPos = 0 Then Return 0

    ClosePos = InStr(OpenPos + 1, CodeUpper, ")")
    If ClosePos = 0 Then Return 0

    ExprText = Trim(Mid(CodeUpper, OpenPos + 1, ClosePos - OpenPos - 1))

    ''
    '' The warning is specifically about using the size of a pointer as the
    '' transfer size. Do not flag structured members such as
    '' SizeOf(_hash.tb); that is a table/object size, not the pointer-size
    '' bug this rule is meant to catch.
    ''
    If InStr(ExprText, ".") <> 0 Then Return 0
    If InStr(ExprText, "->") <> 0 Then Return 0

    If ExprText = "P" Then Return -1
    If ExprText = "PTR" Then Return -1
    If Right(ExprText, 3) = "PTR" Then Return -1
    If Right(ExprText, 2) = "_P" Then Return -1
    If Len(ExprText) <= 2 And Left(ExprText, 1) = "P" Then Return -1

    Return 0
End Function

Function CompMemCompactExpr(ByRef ExprText As String) As String
    Dim As String OutText
    Dim As String Ch

    For I As Integer = 1 To Len(ExprText)
        Ch = Mid(ExprText, I, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then
            OutText += Ch
        End If
    Next

    Return OutText
End Function

Function CompMemClearIsSelfSizedZeroInit(ByRef CodeUpper As String) As Integer
    Dim As String ArgText
    Dim As String TargetText
    Dim As String SizeText
    Dim As Integer CommaPos
    Dim As Integer SizePos
    Dim As Integer OpenPos
    Dim As Integer ClosePos

    If CodeStartsWithKeyword(CodeUpper, "CLEAR") = 0 Then Return 0
    If ContainsCallToken(CodeUpper, "SIZEOF") = 0 Then Return 0

    ArgText = Trim(Mid(CodeUpper, Len("CLEAR") + 1))
    If Left(ArgText, 1) = "(" Then
        ArgText = Trim(Mid(ArgText, 2))
    End If

    If CompStarts(ArgText, "BYVAL ") Then Return 0

    CommaPos = InStr(ArgText, ",")
    If CommaPos = 0 Then Return 0

    TargetText = Trim(Left(ArgText, CommaPos - 1))
    If InStr(TargetText, ".") = 0 AndAlso InStr(TargetText, "->") = 0 Then Return 0

    SizePos = InStr(ArgText, "SIZEOF(")
    If SizePos = 0 Then Return 0

    OpenPos = InStr(SizePos, ArgText, "(")
    If OpenPos = 0 Then Return 0

    ClosePos = InStr(OpenPos + 1, ArgText, ")")
    If ClosePos = 0 Then Return 0

    SizeText = Trim(Mid(ArgText, OpenPos + 1, ClosePos - OpenPos - 1))

    If CompMemCompactExpr(TargetText) = CompMemCompactExpr(SizeText) Then
        Return -1
    End If

    Return 0
End Function

Function CompMemRawObjectHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMCPY") Then Return -1
    If ContainsCallToken(CodeUpper, "MEMSET") Then Return -1
    If StartsWithText(CodeUpper, "CLEAR ") And InStr(CodeUpper, " AS ") <> 0 Then Return 0
    If CompMemClearIsSelfSizedZeroInit(CodeUpper) Then Return 0

    /'
        Generic list and stack nodes store their linkage header before the
        caller-owned payload.  Clearing exactly nodelen - Len(header) bytes
        releases payload string descriptors without overwriting the links.
    '/
    If CodeStartsWithKeyword(CodeUpper, "CLEAR") AndAlso _
       CompHas(CodeUpper, "NODELEN - LEN(") Then Return 0
    If CodeStartsWithKeyword(CodeUpper, "CLEAR") Then Return -1
    Return 0
End Function

Function CompMemSetHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMSET") Then Return -1
    Return 0
End Function

Function CompMemOwnershipCopyHit(ByRef CodeUpper As String) As Integer
    If ContainsCallToken(CodeUpper, "MEMCPY") Then Return -1
    If CodeStartsWithKeyword(CodeUpper, "SWAP") Then
        If CompHas(CodeUpper, "PTR") Then Return -1
        If CompHas(CodeUpper, "POINTER") Then Return -1
        If CompHas(CodeUpper, "OWNER") Then Return -1
        If CompHas(CodeUpper, "HANDLE") Then Return -1
        If CompHas(CodeUpper, "BUFFER") Then Return -1
        If CompHas(CodeUpper, "STRING") Then Return -1
        If CompHas(CodeUpper, "ALLOC") Then Return -1
    End If
    Return 0
End Function

Function CompFamilyPairHit(ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "MUTEXLOCK") Then Return -1
    If CompHas(CodeUpper, "SCREENLOCK") Then Return -1
    If CompHas(CodeUpper, "IMAGECREATE") Then Return -1
    If CompHas(CodeUpper, "SHELL ") Then Return -1
    If CompHas(CodeUpper, "SLEEP") Then Return -1
    Return 0
End Function

Function CompPairMutexHit(ByRef CodeUpper As String) As Integer
    If Len(RoutineStartName(CodeUpper)) <> 0 Then Return 0
    If CompStarts(CodeUpper, "DECLARE ") Then Return 0
    If ContainsCodeToken(CodeUpper, "MUTEXLOCK") Then Return -1
    Return 0
End Function

Function CompPairMutexUnlockHit(ByRef CodeUpper As String) As Integer
    If Len(RoutineStartName(CodeUpper)) <> 0 Then Return 0
    If CompStarts(CodeUpper, "DECLARE ") Then Return 0
    If ContainsCodeToken(CodeUpper, "MUTEXUNLOCK") Then Return -1
    Return 0
End Function

Function CompPairRoutineIsLockWrapper(ByRef RoutineName As String) As Integer
    Dim As String NameUpper

    NameUpper = UCase(RoutineName)

    If NameUpper = "MUTEXLOCK" Then Return -1
    If Right(NameUpper, 10) = ".MUTEXLOCK" Then Return -1
    If Right(NameUpper, 16) = "ACQUIREMUTEXLOCK" Then Return -1
    Return 0
End Function

Function CompPairEarlyExit(ByRef CodeUpper As String) As Integer
    /'
        Exit For and Exit Do remain inside the owning routine, so a later
        unlock still executes. Only exits that can leave the routine bypass
        the lexical unlock tracked by this rule.
    '/
    If CompStarts(CodeUpper, "EXIT SUB") Then Return -1
    If CompStarts(CodeUpper, "EXIT FUNCTION") Then Return -1
    If CompStarts(CodeUpper, "EXIT PROPERTY") Then Return -1
    If CompStarts(CodeUpper, "EXIT CONSTRUCTOR") Then Return -1
    If CompStarts(CodeUpper, "EXIT DESTRUCTOR") Then Return -1
    If CompStarts(CodeUpper, "RETURN") Then Return -1
    If CompStarts(CodeUpper, "GOTO ") Then Return -1
    If CodeUpper = "END" Then Return -1
    Return 0
End Function

Function CompPairBlockingCall(ByRef RawUpper As String, _
    ByRef CodeUpper As String) As Integer

    If ContainsCodeToken(CodeUpper, "SLEEP") Then Return -1
    If ContainsCodeToken(CodeUpper, "THREADWAIT") Then Return -1
    If ContainsCodeToken(CodeUpper, "SHELL") Then Return -1
    If CompStarts(CodeUpper, "OPEN ") Then Return -1
    If CompStarts(CodeUpper, "INPUT ") Then Return -1
    If CompStarts(CodeUpper, "LINE INPUT ") Then Return -1
    If CompHas(RawUpper, "MAY BLOCK") Then Return -1
    If CompHas(RawUpper, "CALLBACK") Then Return -1
    Return 0
End Function

Function CompPairSharedThreadHit(ByRef CodeUpper As String) As Integer
    If ContainsCodeToken(CodeUpper, "SHARED") And _
       (ContainsCodeToken(CodeUpper, "THREADCREATE") Or _
        ContainsCodeToken(CodeUpper, "MUTEXLOCK")) Then
        Return -1
    End If

    Return 0
End Function


Function CompPrefixIsRemComment(ByRef CodeUpper As String, _
    ByVal TokenPosition As Integer) As Integer

    Dim As Integer I
    Dim As Integer LastColonPosition
    Dim As String PrefixText
    Dim As String StatementPrefix

    If TokenPosition <= 1 Then Return 0

    PrefixText = Left(CodeUpper, TokenPosition - 1)
    LastColonPosition = 0
    For I = 1 To Len(PrefixText)
        If Mid(PrefixText, I, 1) = ":" Then LastColonPosition = I
    Next I

    If LastColonPosition = 0 Then
        StatementPrefix = TrimCodeWhitespace(PrefixText)
    Else
        StatementPrefix = TrimCodeWhitespace( _
            Mid(PrefixText, LastColonPosition + 1))
    End If

    If StatementPrefix = "REM" OrElse _
       StartsWithText(StatementPrefix, "REM ") OrElse _
       StartsWithText(StatementPrefix, "REM" + _
                      Chr(ASCII_HORIZONTAL_TAB)) Then Return -1

    Return 0
End Function

Function CompPairShellHit(ByRef CodeUpper As String) As Integer
    Dim As Integer ShellPos
    Dim As Integer EqPos

    If ContainsCodeToken(CodeUpper, "SHELL") = 0 Then Return 0
    If CodeUpper <> "SHELL" And _
       StartsWithText(CodeUpper, "SHELL ") = 0 And _
       StartsWithText(CodeUpper, "SHELL(") = 0 And _
       InStr(CodeUpper, ": SHELL ") = 0 And _
       Right(CodeUpper, Len(": SHELL")) <> ": SHELL" And _
       InStr(CodeUpper, ": SHELL(") = 0 And _
       InStr(CodeUpper, "CALL SHELL") = 0 Then
        Return 0
    End If

    ShellPos = InStr(CodeUpper, "SHELL")
    If ShellPos = 0 Then Return 0
    If CompPrefixIsRemComment(CodeUpper, ShellPos) Then Return 0

    EqPos = InStr(CodeUpper, "=")
    If EqPos <> 0 And EqPos < ShellPos Then Return 0

    Return -1
End Function

Function CompFamilySecurityHit(ByRef RawUpper As String, ByRef CodeUpper As String) As Integer
    If CompHas(CodeUpper, "SHELL") Then Return -1
    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-003 FBL-SEC-004
    If CompHas(RawUpper, "PASSWORD") OrElse CompHas(RawUpper, "SECRET") OrElse CompHas(RawUpper, "TOKEN") Then Return -1
    If CompHas(CodeUpper, "0.0.0.0") Then Return -1
    If CompHas(RawUpper, "INVOKE-WEBREQUEST") Or CompHas(RawUpper, "IEX") Then Return -1
    Return 0
End Function

Function CompFamilyBuildHit(ByRef RawUpper As String) As Integer
    If CompHas(RawUpper, "FBC") Then Return -1
    If CompHas(RawUpper, "PACKAGE") Then Return -1
    ' This helper recognizes CI configuration; it does not select a build target. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-005
    If CompHas(RawUpper, "CI_LINT_TARGET") Then Return -1
    If CompHas(RawUpper, "GENERATED") Then Return -1
    Return 0
End Function

Function CompLineLooksDeclarationOnly(ByRef CodeUpper As String) As Integer
    Dim As Integer EqPos
    Dim As String LeftText
    Dim As Integer I
    Dim As String Ch
    Dim As Integer HasUnderscore

    If CompStarts(CodeUpper, "DECLARE ") Then Return -1
    If CompStarts(CodeUpper, "TYPE ") Then Return -1
    If CompStarts(CodeUpper, "ENUM ") Or CodeUpper = "ENUM" Then Return -1
    If CompStarts(CodeUpper, "CONST ") Then Return -1
    If CompStarts(CodeUpper, "#DEFINE ") Then Return -1

    If CompHas(CodeUpper, " AS ") And InStr(CodeUpper, "=") = 0 Then
        Return -1
    End If

    If InStr(CodeUpper, "=") = 0 And InStr(CodeUpper, "_") <> 0 Then
        HasUnderscore = -1

        For I = 1 To Len(CodeUpper)
            Ch = Mid(CodeUpper, I, 1)

            If (Ch >= "A" And Ch <= "Z") OrElse _
               (Ch >= "0" And Ch <= "9") OrElse _
               Ch = "_" Then
                ' Bare macro-style enum constant.
            Else
                HasUnderscore = 0
                Exit For
            End If
        Next I

        If HasUnderscore <> 0 Then Return -1
    End If

    EqPos = InStr(CodeUpper, "=")
    If EqPos <> 0 Then
        LeftText = Trim(Left(CodeUpper, EqPos - 1))

        If InStr(LeftText, "_") <> 0 Then
            HasUnderscore = -1

            For I = 1 To Len(LeftText)
                Ch = Mid(LeftText, I, 1)

                If (Ch >= "A" And Ch <= "Z") OrElse _
                   (Ch >= "0" And Ch <= "9") OrElse _
                   Ch = "_" Then
                    ' Macro-style constant assignment.
                Else
                    HasUnderscore = 0
                    Exit For
                End If
            Next I

            If HasUnderscore <> 0 Then Return -1
        End If
    End If

    Return 0
End Function

Function CompBuildGeneratedMismatch(ByRef RawUpper As String, _
    ByRef CodeUpper As String) As Integer

    If Len(CodeUpper) = 0 Then Return 0
    ' This helper recognizes generated-file markers; it is hand-written source. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-006
    If CompHas(RawUpper, "AUTO-GENERATED FILE") Then Return -1
    ' This helper recognizes generated-file markers; it is hand-written source. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-006
    If CompHas(RawUpper, "GENERATED FILE") Then Return -1
    ' This helper recognizes generated-file markers; it is hand-written source. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-006
    If CompHas(RawUpper, "DO NOT EDIT") Then Return -1
    Return 0
End Function

Function CompSecReadUtf8Character(ByRef SourceText As String, _
    ByVal BytePosition As Integer, ByRef CodePoint As UInteger, _
    ByRef ByteLength As Integer) As Integer

    Dim As UInteger FirstByte
    Dim As UInteger SecondByte
    Dim As UInteger ThirdByte
    Dim As UInteger FourthByte

    CodePoint = 0
    ByteLength = 1

    If BytePosition < 1 OrElse BytePosition > Len(SourceText) Then Return 0

    FirstByte = Asc(SourceText, BytePosition) And &HFF

    If FirstByte < &H80 Then
        CodePoint = FirstByte
        Return -1
    End If

    If FirstByte >= &HC2 AndAlso FirstByte <= &HDF Then
        If BytePosition + 1 > Len(SourceText) Then Return 0

        SecondByte = Asc(SourceText, BytePosition + 1) And &HFF
        If SecondByte < &H80 OrElse SecondByte > &HBF Then Return 0

        ByteLength = 2
        CodePoint = ((FirstByte And &H1F) Shl 6) Or (SecondByte And &H3F)
        Return -1
    End If

    If FirstByte >= &HE0 AndAlso FirstByte <= &HEF Then
        If BytePosition + 2 > Len(SourceText) Then Return 0

        SecondByte = Asc(SourceText, BytePosition + 1) And &HFF
        ThirdByte = Asc(SourceText, BytePosition + 2) And &HFF
        If SecondByte < &H80 OrElse SecondByte > &HBF OrElse _
           ThirdByte < &H80 OrElse ThirdByte > &HBF Then Return 0
        If FirstByte = &HE0 AndAlso SecondByte < &HA0 Then Return 0
        If FirstByte = &HED AndAlso SecondByte > &H9F Then Return 0

        ByteLength = 3
        CodePoint = ((FirstByte And &HF) Shl 12) Or _
            ((SecondByte And &H3F) Shl 6) Or (ThirdByte And &H3F)
        Return -1
    End If

    If FirstByte >= &HF0 AndAlso FirstByte <= &HF4 Then
        If BytePosition + 3 > Len(SourceText) Then Return 0

        SecondByte = Asc(SourceText, BytePosition + 1) And &HFF
        ThirdByte = Asc(SourceText, BytePosition + 2) And &HFF
        FourthByte = Asc(SourceText, BytePosition + 3) And &HFF
        If SecondByte < &H80 OrElse SecondByte > &HBF OrElse _
           ThirdByte < &H80 OrElse ThirdByte > &HBF OrElse _
           FourthByte < &H80 OrElse FourthByte > &HBF Then Return 0
        If FirstByte = &HF0 AndAlso SecondByte < &H90 Then Return 0
        If FirstByte = &HF4 AndAlso SecondByte > &H8F Then Return 0

        ByteLength = 4
        CodePoint = ((FirstByte And &H7) Shl 18) Or _
            ((SecondByte And &H3F) Shl 12) Or _
            ((ThirdByte And &H3F) Shl 6) Or (FourthByte And &H3F)
        Return -1
    End If

    Return 0
End Function


Function CompSecUnicodeSourceControl(ByRef RawSourceLine As String) As String
    Return SourceUnicodeControlText(RawSourceLine)
End Function

Function CompSecShellTailAllowed(ByRef SourceText As String, _
    ByVal StartPosition As Integer, ByVal AllowComment As Integer) As Integer

    Dim As Integer I
    Dim As String Character

    For I = StartPosition To Len(SourceText)
        Character = Mid(SourceText, I, 1)
        If Character = " " OrElse Character = Chr(ASCII_HORIZONTAL_TAB) Then _
            Continue For
        If AllowComment <> 0 AndAlso Character = "'" Then Return -1
        Return 0
    Next I

    Return -1
End Function

Function CompSecReadShellString(ByRef SourceText As String, _
    ByVal StartPosition As Integer, ByRef CommandText As String, _
    ByRef RawString As Integer, ByRef EscapedString As Integer, _
    ByRef EndPosition As Integer) As Integer

    Dim As Integer QuotePosition
    Dim As Integer I
    Dim As String Character
    Dim As String NextCharacter

    CommandText = ""
    RawString = 0
    EscapedString = 0
    EndPosition = 0
    QuotePosition = StartPosition

    Do While QuotePosition <= Len(SourceText)
        Character = Mid(SourceText, QuotePosition, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        QuotePosition += 1
    Loop

    If QuotePosition > Len(SourceText) Then Return 0

    If Mid(SourceText, QuotePosition, 2) = "$" + Chr(ASCII_DOUBLE_QUOTE) Then
        RawString = -1
        QuotePosition += 1
    ElseIf Mid(SourceText, QuotePosition, 2) = "!" + _
           Chr(ASCII_DOUBLE_QUOTE) Then
        EscapedString = -1
        QuotePosition += 1
    End If

    If Mid(SourceText, QuotePosition, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then _
        Return 0

    I = QuotePosition + 1
    Do While I <= Len(SourceText)
        Character = Mid(SourceText, I, 1)

        If EscapedString <> 0 AndAlso Character = "\" Then
            If I >= Len(SourceText) Then Return 0
            CommandText += Character + Mid(SourceText, I + 1, 1)
            I += 2
        ElseIf Character = Chr(ASCII_DOUBLE_QUOTE) Then
            NextCharacter = ""
            If I < Len(SourceText) Then _
                NextCharacter = Mid(SourceText, I + 1, 1)

            If NextCharacter = Chr(ASCII_DOUBLE_QUOTE) Then
                CommandText += Chr(ASCII_DOUBLE_QUOTE)
                I += 2
            Else
                EndPosition = I + 1
                Return -1
            End If
        Else
            CommandText += Character
            I += 1
        End If
    Loop

    Return 0
End Function

Function CompSecShellArgument(ByRef SourceLine As String, _
    ByRef CodeUpper As String, ByRef CommandText As String, _
    ByRef RawString As Integer, ByRef EscapedString As Integer) As Integer

    Dim As Integer ShellPosition
    Dim As Integer SourceStart
    Dim As Integer SourceShellPosition
    Dim As Integer ArgumentStart
    Dim As Integer LiteralEndPosition
    Dim As String Character
    Dim As String ArgumentText

    CommandText = ""
    RawString = 0
    EscapedString = 0

    If CompPairShellHit(CodeUpper) = 0 Then Return 0
    If CompStarts(CodeUpper, "REM ") OrElse CodeUpper = "REM" Then Return 0

    ShellPosition = InStr(CodeUpper, "SHELL")
    If ShellPosition = 0 Then Return 0
    If CompPrefixIsRemComment(CodeUpper, ShellPosition) Then Return 0

    SourceStart = 1
    Do While SourceStart <= Len(SourceLine)
        Character = Mid(SourceLine, SourceStart, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        SourceStart += 1
    Loop

    SourceShellPosition = SourceStart + ShellPosition - 1
    ArgumentStart = SourceShellPosition + Len("SHELL")
    Do While ArgumentStart <= Len(SourceLine)
        Character = Mid(SourceLine, ArgumentStart, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        ArgumentStart += 1
    Loop

    If ArgumentStart > Len(SourceLine) Then Return 0

    If Mid(SourceLine, ArgumentStart, 1) = "(" Then
        If CompSecCallArgument(SourceLine, ArgumentStart, 1, _
                               ArgumentText) = 0 Then Return 0
        If CompSecReadShellString(ArgumentText, 1, CommandText, _
               RawString, EscapedString, LiteralEndPosition) = 0 Then
            Return 0
        End If
        If CompSecShellTailAllowed(ArgumentText, LiteralEndPosition, _
                                   0) = 0 Then Return 0
    Else
        If CompSecReadShellString(SourceLine, ArgumentStart, CommandText, _
               RawString, EscapedString, LiteralEndPosition) = 0 Then
            Return 0
        End If
        If CompSecShellTailAllowed(SourceLine, LiteralEndPosition, _
                                   -1) = 0 Then Return 0
    End If

    Return -1
End Function

Function CompSecShellBuiltin(ByRef ExecutableText As String, _
    ByRef TargetText As String) As Integer

    Dim As String CommandName

    CommandName = ExecutableText
    If LCase(TargetText) = "windows" Then
        CommandName = UCase(CommandName)
        If InStr(",ASSOC,CALL,CD,CHDIR,CLS,COLOR,COPY,DATE,DEL,DIR,ECHO," + _
           "ENDLOCAL,ERASE,EXIT,FOR,FTYPE,GOTO,IF,MD,MKDIR,MOVE,PATH,PAUSE," + _
           "POPD,PROMPT,PUSHD,RD,REN,RENAME,RMDIR,SET,SETLOCAL,SHIFT,START," + _
           "TIME,TITLE,TYPE,VER,VERIFY,VOL,", "," + CommandName + ",") <> 0 Then
            Return -1
        End If
    ElseIf InStr(",linux,haiku,bsd,cygwin,android,", _
                  "," + LCase(TargetText) + ",") <> 0 Then
        If InStr(",:,.,alias,bg,bind,break,builtin,cd,command,continue," + _
           "declare,dirs,echo,enable,eval,exec,exit,export,false,fc,fg," + _
           "getopts,hash,help,history,jobs,kill,let,local,logout,mapfile," + _
           "popd,printf,pushd,pwd,read,readonly,return,set,shift,shopt," + _
           "source,suspend,test,times,trap,true,type,typeset,ulimit,umask," + _
           "unalias,unset,wait,", "," + CommandName + ",") <> 0 Then
            Return -1
        End If
    End If

    Return 0
End Function

' -------------------------------------------------------------------------
' Shell invocation and build security
' -------------------------------------------------------------------------

Function CompSecShellPathStatus(ByRef CommandText As String, _
    ByRef TargetText As String, ByVal RawString As Integer) As Integer

    Dim As Integer I
    Dim As Integer TokenEnd
    Dim As String ExecutableText
    Dim As String Character

    I = 1
    Do While I <= Len(CommandText)
        Character = Mid(CommandText, I, 1)
        If Character <> " " AndAlso _
           Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        I += 1
    Loop

    If I > Len(CommandText) Then Return 0

    If Mid(CommandText, I, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
        I += 1
        TokenEnd = InStr(I, CommandText, Chr(ASCII_DOUBLE_QUOTE))
        If TokenEnd = 0 Then Return 0
        ExecutableText = Mid(CommandText, I, TokenEnd - I)
    Else
        TokenEnd = I
        Do While TokenEnd <= Len(CommandText)
            Character = Mid(CommandText, TokenEnd, 1)
            If Character = " " OrElse _
               Character = Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            TokenEnd += 1
        Loop
        ExecutableText = Mid(CommandText, I, TokenEnd - I)
    End If

    If Len(ExecutableText) = 0 Then Return 0
    If InStr(ExecutableText, "%") <> 0 OrElse _
       InStr(ExecutableText, "$") <> 0 OrElse _
       InStr(ExecutableText, "*") <> 0 OrElse _
       InStr(ExecutableText, "?") <> 0 OrElse _
       InStr(ExecutableText, "[") <> 0 OrElse _
       Left(ExecutableText, 1) = "~" Then Return 0
    If CompSecShellBuiltin(ExecutableText, TargetText) Then Return -1

    Select Case LCase(TargetText)
        Case "windows"
            If Len(ExecutableText) >= 3 Then
                Character = UCase(Left(ExecutableText, 1))
                If Character >= "A" AndAlso Character <= "Z" AndAlso _
                   Mid(ExecutableText, 2, 1) = ":" AndAlso _
                   Mid(ExecutableText, 3, 1) = "/" Then Return -1
                If Character >= "A" AndAlso Character <= "Z" AndAlso _
                   Mid(ExecutableText, 2, 1) = ":" AndAlso _
                   Mid(ExecutableText, 3, 1) = "\" AndAlso _
                   RawString <> 0 Then Return -1
            End If

            If StartsWithText(ExecutableText, "//") Then Return -1
            If StartsWithText(ExecutableText, "\\") AndAlso _
               RawString <> 0 Then Return -1

            ' A backslash in an ordinary string may be an OPTION ESCAPE
            ' sequence. Only raw strings have stable backslash path spelling.
            If InStr(ExecutableText, "\") <> 0 AndAlso _
               RawString = 0 Then Return 0

        Case "linux", "haiku", "bsd", "cygwin", "android"
            If Left(ExecutableText, 1) = "/" Then Return -1

        Case Else
            Return 0
    End Select

    Return 1
End Function

Function CompSecSecretText(ByRef RawUpper As String, _
    ByRef CodeUpper As String) As Integer

    If CompLineLooksDeclarationOnly(CodeUpper) Then Return 0

    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004
    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-003
    If CompHas(RawUpper, "PASSWORD") Then Return -1 ' credential classifier. FB-LINTER: DISABLE-LINE FBL-SEC-004
    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004
    If CompHas(RawUpper, "SECRET") Then Return -1 ' package classifier. FB-LINTER: DISABLE-LINE FBL-BUILD-003
    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004
    If CompHas(RawUpper, "API_TOKEN") Then Return -1
    ' This helper classifies credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004
    If CompHas(RawUpper, "AUTH_TOKEN") Then Return -1
    If CompHas(RawUpper, "ACCESS_TOKEN") Then Return -1 ' credential classifier. FB-LINTER: DISABLE-LINE FBL-SEC-004
    If CompHas(RawUpper, "BEARER TOKEN") Then Return -1 ' credential classifier. FB-LINTER: DISABLE-LINE FBL-SEC-004
    Return 0
End Function

Function CompKnownDirectCallKind(ByRef NameText As String) As String
    Select Case UCase(NameText)
        Case "ASSERT", "ASSERTWARN"
            Return "assert"
        Case "OPEN", "OPEN_", "OPEN64"
            Return "open"
        Case "OPENAT", "OPENAT64"
            Return "openat"
        Case "CREAT", "CREAT64"
            Return "creat"
        Case "DUP"
            Return "dup"
        Case "ACCEPT"
            Return "accept"
        Case "ACCEPT4"
            Return "accept4"
        Case "FOPEN"
            Return "fopen"
        Case "EPOLL_CREATE"
            Return "epoll_create"
        Case "EPOLL_CREATE1"
            Return "epoll_create1"
        Case "INOTIFY_INIT"
            Return "inotify_init"
        Case "INOTIFY_INIT1"
            Return "inotify_init1"
        Case "MEMFD_CREATE"
            Return "memfd_create"
        Case "PIPE", "PIPE_"
            Return "pipe"
        Case "PIPE2"
            Return "pipe2"
        Case "SOCKET", "SOCKET_", "OPENSOCKET"
            Return "socket"
        Case "INET_ADDR"
            Return "inet_addr"
        Case "SYSTEM_"
            ' FreeBASIC's CRT declaration uses this spelling because SYSTEM
            ' is already a language statement; its external name is "system".
            Return "system"
        Case "GETS"
            Return "gets"
        Case "POPEN"
            Return "popen"
        Case "_POPEN"
            Return "_popen"
        Case "PTHREAD_KILL"
            Return "pthread_kill"
    End Select

    Return ""
End Function

Function CompNextKnownDirectCall(ByRef SourceLine As String, _
    ByRef ScanPosition As Integer, ByRef ApiKind As String, _
    ByRef OpenPosition As Integer) As Integer

    Dim As Integer IdentifierStart
    Dim As Integer IdentifierEnd
    Dim As Integer BeforePosition
    Dim As Integer AfterName
    Dim As Integer EscapedString
    Dim As String BeforeChar
    Dim As String Ch
    Dim As String NextCharacter
    Dim As String NameText

    ApiKind = ""
    OpenPosition = 0

    Do While ScanPosition <= Len(SourceLine)
        Ch = Mid(SourceLine, ScanPosition, 1)

        If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            EscapedString = 0
            If ScanPosition > 1 Then
                If Mid(SourceLine, ScanPosition - 1, 1) = "!" Then
                    EscapedString = -1
                End If
            End If
            ScanPosition += 1

            Do While ScanPosition <= Len(SourceLine)
                Ch = Mid(SourceLine, ScanPosition, 1)

                If EscapedString <> 0 AndAlso Ch = "\" Then
                    ScanPosition += 2
                ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                    NextCharacter = ""
                    If ScanPosition < Len(SourceLine) Then
                        NextCharacter = Mid(SourceLine, ScanPosition + 1, 1)
                    End If

                    If NextCharacter = Chr(ASCII_DOUBLE_QUOTE) Then
                        ScanPosition += 2
                    Else
                        ScanPosition += 1
                        Exit Do
                    End If
                Else
                    ScanPosition += 1
                End If
            Loop

            Continue Do
        End If

        If Ch = "'" Then Return 0

        If ((Ch >= "A" AndAlso Ch <= "Z") OrElse _
            (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_") Then
            IdentifierStart = ScanPosition
            ScanPosition += 1

            Do While ScanPosition <= Len(SourceLine)
                Ch = Mid(SourceLine, ScanPosition, 1)
                If IsCodeIdentifierChar(Ch) = 0 Then Exit Do
                ScanPosition += 1
            Loop

            IdentifierEnd = ScanPosition
            NameText = Mid(SourceLine, IdentifierStart, _
                IdentifierEnd - IdentifierStart)
            If UCase(NameText) = "REM" Then Return 0
            ApiKind = CompKnownDirectCallKind(NameText)

            If Len(ApiKind) <> 0 Then
                BeforePosition = IdentifierStart - 1
                BeforeChar = ""
                If BeforePosition >= 1 Then
                    BeforeChar = Mid(SourceLine, BeforePosition, 1)
                End If
                If BeforeChar = ">" AndAlso BeforePosition > 1 Then
                    If Mid(SourceLine, BeforePosition - 1, 1) = "-" Then
                        BeforeChar = ":"
                    End If
                End If

                If BeforeChar <> "." AndAlso BeforeChar <> ":" Then
                    AfterName = IdentifierEnd

                    Do While AfterName <= Len(SourceLine)
                        Ch = Mid(SourceLine, AfterName, 1)
                        If Ch <> " " AndAlso _
                           Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                        AfterName += 1
                    Loop

                    If AfterName <= Len(SourceLine) Then
                        If Mid(SourceLine, AfterName, 1) = "(" Then
                            OpenPosition = AfterName
                            ScanPosition = AfterName + 1
                            Return -1
                        End If
                    End If
                End If
            End If

            Continue Do
        End If

        ScanPosition += 1
    Loop

    Return 0
End Function

Function CompNextDirectCall(ByRef CodeLine As String, _
    ByRef ScanPosition As Integer, ByRef NameStartOut As Integer, _
    ByRef NameEndOut As Integer, ByRef OpenPositionOut As Integer) _
    As Integer

    Dim As Integer IdentifierStart
    Dim As Integer IdentifierEnd
    Dim As Integer AfterName
    Dim As String Ch
    Dim As String NameText

    NameStartOut = 0
    NameEndOut = 0
    OpenPositionOut = 0

    Do While ScanPosition <= Len(CodeLine)
        Ch = Mid(CodeLine, ScanPosition, 1)
        If (Ch >= "A" AndAlso Ch <= "Z") OrElse _
           (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            IdentifierStart = ScanPosition
            ScanPosition += 1
            Do While ScanPosition <= Len(CodeLine)
                Ch = Mid(CodeLine, ScanPosition, 1)
                If IsCodeIdentifierChar(Ch) = 0 Then Exit Do
                ScanPosition += 1
            Loop

            IdentifierEnd = ScanPosition
            NameText = Mid(CodeLine, IdentifierStart, _
                IdentifierEnd - IdentifierStart)
            If UCase(NameText) = "REM" Then Return 0

            AfterName = IdentifierEnd
            Do While AfterName <= Len(CodeLine)
                Ch = Mid(CodeLine, AfterName, 1)
                If Ch <> " " AndAlso _
                   Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                AfterName += 1
            Loop

            If AfterName <= Len(CodeLine) AndAlso _
               Mid(CodeLine, AfterName, 1) = "(" Then
                NameStartOut = IdentifierStart
                NameEndOut = IdentifierEnd - 1
                OpenPositionOut = AfterName
                ScanPosition = AfterName + 1
                Return -1
            End If
        Else
            ScanPosition += 1
        End If
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' Security-call source parsing
' -------------------------------------------------------------------------

Function CompSecLineHasExplicitContinuation( _
    ByRef SourceLine As String) As Integer

    Dim As String CodeLine
    Dim As Integer LastPosition
    Dim As String BeforeContinuation

    CodeLine = TrimCodeWhitespace( _
        StripStringsAndComments(SourceLine))
    LastPosition = Len(CodeLine)
    If LastPosition < 2 OrElse _
       Mid(CodeLine, LastPosition, 1) <> "_" Then
        Return 0
    End If

    BeforeContinuation = Mid(CodeLine, LastPosition - 1, 1)
    If BeforeContinuation <> " " AndAlso _
       BeforeContinuation <> Chr(ASCII_HORIZONTAL_TAB) Then
        Return 0
    End If

    Return -1
End Function

Function CompSecAliasFromPhysicalLine(ByRef SourceLine As String, _
    ByRef CodeLine As String, ByRef AliasColumnOut As Integer, _
    ByRef AliasValueOut As String) As Integer

    Dim As Integer ScanPosition
    Dim As Integer IdentifierStart
    Dim As Integer IdentifierEnd
    Dim As Integer StringStart
    Dim As Integer StringEnd
    Dim As Integer AliasSeen
    Dim As String Ch
    Dim As String TokenText

    AliasColumnOut = 0
    AliasValueOut = ""
    ScanPosition = 1

    Do While ScanPosition <= Len(CodeLine)
        Ch = Mid(CodeLine, ScanPosition, 1)
        If (Ch >= "A" AndAlso Ch <= "Z") OrElse _
           (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            IdentifierStart = ScanPosition
            ScanPosition += 1
            Do While ScanPosition <= Len(CodeLine)
                Ch = Mid(CodeLine, ScanPosition, 1)
                If IsCodeIdentifierChar(Ch) = 0 Then Exit Do
                ScanPosition += 1
            Loop
            IdentifierEnd = ScanPosition
            TokenText = UCase(Mid(CodeLine, IdentifierStart, _
                IdentifierEnd - IdentifierStart))
            If TokenText <> "ALIAS" Then Continue Do
            If AliasSeen <> 0 Then Return -1
            AliasSeen = -1
            AliasColumnOut = IdentifierStart

            StringStart = IdentifierEnd
            Do While StringStart <= Len(SourceLine)
                Ch = Mid(SourceLine, StringStart, 1)
                If Ch <> " " AndAlso _
                   Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                StringStart += 1
            Loop

            If StringStart > Len(SourceLine) OrElse _
               Mid(SourceLine, StringStart, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then
                Return -1
            End If

            StringStart += 1
            StringEnd = StringStart
            Do While StringEnd <= Len(SourceLine)
                Ch = Mid(SourceLine, StringEnd, 1)
                If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                    If StringEnd < Len(SourceLine) Then
                        If Mid(SourceLine, StringEnd + 1, 1) = _
                           Chr(ASCII_DOUBLE_QUOTE) Then
                            Return -1
                        End If
                    End If
                    Exit Do
                End If
                StringEnd += 1
            Loop

            If StringEnd > Len(SourceLine) OrElse _
               StringEnd = StringStart Then
                Return -1
            End If
            AliasValueOut = Mid(SourceLine, StringStart, _
                StringEnd - StringStart)
            ScanPosition = StringEnd + 1
        Else
            ScanPosition += 1
        End If
    Loop

    If AliasSeen = 0 Then Return 0
    Return 1
End Function

Function CompSecExternalProcedureAlias(ByRef FilePath As String, _
    ByVal SymbolId As LongInt, ByRef AliasOut As String) As Integer

    Dim As Integer CacheIndex
    Dim As Integer CacheArrayIndex
    Dim As Integer RootDeclarationState
    Dim As Integer IncludedDeclarationState
    Dim As LongInt DeclarationLine
    Dim As LongInt DeclarationStartColumn
    Dim As LongInt DeclarationEndColumn
    Dim As LongInt StartLine
    Dim As LongInt EndLine
    Dim As LongInt CurrentLine
    Dim As LongInt CurrentLineIndex
    Dim As LongInt LogicalLineCount
    Dim As LongInt LogicalNameStart
    Dim As LongInt AliasLogicalPosition
    Dim As LongInt LineBasePosition
    Dim As LongInt MaxDeclarationLines
    Dim As Integer AliasColumn
    Dim As Integer AliasState
    Dim As String SourceLine
    Dim As String CodeLine
    Dim As String LogicalCode
    Dim As String PrefixCode
    Dim As String AliasValue
    Dim As String DeclarationPath

    AliasOut = ""
    MaxDeclarationLines = FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath Then
        Return 0
    End If

    RootDeclarationState = _
        FblintSemanticSymbolRootDeclarationState(SymbolId)
    IncludedDeclarationState = _
        FblintSemanticIncludedProcedureDeclarationState(SymbolId)
    If RootDeclarationState = 1 AndAlso IncludedDeclarationState = 0 Then
        DeclarationPath = FilePath
        If FblintSemanticSymbolRootDeclarationLocation(SymbolId, _
           DeclarationLine, DeclarationStartColumn, _
           DeclarationEndColumn) = 0 Then
            Return 0
        End If
    ElseIf RootDeclarationState = 0 AndAlso _
           IncludedDeclarationState = 1 Then
        If FblintSemanticIncludedProcedureDeclarationLocation(SymbolId, _
           DeclarationPath, DeclarationLine, DeclarationStartColumn, _
           DeclarationEndColumn) = 0 Then
            Return 0
        End If
    Else
        Return 0
    End If

    CacheIndex = SourceCacheLoad(DeclarationPath)
    If CacheIndex <= 0 OrElse CacheIndex > SourceCacheFileCount Then
        Return 0
    End If
    CacheArrayIndex = CacheIndex - 1
    If SourceCacheFiles(CacheArrayIndex).Valid = 0 OrElse _
       DeclarationLine > SourceCacheFiles(CacheArrayIndex).LineCount Then
        Return 0
    End If
    StartLine = DeclarationLine
    Do While StartLine > 1
        If DeclarationLine - StartLine >= MaxDeclarationLines Then Return 0
        CurrentLineIndex = _
            SourceCacheFiles(CacheArrayIndex).FirstLineIndex + StartLine - 2
        If CurrentLineIndex < 0 OrElse _
           CurrentLineIndex >= SourceCacheLineCount Then
            Return 0
        End If
        If CompSecLineHasExplicitContinuation( _
           SourceCacheLines(CurrentLineIndex)) = 0 Then
            Exit Do
        End If
        StartLine -= 1
    Loop

    EndLine = DeclarationLine
    Do While EndLine <= SourceCacheFiles(CacheArrayIndex).LineCount
        CurrentLineIndex = _
            SourceCacheFiles(CacheArrayIndex).FirstLineIndex + EndLine - 1
        If CurrentLineIndex < 0 OrElse _
           CurrentLineIndex >= SourceCacheLineCount Then
            Return 0
        End If
        If CompSecLineHasExplicitContinuation( _
           SourceCacheLines(CurrentLineIndex)) = 0 Then
            Exit Do
        End If
        If EndLine - StartLine + 1 >= MaxDeclarationLines OrElse _
           EndLine >= SourceCacheFiles(CacheArrayIndex).LineCount Then
            Return 0
        End If
        EndLine += 1
    Loop

    LogicalCode = ""
    LogicalNameStart = 0
    AliasOut = ""
    AliasLogicalPosition = 0
    LogicalLineCount = 0
    For CurrentLine = StartLine To EndLine
        CurrentLineIndex = _
            SourceCacheFiles(CacheArrayIndex).FirstLineIndex + CurrentLine - 1
        If CurrentLineIndex < 0 OrElse _
           CurrentLineIndex >= SourceCacheLineCount Then
            AliasOut = ""
            Return 0
        End If

        SourceLine = SourceCacheLines(CurrentLineIndex)
        CodeLine = StripStringsAndComments(SourceLine)
        If InStr(CodeLine, "/'") <> 0 OrElse _
           InStr(CodeLine, "'/") <> 0 OrElse _
           ContainsCodeToken(UCase(CodeLine), "REM") Then
            AliasOut = ""
            Return 0
        End If

        If Len(LogicalCode) <> 0 Then LogicalCode += " "
        LineBasePosition = Len(LogicalCode)
        If CurrentLine = DeclarationLine Then
            LogicalNameStart = LineBasePosition + _
                DeclarationStartColumn + 1
        End If
        LogicalCode += UCase(CodeLine)
        LogicalLineCount += 1

        AliasState = CompSecAliasFromPhysicalLine(SourceLine, _
            CodeLine, AliasColumn, AliasValue)
        If AliasState < 0 Then
            AliasOut = ""
            Return 0
        ElseIf AliasState > 0 Then
            If Len(AliasOut) <> 0 Then
                AliasOut = ""
                Return 0
            End If
            AliasLogicalPosition = LineBasePosition + AliasColumn
            AliasOut = AliasValue
        End If
    Next CurrentLine

    If LogicalLineCount < 1 OrElse LogicalNameStart < 1 OrElse _
       DeclarationEndColumn <= DeclarationStartColumn OrElse _
       LogicalNameStart + DeclarationEndColumn - _
           DeclarationStartColumn - 1 > Len(LogicalCode) OrElse _
           AliasLogicalPosition <= LogicalNameStart + _
           DeclarationEndColumn - DeclarationStartColumn - 1 Then
        AliasOut = ""
        Return 0
    End If

    PrefixCode = Left(LogicalCode, LogicalNameStart - 1)
    If ContainsCodeToken(PrefixCode, "DECLARE") = 0 OrElse _
       (ContainsCodeToken(PrefixCode, "FUNCTION") = 0 AndAlso _
        ContainsCodeToken(PrefixCode, "SUB") = 0) Then
        AliasOut = ""
        Return 0
    End If

    Return -1
End Function

Function CompSecCallArgument(ByRef SourceLine As String, _
    ByVal OpenPosition As Integer, ByVal WantedArgument As Integer, _
    ByRef ArgumentText As String) As Integer

    Dim As Integer ArgumentNumber
    Dim As Integer ArgumentStart
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer ScanPosition
    Dim As String Ch
    Dim As String NextCharacter

    ArgumentText = ""
    If OpenPosition <= 0 OrElse OpenPosition > Len(SourceLine) Then Return 0
    If WantedArgument < 1 Then Return 0
    If Mid(SourceLine, OpenPosition, 1) <> "(" Then Return 0

    ArgumentNumber = 1
    ArgumentStart = OpenPosition + 1
    ParenthesisDepth = 1
    InString = 0
    ScanPosition = OpenPosition + 1

    Do While ScanPosition <= Len(SourceLine)
        Ch = Mid(SourceLine, ScanPosition, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Ch = "\" Then
                ScanPosition += 1
            ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                NextCharacter = ""
                If ScanPosition < Len(SourceLine) Then
                    NextCharacter = Mid(SourceLine, ScanPosition + 1, 1)
                End If

                If NextCharacter = Chr(ASCII_DOUBLE_QUOTE) Then
                    ScanPosition += 1
                Else
                    InString = 0
                End If
            End If
        Else
            Select Case Ch
                Case Chr(ASCII_DOUBLE_QUOTE)
                    InString = -1
                    EscapedString = 0
                    If ScanPosition > 1 Then
                        If Mid(SourceLine, ScanPosition - 1, 1) = "!" Then
                            EscapedString = -1
                        End If
                    End If

                Case "'"
                    Return 0

                Case "("
                    ParenthesisDepth += 1

                Case ")"
                    ParenthesisDepth -= 1

                    If ParenthesisDepth = 0 Then
                        If ArgumentNumber <> WantedArgument Then Return 0
                        ArgumentText = Trim(Mid(SourceLine, ArgumentStart, _
                            ScanPosition - ArgumentStart))
                        Return -1
                    End If

                Case ","
                    If ParenthesisDepth = 1 Then
                        If ArgumentNumber = WantedArgument Then
                            ArgumentText = Trim(Mid(SourceLine, _
                                ArgumentStart, ScanPosition - ArgumentStart))
                            Return -1
                        End If

                        ArgumentNumber += 1
                        ArgumentStart = ScanPosition + 1
                    End If
            End Select
        End If

        ScanPosition += 1
    Loop

    Return 0
End Function

Function CompPtrFindMatchingParen(ByRef TextIn As String, _
    ByVal OpenPosition As Integer) As Integer

    Dim As Integer ScanPosition
    Dim As Integer ParenthesisDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Character
    Dim As String NextCharacter

    If OpenPosition < 1 OrElse OpenPosition > Len(TextIn) OrElse _
       Mid(TextIn, OpenPosition, 1) <> "(" Then
        Return 0
    End If

    ScanPosition = OpenPosition
    Do While ScanPosition <= Len(TextIn)
        Character = Mid(TextIn, ScanPosition, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Character = "\" Then
                ScanPosition += 1
            ElseIf Character = Chr(ASCII_DOUBLE_QUOTE) Then
                NextCharacter = ""
                If ScanPosition < Len(TextIn) Then
                    NextCharacter = Mid(TextIn, ScanPosition + 1, 1)
                End If
                If NextCharacter = Chr(ASCII_DOUBLE_QUOTE) Then
                    ScanPosition += 1
                Else
                    InString = 0
                End If
            End If
        Else
            Select Case Character
            Case Chr(ASCII_DOUBLE_QUOTE)
                InString = -1
                If ScanPosition > 1 AndAlso _
                   Mid(TextIn, ScanPosition - 1, 1) = "!" Then
                    EscapedString = -1
                Else
                    EscapedString = 0
                End If
            Case "'"
                Return 0
            Case "("
                ParenthesisDepth += 1
            Case ")"
                ParenthesisDepth -= 1
                If ParenthesisDepth = 0 Then Return ScanPosition
                If ParenthesisDepth < 0 Then Return 0
            End Select
        End If

        ScanPosition += 1
    Loop

    Return 0
End Function

Function CompPtrNextIntegerLiteralPointerCast( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal LineStartedInBlockComment As Integer, _
    ByRef Cursor As Integer, ByRef CastColumnOut As Integer) As Integer

    Dim As Integer ScanPosition
    Dim As Integer TokenEndPosition
    Dim As Integer OpenPosition
    Dim As Integer ClosingPosition
    Dim As Integer ArgumentPosition
    Dim As Integer ArgumentStart
    Dim As Integer ArgumentEnd
    Dim As Integer FirstComma
    Dim As Integer ExtraComma
    Dim As Integer ParenthesisDepth
    Dim As Integer LiteralStart
    Dim As Integer LiteralEnd
    Dim As Integer ExpressionTypeFound
    Dim As Integer PointerDepth
    Dim As LongInt ExpressionNodeClass
    Dim As LongInt ExpressionOperatorCode
    Dim As LongInt ExpressionSymbolId
    Dim As LongInt ExpressionDataTypeId
    Dim As LongInt ExpressionSubTypeId
    Dim As LongInt PointerBaseType
    Dim As Integer ExpressionOperatorKind
    Dim As String MaskedSource
    Dim As String SourceUpper
    Dim As String CastName
    Dim As String Character
    Dim As CompNumIntegerValue LiteralValue

    CastColumnOut = 0
    If Cursor < 1 Then Cursor = 1
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    If InStr(MaskedSource, ":") <> 0 OrElse _
       Right(Trim(MaskedSource), 1) = "_" OrElse _
       StartsWithText(Trim(MaskedSource), "#") Then
        Return 0
    End If
    SourceUpper = UCase(MaskedSource)

    For ScanPosition = Cursor To Len(SourceUpper)
        If ParserIsIdentStart(Mid(SourceUpper, ScanPosition, 1)) = 0 Then _
            Continue For

        If ScanPosition > 1 Then
            Character = Mid(SourceUpper, ScanPosition - 1, 1)
            If IsCodeIdentifierChar(Character) <> 0 OrElse _
               Character = "." OrElse Character = ">" Then
                Continue For
            End If
        End If

        TokenEndPosition = ScanPosition + 1
        Do While TokenEndPosition <= Len(SourceUpper)
            If ParserIsIdentChar( _
                Mid(SourceUpper, TokenEndPosition, 1)) = 0 Then Exit Do
            TokenEndPosition += 1
        Loop
        CastName = Mid(SourceUpper, ScanPosition, _
            TokenEndPosition - ScanPosition)
        If CastName <> "CAST" AndAlso CastName <> "CPTR" Then _
            Continue For

        OpenPosition = TokenEndPosition
        Do While OpenPosition <= Len(SourceUpper)
            Character = Mid(SourceUpper, OpenPosition, 1)
            If Character <> " " AndAlso _
               Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            OpenPosition += 1
        Loop
        If OpenPosition > Len(SourceUpper) OrElse _
           Mid(SourceUpper, OpenPosition, 1) <> "(" Then
            Continue For
        End If

        ClosingPosition = CompPtrFindMatchingParen( _
            MaskedSource, OpenPosition)
        If ClosingPosition <= OpenPosition Then Continue For

        FirstComma = 0
        ExtraComma = 0
        ParenthesisDepth = 0
        For ArgumentPosition = OpenPosition + 1 To ClosingPosition - 1
            Character = Mid(MaskedSource, ArgumentPosition, 1)
            Select Case Character
            Case "("
                ParenthesisDepth += 1
            Case ")"
                ParenthesisDepth -= 1
                If ParenthesisDepth < 0 Then Exit For
            Case ","
                If ParenthesisDepth = 0 Then
                    If FirstComma = 0 Then
                        FirstComma = ArgumentPosition
                    Else
                        ExtraComma = ArgumentPosition
                        Exit For
                    End If
                End If
            End Select
        Next ArgumentPosition
        If ParenthesisDepth <> 0 OrElse ExtraComma <> 0 Then Continue For

        If CastName = "CAST" Then
            If FirstComma = 0 Then Continue For
            ArgumentStart = FirstComma + 1
            ArgumentEnd = ClosingPosition
        ElseIf FirstComma <> 0 Then
            ArgumentStart = FirstComma + 1
            ArgumentEnd = ClosingPosition
        Else
            ArgumentStart = OpenPosition + 1
            ArgumentEnd = ClosingPosition
        End If

        CompNumTrimSourceRange SourceLine, ArgumentStart, ArgumentEnd
        If ArgumentStart >= ArgumentEnd Then Continue For
        LiteralStart = ArgumentStart
        LiteralEnd = ArgumentEnd
        If CompNumParseIntegerValueLiteral( _
           SourceLine, LiteralStart, LiteralEnd, LiteralValue) = 0 Then
            Continue For
        End If

        ExpressionTypeFound = _
            FblintSemanticExpressionCompilerTypeAtRange( _
                FilePath, LineNumber, ScanPosition - 1, ClosingPosition, _
                ExpressionNodeClass, ExpressionOperatorCode, _
                ExpressionSymbolId, ExpressionDataTypeId, _
                ExpressionSubTypeId, ExpressionOperatorKind)
        If ExpressionTypeFound = 0 Then Continue For
        If FblintSemanticCompilerPointerTypeInfo( _
           ExpressionDataTypeId, PointerBaseType, PointerDepth) = 0 Then _
            Continue For

        CastColumnOut = ScanPosition
        Cursor = ClosingPosition + 1
        Return -1
    Next ScanPosition

    Cursor = Len(SourceUpper) + 1
    Return 0
End Function

Declare Sub CompAdd(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByRef Category As String, _
    ByRef Message As String, SeenRules() As ComprehensiveRuleSeen, _
    ByRef SeenRuleCount As Integer)

' -------------------------------------------------------------------------
' Pointer conversion and memory operations
' -------------------------------------------------------------------------

Sub CompPtrCheckIntegerLiteralPointerCasts( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal LineStartedInBlockComment As Integer, _
    SeenRules() As ComprehensiveRuleSeen, _
    ByRef SeenRuleCount As Integer)

    Dim As Integer Cursor
    Dim As Integer CastColumn
    Dim As String Message

    Cursor = 1
    Message = "integer literal is cast to a pointer; distinguish a null pointer from an intentional absolute address and document platform-specific values."
    Do While CompPtrNextIntegerLiteralPointerCast( _
        FilePath, LineNumber, SourceLine, LineStartedInBlockComment, _
        Cursor, CastColumn) <> 0
        CompAdd FilePath, CInt(LineNumber), CastColumn, "FBL-PTR-014", _
            "ptr", Message, SeenRules(), SeenRuleCount
    Loop
End Sub

Function CompPtrRawMemSetNonTrivial(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer CallStart
    Dim As Integer ClosePosition
    Dim As Integer FirstComma
    Dim As Integer I
    Dim As Integer OpenPosition
    Dim As LongInt SymbolClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt SourceDeclarationState
    Dim As LongInt SymbolId
    Dim As LongInt SymbolDataTypeId
    Dim As LongInt SymbolSubTypeId
    Dim As LongInt VariableSymbolId
    Dim As LongInt VariableDataTypeId
    Dim As LongInt VariableSubTypeId
    Dim As String MaskedSource
    Dim As String ProcedureName
    Dim As String TargetName
    Dim As String TargetText
    Dim As String VariableKind
    Dim As String WorkText

    If FblintSemanticAuthoritative = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    WorkText = UCase(TrimCodeWhitespace(MaskedSource))
    If WorkText <> CodeUpper OrElse _
       CodeStartsWithKeyword(WorkText, "MEMSET") = 0 Then
        Return 0
    End If

    CallStart = 1
    Do While CallStart <= Len(SourceLine)
        Select Case Mid(SourceLine, CallStart, 1)
        Case " ", Chr(ASCII_HORIZONTAL_TAB)
            CallStart += 1
        Case Else
            Exit Do
        End Select
    Loop

    If Mid(WorkText, 1, Len("MEMSET")) <> "MEMSET" Then Return 0
    OpenPosition = Len("MEMSET") + 1
    Do While OpenPosition <= Len(WorkText)
        Select Case Mid(WorkText, OpenPosition, 1)
        Case " ", Chr(ASCII_HORIZONTAL_TAB)
            OpenPosition += 1
        Case Else
            Exit Do
        End Select
    Loop

    If OpenPosition > Len(WorkText) OrElse _
       Mid(WorkText, OpenPosition, 1) <> "(" Then
        Return 0
    End If

    ClosePosition = CompPtrFindMatchingParen(WorkText, OpenPosition)
    If ClosePosition <> Len(WorkText) Then Return 0

    FirstComma = InStr(OpenPosition + 1, WorkText, ",")
    If FirstComma = 0 OrElse FirstComma >= ClosePosition Then Return 0

    TargetText = Trim(Mid(WorkText, OpenPosition + 1, _
        FirstComma - OpenPosition - 1))
    If Len(TargetText) < 2 OrElse Left(TargetText, 1) <> "@" Then
        Return 0
    End If

    TargetName = Mid(TargetText, 2)
    If ProjectIndexIsIdentStart(Left(TargetName, 1)) = 0 Then Return 0
    For I = 1 To Len(TargetName)
        If IsCodeIdentifierChar(Mid(TargetName, I, 1)) = 0 Then Return 0
    Next I

    SymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, LineNumber, CallStart - 1, _
        CallStart - 1 + Len("MEMSET"))
    If SymbolId <= 0 OrElse _
       FblintSemanticSymbolCompilerAttributesForId(SymbolId, _
           SymbolClassId, SymbolAttributes, ProcedureAttributes, _
           SymbolDataTypeId, SymbolSubTypeId) = 0 OrElse _
       SymbolClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        Return 0
    End If

    ' A same-named source procedure can have different memory semantics.
    SourceDeclarationState = _
        FblintSemanticSymbolRootDeclarationState(SymbolId)
    If SourceDeclarationState <> 0 Then Return 0

    ProcedureName = FblintSemanticProcedureNameAtLine( _
        FilePath, LineNumber)
    If FblintSemanticVariableInfoForScope(ProcedureName, TargetName, _
       VariableSymbolId, VariableDataTypeId, VariableSubTypeId, _
       VariableKind) = 0 Then
        Return 0
    End If

    If VariableKind = "dynamic-string" Then Return -1
    If VariableKind <> "aggregate" OrElse VariableSubTypeId <= 0 Then
        Return 0
    End If

    Return FblintSemanticTypeHasLifetimeOperation(VariableSubTypeId)
End Function

Sub CompPtrStripOuterParentheses(ByRef ExpressionText As String)

    Dim As Integer ClosingPosition

    ExpressionText = Trim(ExpressionText)
    Do While Len(ExpressionText) >= 2 AndAlso _
             Left(ExpressionText, 1) = "("
        ClosingPosition = CompPtrFindMatchingParen(ExpressionText, 1)
        If ClosingPosition <> Len(ExpressionText) Then Exit Do
        ExpressionText = Trim(Mid(ExpressionText, 2, _
            Len(ExpressionText) - 2))
    Loop
End Sub

Function CompPtrIsAllocatorCall(ByRef ExpressionText As String) As Integer

    Dim As Integer OpenPosition
    Dim As Integer ClosingPosition
    Dim As String WorkText

    WorkText = Trim(ExpressionText)
    If CompStarts(WorkText, "ALLOCATE(") Then
        OpenPosition = 9
    ElseIf CompStarts(WorkText, "CALLOCATE(") Then
        OpenPosition = 10
    ElseIf CompStarts(WorkText, "REALLOCATE(") Then
        OpenPosition = 11
    Else
        Return 0
    End If

    ClosingPosition = CompPtrFindMatchingParen(WorkText, OpenPosition)
    If ClosingPosition = Len(WorkText) Then Return -1

    Return 0
End Function

Function CompPtrIsAllocatorResultOperand(ByRef OperandText As String) _
    As Integer

    Dim As Integer PeelCount
    Dim As Integer ClosingPosition
    Dim As String WorkText
    Dim As String AllocatorArgument

    WorkText = UCase(Trim(OperandText))
    PeelCount = 0
    Do While PeelCount <= 4
        CompPtrStripOuterParentheses WorkText

        If CompPtrIsAllocatorCall(WorkText) Then Return -1

        If CompStarts(WorkText, "CPTR(") OrElse _
           CompStarts(WorkText, "CAST(") Then
            ClosingPosition = CompPtrFindMatchingParen(WorkText, 5)
            If ClosingPosition <> Len(WorkText) Then Return 0
            If CompSecCallArgument(WorkText, 5, 2, _
                AllocatorArgument) = 0 Then
                Return 0
            End If
            WorkText = UCase(Trim(AllocatorArgument))
            PeelCount += 1
        Else
            Return 0
        End If
    Loop

    Return 0
End Function

Function CompPtrAllocationOffsetExpression(ByRef ExpressionText As String, _
    ByVal SemanticOperatorCode As LongInt) As Integer

    Dim As Integer ScanPosition
    Dim As Integer ParenthesisDepth
    Dim As Integer BracketDepth
    Dim As Integer BraceDepth
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer OperatorCount
    Dim As Integer OperatorPosition
    Dim As Integer PreviousPosition
    Dim As Integer IsUnaryOperator
    Dim As String Character
    Dim As String PreviousCharacter
    Dim As String LeftOperand
    Dim As String RightOperand
    Dim As String WorkText
    Dim As String SourceOperator
    Dim As String NextCharacter

    WorkText = Trim(ExpressionText)
    CompPtrStripOuterParentheses WorkText
    If Len(WorkText) = 0 Then Return 0

    For ScanPosition = 1 To Len(WorkText)
        Character = Mid(WorkText, ScanPosition, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso Character = "\" Then
                ScanPosition += 1
            ElseIf Character = Chr(ASCII_DOUBLE_QUOTE) Then
                NextCharacter = ""
                If ScanPosition < Len(WorkText) Then
                    NextCharacter = Mid(WorkText, ScanPosition + 1, 1)
                End If
                If NextCharacter = Chr(ASCII_DOUBLE_QUOTE) Then
                    ScanPosition += 1
                Else
                    InString = 0
                End If
            End If
            Continue For
        End If

        Select Case Character
        Case Chr(ASCII_DOUBLE_QUOTE)
            InString = -1
            If ScanPosition > 1 AndAlso _
               Mid(WorkText, ScanPosition - 1, 1) = "!" Then
                EscapedString = -1
            Else
                EscapedString = 0
            End If
        Case "'"
            Return 0
        Case "("
            ParenthesisDepth += 1
        Case ")"
            ParenthesisDepth -= 1
            If ParenthesisDepth < 0 Then Return 0
        Case "["
            BracketDepth += 1
        Case "]"
            BracketDepth -= 1
            If BracketDepth < 0 Then Return 0
        Case "{"
            BraceDepth += 1
        Case "}"
            BraceDepth -= 1
            If BraceDepth < 0 Then Return 0
        Case "+", "-"
            If ParenthesisDepth <> 0 OrElse BracketDepth <> 0 OrElse _
               BraceDepth <> 0 Then
                Continue For
            End If

            PreviousPosition = ScanPosition - 1
            Do While PreviousPosition >= 1
                PreviousCharacter = Mid(WorkText, PreviousPosition, 1)
                If PreviousCharacter <> " " AndAlso _
                   PreviousCharacter <> Chr(ASCII_HORIZONTAL_TAB) Then
                    Exit Do
                End If
                PreviousPosition -= 1
            Loop

            IsUnaryOperator = 0
            If PreviousPosition < 1 Then
                IsUnaryOperator = -1
            Else
                PreviousCharacter = Mid(WorkText, PreviousPosition, 1)
                If InStr("(,[{+-*/\^&=<>:", PreviousCharacter) <> 0 Then
                    IsUnaryOperator = -1
                End If
            End If

            If IsUnaryOperator = 0 Then
                OperatorCount += 1
                OperatorPosition = ScanPosition
                If OperatorCount > 1 Then Return 0
            End If
        End Select
    Next ScanPosition

    If InString <> 0 OrElse ParenthesisDepth <> 0 OrElse _
       BracketDepth <> 0 OrElse BraceDepth <> 0 OrElse _
       OperatorCount <> 1 Then
        Return 0
    End If

    SourceOperator = Mid(WorkText, OperatorPosition, 1)
    If SemanticOperatorCode = FBLINT_SEMANTIC_OPERATOR_ADD Then
        If SourceOperator <> "+" AndAlso SourceOperator <> "-" Then Return 0
    ElseIf SemanticOperatorCode = FBLINT_SEMANTIC_OPERATOR_SUB Then
        If SourceOperator <> "-" Then Return 0
    Else
        Return 0
    End If

    LeftOperand = Trim(Left(WorkText, OperatorPosition - 1))
    RightOperand = Trim(Mid(WorkText, OperatorPosition + 1))
    If Len(LeftOperand) = 0 OrElse Len(RightOperand) = 0 Then Return 0

    If SemanticOperatorCode = FBLINT_SEMANTIC_OPERATOR_SUB OrElse _
       SourceOperator = "-" Then
        Return CompPtrIsAllocatorResultOperand(LeftOperand)
    End If

    If CompPtrIsAllocatorResultOperand(LeftOperand) OrElse _
       CompPtrIsAllocatorResultOperand(RightOperand) Then
        Return -1
    End If

    Return 0
End Function

Function CompPtrMisplacedAllocationArithmetic(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef RuleLineText As String, ByRef CodeUpper As String, _
    ByVal LineStartedInBlockComment As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt OperatorCode
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As Integer CharacterIndex
    Dim As String ExpressionText

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       Len(RuleLineText) <> Len(SourceLine) OrElse _
       InStr(CodeUpper, ":") <> 0 OrElse _
       Right(Trim(CodeUpper), 1) = "_" Then
        Return 0
    End If

    For CharacterIndex = 1 To Len(SourceLine)
        If Asc(Mid(SourceLine, CharacterIndex, 1)) > 127 Then Return 0
    Next CharacterIndex

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        StartColumn = FblintSemanticExpressionSpans(SpanIndex).StartColumn
        EndColumn = FblintSemanticExpressionSpans(SpanIndex).EndColumn
        If StartColumn >= 0 AndAlso EndColumn > StartColumn AndAlso _
           EndColumn <= Len(SourceLine) AndAlso _
           FblintSemanticExpressionPointerBinaryOperatorAtRange( _
               FilePath, LineNumber, StartColumn, EndColumn, _
               OperatorCode) Then
            ExpressionText = Mid(SourceLine, StartColumn + 1, _
                EndColumn - StartColumn)
            If CompPtrAllocationOffsetExpression(ExpressionText, _
                OperatorCode) Then
                Return -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Return 0
End Function

Function CompPtrMultiLevelAnyConversion(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByRef CodeUpper As String) As Integer

    Dim As Integer EqualPos
    Dim As Integer CodeStartPosition
    Dim As Integer RightStartPosition
    Dim As Integer LeftPointerDepth
    Dim As Integer RightPointerDepth
    Dim As LongInt LeftStartColumn
    Dim As LongInt RightStartColumn
    Dim As LongInt LeftBaseTypeCode
    Dim As LongInt RightBaseTypeCode
    Dim As LongInt LeftDataTypeId
    Dim As LongInt LeftSubTypeId
    Dim As LongInt RightDataTypeId
    Dim As LongInt RightSubTypeId
    Dim As LongInt LeftSymbolId
    Dim As LongInt RightSymbolId
    Dim As LongInt LeftBindingSymbolId
    Dim As LongInt RightBindingSymbolId
    Dim As String MaskedSource
    Dim As String LeftText
    Dim As String RightText
    Dim As String LeftName
    Dim As String RightName
    Dim As String FollowingChar
    Dim As String ProcedureName
    Dim As String LeftTypeKind
    Dim As String RightTypeKind

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    If CodeUpper <> UCase(TrimCodeWhitespace(MaskedSource)) Then Return 0

    CodeStartPosition = 1
    Do While CodeStartPosition <= Len(MaskedSource)
        FollowingChar = Mid(MaskedSource, CodeStartPosition, 1)
        If FollowingChar <> " " AndAlso FollowingChar <> Chr(9) Then Exit Do
        CodeStartPosition += 1
    Loop
    If CodeStartPosition > Len(MaskedSource) Then Return 0

    EqualPos = ParserFindTopLevelAssignmentEqual(CodeUpper)
    If EqualPos <= 1 OrElse EqualPos >= Len(CodeUpper) Then Return 0

    LeftText = Trim(Left(CodeUpper, EqualPos - 1))
    RightText = Trim(Mid(CodeUpper, EqualPos + 1))
    If Len(LeftText) = 0 OrElse Len(RightText) = 0 Then Return 0

    LeftName = ProjectIndexFirstIdentifier(LeftText)
    RightName = ProjectIndexFirstIdentifier(RightText)
    If Len(LeftName) = 0 OrElse LeftText <> LeftName OrElse _
       Len(RightName) = 0 OrElse RightText <> RightName Then
        Return 0
    End If

    RightStartPosition = EqualPos + 1
    Do While RightStartPosition <= Len(CodeUpper)
        FollowingChar = Mid(CodeUpper, RightStartPosition, 1)
        If FollowingChar <> " " AndAlso FollowingChar <> Chr(9) Then Exit Do
        RightStartPosition += 1
    Loop
    If RightStartPosition > Len(CodeUpper) Then Return 0

    LeftStartColumn = CodeStartPosition - 1
    RightStartColumn = CodeStartPosition + RightStartPosition - 2
    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If ProcedureName = "ambiguous" Then Return 0

    If FblintSemanticVariableInfoForScope(ProcedureName, LeftName, _
       LeftSymbolId, LeftDataTypeId, LeftSubTypeId, LeftTypeKind) = 0 OrElse _
       LeftTypeKind <> "pointer" OrElse _
       FblintSemanticVariableInfoForScope(ProcedureName, RightName, _
       RightSymbolId, RightDataTypeId, RightSubTypeId, RightTypeKind) = 0 OrElse _
       RightTypeKind <> "pointer" Then
        Return 0
    End If

    LeftBindingSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, LineNumber, LeftStartColumn, _
        LeftStartColumn + Len(LeftName))
    RightBindingSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, LineNumber, RightStartColumn, _
        RightStartColumn + Len(RightName))
    If LeftBindingSymbolId <= 0 OrElse _
       LeftBindingSymbolId <> LeftSymbolId OrElse _
       RightBindingSymbolId <= 0 OrElse _
       RightBindingSymbolId <> RightSymbolId Then
        Return 0
    End If

    If FblintSemanticCompilerPointerTypeInfo(LeftDataTypeId, _
       LeftBaseTypeCode, LeftPointerDepth) = 0 OrElse _
       FblintSemanticCompilerPointerTypeInfo(RightDataTypeId, _
       RightBaseTypeCode, RightPointerDepth) = 0 Then
        Return 0
    End If

    If LeftPointerDepth = RightPointerDepth Then Return 0
    If (LeftBaseTypeCode = _
            FBLINT_SEMANTIC_FBC_DATATYPE_VOID AndAlso _
        RightBaseTypeCode <> _
            FBLINT_SEMANTIC_FBC_DATATYPE_VOID) OrElse _
       (RightBaseTypeCode = _
            FBLINT_SEMANTIC_FBC_DATATYPE_VOID AndAlso _
        LeftBaseTypeCode <> _
            FBLINT_SEMANTIC_FBC_DATATYPE_VOID) Then
        Return -1
    End If

    Return 0
End Function

Function CompAssertArgumentIsConstant(ByRef ArgumentText As String) As Integer

    Dim As CompNumIntegerValue LiteralValue
    Dim As String ArgumentUpper

    ArgumentUpper = TrimUpperCode(ArgumentText)
    If ArgumentUpper = "TRUE" OrElse ArgumentUpper = "FALSE" Then Return -1
    If Len(ArgumentUpper) = 0 Then Return 0

    If CompNumParseIntegerValueLiteral(ArgumentUpper, 1, _
        Len(ArgumentUpper) + 1, LiteralValue) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function CompAssertArgumentCallsPersistentWriter( _
    ByRef ArgumentText As String) As Integer

    Dim As Integer I
    Dim As Integer NameStart
    Dim As Integer NameEnd
    Dim As Integer AfterName
    Dim As Integer EscapedString
    Dim As Integer BeforePosition
    Dim As String Ch
    Dim As String BeforeChar
    Dim As String NameText

    I = 1

    Do While I <= Len(ArgumentText)
        Ch = Mid(ArgumentText, I, 1)

        If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            EscapedString = 0
            If I > 1 AndAlso Mid(ArgumentText, I - 1, 1) = "!" Then
                EscapedString = -1
            End If
            I += 1

            Do While I <= Len(ArgumentText)
                Ch = Mid(ArgumentText, I, 1)

                If EscapedString <> 0 AndAlso Ch = Chr(92) Then
                    I += 2
                ElseIf Ch = Chr(ASCII_DOUBLE_QUOTE) Then
                    If I < Len(ArgumentText) AndAlso _
                       Mid(ArgumentText, I + 1, 1) = _
                           Chr(ASCII_DOUBLE_QUOTE) Then
                        I += 2
                    Else
                        I += 1
                        Exit Do
                    End If
                Else
                    I += 1
                End If
            Loop

            Continue Do
        End If

        If Ch = "'" Then Exit Do

        If ProjectIndexIsIdentStart(Ch) <> 0 Then
            NameStart = I
            I += 1

            Do While I <= Len(ArgumentText)
                Ch = Mid(ArgumentText, I, 1)
                If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
                I += 1
            Loop

            NameEnd = I
            NameText = UCase(Mid(ArgumentText, NameStart, _
                NameEnd - NameStart))
            If NameText = "REM" Then Exit Do

            AfterName = NameEnd
            If AfterName <= Len(ArgumentText) Then
                If InStr("$%&!#", Mid(ArgumentText, AfterName, 1)) <> 0 Then
                    AfterName += 1
                End If
            End If

            Do While AfterName <= Len(ArgumentText)
                Ch = Mid(ArgumentText, AfterName, 1)
                If Ch <> " " AndAlso Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
                AfterName += 1
            Loop

            BeforePosition = NameStart - 1
            BeforeChar = ""
            If BeforePosition >= 1 Then
                BeforeChar = Mid(ArgumentText, BeforePosition, 1)
            End If
            If BeforeChar = ">" AndAlso BeforePosition > 1 Then
                If Mid(ArgumentText, BeforePosition - 1, 1) = "-" Then
                    BeforeChar = ":"
                End If
            End If

            If BeforeChar <> "." AndAlso BeforeChar <> ":" AndAlso _
               BeforeChar <> ">" AndAlso _
               AfterName <= Len(ArgumentText) AndAlso _
               Mid(ArgumentText, AfterName, 1) = "(" AndAlso _
               ProjectIndexFunctionHasPersistentWrite(NameText) Then
                Return -1
            End If
        Else
            I += 1
        End If
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' File descriptors and close-on-exec
' -------------------------------------------------------------------------

Function CompSecKnownFdFlag(ByRef NameText As String) As Integer
    Select Case UCase(NameText)
        Case "O_ACCMODE", "O_RDONLY", "O_WRONLY", "O_RDWR", _
             "O_CREAT", "O_EXCL", "O_NOCTTY", "O_TRUNC", "O_APPEND", _
             "O_NONBLOCK", "O_NDELAY", "O_CLOEXEC", "O_SYNC", _
             "O_FSYNC", "O_ASYNC", "O_DIRECTORY", "O_NOFOLLOW", _
             "O_DIRECT", "O_NOATIME", "O_PATH", "O_DSYNC", _
             "O_RSYNC", "O_LARGEFILE", "O_TMPFILE", _
             "SOCK_CLOEXEC", "SOCK_NONBLOCK", "SOCK_STREAM", _
             "SOCK_DGRAM", "SOCK_SEQPACKET", "SOCK_RAW", "SOCK_RDM", _
             "SOCK_DCCP", "SOCK_PACKET", "EPOLL_CLOEXEC", _
             "IN_CLOEXEC", "IN_NONBLOCK", "MFD_CLOEXEC", _
             "MFD_ALLOW_SEALING", "MFD_HUGETLB", "MFD_NOEXEC_SEAL", _
             "MFD_EXEC"
            Return -1
    End Select

    Return 0
End Function

Function CompSecFlagExpressionIsInspectable(ByRef ArgumentText As String) _
    As Integer

    Dim As Integer I
    Dim As Integer TokenStart
    Dim As Integer SawFlagName
    Dim As Integer SawUnknownName
    Dim As String CodeUpper
    Dim As String Ch
    Dim As String TokenText

    CodeUpper = TrimUpperCode(ArgumentText)
    If CodeUpper = "0" Then Return -1
    If Len(CodeUpper) = 0 Then Return 0

    SawFlagName = 0
    I = 1

    Do While I <= Len(CodeUpper)
        Ch = Mid(CodeUpper, I, 1)

        If ((Ch >= "A" AndAlso Ch <= "Z") OrElse Ch = "_") Then
            TokenStart = I
            I += 1

            Do While I <= Len(CodeUpper)
                Ch = Mid(CodeUpper, I, 1)
                If IsCodeIdentifierChar(Ch) = 0 Then Exit Do
                I += 1
            Loop

            TokenText = Mid(CodeUpper, TokenStart, I - TokenStart)

            Select Case TokenText
                Case "OR"
                    ' Or combines independent POSIX flag bits.

                Case "AND", "NOT", "XOR", "ORELSE", "ANDALSO"
                    Return 0

                Case Else
                    If CompSecKnownFdFlag(TokenText) Then
                        SawFlagName = -1
                    Else
                        SawUnknownName = -1
                    End If
            End Select

            Continue Do
        End If

        If Ch >= "0" AndAlso Ch <= "9" Then
            If Ch <> "0" Then Return 0
        ElseIf Ch <> " " AndAlso Ch <> Chr(ASCII_HORIZONTAL_TAB) AndAlso _
               Ch <> "(" AndAlso Ch <> ")" Then
            Return 0
        End If

        I += 1
    Loop

    If SawUnknownName Then Return 1
    Return SawFlagName
End Function

Function CompSecFopenModeNeedsCloexec(ByRef ModeArgument As String) _
    As Integer

    Dim As Integer I
    Dim As Integer ClosingQuote
    Dim As String Ch
    Dim As String ModeText

    ModeArgument = Trim(ModeArgument)
    If Len(ModeArgument) < 2 Then Return 0
    If Left(ModeArgument, 1) <> Chr(ASCII_DOUBLE_QUOTE) Then Return 0

    ModeText = ""
    ClosingQuote = 0
    I = 2

    Do While I <= Len(ModeArgument)
        Ch = Mid(ModeArgument, I, 1)

        If Ch = Chr(ASCII_DOUBLE_QUOTE) Then
            If I < Len(ModeArgument) AndAlso _
               Mid(ModeArgument, I + 1, 1) = Chr(ASCII_DOUBLE_QUOTE) Then
                ModeText += Ch
                I += 2
            Else
                ClosingQuote = I
                Exit Do
            End If
        Else
            ModeText += Ch
            I += 1
        End If
    Loop

    If ClosingQuote = 0 Then Return 0
    If Len(Trim(Mid(ModeArgument, ClosingQuote + 1))) <> 0 Then Return 0
    If InStr(ModeText, "e") <> 0 Then Return 0
    Return -1
End Function

Function CompSecCloseExecMessage(ByRef ApiKind As String) As String
    Select Case ApiKind
        Case "open", "openat"
            Return "POSIX open call lacks a visible `O_CLOEXEC` flag."
        Case "creat"
            Return "`creat` cannot set close-on-exec; use `open` with `O_CLOEXEC`."
        Case "dup"
            Return "`dup` clears close-on-exec; use `fcntl` with `F_DUPFD_CLOEXEC`."
        Case "accept"
            Return "`accept` cannot set close-on-exec atomically; use `accept4` with `SOCK_CLOEXEC`."
        Case "accept4"
            Return "`accept4` flags lack a visible `SOCK_CLOEXEC` value."
        Case "fopen"
            Return "`fopen` mode lacks the lowercase `e` close-on-exec character."
        Case "epoll_create"
            Return "`epoll_create` cannot set close-on-exec; use `epoll_create1` with `EPOLL_CLOEXEC`."
        Case "epoll_create1"
            Return "`epoll_create1` flags lack a visible `EPOLL_CLOEXEC` value."
        Case "inotify_init"
            Return "`inotify_init` cannot set close-on-exec; use `inotify_init1` with `IN_CLOEXEC`."
        Case "inotify_init1"
            Return "`inotify_init1` flags lack a visible `IN_CLOEXEC` value."
        Case "memfd_create"
            Return "`memfd_create` flags lack a visible `MFD_CLOEXEC` value."
        Case "pipe"
            Return "`pipe` cannot set close-on-exec atomically; use `pipe2` with `O_CLOEXEC`."
        Case "pipe2"
            Return "`pipe2` flags lack a visible `O_CLOEXEC` value."
        Case "socket"
            Return "`socket` type lacks a visible `SOCK_CLOEXEC` value."
    End Select

    Return ""
End Function

Function CompSecCloseExecCallNeedsWarning(ByRef SourceLine As String, _
    ByVal OpenPosition As Integer, ByRef ApiKind As String) As Integer

    Dim As Integer ArgumentNumber
    Dim As Integer FlagExpressionStatus
    Dim As String ArgumentText
    Dim As String FlagName
    Dim As String FirstArgument

    If CompSecCallArgument(SourceLine, OpenPosition, 1, FirstArgument) = 0 Then
        Return 0
    End If

    Select Case ApiKind
        Case "creat", "dup", "accept", "epoll_create", _
             "inotify_init", "pipe"
            Return -1

        Case "fopen"
            If CompSecCallArgument(SourceLine, OpenPosition, 2, _
                                   ArgumentText) = 0 Then Return 0
            Return CompSecFopenModeNeedsCloexec(ArgumentText)

        Case "open", "pipe2"
            ArgumentNumber = 2
            FlagName = "O_CLOEXEC"

        Case "openat"
            ArgumentNumber = 3
            FlagName = "O_CLOEXEC"

        Case "socket"
            ArgumentNumber = 2
            FlagName = "SOCK_CLOEXEC"

        Case "accept4"
            ArgumentNumber = 4
            FlagName = "SOCK_CLOEXEC"

        Case "epoll_create1"
            ArgumentNumber = 1
            FlagName = "EPOLL_CLOEXEC"

        Case "inotify_init1"
            ArgumentNumber = 1
            FlagName = "IN_CLOEXEC"

        Case "memfd_create"
            ArgumentNumber = 2
            FlagName = "MFD_CLOEXEC"

        Case Else
            Return 0
    End Select

    If CompSecCallArgument(SourceLine, OpenPosition, ArgumentNumber, _
                           ArgumentText) = 0 Then Return 0

    FlagExpressionStatus = CompSecFlagExpressionIsInspectable(ArgumentText)
    If FlagExpressionStatus = 0 Then Return 0
    If ContainsCodeToken(TrimUpperCode(ArgumentText), FlagName) Then Return 0
    If FlagExpressionStatus < 0 Then Return -1
    Return 0
End Function

Function CompSecCloseExecFinding(ByRef SourceLine As String, _
    ByRef CodeUpper As String) As String

    Dim As Integer ScanPosition
    Dim As Integer OpenPosition
    Dim As String ApiKind
    Dim As String Message

    If TargetInList("linux,android") = 0 Then Return ""
    If CompLineLooksDeclarationOnly(CodeUpper) Then Return ""

    ScanPosition = 1

    Do While CompNextKnownDirectCall(SourceLine, ScanPosition, _
                                      ApiKind, OpenPosition)
        If CompSecCloseExecCallNeedsWarning(SourceLine, OpenPosition, _
                                             ApiKind) Then
            Message = CompSecCloseExecMessage(ApiKind)
            If Len(Message) <> 0 Then Return Message
        End If
    Loop

    Return ""
End Function

Function CompPtrProcedureAddressIntegerCast(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal LineStartedInBlockComment As Integer, _
    ByRef TargetTypeCodeOut As Integer, _
    ByRef CastColumnOut As Integer) As Integer

    Dim As Integer ScanPosition
    Dim As Integer TokenEndPosition
    Dim As Integer OpenPosition
    Dim As Integer ClosingPosition
    Dim As Integer CommaPosition
    Dim As Integer OperandStartPosition
    Dim As Integer OperandEndPosition
    Dim As Integer ArgumentNumber
    Dim As Integer TargetTypeCode
    Dim As String MaskedSource
    Dim As String SourceUpper
    Dim As String CastName
    Dim As String TargetTypeName
    Dim As String OperandText
    Dim As String Character

    TargetTypeCodeOut = 0
    CastColumnOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       LineStartedInBlockComment <> 0 OrElse _
       ParserSourceLineIsAscii(SourceLine) = 0 Then
        Return 0
    End If

    MaskedSource = StripStringsAndComments(SourceLine)
    If InStr(MaskedSource, ":") <> 0 OrElse _
       Right(Trim(MaskedSource), 1) = "_" OrElse _
       StartsWithText(Trim(MaskedSource), "#") Then
        Return 0
    End If
    SourceUpper = UCase(MaskedSource)

    For ScanPosition = 1 To Len(SourceUpper)
        If IsCodeIdentifierChar(Mid(SourceUpper, ScanPosition, 1)) = 0 Then _
            Continue For
        If ScanPosition > 1 AndAlso _
           IsCodeIdentifierChar(Mid(SourceUpper, ScanPosition - 1, 1)) Then
            Continue For
        End If

        TokenEndPosition = ScanPosition
        Do While TokenEndPosition <= Len(SourceUpper)
            If IsCodeIdentifierChar( _
                Mid(SourceUpper, TokenEndPosition, 1)) = 0 Then Exit Do
            TokenEndPosition += 1
        Loop
        CastName = Mid(SourceUpper, ScanPosition, _
            TokenEndPosition - ScanPosition)

        Select Case CastName
        Case "CAST"
            TargetTypeCode = 0
            ArgumentNumber = 2
        Case "CBYTE"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_BYTE
            ArgumentNumber = 1
        Case "CUBYTE"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_UBYTE
            ArgumentNumber = 1
        Case "CSHORT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_SHORT
            ArgumentNumber = 1
        Case "CUSHORT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_USHORT
            ArgumentNumber = 1
        Case "CINT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_INTEGER
            ArgumentNumber = 1
        Case "CUINT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_UINTEGER
            ArgumentNumber = 1
        Case "CLNG"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_LONG
            ArgumentNumber = 1
        Case "CULNG"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_ULONG
            ArgumentNumber = 1
        Case "CLNGINT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_LONGINT
            ArgumentNumber = 1
        Case "CULNGINT"
            TargetTypeCode = FBLINT_SEMANTIC_TYPE_ULONGINT
            ArgumentNumber = 1
        Case Else
            Continue For
        End Select

        OpenPosition = TokenEndPosition
        Do While OpenPosition <= Len(SourceUpper)
            Character = Mid(SourceUpper, OpenPosition, 1)
            If Character <> " " AndAlso _
               Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            OpenPosition += 1
        Loop
        If OpenPosition > Len(SourceUpper) OrElse _
           Mid(SourceUpper, OpenPosition, 1) <> "(" Then
            Continue For
        End If

        ClosingPosition = CompPtrFindMatchingParen( _
            MaskedSource, OpenPosition)
        If ClosingPosition <= OpenPosition Then Continue For

        If CastName = "CAST" Then
            CommaPosition = InStr(OpenPosition + 1, SourceUpper, ",")
            If CommaPosition <= OpenPosition OrElse _
               CommaPosition >= ClosingPosition Then
                Continue For
            End If

            TargetTypeName = Trim(Mid(SourceUpper, OpenPosition + 1, _
                CommaPosition - OpenPosition - 1))
            TargetTypeCode = FblintSemanticSourceTypeCode(TargetTypeName)
            If TargetTypeCode = 0 OrElse _
               TargetTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN Then
                Continue For
            End If
        End If

        If CompSecCallArgument(MaskedSource, OpenPosition, _
           ArgumentNumber, OperandText) = 0 OrElse _
           Len(OperandText) = 0 Then
            Continue For
        End If

        If CastName = "CAST" Then
            OperandStartPosition = CommaPosition + 1
        Else
            OperandStartPosition = OpenPosition + 1
        End If
        Do While OperandStartPosition < ClosingPosition
            Character = Mid(MaskedSource, OperandStartPosition, 1)
            If Character <> " " AndAlso _
               Character <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            OperandStartPosition += 1
        Loop

        OperandEndPosition = OperandStartPosition + Len(OperandText)
        If OperandStartPosition >= ClosingPosition OrElse _
           OperandEndPosition <> ClosingPosition OrElse _
           Mid(MaskedSource, OperandStartPosition, Len(OperandText)) <> _
               OperandText OrElse _
           CompNumSemanticTypeIsInteger(TargetTypeCode) = 0 Then
            Continue For
        End If

        If FblintSemanticExpressionIsProcedurePointerAtRange( _
           FilePath, LineNumber, OperandStartPosition - 1, _
           OperandEndPosition - 1) = 0 Then
            Continue For
        End If

        TargetTypeCodeOut = TargetTypeCode
        CastColumnOut = ScanPosition
        Return -1
    Next ScanPosition

    Return 0
End Function

Sub CompAdd(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, ByRef RuleId As String, _
    ByRef Category As String, ByRef Message As String, _
    SeenRules() As ComprehensiveRuleSeen, ByRef SeenRuleCount As Integer)

    Dim As Integer I

    ' Comprehensive rules share the scanner's line-level suppression contract.
    ' These policies have their own compiler-backed or decoded-source passes.
    ' A token-scanner result must not duplicate or weaken their evidence.
    Select Case RuleId
    Case "FBL-STYLE-005"
        If NumericSpellingPhysicalCompatibility() = 0 Then Exit Sub
    Case "FBL-API-008", "FBL-API-009", "FBL-API-010", "FBL-API-012", "FBL-API-013", _
         "FBL-API-015", "FBL-API-024", "FBL-DECL-020", "FBL-DECL-028", "FBL-DECL-030", _
         "FBL-DECL-032", "FBL-DESIGN-011", "FBL-DESIGN-012", "FBL-DOC-FIX-001", "FBL-DOC-FIX-002", _
         "FBL-DOC-FIX-003", "FBL-DOC-FIX-004", "FBL-DOC-NOTE-001", "FBL-DOC-REM-001", "FBL-DOC-SUP-006", _
         "FBL-DOC-SUP-007", "FBL-DOC-SUP-009", "FBL-FMT-013", "FBL-FMT-014", "FBL-FMT-015", _
         "FBL-FMT-016", "FBL-FMT-017", "FBL-FMT-018", "FBL-FMT-019", "FBL-FMT-020", _
         "FBL-FMT-021", "FBL-INC-003", "FBL-INC-004", "FBL-INC-011", "FBL-INC-012", _
         "FBL-INC-013", "FBL-IO-019", "FBL-IO-021", "FBL-LOOP-010", "FBL-METH-002", _
         "FBL-METH-007", "FBL-NAME-001", "FBL-NAME-002", "FBL-NAME-003", "FBL-NAME-005", _
         "FBL-NAME-006", "FBL-NUM-013", "FBL-NUM-020", "FBL-NUM-022", "FBL-NUM-028", _
         "FBL-NUM-031", "FBL-NUM-033", "FBL-NUM-037", "FBL-NUM-040", "FBL-NUM-041", _
         "FBL-NUM-042", "FBL-NUM-043", "FBL-NUM-044", "FBL-NUM-045", "FBL-PORT-001", _
         "FBL-PP-005", "FBL-PP-006", "FBL-PTR-029", "FBL-PTR-030", "FBL-SEC-008", _
         "FBL-SEC-009", "FBL-SEC-011", "FBL-SEC-012", "FBL-SEC-013", "FBL-SEC-019", _
         "FBL-SEC-020", "FBL-SEC-021", "FBL-SEC-022", "FBL-SEC-023", "FBL-STR-016", _
         "FBL-STR-017", "FBL-STR-019", "FBL-STYLE-002", "FBL-STYLE-003", "FBL-STYLE-004", _
         "FBL-TEST-006", "FBL-TEST-007", "FBL-TEST-008", "FBL407"
        Exit Sub
    End Select
    If FindingIsSuppressed(FilePath, LineNumber, RuleId) Then Exit Sub

    For I = 0 To SeenRuleCount - 1
        If SeenRules(I).RuleId = RuleId AndAlso _
           SeenRules(I).LineNumber = LineNumber AndAlso _
           SeenRules(I).ColumnNumber = ColumnNumber AndAlso _
           SeenRules(I).Message = Message Then

            Exit Sub
        End If
    Next I

    If SeenRuleCount > UBound(SeenRules) Then
        ReDim Preserve SeenRules(0 To (UBound(SeenRules) * 2) + 16) _
            As ComprehensiveRuleSeen
    End If

    SeenRules(SeenRuleCount).RuleId = RuleId
    SeenRules(SeenRuleCount).LineNumber = LineNumber
    SeenRules(SeenRuleCount).ColumnNumber = ColumnNumber
    SeenRules(SeenRuleCount).Message = Message
    SeenRuleCount += 1

    AddFinding FilePath, LineNumber, ColumnNumber, RuleId, _
        SEVERITY_WARNING, Category, Message
End Sub

#Include Once "fb_linter_confusable_rules.bi"

' -------------------------------------------------------------------------
' Aggregate field initialization
' -------------------------------------------------------------------------

Function CompFieldInitSkipWhitespace(ByRef CodeLine As String, _
    ByRef Position As LongInt) As Integer

    Do While Position <= Len(CodeLine)
        If Mid(CodeLine, Position, 1) <> " " AndAlso _
           Mid(CodeLine, Position, 1) <> Chr(9) Then
            Exit Do
        End If
        Position += 1
    Loop

    Return -1
End Function

Function CompFieldInitReadIdentifier(ByRef CodeLine As String, _
    ByRef Position As LongInt, ByRef StartPositionOut As LongInt, _
    ByRef EndPositionOut As LongInt, ByRef NameOut As String) As Integer

    Dim As String CharacterText

    StartPositionOut = 0
    EndPositionOut = 0
    NameOut = ""
    If Position < 1 OrElse Position > Len(CodeLine) Then Return 0
    CharacterText = Mid(CodeLine, Position, 1)
    If ParserIsIdentStart(CharacterText) = 0 Then Return 0

    StartPositionOut = Position
    Position += 1
    Do While Position <= Len(CodeLine)
        CharacterText = Mid(CodeLine, Position, 1)
        If ParserIsIdentChar(CharacterText) = 0 Then Exit Do
        Position += 1
    Loop

    EndPositionOut = Position
    NameOut = Mid(CodeLine, StartPositionOut, _
        EndPositionOut - StartPositionOut)
    Return -1
End Function

Function CompPlainTypeFieldDeclaration(ByRef CodeUpper As String, _
    ByRef FieldNameOut As String, ByRef FieldStartOut As LongInt, _
    ByRef FieldEndOut As LongInt, ByRef FieldTypeNameOut As String) _
    As Integer

    Dim As LongInt Position
    Dim As LongInt TokenStart
    Dim As LongInt TokenEnd
    Dim As String TokenText

    FieldNameOut = ""
    FieldStartOut = 0
    FieldEndOut = 0
    FieldTypeNameOut = ""
    Position = 1
    CompFieldInitSkipWhitespace CodeUpper, Position
    If CompFieldInitReadIdentifier(CodeUpper, Position, _
       FieldStartOut, FieldEndOut, FieldNameOut) = 0 Then
        Return 0
    End If
    If Position > Len(CodeUpper) OrElse _
       (Mid(CodeUpper, Position, 1) <> " " AndAlso _
        Mid(CodeUpper, Position, 1) <> Chr(9)) Then
        Return 0
    End If

    CompFieldInitSkipWhitespace CodeUpper, Position
    If CompFieldInitReadIdentifier(CodeUpper, Position, _
       TokenStart, TokenEnd, TokenText) = 0 OrElse TokenText <> "AS" Then
        Return 0
    End If
    If Position > Len(CodeUpper) OrElse _
       (Mid(CodeUpper, Position, 1) <> " " AndAlso _
        Mid(CodeUpper, Position, 1) <> Chr(9)) Then
        Return 0
    End If

    CompFieldInitSkipWhitespace CodeUpper, Position
    If CompFieldInitReadIdentifier(CodeUpper, Position, _
       TokenStart, TokenEnd, FieldTypeNameOut) = 0 Then
        Return 0
    End If
    CompFieldInitSkipWhitespace CodeUpper, Position
    If Position <= Len(CodeUpper) Then Return 0

    Return -1
End Function






Function CompTypeSourceLineBeginsAggregate(ByRef CodeUpper As String) _
    As Integer

    Dim As LongInt Position
    Dim As LongInt TokenStart
    Dim As LongInt TokenEnd
    Dim As String FirstToken
    Dim As String SecondToken

    Position = 1
    CompFieldInitSkipWhitespace CodeUpper, Position
    If CompFieldInitReadIdentifier(CodeUpper, Position, _
       TokenStart, TokenEnd, FirstToken) = 0 Then
        Return 0
    End If

    If FirstToken = "PUBLIC" OrElse FirstToken = "PRIVATE" Then
        CompFieldInitSkipWhitespace CodeUpper, Position
        If CompFieldInitReadIdentifier(CodeUpper, Position, _
           TokenStart, TokenEnd, FirstToken) = 0 Then
            Return 0
        End If
    End If

    If FirstToken = "UNION" Then Return -1
    If FirstToken <> "TYPE" Then Return 0

    CompFieldInitSkipWhitespace CodeUpper, Position
    If Position > Len(CodeUpper) Then Return -1
    If CompFieldInitReadIdentifier(CodeUpper, Position, _
       TokenStart, TokenEnd, SecondToken) = 0 Then
        Return 0
    End If

    ' TYPE AS declares fields; TYPE [name] begins a nested aggregate.
    Return IIf(SecondToken = "AS", 0, -1)
End Function



Declare Function CompStyleKnownMacroAppears( _
    ByRef CodeUpper As String) As Integer


Function CompStyleKnownMacroAppears(ByRef CodeUpper As String) As Integer
    Dim As Integer I
    Dim As Integer NameStart
    Dim As String Ch
    Dim As String NameText

    I = 1
    Do While I <= Len(CodeUpper)
        Ch = Mid(CodeUpper, I, 1)
        If ParserIsIdentStart(Ch) = 0 Then
            I += 1
            Continue Do
        End If

        NameStart = I
        Do While I <= Len(CodeUpper)
            Ch = Mid(CodeUpper, I, 1)
            If ParserIsIdentChar(Ch) = 0 Then Exit Do
            I += 1
        Loop

        NameText = Mid(CodeUpper, NameStart, I - NameStart)
        If ProjectIndexFind(NameText, "MACRO") >= 0 Then Return -1
    Loop

    Return 0
End Function

' Replace literal content with spaces so reported source columns remain stable.
Function CompStyleMaskStatementSource(ByRef SourceLine As String, _
    ByVal OptionEscapeActive As Integer) As String

    Dim As Integer Cursor
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer RawString
    Dim As String Result
    Dim As String Ch

    Cursor = 1
    InString = 0
    EscapedString = 0
    RawString = 0

    Do While Cursor <= Len(SourceLine)
        Ch = Mid(SourceLine, Cursor, 1)

        If InString <> 0 Then
            If Ch = Chr(92) AndAlso _
               (EscapedString <> 0 OrElse _
                (OptionEscapeActive <> 0 AndAlso RawString = 0)) Then
                Result += " "
                Cursor += 1
                If Cursor <= Len(SourceLine) Then
                    Result += " "
                End If
            ElseIf Ch = Chr(34) Then
                If Cursor < Len(SourceLine) AndAlso _
                   Mid(SourceLine, Cursor + 1, 1) = Chr(34) Then
                    Result += "  "
                    Cursor += 1
                Else
                    InString = 0
                    EscapedString = 0
                    RawString = 0
                    Result += " "
                End If
            Else
                Result += " "
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
            If Cursor > 1 Then
                EscapedString = _
                    (Mid(SourceLine, Cursor - 1, 1) = "!")
                RawString = _
                    (Mid(SourceLine, Cursor - 1, 1) = "$")
            Else
                EscapedString = 0
                RawString = 0
            End If
            Result += " "
        ElseIf Ch = "'" Then
            Exit Do
        Else
            Result += Ch
        End If

        Cursor += 1
    Loop

    Return Result
End Function

' A leading identifier before ':' can be a label or a no-argument call.
' A compiler binding distinguishes a procedure call; absent that evidence,
' keep treating it as a label so incomplete semantic data cannot add warnings.
Function CompStyleLeadingLabelColon(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef MaskedSource As String) As LongInt
    Dim As LongInt Cursor
    Dim As LongInt TokenStart
    Dim As LongInt SymbolId
    Dim As LongInt SymbolClass
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt SymbolDataTypeId
    Dim As LongInt SymbolSubTypeId
    Dim As Integer IsNumericLabel
    Dim As String Ch

    IsNumericLabel = 0
    Cursor = 1
    Do While Cursor <= Len(MaskedSource)
        Ch = Mid(MaskedSource, Cursor, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Cursor += 1
    Loop

    If Cursor > Len(MaskedSource) Then Return 0

    TokenStart = Cursor
    If ParserIsIdentStart(Mid(MaskedSource, Cursor, 1)) <> 0 Then
        Cursor += 1
        Do While Cursor <= Len(MaskedSource)
            If ParserIsIdentChar(Mid(MaskedSource, Cursor, 1)) = 0 Then _
                Exit Do
            Cursor += 1
        Loop
    ElseIf (Mid(MaskedSource, Cursor, 1) >= "0") AndAlso _
           (Mid(MaskedSource, Cursor, 1) <= "9") Then
        IsNumericLabel = -1
        Cursor += 1
        Do While Cursor <= Len(MaskedSource)
            Ch = Mid(MaskedSource, Cursor, 1)
            If (Ch < "0") OrElse (Ch > "9") Then Exit Do
            Cursor += 1
        Loop
    Else
        Return 0
    End If

    Do While Cursor <= Len(MaskedSource)
        Ch = Mid(MaskedSource, Cursor, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Cursor += 1
    Loop

    If Cursor <= Len(MaskedSource) AndAlso _
       Mid(MaskedSource, Cursor, 1) = ":" Then
        If IsNumericLabel <> 0 Then Return Cursor

        SymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
            FilePath, LineNumber, TokenStart - 1, Cursor - 1)
        If SymbolId > 0 AndAlso _
           FblintSemanticSymbolCompilerAttributesForId( _
               SymbolId, SymbolClass, SymbolAttributes, _
               ProcedureAttributes, SymbolDataTypeId, _
               SymbolSubTypeId) <> 0 AndAlso _
           SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            Return 0
        End If

        If Cursor > TokenStart Then Return Cursor
    End If

    Return 0
End Function

Function CompStyleSegmentStartsRemComment( _
    ByRef StatementText As String) As Integer
    Dim As String TrimmedText
    Dim As String NextCharacter

    TrimmedText = UCase(LTrim(StatementText))
    If Len(TrimmedText) < 3 OrElse Left(TrimmedText, 3) <> "REM" Then
        Return 0
    End If

    If Len(TrimmedText) = 3 Then Return -1

    NextCharacter = Mid(TrimmedText, 4, 1)
    If NextCharacter = " " OrElse NextCharacter = Chr(9) Then Return -1

    Return 0
End Function

Function CompStyleLeadingZeroCodeLine( _
    ByRef MaskedSource As String) As String

    Dim As LongInt Cursor
    Dim As LongInt SegmentStart
    Dim As String CodeText
    Dim As String StatementText

    If ParserSourceLineIsAscii(MaskedSource) = 0 Then Return ""

    CodeText = MaskedSource
    SegmentStart = 1
    Cursor = 1
    Do While Cursor <= Len(CodeText) + 1
        If Cursor > Len(CodeText) OrElse _
           Mid(CodeText, Cursor, 1) = ":" Then
            StatementText = Mid(CodeText, SegmentStart, _
                Cursor - SegmentStart)
            If CompStyleSegmentStartsRemComment(StatementText) <> 0 Then
                CodeText = Left(CodeText, SegmentStart - 1) + _
                    String(Len(CodeText) - SegmentStart + 1, " ")
                Exit Do
            End If
            SegmentStart = Cursor + 1
        End If
        Cursor += 1
    Loop

    Return CodeText
End Function

Function CompStyleLeadingZeroLabelStart(ByRef CodeText As String, _
    ByRef NumericLabelColumn As LongInt) As LongInt

    Dim As LongInt LabelScan
    Dim As LongInt NumericLabelStart
    Dim As String Ch

    NumericLabelColumn = 0
    LabelScan = 1
    Do While LabelScan <= Len(CodeText)
        Ch = Mid(CodeText, LabelScan, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        LabelScan += 1
    Loop
    If LabelScan > Len(CodeText) Then Return 0
    Ch = Mid(CodeText, LabelScan, 1)
    If Ch < "0" OrElse Ch > "9" Then Return 0

    NumericLabelStart = LabelScan
    Do While LabelScan <= Len(CodeText)
        Ch = Mid(CodeText, LabelScan, 1)
        If Ch < "0" OrElse Ch > "9" Then Exit Do
        LabelScan += 1
    Loop
    Do While LabelScan <= Len(CodeText)
        Ch = Mid(CodeText, LabelScan, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        LabelScan += 1
    Loop
    If LabelScan > Len(CodeText) Then Return 0
    If Mid(CodeText, LabelScan, 1) <> ":" Then Return 0

    NumericLabelColumn = LabelScan
    Return NumericLabelStart
End Function

Function CompStyleLeadingZeroIntegerColumn( _
    ByRef MaskedSource As String) As LongInt

    Dim As LongInt Cursor
    Dim As LongInt LiteralStart
    Dim As LongInt DigitEnd
    Dim As LongInt NumericLabelStart
    Dim As LongInt NumericLabelColumn
    Dim As LongInt SuffixLetterCount
    Dim As Integer FloatingLiteral
    Dim As String CodeText
    Dim As String Ch

    CodeText = CompStyleLeadingZeroCodeLine(MaskedSource)
    If Len(CodeText) = 0 Then Return 0

    ' Numeric labels are not integer-value literals, even when zero-padded.
    NumericLabelStart = CompStyleLeadingZeroLabelStart( _
        CodeText, NumericLabelColumn)

    Cursor = 1
    Do While Cursor <= Len(CodeText)
        Ch = Mid(CodeText, Cursor, 1)
        If Ch < "0" OrElse Ch > "9" Then
            Cursor += 1
            Continue Do
        End If

        If Cursor > 1 AndAlso _
           (IsCodeIdentifierChar(Mid(CodeText, Cursor - 1, 1)) <> 0 OrElse _
            Mid(CodeText, Cursor - 1, 1) = "&" OrElse _
            Mid(CodeText, Cursor - 1, 1) = ".") Then
            Cursor += 1
            Continue Do
        End If

        LiteralStart = Cursor
        Do While Cursor <= Len(CodeText)
            Ch = Mid(CodeText, Cursor, 1)
            If Ch < "0" OrElse Ch > "9" Then Exit Do
            Cursor += 1
        Loop
        DigitEnd = Cursor

        If LiteralStart = NumericLabelStart AndAlso _
           NumericLabelColumn > 0 Then
            Continue Do
        End If
        If DigitEnd - LiteralStart < 2 OrElse _
           Mid(CodeText, LiteralStart, 1) <> "0" Then
            Continue Do
        End If

        FloatingLiteral = 0
        If Mid(CodeText, Cursor, 1) = "." Then
            FloatingLiteral = -1
            Cursor += 1
            Do While Cursor <= Len(CodeText)
                Ch = Mid(CodeText, Cursor, 1)
                If Ch < "0" OrElse Ch > "9" Then Exit Do
                Cursor += 1
            Loop
        End If

        Ch = UCase(Mid(CodeText, Cursor, 1))
        If Ch = "E" OrElse Ch = "D" Then
            FloatingLiteral = -1
            Cursor += 1
            Ch = Mid(CodeText, Cursor, 1)
            If Ch = "+" OrElse Ch = "-" Then Cursor += 1
            Do While Cursor <= Len(CodeText)
                Ch = Mid(CodeText, Cursor, 1)
                If Ch < "0" OrElse Ch > "9" Then Exit Do
                Cursor += 1
            Loop
        End If

        If FloatingLiteral <> 0 Then
            Ch = UCase(Mid(CodeText, Cursor, 1))
            If Ch = "F" OrElse Ch = "D" OrElse Ch = "!" OrElse Ch = "#" Then
                Cursor += 1
            End If
            Continue Do
        End If

        Ch = UCase(Mid(CodeText, Cursor, 1))
        If Ch = "F" OrElse Ch = "D" OrElse Ch = "!" OrElse Ch = "#" Then
            Cursor += 1
            Continue Do
        ElseIf Ch = "U" Then
            Cursor += 1
            SuffixLetterCount = 0
            Do While SuffixLetterCount < 2 AndAlso _
                     UCase(Mid(CodeText, Cursor, 1)) = "L"
                Cursor += 1
                SuffixLetterCount += 1
            Loop
        ElseIf Ch = "L" Then
            SuffixLetterCount = 0
            Do While SuffixLetterCount < 2 AndAlso _
                     UCase(Mid(CodeText, Cursor, 1)) = "L"
                Cursor += 1
                SuffixLetterCount += 1
            Loop
        ElseIf Ch = "%" OrElse Ch = "&" Then
            Cursor += 1
        End If

        Ch = Mid(CodeText, Cursor, 1)
        If ParserIsIdentChar(Ch) <> 0 OrElse Ch = "." Then Continue Do

        Return LiteralStart
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' Source layout and declaration style
' -------------------------------------------------------------------------

Function CompStyleColonSeparatedColumn(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef MaskedSource As String) As LongInt
    Dim As LongInt Cursor
    Dim As LongInt SegmentStart
    Dim As LongInt PreviousSeparator
    Dim As LongInt LeadingLabelColumn
    Dim As Integer StatementCount
    Dim As String StatementText

    SegmentStart = 1
    PreviousSeparator = 0
    StatementCount = 0
    LeadingLabelColumn = CompStyleLeadingLabelColon( _
        FilePath, LineNumber, MaskedSource)

    /'
        Every FreeBASIC colon is a statement separator.  Empty separator
        segments are legal, so they do not count as statements and must not
        replace the separator between two non-empty statements.
    '/
    For Cursor = 1 To Len(MaskedSource)
        If Mid(MaskedSource, Cursor, 1) <> ":" Then Continue For

        If Cursor = LeadingLabelColumn Then
            SegmentStart = Cursor + 1
            PreviousSeparator = Cursor
            Continue For
        End If

        StatementText = Mid(MaskedSource, SegmentStart, _
            Cursor - SegmentStart)
        If CompStyleSegmentStartsRemComment(StatementText) <> 0 Then
            Return 0
        End If

        If Len(Trim(StatementText)) <> 0 Then
            StatementCount += 1
            If StatementCount >= 2 Then Return PreviousSeparator
            PreviousSeparator = Cursor
        End If

        SegmentStart = Cursor + 1
    Next Cursor

    StatementText = Mid(MaskedSource, SegmentStart)
    If CompStyleSegmentStartsRemComment(StatementText) <> 0 Then Return 0

    If Len(Trim(StatementText)) <> 0 Then
        StatementCount += 1
        If StatementCount >= 2 Then Return PreviousSeparator
    End If

    Return 0
End Function

' Only a complete single-line If with a non-comment body is an inline branch.
Function CompStyleInlineIfBodyColumn(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef MaskedSource As String) As LongInt
    Dim As LongInt Cursor
    Dim As LongInt LeadingLabelColumn
    Dim As LongInt BodyColumn
    Dim As Integer ParenthesisDepth
    Dim As String CodeUpper
    Dim As String Ch

    CodeUpper = UCase(MaskedSource)
    LeadingLabelColumn = CompStyleLeadingLabelColon( _
        FilePath, LineNumber, MaskedSource)
    Cursor = 1

    Do While Cursor <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Cursor, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Cursor += 1
    Loop

    If LeadingLabelColumn <> 0 Then Cursor = LeadingLabelColumn + 1

    Do While Cursor <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Cursor, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Cursor += 1
    Loop

    If Cursor + 1 > Len(CodeUpper) OrElse _
       Mid(CodeUpper, Cursor, 2) <> "IF" Then
        Return 0
    End If

    If Cursor + 2 <= Len(CodeUpper) AndAlso _
       ParserIsIdentChar(Mid(CodeUpper, Cursor + 2, 1)) <> 0 Then
        Return 0
    End If

    Cursor += 2
    ParenthesisDepth = 0

    Do While Cursor <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Cursor, 1)
        If Ch = "(" Then
            ParenthesisDepth += 1
        ElseIf Ch = ")" AndAlso ParenthesisDepth > 0 Then
            ParenthesisDepth -= 1
        ElseIf ParenthesisDepth = 0 AndAlso _
               Mid(CodeUpper, Cursor, 4) = "THEN" Then
            If Cursor > 1 AndAlso _
               ParserIsIdentChar(Mid(CodeUpper, Cursor - 1, 1)) <> 0 Then
                Cursor += 1
                Continue Do
            End If

            If Cursor + 4 <= Len(CodeUpper) AndAlso _
               ParserIsIdentChar(Mid(CodeUpper, Cursor + 4, 1)) <> 0 Then
                Cursor += 1
                Continue Do
            End If

            BodyColumn = Cursor + 4
            Do While BodyColumn <= Len(CodeUpper)
                Ch = Mid(CodeUpper, BodyColumn, 1)
                If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
                BodyColumn += 1
            Loop

            If BodyColumn > Len(CodeUpper) Then Return 0
            If CompStyleSegmentStartsRemComment( _
                Mid(CodeUpper, BodyColumn)) <> 0 Then Return 0
            Return BodyColumn
        End If

        Cursor += 1
    Loop

    Return 0
End Function

Function CompStyleMultipleStatementsColumn(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef SourceLine As String, _
    ByVal OptionEscapeActive As Integer) As LongInt
    Dim As LongInt ColonColumn
    Dim As LongInt InlineIfColumn
    Dim As String MaskedSource

    If ParserSourceLineIsAscii(SourceLine) = 0 Then Return 0

    MaskedSource = CompStyleMaskStatementSource( _
        SourceLine, OptionEscapeActive)
    ColonColumn = CompStyleColonSeparatedColumn( _
        FilePath, LineNumber, MaskedSource)
    InlineIfColumn = CompStyleInlineIfBodyColumn( _
        FilePath, LineNumber, MaskedSource)

    If ColonColumn = 0 Then Return InlineIfColumn
    If InlineIfColumn = 0 Then Return ColonColumn
    If ColonColumn < InlineIfColumn Then Return ColonColumn

    Return InlineIfColumn
End Function

' -------------------------------------------------------------------------
' Branch structure and method policy
' -------------------------------------------------------------------------

Function CompBranchTakeTopLevelStatement(ByRef WorkText As String, _
    ByRef HadSeparator As Integer) As String

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch
    Dim As String PartText

    WorkText = LTrim(WorkText)
    HadSeparator = 0

    For I = 1 To Len(WorkText)
        Ch = Mid(WorkText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(WorkText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Or Ch = "{" Then
            Depth += 1
        ElseIf Ch = ")" Or Ch = "}" Then
            If Depth > 0 Then Depth -= 1
        ElseIf Ch = ":" And Depth = 0 Then
            PartText = Trim(Left(WorkText, I - 1))
            WorkText = Mid(WorkText, I + 1)
            HadSeparator = -1
            Return PartText
        End If
    Next I

    PartText = Trim(WorkText)
    WorkText = ""

    Return PartText
End Function



/'
    The semantic sidecar confirms that a candidate header owns a procedure
    span.  Statement topology is not exported, so the source pass only reports
    routines whose body contains no non-directive source statement at all.
'/


Function CompMethodHasNoInstanceBoundReferences( _
    ByVal SpanIndex As LongInt) As Integer

    Dim As LongInt LineNumber
    Dim As LongInt ReferenceIndex
    Dim As LongInt SymbolId
    Dim As LongInt SymbolIndex
    Dim As LongInt SymbolClass
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId

    If SpanIndex < 0 OrElse _
       SpanIndex >= FblintSemanticProcedureSpanCount Then
        Return 0
    End If

    If FblintSemanticProcedureSpans(SpanIndex).StartLine < 1 OrElse _
       FblintSemanticProcedureSpans(SpanIndex).EndLine < _
           FblintSemanticProcedureSpans(SpanIndex).StartLine Then
        Return 0
    End If

    For LineNumber = _
        FblintSemanticProcedureSpans(SpanIndex).StartLine To _
        FblintSemanticProcedureSpans(SpanIndex).EndLine
        ReferenceIndex = FblintSemanticBindingReferenceHead(LineNumber)
        If ReferenceIndex < 0 Then Continue For

        Do While ReferenceIndex >= 0 AndAlso _
                 ReferenceIndex < FblintSemanticBindingReferenceCount
            If FblintSemanticBindingReferences( _
               ReferenceIndex).LineNumber <> LineNumber Then
                Exit Do
            End If

            SymbolId = FblintSemanticBindingReferences( _
                ReferenceIndex).SymbolId
            If SymbolId <= 0 OrElse _
               SymbolId > FblintSemanticSymbolTypeCapacity Then
                Return 0
            End If
            SymbolIndex = SymbolId - 1
            If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
               FblintSemanticSymbolTypes( _
                   SymbolIndex).HasCompilerAttributes = 0 Then
                Return 0
            End If

            SymbolClass = FblintSemanticSymbolTypes(SymbolIndex).ClassId
            SymbolAttributes = _
                FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes
            ProcedureAttributes = _
                FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes

            ' Any ByRef local can be the compiler's alias for This. Treating
            ' other ByRef locals the same way only narrows the rule's scope.
            If (SymbolAttributes And _
                (FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
                 FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF)) <> 0 OrElse _
               SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               (SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                (ProcedureAttributes And _
                    FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0) Then
                Return 0
            End If

            ReferenceIndex = FblintSemanticBindingReferences( _
                ReferenceIndex).NextOnLine
        Loop
    Next LineNumber

    Return -1
End Function

Sub CompCheckMethodsWithoutInstanceUse(ByRef FilePath As String, _
    SeenRules() As ComprehensiveRuleSeen, ByRef SeenRuleCount As Integer)

    Dim As LongInt SpanIndex
    Dim As LongInt OtherSpanIndex
    Dim As LongInt ProcedureSymbolId
    Dim As LongInt ProcedureClass
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt SymbolIndex
    Dim As LongInt ExcludedProcedureAttributes

    ' Completed schema-20 receiver slots are checked by the contract consumer.
    ' Keep this conservative binding-only implementation for earlier schemas.
    If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then Exit Sub

    If RuleIsEnabled("FBL-METH-002", "method") = 0 OrElse _
       SelectedRuleCount = 0 OrElse _
       FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Exit Sub
    End If

    If FileExtensionLower(FilePath) <> ".bas" AndAlso _
       FileExtensionLower(FilePath) <> ".bi" Then
        Exit Sub
    End If

    If FblintSemanticBindingReferenceCount > 0 AndAlso _
       FblintSemanticBindingReferenceLineIndexCapacity = 0 Then
        Exit Sub
    End If

    ' Macro-expanded or included references have no reliable root procedure
    ' span. If one can refer to an instance symbol, skip this translation unit.
    For SymbolIndex = 0 To FblintSemanticSymbolTypeCapacity - 1
        If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
           FblintSemanticSymbolTypes( _
               SymbolIndex).HasCompilerAttributes = 0 OrElse _
           FblintSemanticSymbolTypes( _
               SymbolIndex).HasNonRootBindingReference = 0 Then
            Continue For
        End If

        ProcedureAttributes = _
            FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes
        SymbolAttributes = _
            FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes
        If FblintSemanticSymbolTypes(SymbolIndex).ClassId = _
               FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           (SymbolAttributes And _
               (FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF)) <> 0 OrElse _
           (FblintSemanticSymbolTypes(SymbolIndex).ClassId = _
                FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            (ProcedureAttributes And _
                FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0) Then
            Exit Sub
        End If
    Next SymbolIndex

    ExcludedProcedureAttributes = _
        FBLINT_SEMANTIC_PROC_ATTRIB_CONSTRUCTOR Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR1 Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR0 Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
        FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT

    For SpanIndex = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(SpanIndex).HeaderStartLine < 1 Then
            Continue For
        End If

        ' Multiple procedure headers on one physical line are ambiguous here.
        For OtherSpanIndex = 0 To FblintSemanticProcedureSpanCount - 1
            If OtherSpanIndex <> SpanIndex AndAlso _
               FblintSemanticProcedureSpans( _
                   OtherSpanIndex).HeaderStartLine = _
                   FblintSemanticProcedureSpans(SpanIndex).HeaderStartLine Then
                Exit For
            End If
        Next OtherSpanIndex
        If OtherSpanIndex < FblintSemanticProcedureSpanCount Then Continue For

        ProcedureSymbolId = _
            FblintSemanticProcedureSpans(SpanIndex).SymbolId
        If FblintSemanticSymbolCompilerAttributesForId( _
           ProcedureSymbolId, ProcedureClass, SymbolAttributes, _
           ProcedureAttributes, DataTypeId, SubTypeId) = 0 OrElse _
           ProcedureClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           (ProcedureAttributes And _
                FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
           (ProcedureAttributes And ExcludedProcedureAttributes) <> 0 Then
            Continue For
        End If

        If CompMethodHasNoInstanceBoundReferences(SpanIndex) <> 0 Then
            CompAdd FilePath, _
                FblintSemanticProcedureSpans(SpanIndex).HeaderStartLine, 1, _
                "FBL-METH-002", "method", _
                "instance method has no compiler-bound `This`, UDT field, or instance-method references; consider whether `STATIC` is appropriate.", _
                SeenRules(), SeenRuleCount
        End If
    Next SpanIndex
End Sub

' Macro arguments are inserted as source text. Keep this small scanner
' deliberately lexical: compiler expansion and cross-file macro state are
' outside the source-only checks below.
' -------------------------------------------------------------------------
' Macro parsing and argument boundaries
' -------------------------------------------------------------------------

Function CompMacroMatchingParen(ByRef TextIn As String, _
    ByVal OpenPos As Integer) As Integer

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch

    If OpenPos <= 0 OrElse OpenPos > Len(TextIn) Then Return 0
    If Mid(TextIn, OpenPos, 1) <> "(" Then Return 0

    For I = OpenPos To Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(TextIn, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" Then
            Depth -= 1
            If Depth = 0 Then Return I
        End If
    Next I

    Return 0
End Function

Function CompMacroListItem(ByRef ListText As String, _
    ByVal ItemNumber As Integer) As String

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As Integer CurrentItem
    Dim As Integer StartPos
    Dim As String Ch

    If ItemNumber < 0 OrElse Len(ListText) = 0 Then Return ""
    StartPos = 1

    For I = 1 To Len(ListText)
        Ch = Mid(ListText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(ListText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = "," AndAlso Depth = 0 Then
            If CurrentItem = ItemNumber Then
                Return Trim(Mid(ListText, StartPos, I - StartPos))
            End If
            CurrentItem += 1
            StartPos = I + 1
        End If
    Next I

    If CurrentItem = ItemNumber Then Return Trim(Mid(ListText, StartPos))
    Return ""
End Function

Function CompMacroListItemCount(ByRef ListText As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As Integer ItemCount
    Dim As String Ch

    If Len(Trim(ListText)) = 0 Then Return 0
    ItemCount = 1

    For I = 1 To Len(ListText)
        Ch = Mid(ListText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(ListText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = "," AndAlso Depth = 0 Then
            ItemCount += 1
        End If
    Next I

    Return ItemCount
End Function

Function CompMacroParseDefinition(ByRef DirectiveText As String, _
    ByVal IsMultiLine As Integer, ByRef MacroName As String, _
    ByRef ParameterText As String, ByRef BodyText As String, _
    ByRef IsFunctionLike As Integer, ByRef IsVariadic As Integer) As Integer

    Dim As Integer PrefixLength
    Dim As Integer NameStart
    Dim As Integer NameEnd
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer I
    Dim As Integer FirstParenMustTouchName
    Dim As String WorkText
    Dim As String Ch

    MacroName = ""
    ParameterText = ""
    BodyText = ""
    IsFunctionLike = 0
    IsVariadic = 0

    If IsMultiLine <> 0 Then
        If CompStarts(UCase(DirectiveText), "#MACRO") = 0 Then Return 0
        PrefixLength = 6
    Else
        If CompStarts(UCase(DirectiveText), "#DEFINE") = 0 Then Return 0
        PrefixLength = 7
        FirstParenMustTouchName = -1
    End If

    WorkText = Trim(Mid(DirectiveText, PrefixLength + 1))
    NameStart = 1

    Do While NameStart <= Len(WorkText)
        Ch = Mid(WorkText, NameStart, 1)
        If IsCodeIdentifierChar(Ch) = 0 Then Exit Do
        NameStart += 1
    Loop

    If NameStart <= 1 Then Return 0
    MacroName = UCase(Left(WorkText, NameStart - 1))
    NameEnd = NameStart

    If IsMultiLine <> 0 Then
        Do While NameEnd <= Len(WorkText) AndAlso _
                 Mid(WorkText, NameEnd, 1) = " "
            NameEnd += 1
        Loop

        If Mid(WorkText, NameEnd, 1) = "?" Then NameEnd += 1

        Do While NameEnd <= Len(WorkText) AndAlso _
                 Mid(WorkText, NameEnd, 1) = " "
            NameEnd += 1
        Loop
    End If

    OpenPos = NameEnd
    If FirstParenMustTouchName = 0 Then
        Do While OpenPos <= Len(WorkText) AndAlso _
                 Mid(WorkText, OpenPos, 1) = " "
            OpenPos += 1
        Loop
    End If

    If Mid(WorkText, OpenPos, 1) = "(" Then
        ClosePos = CompMacroMatchingParen(WorkText, OpenPos)
        If ClosePos <= OpenPos Then Return 0

        IsFunctionLike = -1
        ParameterText = Mid(WorkText, OpenPos + 1, _
            ClosePos - OpenPos - 1)
        If InStr(ParameterText, "...") <> 0 Then IsVariadic = -1
        BodyText = Trim(Mid(WorkText, ClosePos + 1))
    ElseIf IsMultiLine <> 0 Then
        Return 0
    Else
        BodyText = Trim(Mid(WorkText, NameEnd))
    End If

    Return -1
End Function

Function CompMacroOperatorWord(ByRef WordText As String) As Integer
    Select Case UCase(WordText)
        Case "AND", "ANDALSO", "OR", "ORELSE", "XOR", "EQV", _
             "IMP", "MOD", "SHL", "SHR", "IS"
            Return -1
    End Select

    Return 0
End Function

Function CompMacroBodyHasTopLevelOperator(ByRef BodyText As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer BracketDepth
    Dim As Integer InString
    Dim As Integer TokenEnd
    Dim As String Ch
    Dim As String TokenText

    For I = 1 To Len(BodyText)
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = "[" Then
            BracketDepth += 1
        ElseIf Ch = "]" AndAlso BracketDepth > 0 Then
            BracketDepth -= 1
        ElseIf Depth = 0 AndAlso BracketDepth = 0 Then
            If InStr("+-*/\^&=<>!", Ch) <> 0 Then Return -1

            If (Ch >= "A" AndAlso Ch <= "Z") OrElse Ch = "_" Then
                TokenEnd = I + 1
                Do While TokenEnd <= Len(BodyText)
                    If IsCodeIdentifierChar(Mid(BodyText, TokenEnd, 1)) = 0 Then _
                        Exit Do
                    TokenEnd += 1
                Loop

                TokenText = Mid(BodyText, I, TokenEnd - I)
                If CompMacroOperatorWord(TokenText) Then Return -1
                I = TokenEnd - 1
            End If
        End If
    Next I

    Return 0
End Function

Declare Function CompMacroBodyHasTopLevelAssignment( _
    ByRef BodyText As String) As Integer

Function CompMacroBodyLooksLikeStatement(ByRef BodyText As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As Integer TokenEnd
    Dim As String Ch
    Dim As String FirstToken
    Dim As String TokenText

    BodyText = Trim(BodyText)
    If Len(BodyText) = 0 Then Return -1

    For I = 1 To Len(BodyText)
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = ":" AndAlso Depth = 0 Then
            Return -1
        ElseIf Len(FirstToken) = 0 AndAlso _
               ((Ch >= "A" AndAlso Ch <= "Z") OrElse Ch = "_") Then
            TokenEnd = I
            Do While TokenEnd <= Len(BodyText)
                If IsCodeIdentifierChar(Mid(BodyText, TokenEnd, 1)) = 0 Then _
                    Exit Do
                TokenEnd += 1
            Loop

            FirstToken = UCase(Mid(BodyText, I, TokenEnd - I))
            I = TokenEnd - 1
        End If
    Next I

    Select Case FirstToken
        Case "ASSERT", "BEEP", "CALL", "CASE", "CLOSE", "COLOR", _
             "DATA", "DIM", "DO", "ERASE", "EXIT", "FOR", "GET", _
             "GOSUB", "GOTO", "IF", "INPUT", "LINE", "LOCATE", _
             "LOOP", "NEXT", "OPEN", "OUT", "POKE", "PRINT", _
             "PUT", "RANDOMIZE", "READ", "REDIM", "RESTORE", _
             "RETURN", "SCREEN", "SELECT", "SLEEP", "SOUND", _
             "STATIC", "STOP", "SWAP", "WRITE"
            Return -1
    End Select

    ' A top-level assignment is a statement, not an expression replacement.
    If CompMacroBodyHasTopLevelAssignment(BodyText) Then Return -1
    Return 0
End Function

Function CompMacroBodyHasTopLevelAssignment(ByRef BodyText As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch
    Dim As String BeforeChar
    Dim As String AfterChar

    For I = 1 To Len(BodyText)
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = "=" AndAlso Depth = 0 Then
            BeforeChar = Mid(BodyText, I - 1, 1)
            AfterChar = Mid(BodyText, I + 1, 1)
            If BeforeChar <> "<" AndAlso BeforeChar <> ">" AndAlso _
               BeforeChar <> "!" AndAlso AfterChar <> "=" AndAlso _
               AfterChar <> ">" Then
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

Function CompMacroBodyIsFullyParenthesized(ByRef BodyText As String) As Integer
    Dim As Integer StartPos
    Dim As Integer EndPos
    Dim As Integer ClosePos
    Dim As String WorkText

    WorkText = Trim(BodyText)
    StartPos = 1
    EndPos = Len(WorkText)

    If EndPos < 2 OrElse Mid(WorkText, StartPos, 1) <> "(" Then Return 0
    ClosePos = CompMacroMatchingParen(WorkText, StartPos)
    If ClosePos = EndPos Then Return -1

    Return 0
End Function

Function CompMacroUseIsPreprocessorOnly(ByRef BodyText As String, _
    ByVal Position As Integer) As Integer

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As Integer NameEnd
    Dim As Integer NameStart
    Dim As Integer PreviousPos
    Dim As Integer PreprocessorStack(0 To 255)
    Dim As String Ch
    Dim As String MacroName

    For I = 1 To Position - 1
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "(" Then
            If Depth > UBound(PreprocessorStack) Then Return -1

            PreviousPos = I - 1
            Do While PreviousPos > 0 AndAlso _
                     Mid(BodyText, PreviousPos, 1) = " "
                PreviousPos -= 1
            Loop

            MacroName = ""
            If PreviousPos > 0 AndAlso _
               IsCodeIdentifierChar(Mid(BodyText, PreviousPos, 1)) Then
                NameEnd = PreviousPos
                NameStart = NameEnd
                Do While NameStart > 1 AndAlso _
                         IsCodeIdentifierChar(Mid(BodyText, NameStart - 1, 1))
                    NameStart -= 1
                Loop
                MacroName = UCase(Mid(BodyText, NameStart, _
                    NameEnd - NameStart + 1))
            End If

            If MacroName = "__FB_QUOTE__" OrElse _
               MacroName = "__FB_EVAL__" Then
                PreprocessorStack(Depth) = -1
            Else
                PreprocessorStack(Depth) = 0
            End If
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        End If
    Next I

    For I = 0 To Depth - 1
        If PreprocessorStack(I) <> 0 Then Return -1
    Next I

    Return 0
End Function

Function CompMacroParameterUseCount(ByRef BodyText As String, _
    ByRef ParameterName As String) As Integer

    Dim As Integer I
    Dim As Integer TokenEnd
    Dim As Integer InString
    Dim As Integer UseCount
    Dim As Integer PreviousPos
    Dim As Integer NextPos
    Dim As String Ch
    Dim As String TokenText

    If Len(ParameterName) = 0 Then Return 0

    For I = 1 To Len(BodyText)
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf (Ch >= "A" AndAlso Ch <= "Z") OrElse _
               (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            TokenEnd = I + 1
            Do While TokenEnd <= Len(BodyText)
                If IsCodeIdentifierChar(Mid(BodyText, TokenEnd, 1)) = 0 Then _
                    Exit Do
                TokenEnd += 1
            Loop

            TokenText = UCase(Mid(BodyText, I, TokenEnd - I))
            If TokenText = UCase(ParameterName) Then
                PreviousPos = I - 1
                Do While PreviousPos > 0 AndAlso _
                         Mid(BodyText, PreviousPos, 1) = " "
                    PreviousPos -= 1
                Loop

                NextPos = TokenEnd
                Do While NextPos <= Len(BodyText) AndAlso _
                         Mid(BodyText, NextPos, 1) = " "
                    NextPos += 1
                Loop

                If (PreviousPos = 0 OrElse _
                    Mid(BodyText, PreviousPos, 1) <> "#") AndAlso _
                   Not (Mid(BodyText, NextPos, 2) = "##" OrElse _
                        (PreviousPos > 1 AndAlso _
                         Mid(BodyText, PreviousPos - 1, 2) = "##")) AndAlso _
                   CompMacroUseIsPreprocessorOnly(BodyText, I) = 0 Then
                    UseCount += 1
                End If
            End If

            I = TokenEnd - 1
        End If
    Next I

    Return UseCount
End Function

Function CompMacroOpeningParenIsCall(ByRef BodyText As String, _
    ByVal OpenPos As Integer) As Integer

    Dim As Integer I
    Dim As Integer TokenStart
    Dim As String PreviousWord

    I = OpenPos - 1
    Do While I > 0 AndAlso Mid(BodyText, I, 1) = " "
        I -= 1
    Loop

    If I = 0 OrElse IsCodeIdentifierChar(Mid(BodyText, I, 1)) = 0 Then _
        Return 0

    TokenStart = I
    Do While TokenStart > 1 AndAlso _
             IsCodeIdentifierChar(Mid(BodyText, TokenStart - 1, 1))
        TokenStart -= 1
    Loop
    PreviousWord = UCase(Mid(BodyText, TokenStart, I - TokenStart + 1))

    Select Case PreviousWord
        Case "AND", "ANDALSO", "CASE", "DO", "ELSEIF", "IF", _
             "IMP", "IS", "MOD", "NOT", "OR", "ORELSE", _
             "SELECT", "SHL", "SHR", "THEN", "UNTIL", _
             "WHILE", "XOR"
            Return 0
    End Select

    Return -1
End Function

Function CompMacroUseIsCallArgument(ByRef BodyText As String, _
    ByVal Position As Integer) As Integer

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As Integer BracketDepth
    Dim As Integer IsCallStack(0 To 255)
    Dim As String Ch

    For I = 1 To Position - 1
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf Ch = "[" Then
            BracketDepth += 1
        ElseIf Ch = "]" AndAlso BracketDepth > 0 Then
            BracketDepth -= 1
        ElseIf Ch = "(" Then
            If Depth > UBound(IsCallStack) Then Return -1
            IsCallStack(Depth) = CompMacroOpeningParenIsCall(BodyText, I)
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        End If
    Next I

    If BracketDepth > 0 Then Return -1
    For I = 0 To Depth - 1
        If IsCallStack(I) <> 0 Then Return -1
    Next I

    Return 0
End Function

Function CompMacroParameterTouchesOperator(ByRef BodyText As String, _
    ByVal StartPos As Integer, ByVal EndPos As Integer) As Integer

    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As Integer WordStart
    Dim As Integer WordEnd
    Dim As String Ch
    Dim As String OperatorText

    BeforePos = StartPos - 1
    Do While BeforePos > 0 AndAlso Mid(BodyText, BeforePos, 1) = " "
        BeforePos -= 1
    Loop
    AfterPos = EndPos + 1
    Do While AfterPos <= Len(BodyText) AndAlso _
             Mid(BodyText, AfterPos, 1) = " "
        AfterPos += 1
    Loop

    Ch = Mid(BodyText, BeforePos, 1)
    If Len(Ch) > 0 AndAlso InStr("+-*/\^&=<>!", Ch) <> 0 Then Return -1
    Ch = Mid(BodyText, AfterPos, 1)
    If Len(Ch) > 0 AndAlso InStr("+-*/\^&=<>!", Ch) <> 0 Then Return -1

    If BeforePos > 0 AndAlso IsCodeIdentifierChar(Mid(BodyText, BeforePos, 1)) Then
        WordStart = BeforePos
        Do While WordStart > 1 AndAlso _
                 IsCodeIdentifierChar(Mid(BodyText, WordStart - 1, 1))
            WordStart -= 1
        Loop
        OperatorText = UCase(Mid(BodyText, WordStart, _
            BeforePos - WordStart + 1))
        If CompMacroOperatorWord(OperatorText) OrElse _
           OperatorText = "NOT" Then Return -1
    End If

    If AfterPos <= Len(BodyText) AndAlso _
       IsCodeIdentifierChar(Mid(BodyText, AfterPos, 1)) Then
        WordEnd = AfterPos
        Do While WordEnd <= Len(BodyText)
            If IsCodeIdentifierChar(Mid(BodyText, WordEnd, 1)) = 0 Then _
                Exit Do
            WordEnd += 1
        Loop
        OperatorText = UCase(Mid(BodyText, AfterPos, WordEnd - AfterPos))
        If CompMacroOperatorWord(OperatorText) OrElse _
           OperatorText = "NOT" Then Return -1
    End If

    Return 0
End Function

' -------------------------------------------------------------------------
' Macro parameter safety
' -------------------------------------------------------------------------

Function CompMacroParameterUseIsStringized(ByRef BodyText As String, _
    ByVal StartPos As Integer) As Integer

    Dim As Integer PreviousPos

    PreviousPos = StartPos - 1
    Do While PreviousPos > 0 AndAlso _
             Mid(BodyText, PreviousPos, 1) = " "
        PreviousPos -= 1
    Loop

    If PreviousPos > 0 AndAlso _
       Mid(BodyText, PreviousPos, 1) = "#" AndAlso _
       (PreviousPos = 1 OrElse Mid(BodyText, PreviousPos - 1, 1) <> "#") Then
        Return -1
    End If

    Return 0
End Function

Function CompMacroParameterNeedsGrouping(ByRef BodyText As String, _
    ByRef ParameterName As String) As Integer

    Dim As Integer I
    Dim As Integer TokenEnd
    Dim As Integer InString
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As String Ch
    Dim As String TokenText

    For I = 1 To Len(BodyText)
        Ch = Mid(BodyText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(BodyText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf (Ch >= "A" AndAlso Ch <= "Z") OrElse _
               (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            TokenEnd = I + 1
            Do While TokenEnd <= Len(BodyText)
                If IsCodeIdentifierChar(Mid(BodyText, TokenEnd, 1)) = 0 Then _
                    Exit Do
                TokenEnd += 1
            Loop

            TokenText = UCase(Mid(BodyText, I, TokenEnd - I))
            If TokenText = UCase(ParameterName) AndAlso _
               CompMacroParameterUseIsStringized(BodyText, I) = 0 AndAlso _
               CompMacroParameterTouchesOperator(BodyText, I, TokenEnd - 1) Then

                BeforePos = I - 1
                Do While BeforePos > 0 AndAlso _
                         Mid(BodyText, BeforePos, 1) = " "
                    BeforePos -= 1
                Loop
                AfterPos = TokenEnd
                Do While AfterPos <= Len(BodyText) AndAlso _
                         Mid(BodyText, AfterPos, 1) = " "
                    AfterPos += 1
                Loop

                If Not (BeforePos > 0 AndAlso AfterPos <= Len(BodyText) AndAlso _
                        Mid(BodyText, BeforePos, 1) = "(" AndAlso _
                        Mid(BodyText, AfterPos, 1) = ")") AndAlso _
                   CompMacroUseIsCallArgument(BodyText, I) = 0 Then
                    Return -1
                End If
            End If

            I = TokenEnd - 1
        End If
    Next I

    Return 0
End Function

Function CompMacroParenthesesRisk(ByRef ParameterText As String, _
    ByRef BodyText As String, ByVal IsFunctionLike As Integer, _
    ByVal IsMultiLine As Integer, ByVal IsVariadic As Integer) As Integer

    Dim As Integer I
    Dim As Integer ParameterCount
    Dim As String ParameterName

    If IsMultiLine <> 0 OrElse _
       CompMacroBodyLooksLikeStatement(BodyText) Then Return 0

    If CompMacroBodyHasTopLevelOperator(BodyText) AndAlso _
       CompMacroBodyIsFullyParenthesized(BodyText) = 0 Then Return -1

    If IsFunctionLike = 0 OrElse IsVariadic <> 0 Then Return 0
    ParameterCount = CompMacroListItemCount(ParameterText)

    For I = 0 To ParameterCount - 1
        ParameterName = UCase(Trim(CompMacroListItem(ParameterText, I)))
        If CompMacroParameterNeedsGrouping(BodyText, ParameterName) Then _
            Return -1
    Next I

    Return 0
End Function

Function CompMacroParameterName(ByRef ParameterText As String) As String
    Dim As Integer DotPos
    Dim As String WorkText

    WorkText = UCase(Trim(ParameterText))
    DotPos = InStr(WorkText, "...")
    If DotPos > 0 Then WorkText = Left(WorkText, DotPos - 1)
    Return Trim(WorkText)
End Function

Function CompMacroUndefName(ByRef DirectiveText As String) As String
    Dim As Integer I
    Dim As String WorkText

    If CompStarts(UCase(DirectiveText), "#UNDEF") = 0 Then Return ""
    WorkText = Trim(Mid(DirectiveText, 7))

    For I = 1 To Len(WorkText)
        If IsCodeIdentifierChar(Mid(WorkText, I, 1)) = 0 Then Exit For
    Next I

    If I <= 1 Then Return ""
    Return UCase(Left(WorkText, I - 1))
End Function

Function CompMacroFindFact(MacroFacts() As ComprehensiveMacroAuditFact, _
    ByVal MacroFactCount As Integer, ByRef MacroName As String) As Integer

    Dim As Integer I

    For I = MacroFactCount - 1 To 0 Step -1
        If MacroFacts(I).IsActive <> 0 AndAlso _
           MacroFacts(I).NameText = UCase(MacroName) Then Return I
    Next I

    Return -1
End Function

Function CompMacroLineStartsControlFlow(ByRef CodeText As String) As Integer
    Dim As Integer TokenEnd
    Dim As String WorkText
    Dim As String FirstToken

    WorkText = Trim(UCase(CodeText))
    If Len(WorkText) = 0 Then Return 0

    TokenEnd = 1
    Do While TokenEnd <= Len(WorkText)
        If IsCodeIdentifierChar(Mid(WorkText, TokenEnd, 1)) = 0 Then _
            Exit Do
        TokenEnd += 1
    Loop

    If TokenEnd <= 1 Then Return 0
    FirstToken = Left(WorkText, TokenEnd - 1)

    Select Case FirstToken
        Case "CASE", "DO", "ELSE", "ELSEIF", "END", "ENDIF", _
             "FOR", "IF", "LOOP", "NEXT", "SELECT", "WEND", _
             "WHILE", "WITH"
            Return -1
    End Select

    Return 0
End Function

Function CompMacroBodyHasMultipleStatements(ByRef BodyText As String) _
    As Integer

    Dim As Integer LineStart
    Dim As Integer LineEnd
    Dim As Integer StatementCount
    Dim As String BodyLine
    Dim As String CodeLine

    LineStart = 1

    Do While LineStart <= Len(BodyText)
        LineEnd = InStr(LineStart, BodyText, Chr(10))
        If LineEnd = 0 Then
            BodyLine = Mid(BodyText, LineStart)
            LineStart = Len(BodyText) + 1
        Else
            BodyLine = Mid(BodyText, LineStart, LineEnd - LineStart)
            LineStart = LineEnd + 1
        End If

        CodeLine = Trim(UCase(StripStringsAndComments(BodyLine)))
        If Len(CodeLine) = 0 OrElse ParserLineIsRemComment(CodeLine) Then _
            Continue Do

        ' Conditional directives and line continuations can change whether
        ' separate physical lines are separate statements after expansion.
        If Left(CodeLine, 1) = "#" OrElse _
           CodeLineEndsWithContinuation(CodeLine) Then Return 0

        ' Colon forms include labels and inline control flow. Leave them to
        ' the compiler rather than guessing how the macro expansion groups.
        If InStr(CodeLine, ":") <> 0 Then Return 0
        If CompMacroLineStartsControlFlow(CodeLine) Then Return 0

        StatementCount += 1
        If StatementCount > 1 Then Return -1
    Loop

    Return 0
End Function

Function CompMacroCallIsSingleLineIfBody(ByRef CodeText As String, _
    ByVal NamePosition As Integer) As Integer

    Dim As Integer I
    Dim As Integer TokenEnd
    Dim As Integer Depth
    Dim As Integer BranchPosition
    Dim As Integer BranchEnd
    Dim As Integer IfPosition
    Dim As Integer PreviousPosition
    Dim As Integer PreviousTokenStart
    Dim As Integer PreviousTokenEnd
    Dim As String CodeLine
    Dim As String Ch
    Dim As String TokenText

    CodeLine = UCase(StripStringsAndComments(CodeText))
    If NamePosition <= 0 OrElse NamePosition > Len(CodeLine) Then Return 0
    If Len(CodeLine) < NamePosition Then Return 0

    BranchPosition = 0
    BranchEnd = 0
    IfPosition = 0
    I = 1

    Do While I < NamePosition
        Ch = Mid(CodeLine, I, 1)

        If Ch = "(" OrElse Ch = "{" Then
            Depth += 1
            I += 1
            Continue Do
        ElseIf Ch = ")" OrElse Ch = "}" Then
            If Depth > 0 Then Depth -= 1
            I += 1
            Continue Do
        End If

        If ParserIsIdentStart(Ch) = 0 Then
            I += 1
            Continue Do
        End If

        TokenEnd = I + 1
        Do While TokenEnd <= Len(CodeLine)
            If ParserIsIdentChar(Mid(CodeLine, TokenEnd, 1)) = 0 Then _
                Exit Do
            TokenEnd += 1
        Loop

        TokenText = UCase(Mid(CodeLine, I, TokenEnd - I))
        If Depth = 0 Then
            If TokenText = "IF" Then IfPosition = I
            If TokenText = "THEN" OrElse TokenText = "ELSE" Then
                BranchPosition = I
                BranchEnd = TokenEnd
            End If
        End If

        I = TokenEnd
    Loop

    If BranchPosition = 0 OrElse IfPosition = 0 Then Return 0

    ' The macro must be the first token in the selected branch. This excludes
    ' calls nested in an expression or after another branch statement.
    For I = BranchEnd To NamePosition - 1
        Ch = Mid(CodeLine, I, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Return 0
    Next I

    PreviousPosition = IfPosition - 1
    Do While PreviousPosition > 0
        Ch = Mid(CodeLine, PreviousPosition, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        PreviousPosition -= 1
    Loop

    If PreviousPosition > 0 Then
        Ch = Mid(CodeLine, PreviousPosition, 1)
        If Ch <> ":" Then
            PreviousTokenEnd = PreviousPosition + 1
            PreviousTokenStart = PreviousPosition
            Do While PreviousTokenStart > 0
                If ParserIsIdentChar(Mid(CodeLine, PreviousTokenStart, 1)) = 0 _
                    Then Exit Do
                PreviousTokenStart -= 1
            Loop
            PreviousTokenStart += 1
            TokenText = UCase(Mid(CodeLine, PreviousTokenStart, _
                PreviousTokenEnd - PreviousTokenStart))
            If TokenText <> "THEN" AndAlso TokenText <> "ELSE" Then _
                Return 0
        End If
    End If

    Return -1
End Function

Sub CompMacroStoreFact(MacroFacts() As ComprehensiveMacroAuditFact, _
    ByRef MacroFactCount As Integer, ByRef MacroName As String, _
    ByRef ParameterText As String, ByRef BodyText As String, _
    ByVal DefinitionLine As Integer, ByVal IsFunctionLike As Integer, _
    ByVal IsVariadic As Integer)

    Dim As Integer I

    For I = MacroFactCount - 1 To 0 Step -1
        If MacroFacts(I).NameText = UCase(MacroName) Then Exit For
    Next I

    If I < 0 Then
        I = MacroFactCount
        If I > UBound(MacroFacts) Then
            ReDim Preserve MacroFacts(0 To (UBound(MacroFacts) * 2) + 16) _
                As ComprehensiveMacroAuditFact
        End If
        MacroFactCount += 1
    End If

    MacroFacts(I).NameText = UCase(MacroName)
    MacroFacts(I).ParameterText = ParameterText
    MacroFacts(I).BodyText = UCase(BodyText)
    MacroFacts(I).DefinitionLine = DefinitionLine
    MacroFacts(I).IsFunctionLike = IsFunctionLike
    MacroFacts(I).IsVariadic = IsVariadic
    MacroFacts(I).HasMultipleStatements = _
        CompMacroBodyHasMultipleStatements(BodyText)
    MacroFacts(I).IsActive = IsFunctionLike
End Sub

Sub CompMacroDeactivateFact(MacroFacts() As ComprehensiveMacroAuditFact, _
    ByVal MacroFactCount As Integer, ByRef MacroName As String)

    Dim As Integer I

    I = CompMacroFindFact(MacroFacts(), MacroFactCount, MacroName)
    If I >= 0 Then MacroFacts(I).IsActive = 0
End Sub

Function CompMacroPureFunctionName(ByRef FunctionName As String) As Integer
    Select Case UCase(FunctionName)
        Case "ABS", "ACOS", "ASIN", "ASC", "ASCW", "ATAN", "ATAN2", _
             "BIN", "CBOOL", "CBYTE", "CDBL", "CINT", "CLNG", _
             "CLNGINT", "CSHORT", "CSNG", "CSTR", "CUBYTE", _
             "CUINT", "CULNG", "CULNGINT", "CUSHORT", "COS", _
             "EXP", "FIX", "HEX", "IIF", "INSTR", "INSTRREV", _
             "INT", "LBOUND", "LCASE", "LEFT", "LEN", "LOG", _
             "LOG10", "MID", "OCT", "RIGHT", "RTRIM", "SGN", _
             "SIN", "SPACE", "SQR", "STR", "TAN", "TRIM", _
             "UBOUND", "UCASE", "VAL", "WASC", "WCHR"
            Return -1
    End Select

    Return 0
End Function

Function CompMacroArgumentMayHaveSideEffects(ByRef ArgumentText As String, _
    ByRef KnownArrays As String) As Integer

    Dim As Integer I
    Dim As Integer TokenEnd
    Dim As Integer OpenPos
    Dim As Integer InString
    Dim As String Ch
    Dim As String TokenText

    For I = 1 To Len(ArgumentText)
        Ch = Mid(ArgumentText, I, 1)

        If InString <> 0 Then
            If Ch = Chr(34) Then
                If Mid(ArgumentText, I + 1, 1) = Chr(34) Then
                    I += 1
                Else
                    InString = 0
                End If
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
        ElseIf (Ch >= "A" AndAlso Ch <= "Z") OrElse _
               (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            TokenEnd = I + 1
            Do While TokenEnd <= Len(ArgumentText)
                If IsCodeIdentifierChar(Mid(ArgumentText, TokenEnd, 1)) = 0 _
                    Then Exit Do
                TokenEnd += 1
            Loop
            TokenText = UCase(Mid(ArgumentText, I, TokenEnd - I))

            OpenPos = TokenEnd
            Do While OpenPos <= Len(ArgumentText) AndAlso _
                     Mid(ArgumentText, OpenPos, 1) = " "
                OpenPos += 1
            Loop

            If TokenText = "RND" OrElse TokenText = "INKEY" Then Return -1

            If OpenPos <= Len(ArgumentText) AndAlso _
               Mid(ArgumentText, OpenPos, 1) = "(" AndAlso _
               CompArrayNameInSet(KnownArrays, TokenText) = 0 AndAlso _
               CompMacroPureFunctionName(TokenText) = 0 Then
                Return -1
            End If

            I = TokenEnd - 1
        End If
    Next I

    Return 0
End Function


Function CompFindCallArgumentRanges(ByRef CodeUpper As String, _
    ByVal OpenParenPosition As LongInt, _
    ByVal ArgumentCapacity As LongInt, _
    ArgumentStarts() As LongInt, ArgumentEnds() As LongInt, _
    ByRef ArgumentCountOut As LongInt) As Integer

    Dim As LongInt Position
    Dim As LongInt ParenthesisDepth
    Dim As LongInt BraceDepth
    Dim As LongInt SquareDepth
    Dim As LongInt ArgumentStart
    Dim As LongInt TextPosition
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer HasSeparator
    Dim As Integer ArgumentHasText
    Dim As String CharacterText

    ArgumentCountOut = 0
    If Len(CodeUpper) > 65536 OrElse OpenParenPosition < 1 OrElse _
       OpenParenPosition > Len(CodeUpper) OrElse _
       Mid(CodeUpper, OpenParenPosition, 1) <> "(" Then
        Return 0
    End If

    ' Its sole caller passes two fixed arrays of this exact capacity.
    If ArgumentCapacity <> _
       FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        Return 0
    End If

    ParenthesisDepth = 1
    ArgumentStart = OpenParenPosition + 1
    For Position = OpenParenPosition + 1 To Len(CodeUpper)
        CharacterText = Mid(CodeUpper, Position, 1)

        If InString <> 0 Then
            If EscapedString <> 0 AndAlso CharacterText = "\" Then
                Position += 1
            ElseIf CharacterText = Chr(34) Then
                If Position < Len(CodeUpper) AndAlso _
                   Mid(CodeUpper, Position + 1, 1) = Chr(34) Then
                    Position += 1
                Else
                    InString = 0
                    EscapedString = 0
                End If
            End If
            Continue For
        End If

        If CharacterText = Chr(34) Then
            InString = -1
            If Position > 1 AndAlso _
               Mid(CodeUpper, Position - 1, 1) = "!" Then
                EscapedString = -1
            End If
            Continue For
        End If

        If CharacterText = "(" Then
            ParenthesisDepth += 1
            Continue For
        End If

        If CharacterText = ")" Then
            If ParenthesisDepth <= 0 Then Return 0
            If ParenthesisDepth = 1 Then
                If BraceDepth <> 0 OrElse SquareDepth <> 0 Then Return 0

                ArgumentHasText = 0
                For TextPosition = ArgumentStart To Position - 1
                    CharacterText = Mid(CodeUpper, TextPosition, 1)
                    If CharacterText <> " " AndAlso _
                       CharacterText <> Chr(9) AndAlso _
                       CharacterText <> Chr(10) AndAlso _
                       CharacterText <> Chr(13) Then
                        ArgumentHasText = -1
                        Exit For
                    End If
                Next TextPosition

                If HasSeparator <> 0 OrElse ArgumentHasText <> 0 Then
                    If ArgumentCountOut >= ArgumentCapacity Then Return 0
                    ArgumentStarts(ArgumentCountOut) = ArgumentStart
                    ArgumentEnds(ArgumentCountOut) = Position - 1
                    ArgumentCountOut += 1
                End If
                Return -1
            End If

            ParenthesisDepth -= 1
            Continue For
        End If

        If CharacterText = "{" Then
            BraceDepth += 1
            Continue For
        ElseIf CharacterText = "}" Then
            If BraceDepth <= 0 Then Return 0
            BraceDepth -= 1
            Continue For
        ElseIf CharacterText = "[" Then
            SquareDepth += 1
            Continue For
        ElseIf CharacterText = "]" Then
            If SquareDepth <= 0 Then Return 0
            SquareDepth -= 1
            Continue For
        End If

        If CharacterText = "," AndAlso ParenthesisDepth = 1 AndAlso _
           BraceDepth = 0 AndAlso SquareDepth = 0 Then
            If ArgumentCountOut >= ArgumentCapacity Then Return 0
            ArgumentStarts(ArgumentCountOut) = ArgumentStart
            ArgumentEnds(ArgumentCountOut) = Position - 1
            ArgumentCountOut += 1
            ArgumentStart = Position + 1
            HasSeparator = -1
        End If
    Next Position

    Return 0
End Function


Sub CompCheckTooManyProcedureLocals(ByRef FilePath As String, _
    ByVal LineNumber As Integer, _
    SeenRules() As ComprehensiveRuleSeen, ByRef SeenRuleCount As Integer)

    Dim As LongInt LocalCount
    Dim As LongInt HeaderStartLine
    Dim As String Message

    ' Model 20 counts actual bindings once through their canonical owners.
    If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then Exit Sub

    If SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-DESIGN-001", "design") = 0 OrElse _
       FblintCompilerIsAuthoritative() = 0 OrElse _
       FileExtensionLower(FilePath) <> ".bas" Then
        Exit Sub
    End If

    If FblintSemanticProcedureLocalCountAtLine( _
       FilePath, LineNumber, LocalCount, HeaderStartLine) = 0 OrElse _
       LocalCount <= Options.MaxProcedureLocals Then
        Exit Sub
    End If

    Message = "procedure has " + LTrim(Str(LocalCount)) + _
        " compiler-resolved local variables and constants, exceeding the " + _
        "configured limit of " + LTrim(Str(Options.MaxProcedureLocals)) + _
        "; consider splitting the routine or grouping related state."
    CompAdd FilePath, HeaderStartLine, 1, "FBL-DESIGN-001", "design", _
        Message, SeenRules(), SeenRuleCount
End Sub






' -------------------------------------------------------------------------
' Finding publication and orchestration
' -------------------------------------------------------------------------

Sub CompRemoveSupersededFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef RuleId As String)

    Dim As Integer FindingIndex
    Dim As Integer ShiftIndex

    FindingIndex = 0
    Do While FindingIndex < FindingCount
        If Findings(FindingIndex).Path = FilePath AndAlso _
           Findings(FindingIndex).Line = LineNumber AndAlso _
           Findings(FindingIndex).RuleId = RuleId Then
            For ShiftIndex = FindingIndex To FindingCount - 2
                Findings(ShiftIndex).Path = Findings(ShiftIndex + 1).Path
                Findings(ShiftIndex).Line = Findings(ShiftIndex + 1).Line
                Findings(ShiftIndex).Column = Findings(ShiftIndex + 1).Column
                Findings(ShiftIndex).RuleId = Findings(ShiftIndex + 1).RuleId
                Findings(ShiftIndex).Severity = Findings(ShiftIndex + 1).Severity
                Findings(ShiftIndex).Category = Findings(ShiftIndex + 1).Category
                Findings(ShiftIndex).Message = Findings(ShiftIndex + 1).Message
            Next ShiftIndex
            FindingCount -= 1
        Else
            FindingIndex += 1
        End If
    Loop
End Sub

' Count explicit exits only in compiler-confirmed procedure spans. If source
' syntax cannot be classified without guessing, leave that procedure unchecked.


' Comprehensive rules intentionally share one ordered source pass and state machine. FB-LINTER: DISABLE-NEXT-LINE FBL110 FBL111
Sub RunComprehensiveRuleChecks(ByRef FilePath As String)
    Dim As String ExtLower
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As String LineText
    Dim As String RuleLineText
    Dim As String RawUpper
    Dim As String CodeUpper
    Dim As String CompSecUnicodeText
    Dim As Integer CompSecUnicodeScanEnabled
    Dim As ConfusableScanState CompSecConfusableState
    Dim As Integer CompSecUnicodeColumn
    Dim As String CompArrayModeText
    Dim As Integer BlockCommentDepth
    Dim As Integer CompLineStartedInBlockComment
    Dim As String HeaderUpper
    Dim As Integer CompIfDepth
    Dim As Integer ResourceTouchCount
    Dim As Integer SharedStateSeen
    Dim As String CompKnownArrays
    Dim As String CompKnownZeroBasedArrays
    Dim As String CompKnownFixedArrays
    Dim As Integer CompArraysAreDynamic
    Dim As String CompCurrentArrayName
    Dim As String CompPreviousCodeUpper
    Dim As String CompReturnPreviousCodeUpper
    Dim As String CompReturnPreviousRawUpper
    Dim As Integer CompReturnPreviousSourceSpanSafe
    Dim As Integer CompReturnCurrentSourceSpanSafe
    Dim As LongInt CompReturnAssignmentColumn
    Dim As Integer CompDeclSuffixColumn
    Dim As Integer CompStyleSuffixColumn
    Dim As String CompPtrDereferencedNames
    Dim As String CompPtrSafeFields
    Dim As String CompPtrSafeNames
    Dim As String CompPtrAssignmentName
    Dim As String CompPtrDereferenceNameText
    Dim As String CompPtrFieldName
    Dim As String CompPtrNullCheckNameText
    Dim As String CompPtrReturningNullGuardNameText
    Dim As String CompPtrMultilineNullGuardNameText
    Dim As String CompPtrNonNullBranchNameText
    Dim As String CompPtrSafeAssignmentNameText
    Dim As String CompPtrRecentAllocationName
    Dim As String CompPtrAllocateNames
    Dim As String CompPtrNewNames
    Dim As String CompPtrDeleteNameText
    Dim As Integer CompDeclarationLineAmbiguous
    Dim As Integer CompStyleContinuationActive
    Dim As Integer CompStyleLineContinued
    Dim As LongInt CompStyleStatementColumn
    Dim As LongInt CompStyleLiteralColumn
    Dim As String CompStyleMaskedLine
    Dim As UByte CompPtrNewArrayShapeBySymbol()
    Dim As Integer CompPtrNewArrayShape
    Dim As Integer CompPtrDeleteIsArray
    Dim As LongInt CompPtrBindingReferenceCount
    Dim As LongInt CompPtrNewTargetStartColumn
    Dim As LongInt CompPtrNewTargetEndColumn
    Dim As LongInt CompPtrDeleteTargetStartColumn
    Dim As LongInt CompPtrDeleteTargetEndColumn
    Dim As LongInt CompPtrNewTargetSymbolId
    Dim As LongInt CompPtrNewTargetSubTypeId
    Dim As LongInt CompPtrDeleteTargetSymbolId
    Dim As String CompPtrNewTargetName
    Dim As String CompPtrDirectDeleteName
    Dim As Integer CompPtrClearUsageFlags
    Dim As Integer CompPtrNumericCastTypeCode
    Dim As Integer CompPtrNumericCastColumn
    Dim As String CompPtrPendingDeallocateName
    Dim As Integer CompPtrPendingDeallocateLine
    Dim As Integer CompPtrUnsafeDereference
    Dim As String CompPtrActiveNullGuardName
    Dim As Integer CompPtrActiveNullGuardDepth
    Dim As Integer CompPtrActiveNullGuardReturns
    Dim As Integer CompPtrNonNullBranchCount
    Dim As String CompPtrNonNullBranchNames(1 To 32)
    Dim As Integer CompPtrNonNullBranchDepths(1 To 32)
    Dim As Integer CompPtrNonNullBranchActive(1 To 32)
    Dim As Integer CompPtrNonNullBranchIndex
    Dim As Integer CompRetInFunction
    Dim As Integer CompRetSawInlineAsm
    Dim As Integer CompRetHeaderOpen
    Dim As Integer CompRetHeaderHasByRef
    Dim As String CompRetFunctionName
    Dim As String CompRetNewFunctionName
    Dim As Integer CompRetSawNameAssign
    Dim As Integer CompRetSawConditionalAssign
    Dim As Integer CompRetSawUnconditionalAssign
    Dim As Integer CompRetSawReturnExpr
    Dim As Integer CompRetSawExitFunction
    Dim As Integer CompRetSawCleanupLabel
    Dim As Integer CompRetSawRecursiveCall
    Dim As Integer CompRetSawBranch
    Dim As Integer CompRetAssignCount
    Dim As Integer CompRetInitialDefaultAssign
    Dim As Integer CompRetFunctionIsOverload
    Dim As Integer CompRetFunctionIsNaked
    Dim As LongInt CompRetByRefParameterColumn
    Dim As Integer CompInAsmBlock
    Dim As Integer CompScreenLockBalance
    Dim As Integer CompScreenFirstLockLine
    Dim As Integer CompOptionSeen
    Dim As Integer CompOptionCodeSeen
    Dim As Integer CompOptionPrivateSeen
    Dim As Integer CompOptionPrivateRelevant
    Dim As Integer CompOptionQbModeLine
    Dim As Integer CompOptionEscapeActive
    Dim As Integer CompNextLineIsContinuedIfBody
    Dim As Integer CompCurrentLineIsContinuedIfBody
    Dim As Integer CompIncludeInMacro
    Dim As Integer CompIncludeInEnum
    Dim As Integer CompIncludeInRoutine
    Dim As Integer CompIncludePreprocContinuation
    Dim As Integer CompIncludeGeneratedContext
    Dim As Integer CompDisabledPreprocDepth
    Dim As Integer CompActiveElseFromDisabledDepth
    Dim As Integer CompPreprocessorDepth
    Dim As Integer CompLineIsSuppressionComment
    Dim As Integer CompPrevLineWasComment
    Dim As Integer CompRandomSeedBoundarySeen
    Dim As Integer CompFirstUnseededRndLine
    Dim As Integer CompPairMutexBalance
    Dim As Integer CompPairFirstMutexLockLine
    Dim As String CompPairRoutineName
    Dim As Integer CompNumDataInitializerDepth
    Dim As Integer CompNumDataInitializerPending
    Dim As Integer CompNumDataInitializerStarted
    Dim As Integer CompNumWideningHit
    Dim As Integer CompNumSemanticTargetWidthKnown
    Dim As Integer CompNumSemanticIntegerWidth
    Dim As LongInt CompNumMagicCursor
    Dim As LongInt CompNumMagicStartColumn
    Dim As LongInt CompNumMagicEndColumn
    Dim As LongInt CompNumMagicOperator
    Dim As Integer CompNumMagicLiteralColumn
    Dim As Integer CompNumModuloMayOverflow
    Dim As Integer CompNumQbDialect
    Dim As Integer CompNumSuffixTypesEnabled
    Dim As Integer CompNumInType      '' UDT nesting depth for context-sensitive rules
    Dim As Integer CompNumConstContinuation
    Dim As Integer CompNumConstContinuationLine
    Dim As Integer CompIncludeRoutineDepth
    Dim As Integer CompIncludeDeclarationContinues
    Dim As Integer CompIncludeDeclarationLine
    Dim As String CompIncludeDeclarationMacros
    Dim As String CompIncludeCurrentMacroName
    Dim As Integer CompIncludeCurrentMacroSawCode
    Dim As Integer CompIncludeCurrentMacroStartsDeclaration
    Dim As ComprehensiveMacroAuditFact CompMacroFacts()
    Dim As Integer CompMacroFactCount
    Dim As Integer CompMacroAuditInMultiline
    Dim As Integer CompMacroAuditLine
    Dim As Integer CompMacroAuditFunctionLike
    Dim As Integer CompMacroAuditVariadic
    Dim As Integer CompMacroFunctionLike
    Dim As Integer CompMacroVariadic
    Dim As String CompMacroAuditName
    Dim As String CompMacroAuditParameters
    Dim As String CompMacroAuditBody
    Dim As String CompMacroName
    Dim As String CompMacroParameters
    Dim As String CompMacroBody
    Dim As String CompMacroNameToUndef
    ReDim SeenRules(0 To COMPREHENSIVE_SEEN_RULE_CAPACITY - 1) As ComprehensiveRuleSeen
    Dim As Integer SeenRuleCount

    ExtLower = FileExtensionLower(FilePath)
    If ExtLower <> ".bas" And ExtLower <> ".bi" Then Exit Sub

    CompKnownArrays = ";"
    CompKnownZeroBasedArrays = ";"
    CompKnownFixedArrays = ";"
    CompArraysAreDynamic = 0
    CompIncludeDeclarationMacros = ";"
    CompPreprocessorDepth = 0
    CompPtrDereferencedNames = ";"
    CompPtrSafeFields = ";"
    CompPtrSafeNames = ";"
    CompPtrRecentAllocationName = ""
    CompPtrAllocateNames = ";"
    CompPtrNewNames = ";"
    CompPtrPendingDeallocateName = ""
    CompPtrPendingDeallocateLine = 0
    If RuleIsEnabled("FBL-PTR-032", "ptr") AndAlso _
       FblintSemanticAuthoritative <> 0 AndAlso _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) <> 0 AndAlso _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 AndAlso _
       FblintSemanticSymbolTypeCapacity > 0 Then
        ReDim CompPtrNewArrayShapeBySymbol( _
            0 To FblintSemanticSymbolTypeCapacity - 1) As UByte
    End If
    CompPtrActiveNullGuardName = ""
    CompPtrActiveNullGuardDepth = 0
    CompPtrActiveNullGuardReturns = 0
    CompPtrNonNullBranchCount = 0
    ReDim CompMacroFacts(0 To 15) As ComprehensiveMacroAuditFact
    CompMacroFactCount = 0
    CompMacroAuditInMultiline = 0
    CompMacroAuditLine = 0
    CompMacroAuditFunctionLike = 0
    CompMacroAuditVariadic = 0
    CompMacroAuditName = ""
    CompMacroAuditParameters = ""
    CompMacroAuditBody = ""
    CompNumWideningHit = 0
    CompNumSemanticTargetWidthKnown = 0
    CompNumSemanticIntegerWidth = 0
    CompNumQbDialect = 0
    CompNumSuffixTypesEnabled = 0
    If LCase(Options.Target) = "windows" Then
        CompNumSemanticTargetWidthKnown = -1
        CompNumSemanticIntegerWidth = 32
    End If


    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    CompOptionEscapeActive = 0
    CompStyleContinuationActive = 0
    CompStyleLineContinued = 0
    CompSecUnicodeScanEnabled = _
        (SourceCacheFiles(Reader.CacheIndex).HasWideEncoding = 0)
    CompSecConfusableState.RemainingFindings = CONFUSABLE_MAX_FINDINGS_PER_FILE
    CompSecConfusableState.LimitReported = 0

    ' Wide source uses a separate decoded physical-line view. Feeding it to
    ' the ordinary reader would invalidate the byte coordinates of other rules.
    If RuleIsEnabled("FBL-SEC-010", "sec") AndAlso _
       SourceCacheFiles(Reader.CacheIndex).FirstUnicodeLineIndex >= 0 Then
        For UnicodeLineNumber As Integer = 1 To SourceCacheFiles(Reader.CacheIndex).UnicodeLineCount
            CompSecUnicodeText = CompSecUnicodeSourceControl(SourceCacheUnicodeLines( _
                SourceCacheFiles(Reader.CacheIndex).FirstUnicodeLineIndex + UnicodeLineNumber - 1))
            If Len(CompSecUnicodeText) > 0 Then
                CompAdd FilePath, UnicodeLineNumber, 1, "FBL-SEC-010", _
                    "sec", CompSecUnicodeText, SeenRules(), SeenRuleCount
            End If
        Next UnicodeLineNumber
    End If

    If RuleIsEnabled("FBL-SEC-014", "sec") AndAlso _
       SourceCacheFiles(Reader.CacheIndex).FirstUnicodeLineIndex >= 0 Then
        For UnicodeLineNumber As Integer = 1 To SourceCacheFiles(Reader.CacheIndex).UnicodeLineCount
            CompSecCheckConfusableLine FilePath, UnicodeLineNumber, SourceCacheUnicodeLines( _
                SourceCacheFiles(Reader.CacheIndex).FirstUnicodeLineIndex + UnicodeLineNumber - 1), CompSecConfusableState
        Next UnicodeLineNumber
    End If

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1

        If CompSecUnicodeScanEnabled <> 0 Then
            If RuleIsEnabled("FBL-SEC-010", "sec") Then
                CompSecUnicodeText = CompSecUnicodeSourceControl(LineText)
                If Len(CompSecUnicodeText) <> 0 Then
                    CompAdd FilePath, LineNumber, 1, "FBL-SEC-010", _
                        "sec", CompSecUnicodeText, SeenRules(), SeenRuleCount
                End If
            End If

            CompSecCheckConfusableLine FilePath, LineNumber, LineText, CompSecConfusableState
        End If

        ' HeaderUpper is deliberately capped at eighty lines. FB-LINTER: DISABLE-NEXT-LINE FBL503
        If LineNumber <= 80 Then HeaderUpper += UCase(LineText) + Chr(10)

        CompLineStartedInBlockComment = BlockCommentDepth
        RuleLineText = StripBlockCommentsWithState(LineText, BlockCommentDepth)
        RawUpper = UCase(RuleLineText)
        CodeUpper = TrimUpperCode(RuleLineText)
        CompReturnCurrentSourceSpanSafe = -1
        If CompLineStartedInBlockComment <> 0 OrElse _
           InStr(LineText, "/'") <> 0 OrElse _
           InStr(LineText, "'/") <> 0 Then
            CompReturnCurrentSourceSpanSafe = 0
        End If
        CompArrayModeText = UCase(Trim(LineText))

        If RuleIsEnabled("FBL-STYLE-002", "style") AndAlso _
           CompLineStartedInBlockComment = 0 AndAlso _
           CompPreprocessorDepth = 0 AndAlso _
           CompDisabledPreprocDepth = 0 AndAlso _
           CompIncludeInMacro = 0 AndAlso _
           CompMacroAuditInMultiline = 0 AndAlso _
           CompInAsmBlock = 0 AndAlso _
           CompStarts(CodeUpper, "#") = 0 AndAlso _
           (CodeUpper <> "ASM" AndAlso _
            CompStarts(CodeUpper, "ASM ") = 0) AndAlso _
           CompStarts(CodeUpper, "END ASM") = 0 AndAlso _
           CompStyleKnownMacroAppears(CodeUpper) = 0 AndAlso _
           CompNumLowercaseLongSuffix(RuleLineText, CodeUpper, _
               CompStyleSuffixColumn) Then
            CompAdd FilePath, LineNumber, CompStyleSuffixColumn, _
                "FBL-STYLE-002", "style", _
                "integer literal uses lowercase `l`; uppercase `L` is clearer than digit `1`.", _
                SeenRules(), SeenRuleCount
        End If

        If RuleIsEnabled("FBL-STYLE-005", "style") AndAlso _
           (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
           CompLineStartedInBlockComment = 0 AndAlso _
           CompPreprocessorDepth = 0 AndAlso _
           CompDisabledPreprocDepth = 0 AndAlso _
           CompIncludeInMacro = 0 AndAlso _
           CompMacroAuditInMultiline = 0 AndAlso _
           CompInAsmBlock = 0 AndAlso _
           CompStarts(CodeUpper, "#") = 0 AndAlso _
           (CodeUpper <> "ASM" AndAlso _
            CompStarts(CodeUpper, "ASM ") = 0) AndAlso _
           CompStarts(CodeUpper, "END ASM") = 0 AndAlso _
           CompStyleKnownMacroAppears(CodeUpper) = 0 Then
            CompStyleMaskedLine = CompStyleMaskStatementSource( _
                RuleLineText, CompOptionEscapeActive)
            CompStyleLiteralColumn = _
                CompStyleLeadingZeroIntegerColumn(CompStyleMaskedLine)
            If CompStyleLiteralColumn > 0 Then
                CompAdd FilePath, LineNumber, CompStyleLiteralColumn, _
                    "FBL-STYLE-005", "style", _
                    "decimal integer literal has leading zeros; remove the padding or use an explicit `&O` prefix when octal was intended.", _
                    SeenRules(), SeenRuleCount
            End If
        End If

        If RuleIsEnabled("FBL-STYLE-006", "style") AndAlso _
           Schema27CurrentProducerAvailable() = 0 AndAlso _
           (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
           CompLineStartedInBlockComment = 0 AndAlso _
           CompPreprocessorDepth = 0 AndAlso _
           CompDisabledPreprocDepth = 0 AndAlso _
           CompIncludeInMacro = 0 AndAlso _
           CompMacroAuditInMultiline = 0 AndAlso _
           CompInAsmBlock = 0 AndAlso _
           CompStarts(CodeUpper, "#") = 0 AndAlso _
           (CodeUpper <> "ASM" AndAlso _
            CompStarts(CodeUpper, "ASM ") = 0) AndAlso _
           CompStarts(CodeUpper, "END ASM") = 0 AndAlso _
           CompStyleKnownMacroAppears(CodeUpper) = 0 AndAlso _
           CompStyleMixedOperatorPrecedence(FilePath, LineNumber, _
               LineText, CompLineStartedInBlockComment) <> 0 Then
            CompAdd FilePath, LineNumber, 1, "FBL-STYLE-006", "style", _
                "built-in integer arithmetic, shift, and bitwise operators are mixed without grouping at one level; add parentheses to show the intended order.", _
                SeenRules(), SeenRuleCount
        End If

        If RuleIsEnabled("FBL-STYLE-004", "style") AndAlso _
           (Options.Profile = "style" OrElse SelectedRuleCount > 0) Then
            CompStyleLineContinued = CompStyleContinuationActive
            CompStyleContinuationActive = 0
            CompStyleMaskedLine = CompStyleMaskStatementSource( _
                RuleLineText, CompOptionEscapeActive)
            If CodeLineEndsWithContinuation( _
                UCase(Trim(CompStyleMaskedLine))) <> 0 Then
                CompStyleContinuationActive = -1
            End If

            If CompStyleLineContinued = 0 AndAlso _
               CompStyleContinuationActive = 0 AndAlso _
               CompLineStartedInBlockComment = 0 AndAlso _
               InStr(LineText, "/'") = 0 AndAlso _
               InStr(LineText, "'/") = 0 AndAlso _
               CompPreprocessorDepth = 0 AndAlso _
               CompDisabledPreprocDepth = 0 AndAlso _
               CompIncludeInMacro = 0 AndAlso _
               CompMacroAuditInMultiline = 0 AndAlso _
               CompInAsmBlock = 0 AndAlso _
               CompStarts(CodeUpper, "#") = 0 AndAlso _
               (CodeUpper <> "ASM" AndAlso _
                CompStarts(CodeUpper, "ASM ") = 0) AndAlso _
               CompStarts(CodeUpper, "END ASM") = 0 AndAlso _
               CompStarts(CodeUpper, "OPTION ESCAPE") = 0 AndAlso _
               CompStyleKnownMacroAppears(CodeUpper) = 0 Then
                CompStyleStatementColumn = _
                    CompStyleMultipleStatementsColumn( _
                        FilePath, LineNumber, RuleLineText, _
                        CompOptionEscapeActive)
                If CompStyleStatementColumn > 0 Then
                    CompAdd FilePath, LineNumber, _
                        CompStyleStatementColumn, "FBL-STYLE-004", "style", _
                        "multiple statements share one physical line; expand inline `If` branches and move colon-separated statements onto separate lines.", _
                        SeenRules(), SeenRuleCount
                End If
            End If
        End If


        ' #cmdline may replace the selected target or dialect for this module.
        If CompStarts(CodeUpper, "#CMDLINE") Then
            CompNumSemanticTargetWidthKnown = 0
            If CompNumQbDialect = 0 Then
                CompNumSemanticIntegerWidth = 0
            End If
            Select Case CompOptionCommandLineLanguageName(RuleLineText)
            Case "QB"
                CompNumQbDialect = -1
                CompNumSuffixTypesEnabled = -1
                CompNumSemanticTargetWidthKnown = 0
                CompNumSemanticIntegerWidth = 16
            Case "FBLITE", "DEPRECATED"
                CompNumSuffixTypesEnabled = -1
            Case "FB"
                CompNumSuffixTypesEnabled = 0
            End Select
        ElseIf CompStarts(CodeUpper, "#LANG") Then
            Select Case CompOptionLanguageName(RuleLineText, CodeUpper)
            Case "QB"
                CompNumQbDialect = -1
                CompNumSuffixTypesEnabled = -1
                CompNumSemanticTargetWidthKnown = 0
                CompNumSemanticIntegerWidth = 16
            Case "FBLITE", "DEPRECATED"
                CompNumSuffixTypesEnabled = -1
            Case "FB"
                CompNumSuffixTypesEnabled = 0
            End Select
        End If

        If CompPreprocessorDepth = 0 AndAlso _
           CompIncludeInMacro = 0 AndAlso _
           CompOptionCodeSeen = 0 AndAlso _
           (SelectedRuleCount = 0 OrElse _
            RuleIsEnabled("FBL-COMP-003", "comp")) AndAlso _
           CompCompilerCmdlineDisablesWarnings(RuleLineText) Then
            CompAdd FilePath, LineNumber, 1, "FBL-COMP-003", _
                "comp", "source `#cmdline` requests `-w none`; fbc may ignore it with `-z nocmdline` or outside the first module.", _
                SeenRules(), SeenRuleCount
        End If


        CompCurrentLineIsContinuedIfBody = CompNextLineIsContinuedIfBody
        CompNextLineIsContinuedIfBody = 0

        If InStr(CodeUpper, "THEN") <> 0 AndAlso _
           CodeLineEndsWithContinuation(CodeUpper) Then
            CompNextLineIsContinuedIfBody = -1
        End If

        CompLineIsSuppressionComment = 0

        If CompStarts(Trim(RawUpper), "'") OrElse CompStarts(Trim(RawUpper), "/'") Then
            CompLineIsSuppressionComment = -1
        End If

        ' OPTION DYNAMIC affects later declarations for the complete module.
        ' Comment metacommands have no CodeUpper text and must be processed
        ' before blank/comment lines are skipped. Disabled #if branches are
        ' not part of the compiled module and cannot change its array mode.
        If CompDisabledPreprocDepth = 0 Then
            If CodeUpper = "OPTION DYNAMIC" OrElse _
               (CompLineStartedInBlockComment = 0 AndAlso _
                (CompArrayModeText = "'$DYNAMIC" OrElse _
                 CompArrayModeText = "REM $DYNAMIC")) Then
                CompArraysAreDynamic = -1
            ElseIf CodeUpper = "OPTION STATIC" OrElse _
                   (CompLineStartedInBlockComment = 0 AndAlso _
                    (CompArrayModeText = "'$STATIC" OrElse _
                     CompArrayModeText = "REM $STATIC")) Then
                CompArraysAreDynamic = 0
            End If

        End If

        If Len(CodeUpper) = 0 Then
            If CompLineIsSuppressionComment Then
                CompPrevLineWasComment = -1
            End If
            Continue Do
        End If

        ''
        '' Semantic rules should not fire inside source that the compiler is
        '' clearly not compiling. This handles the common maintenance pattern
        '' of keeping old experiments behind #if 0 without treating that dead
        '' code as live production code.
        ''
        '' This is intentionally limited to obvious false conditions. A full
        '' conditional-compilation evaluator belongs in the parser layer where
        '' project defines and target symbols are available.
        ''
        If CompStarts(CodeUpper, "#IF ") OrElse _
           CompStarts(CodeUpper, "#IFDEF ") OrElse _
           CompStarts(CodeUpper, "#IFNDEF ") Then
            CompPreprocessorDepth += 1
        ElseIf CompStarts(CodeUpper, "#ENDIF") Then
            If CompPreprocessorDepth > 0 Then
                CompPreprocessorDepth -= 1
            End If
        End If

        If CompDisabledPreprocDepth > 0 Then
            If CompStarts(CodeUpper, "#IF ") Then
                CompDisabledPreprocDepth += 1
            ElseIf (CompStarts(CodeUpper, "#ELSE") Or _
                    CompStarts(CodeUpper, "#ELSEIF ")) And _
                   CompDisabledPreprocDepth = 1 Then
                CompDisabledPreprocDepth = 0
                CompActiveElseFromDisabledDepth += 1
            ElseIf CompStarts(CodeUpper, "#ENDIF") Then
                CompDisabledPreprocDepth -= 1
            End If

            Continue Do
        End If

        If CompActiveElseFromDisabledDepth > 0 Then
            If CompStarts(CodeUpper, "#ENDIF") Then
                CompActiveElseFromDisabledDepth -= 1
                Continue Do
            End If
        End If

        If CompStarts(CodeUpper, "#IF 0") OrElse _
           CompStarts(CodeUpper, "#IF FALSE") Then
            CompDisabledPreprocDepth = 1
            Continue Do
        End If

        If CompMacroAuditInMultiline <> 0 Then
            If CompStarts(CodeUpper, "#ENDMACRO") Then
                CompMacroStoreFact CompMacroFacts(), CompMacroFactCount, _
                    CompMacroAuditName, CompMacroAuditParameters, _
                    CompMacroAuditBody, CompMacroAuditLine, _
                    CompMacroAuditFunctionLike, CompMacroAuditVariadic
                CompMacroAuditInMultiline = 0
                CompMacroAuditLine = 0
                CompMacroAuditName = ""
                CompMacroAuditParameters = ""
                CompMacroAuditBody = ""
            Else
                CompMacroAuditBody += UCase(RuleLineText) + Chr(10)
            End If
        ElseIf CompStarts(CodeUpper, "#MACRO") Then
            If CompMacroParseDefinition(RuleLineText, -1, _
                CompMacroName, CompMacroParameters, CompMacroBody, _
                CompMacroFunctionLike, CompMacroVariadic) Then
                CompMacroAuditInMultiline = -1
                CompMacroAuditLine = LineNumber
                CompMacroAuditName = CompMacroName
                CompMacroAuditParameters = CompMacroParameters
                CompMacroAuditBody = ""
                CompMacroAuditFunctionLike = CompMacroFunctionLike
                CompMacroAuditVariadic = CompMacroVariadic
            End If
        ElseIf CompStarts(CodeUpper, "#DEFINE") Then
            If CompMacroParseDefinition(RuleLineText, 0, _
                CompMacroName, CompMacroParameters, CompMacroBody, _
                CompMacroFunctionLike, CompMacroVariadic) Then
                CompMacroStoreFact CompMacroFacts(), CompMacroFactCount, _
                    CompMacroName, CompMacroParameters, CompMacroBody, _
                    LineNumber, CompMacroFunctionLike, CompMacroVariadic
            End If
        ElseIf CompStarts(CodeUpper, "#UNDEF") Then
            CompMacroNameToUndef = CompMacroUndefName(RuleLineText)
            If Len(CompMacroNameToUndef) > 0 Then
                CompMacroDeactivateFact CompMacroFacts(), _
                    CompMacroFactCount, CompMacroNameToUndef
            End If
        End If

        '
        ' Assembly instructions are not FreeBASIC expressions.  Preserve the
        ' documented [Function] result-slot signal for return analysis, but do
        ' not run array, pointer, numeric, or declaration rules over the body.
        '
        If CompInAsmBlock <> 0 Then
            If CompRetInFunction Then CompRetSawInlineAsm = -1
            If CompRetInFunction AndAlso _
               (InStr(RawUpper, "[FUNCTION]") <> 0 OrElse _
                InStr(RawUpper, "[ FUNCTION ]") <> 0) Then
                CompRetSawNameAssign = -1
                CompRetSawUnconditionalAssign = -1
            End If

            If CompStarts(CodeUpper, "END ASM") Then CompInAsmBlock = 0
            Continue Do
        End If

        If CodeUpper = "ASM" OrElse CompStarts(CodeUpper, "ASM ") Then
            CompInAsmBlock = -1
            If CompRetInFunction Then CompRetSawInlineAsm = -1
        End If

        If CompStarts(CodeUpper, "SUB ") Or _
           CompStarts(CodeUpper, "PRIVATE SUB ") Or _
           CompStarts(CodeUpper, "PUBLIC SUB ") Or _
           CompStarts(CodeUpper, "FUNCTION ") Or _
           CompStarts(CodeUpper, "PRIVATE FUNCTION ") Or _
           CompStarts(CodeUpper, "PUBLIC FUNCTION ") Or _
           CompStarts(CodeUpper, "PROPERTY ") Or _
           CompStarts(CodeUpper, "PRIVATE PROPERTY ") Or _
           CompStarts(CodeUpper, "PUBLIC PROPERTY ") Or _
           CompStarts(CodeUpper, "CONSTRUCTOR ") Or _
           CompStarts(CodeUpper, "DESTRUCTOR ") Then
            CompOptionPrivateRelevant = -1
            CompPtrDereferencedNames = ";"
            CompPtrSafeFields = ";"
            CompPtrSafeNames = ";"
            CompPtrAllocateNames = ";"
            CompPtrNewNames = ";"
            CompPtrActiveNullGuardName = ""
            CompPtrActiveNullGuardDepth = 0
            CompPtrActiveNullGuardReturns = 0
            CompPtrNonNullBranchCount = 0
            CompPairMutexBalance = 0
            CompPairFirstMutexLockLine = 0
            CompPairRoutineName = RoutineStartName(CodeUpper)
            CompIncludeInRoutine += 1
        End If
        CompIncludeGeneratedContext = CompIncludeInMacro OrElse _
            CompIncludeInEnum OrElse CompIncludeInRoutine OrElse _
            CompIncludePreprocContinuation

        If CompIncludeInMacro <> 0 AndAlso _
           CompStarts(CodeUpper, "#ENDMACRO") = 0 AndAlso _
           CompIncludeCurrentMacroSawCode = 0 Then
            CompIncludeCurrentMacroSawCode = -1
            CompIncludeCurrentMacroStartsDeclaration = _
                CompIncludeMacroStartsDeclaration(CodeUpper)
        End If

        If CompStarts(CodeUpper, "#MACRO") Then
            CompIncludeInMacro = -1
            CompIncludeCurrentMacroName = _
                CompIncludeMacroDefinitionName(CodeUpper)
            CompIncludeCurrentMacroSawCode = 0
            CompIncludeCurrentMacroStartsDeclaration = 0
        End If

        CompDeclarationLineAmbiguous = 0
        If CompLineStartedInBlockComment <> 0 OrElse _
           InStr(LineText, "/'") <> 0 OrElse _
           InStr(LineText, "'/") <> 0 OrElse _
           CompPreprocessorDepth <> 0 OrElse _
           CompIncludeInMacro <> 0 OrElse _
           CompMacroAuditInMultiline <> 0 OrElse _
           CompIncludePreprocContinuation <> 0 OrElse _
           CompInAsmBlock <> 0 OrElse _
           CodeLineEndsWithContinuation(CodeUpper) <> 0 Then
            CompDeclarationLineAmbiguous = -1
        End If


        If CompIncludeInMacro = 0 Then



            If CompLineStartedInBlockComment = 0 AndAlso _
               CompIncludeInMacro = 0 AndAlso CompInAsmBlock = 0 AndAlso _
               CompDisabledPreprocDepth = 0 Then




                CompCheckTooManyProcedureLocals FilePath, LineNumber, _
                    SeenRules(), SeenRuleCount

            End If


        End If

        If CompStarts(CodeUpper, "ENUM ") Or CodeUpper = "ENUM" Then
            CompIncludeInEnum = -1
        End If

        If CodeStartsWithKeyword(CodeUpper, "IF") AndAlso _
           Right(Trim(CodeUpper), 4) = "THEN" Then
            CompIfDepth += 1
        End If


        CompRetNewFunctionName = CompReturnFunctionName(CodeUpper)
        If Len(CompRetNewFunctionName) > 0 Then
            CompRetInFunction = -1
            CompRetSawInlineAsm = 0
            ' Schema 12 P records omit ByRef-result attributes; any ByRef in
            ' the full signature suppresses a value-return simplification.
            CompRetHeaderHasByRef = _
                ContainsCodeToken(CodeUpper, "BYREF")
            CompRetHeaderOpen = _
                CodeLineEndsWithContinuation(CodeUpper)
            CompRetFunctionName = CompRetNewFunctionName
            CompRetSawNameAssign = 0
            CompRetSawConditionalAssign = 0
            CompRetSawUnconditionalAssign = 0
            CompRetSawReturnExpr = 0
            CompRetSawExitFunction = 0
            CompRetSawCleanupLabel = 0
            CompRetSawRecursiveCall = 0
            CompRetSawBranch = 0
            CompRetAssignCount = 0
            CompRetInitialDefaultAssign = 0
            CompRetFunctionIsOverload = CompHas(CodeUpper, " OVERLOAD")
            CompRetFunctionIsNaked = CompHas(CodeUpper, " NAKED")
        ElseIf CompRetHeaderOpen <> 0 Then
            If ContainsCodeToken(CodeUpper, "BYREF") Then
                CompRetHeaderHasByRef = -1
            End If
            If CodeLineEndsWithContinuation(CodeUpper) = 0 Then
                CompRetHeaderOpen = 0
            End If
        End If



        If CompRetInFunction Then
            If CompStarts(CodeUpper, "IF ") OrElse _
               CompStarts(CodeUpper, "IF(") OrElse _
               CompStarts(CodeUpper, "ELSEIF ") OrElse _
               CompStarts(CodeUpper, "ELSEIF(") OrElse _
               CompStarts(CodeUpper, "SELECT CASE") Then
                CompRetSawBranch = -1
            End If

            If Right(Trim(CodeUpper), 1) = ":" AndAlso _
               (CompHas(CodeUpper, "CLEANUP") OrElse CompHas(CodeUpper, "EXIT")) Then
                If CompRetSawExitFunction Then
                    ' Compiler-owned explicit exits now own the cleanup label policy.
                End If
                CompRetSawCleanupLabel = -1
            End If

            If CompReturnConditionalAssign(CodeUpper, CompRetFunctionName) Then
                CompRetSawNameAssign = -1
                CompRetSawConditionalAssign = -1
                If CompStarts(CodeUpper, "CASE ELSE") Then
                    CompRetSawUnconditionalAssign = -1
                End If
                CompRetInitialDefaultAssign = 0
                CompRetAssignCount += 1
            ElseIf CompReturnResultAssign(CodeUpper, CompRetFunctionName) Then
                If CompRetSawReturnExpr Then
                    ' Result policy is owned by the compiler-backed result pass.
                End If

                /'
                    These return-style diagnostics need real branch structure.
                    A line scanner cannot distinguish a normal guard return,
                    a `Select Case` result assignment, and a same-path overwrite
                    reliably enough to emit those warnings without large false
                    positive clusters.  Keep the state for the return-style
                    checks below, but leave those two diagnostics to a future
                    parser-backed pass.
                '/

                /'
                    FreeBASIC code often sets `function = FALSE`, `NULL`, or
                    another safe default before doing validation work with early
                    `Return expr` exits. That is not the same hazard as mutating
                    the result variable in the middle of a function that also
                    uses explicit return values. Keep the default-result idiom
                    quiet, but still warn once the result variable is assigned
                    conditionally, assigned more than once, or assigned after a
                    `Return expr` path has already appeared.
                '/
                If CompRetAssignCount = 0 AndAlso _
                   CompRetSawReturnExpr = 0 AndAlso _
                   CompRetSawConditionalAssign = 0 AndAlso _
                   CompRetSawBranch = 0 Then
                    CompRetInitialDefaultAssign = -1
                Else
                    CompRetInitialDefaultAssign = 0
                End If

                CompRetSawNameAssign = -1
                CompRetSawUnconditionalAssign = -1
                CompRetAssignCount += 1
            End If

            If CompReturnExpression(CodeUpper, RawUpper) Then


                CompRetSawReturnExpr = -1
                If CompRetSawNameAssign AndAlso _
                   (CompRetInitialDefaultAssign = 0 OrElse _
                    CompRetAssignCount <> 1 OrElse _
                    CompRetSawConditionalAssign <> 0) Then
                    ' Result policy is owned by the compiler-backed result pass.
                End If
            End If

            '
            ' Inline x86 assembly can assign FreeBASIC's hidden result slot
            ' directly.  Keep this narrow to the documented [Function] symbol;
            ' arbitrary register writes do not prove a normal function result.
            '
            If InStr(RawUpper, "[FUNCTION]") <> 0 OrElse _
               InStr(RawUpper, "[ FUNCTION ]") <> 0 Then
                CompRetSawNameAssign = -1
                CompRetSawUnconditionalAssign = -1
            End If

            If CompStarts(CodeUpper, "EXIT FUNCTION") Then
                CompRetSawExitFunction = -1
            End If

            If CompReturnRecursiveCall(CodeUpper, CompRetFunctionName) Then
                CompRetSawRecursiveCall = -1
            End If
        End If

        CompReturnPreviousCodeUpper = CodeUpper
        CompReturnPreviousRawUpper = RawUpper
        CompReturnPreviousSourceSpanSafe = _
            CompReturnCurrentSourceSpanSafe

        ' Native screen paths own lock balance and mode-change review.

        ' Native handler entries and observed ERR stores own error-flow policies.

        If CompRetInFunction AndAlso CompStarts(CodeUpper, "END FUNCTION") Then
            If CompRetSawNameAssign = 0 AndAlso _
               CompRetSawReturnExpr = 0 AndAlso _
               CompRetFunctionIsNaked = 0 Then
                ' Result policy is owned by the compiler-backed result pass.
            End If

            If CompRetSawConditionalAssign AndAlso _
               CompRetSawUnconditionalAssign = 0 AndAlso _
               CompRetSawReturnExpr = 0 Then
                ' Result policy is owned by the compiler-backed result pass.
            End If

            If CompRetSawRecursiveCall AndAlso _
               CompRetSawBranch = 0 AndAlso _
               CompRetFunctionIsOverload = 0 Then
                ' Result policy is owned by the compiler-backed result pass.
            End If

            CompRetInFunction = 0
            CompRetSawInlineAsm = 0
            CompRetHeaderOpen = 0
            CompRetHeaderHasByRef = 0
            CompRetFunctionName = ""
            CompRetSawNameAssign = 0
            CompRetSawConditionalAssign = 0
            CompRetSawUnconditionalAssign = 0
            CompRetSawReturnExpr = 0
            CompRetSawExitFunction = 0
            CompRetSawCleanupLabel = 0
            CompRetSawRecursiveCall = 0
            CompRetSawBranch = 0
            CompRetAssignCount = 0
            CompRetInitialDefaultAssign = 0
            CompRetFunctionIsOverload = 0
            CompRetFunctionIsNaked = 0
        End If

        If CompStarts(CodeUpper, "END SUB") OrElse _
           CompStarts(CodeUpper, "END FUNCTION") OrElse _
           CompStarts(CodeUpper, "END PROPERTY") OrElse _
           CompStarts(CodeUpper, "PRIVATE SUB ") OrElse _
           CompStarts(CodeUpper, "PUBLIC SUB ") OrElse _
           CompStarts(CodeUpper, "SUB ") OrElse _
           CompStarts(CodeUpper, "PRIVATE FUNCTION ") OrElse _
           CompStarts(CodeUpper, "PUBLIC FUNCTION ") OrElse _
           CompStarts(CodeUpper, "FUNCTION ") Then
            CompKnownArrays = ";"
            CompKnownFixedArrays = ";"
        ElseIf CompStarts(CodeUpper, "ELSE") OrElse _
           CompStarts(CodeUpper, "ELSEIF ") OrElse _
           CompStarts(CodeUpper, "CASE ") Then
            CompKnownArrays = ";"
        End If

        ' Array names are local to routine bodies. Do not let a fixed local
        ' declaration make a same-named dynamic array look safe elsewhere.
        If Len(ParserRoutineStartKind(CodeUpper)) <> 0 OrElse _
           IsRoutineEnd(CodeUpper) Then
            CompKnownFixedArrays = ";"
        End If


        CompCurrentArrayName = CompArrayDeclaredZeroBasedName(CodeUpper)
        If Len(CompCurrentArrayName) > 0 Then
            CompArrayAddName CompKnownZeroBasedArrays, CompCurrentArrayName
        End If

        CompCurrentArrayName = CompArrayDeclaredFixedName( _
            CodeUpper, CompArraysAreDynamic)
        If Len(CompCurrentArrayName) > 0 Then
            CompArrayAddName CompKnownFixedArrays, CompCurrentArrayName
        End If

        If ContainsCallToken(CodeUpper, "ALLOCATE") OrElse _
           ContainsCallToken(CodeUpper, "CALLOCATE") OrElse _
           ContainsCallToken(CodeUpper, "REALLOCATE") OrElse _
           ContainsCallToken(CodeUpper, "DEALLOCATE") OrElse _
           CompIoOpenStatement(CodeUpper) OrElse _
           CompStarts(CodeUpper, "CLOSE #") OrElse _
           CompStarts(CodeUpper, "KILL ") Then

            ResourceTouchCount += 1
        End If
        If CompDocSharedMutableDeclaration(CodeUpper) Then SharedStateSeen = -1
        CompCurrentArrayName = CompArrayRedimName(CodeUpper)
        If Len(CompCurrentArrayName) > 0 AndAlso _
           CompStarts(CodeUpper, "REDIM SHARED ") = 0 AndAlso _
           CompHas(CodeUpper, "0 TO 0") = 0 Then
            CompArrayAddName CompKnownArrays, CompCurrentArrayName
        End If
        If CompBuildGeneratedMismatch(RawUpper, CodeUpper) Then
            CompAdd FilePath, LineNumber, 1, "FBL-BUILD-006", _
                "build", "generated output is treated inconsistently with hand-written source.", _
                SeenRules(), SeenRuleCount
        End If

        If StartsWithText(CodeUpper, "END IF") OrElse _
           CodeStartsWithKeyword(CodeUpper, "ENDIF") Then
            If CompIfDepth > 0 Then
                CompIfDepth -= 1
            End If
        End If

        /'
            Header-only FreeBASIC modules legitimately define routines in a
            .bi file.  FBL-INC-005 is concerned with executable work at
            include scope, not the body of a guarded routine, so track those
            bodies while processing include-policy checks.
        '/
        CompIncludeDeclarationLine = CompIncludeDeclarationContinues
        If CompIncludeDeclarationContinues <> 0 Then
            If CodeLineEndsWithContinuation(CodeUpper) = 0 Then
                CompIncludeDeclarationContinues = 0
            End If
        ElseIf CompStarts(CodeUpper, "DECLARE ") AndAlso _
               CodeLineEndsWithContinuation(CodeUpper) Then
            CompIncludeDeclarationContinues = -1
        End If

        If CompStarts(CodeUpper, "END SUB") OrElse _
           CompStarts(CodeUpper, "END FUNCTION") OrElse _
           CompStarts(CodeUpper, "END PROPERTY") OrElse _
           CompStarts(CodeUpper, "END CONSTRUCTOR") OrElse _
           CompStarts(CodeUpper, "END DESTRUCTOR") OrElse _
           CompStarts(CodeUpper, "END OPERATOR") Then
            If CompIncludeRoutineDepth > 0 Then CompIncludeRoutineDepth -= 1
        ElseIf Len(ParserRoutineStartKind(CodeUpper)) > 0 Then
            CompIncludeRoutineDepth += 1
        End If

        ' Canonical memory calls and original size inputs own FBL-MEM-003.
        ' Overflow, multiplication destinations and implicit conversions are
        ' handled by the compiler operand/destination pass, including headers
        ' and continued expressions. Unavailable facts never become guesses.
        If CompStarts(CodeUpper, "END TYPE") Then
            If CompNumInType > 0 Then CompNumInType -= 1
        End If
        If CompTypeBeginsBlock(CodeUpper) Then CompNumInType += 1

        CompNumConstContinuationLine = CompNumConstContinuation
        If CompStarts(CodeUpper, "CONST ") AndAlso _
           CodeLineEndsWithContinuation(CodeUpper) Then

            CompNumConstContinuation = -1
        ElseIf CompNumConstContinuation AndAlso _
               CodeLineEndsWithContinuation(CodeUpper) = 0 Then

            CompNumConstContinuation = 0
        End If

        CompNumDataInitializerStarted = 0

        If CompNumDataInitializerPending Then
            If InStr(CodeUpper, "{") <> 0 Then
                CompNumDataInitializerDepth = CompNumBraceDelta(CodeUpper)
                CompNumDataInitializerPending = 0
                CompNumDataInitializerStarted = -1
            ElseIf CodeLineEndsWithContinuation(CodeUpper) = 0 Then
                CompNumDataInitializerPending = 0
            End If
        ElseIf CompNumDataInitializerDepth = 0 AndAlso _
               (CompStarts(CodeUpper, "DIM ") Or _
                CompStarts(CodeUpper, "STATIC ")) AndAlso _
               InStr(CodeUpper, "=") <> 0 AndAlso _
               CodeLineEndsWithContinuation(CodeUpper) Then

            CompNumDataInitializerPending = -1
        End If


        If CompNumDataInitializerDepth > 0 And _
           CompNumDataInitializerStarted = 0 Then

            CompNumDataInitializerDepth += CompNumBraceDelta(CodeUpper)
            If CompNumDataInitializerDepth < 0 Then
                CompNumDataInitializerDepth = 0
            End If
        End If
        ' Selected runtime identities and original seed arguments own RNG policies.
        ' Selected compiler operands and CRT declarations own NaN comparisons.
        If RuleIsEnabled("FBL-NUM-026", "num") AndAlso _
           FblintSemanticCompilerWarningAtLine(FilePath, LineNumber) Then
            CompAdd FilePath, LineNumber, 1, "FBL-NUM-026", _
                "num", "compiler reports overflow in a constant conversion.", _
                SeenRules(), SeenRuleCount
        End If
        If CompStarts(CodeUpper, "OPTION ") Then
            If CompStarts(CodeUpper, "OPTION ESCAPE") Then CompOptionEscapeActive = -1
        ElseIf CompStarts(CodeUpper, "#LANG") = 0 Then
            ' Header comments and #lang legitimately precede OPTION.  Other
            ' source establishes declarations, code, or preprocessing state.
            CompOptionCodeSeen = -1
        End If

        If (CompHas(CodeUpper, "#LANG") AndAlso CompHas(RawUpper, Chr(34) + "QB" + Chr(34))) OrElse _
           (CompHas(CodeUpper, "#CMDLINE") AndAlso CompHas(RawUpper, "-LANG QB")) Then
            ' OPTION can follow #lang.  Delay the decision until the whole module
            ' is known, and only require private defaults when routines exist.
            If CompOptionQbModeLine = 0 Then CompOptionQbModeLine = LineNumber
        End If


        If CompPairMutexHit(CodeUpper) Then
            If CompPairMutexBalance = 0 Then
                CompPairFirstMutexLockLine = LineNumber
            End If

            CompPairMutexBalance += 1
        End If

        If CompPairMutexUnlockHit(CodeUpper) AndAlso CompPairMutexBalance > 0 Then
            CompPairMutexBalance -= 1

            If CompPairMutexBalance = 0 Then
                CompPairFirstMutexLockLine = 0
            End If
        End If
        ' Native thread entries and actual Shared accesses own PAIR-003.
        ' Selected Shell result use owns PAIR-006.
        CompPtrAssignmentName = CompPtrAssignmentLeftName(CodeUpper)
        CompPtrFieldName = CompPtrFieldNullGuardName(CodeUpper)
        CompPtrSafeAssignmentNameText = CompPtrSafeAssignmentName(CodeUpper, CompPtrSafeFields)
        CompPtrDereferenceNameText = CompPtrDereferenceName(CodeUpper)
        CompPtrNullCheckNameText = CompPtrNullCheckName(CodeUpper)
        CompPtrReturningNullGuardNameText = CompPtrReturningNullGuardName(CodeUpper)
        CompPtrMultilineNullGuardNameText = CompPtrMultilineNullGuardName(CodeUpper)
        CompPtrNonNullBranchNameText = CompPtrNonNullBranchName(CodeUpper)

        If Len(CompPtrFieldName) <> 0 Then
            CompArrayAddName CompPtrSafeFields, CompPtrFieldName
        End If

        If Len(CompPtrAssignmentName) <> 0 Then
            For CompPtrNonNullBranchIndex = 1 To CompPtrNonNullBranchCount
                If CompPtrNonNullBranchNames(CompPtrNonNullBranchIndex) = _
                   CompPtrAssignmentName Then
                    CompPtrNonNullBranchActive(CompPtrNonNullBranchIndex) = 0
                End If
            Next

            CompArrayRemoveName CompPtrAllocateNames, CompPtrAssignmentName
            CompArrayRemoveName CompPtrNewNames, CompPtrAssignmentName

            If ContainsCodeToken(CodeUpper, "NEW") Then
                CompArrayAddName CompPtrNewNames, CompPtrAssignmentName
            ElseIf ContainsCallToken(CodeUpper, "ALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "CALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "REALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "XALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "XCALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "XREALLOCATE") Then
                CompArrayAddName CompPtrAllocateNames, CompPtrAssignmentName
            End If

            If Len(CompPtrSafeAssignmentNameText) <> 0 Then
                CompArrayAddName CompPtrSafeNames, CompPtrSafeAssignmentNameText
                If CompPtrAssignmentName = CompPtrRecentAllocationName Then
                    CompPtrRecentAllocationName = ""
                End If
            Else
                CompArrayRemoveName CompPtrSafeNames, CompPtrAssignmentName

                If ContainsCallToken(CodeUpper, "XALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "XCALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "XREALLOCATE") Then
                    CompArrayAddName CompPtrSafeNames, CompPtrAssignmentName
                ElseIf ContainsCallToken(CodeUpper, "ALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "CALLOCATE") OrElse _
                   ContainsCallToken(CodeUpper, "REALLOCATE") Then
                    CompPtrRecentAllocationName = CompPtrAssignmentName
                ElseIf CompPtrAssignmentName = CompPtrRecentAllocationName Then
                    CompPtrRecentAllocationName = ""
                End If
            End If
        End If

        If Len(CompPtrReturningNullGuardNameText) <> 0 Then
            CompArrayAddName CompPtrSafeNames, CompPtrReturningNullGuardNameText
        End If

        /'
            The parser updates CompIfDepth before this pointer pass.  A guard
            that starts at depth 1 and exits at that same depth proves that p
            is non-null after its matching End If.  Nested returns do not
            establish this proof.
        '/
        If Len(CompPtrActiveNullGuardName) <> 0 Then
            If (StartsWithText(CodeUpper, "END IF") OrElse _
                CodeStartsWithKeyword(CodeUpper, "ENDIF")) AndAlso _
               CompIfDepth < CompPtrActiveNullGuardDepth Then

                If CompPtrActiveNullGuardReturns <> 0 Then
                    CompArrayAddName CompPtrSafeNames, CompPtrActiveNullGuardName
                End If

                CompPtrActiveNullGuardName = ""
                CompPtrActiveNullGuardDepth = 0
                CompPtrActiveNullGuardReturns = 0
            ElseIf (CodeStartsWithKeyword(CodeUpper, "RETURN") OrElse _
                    StartsWithText(CodeUpper, "EXIT FUNCTION")) AndAlso _
                   CompIfDepth = CompPtrActiveNullGuardDepth Then
                CompPtrActiveNullGuardReturns = -1
            End If
        End If

        If Len(CompPtrMultilineNullGuardNameText) <> 0 AndAlso _
           CompIfDepth = 1 Then
            CompPtrActiveNullGuardName = CompPtrMultilineNullGuardNameText
            CompPtrActiveNullGuardDepth = CompIfDepth
            CompPtrActiveNullGuardReturns = 0
        End If

        If StartsWithText(CodeUpper, "ELSE") Then
            For CompPtrNonNullBranchIndex = 1 To CompPtrNonNullBranchCount
                If CompPtrNonNullBranchDepths(CompPtrNonNullBranchIndex) = _
                   CompIfDepth Then
                    CompPtrNonNullBranchActive(CompPtrNonNullBranchIndex) = 0
                End If
            Next
        End If

        For CompPtrNonNullBranchIndex = CompPtrNonNullBranchCount To 1 Step -1
            If CompIfDepth < CompPtrNonNullBranchDepths(CompPtrNonNullBranchIndex) Then
                CompPtrNonNullBranchNames(CompPtrNonNullBranchIndex) = _
                    CompPtrNonNullBranchNames(CompPtrNonNullBranchCount)
                CompPtrNonNullBranchDepths(CompPtrNonNullBranchIndex) = _
                    CompPtrNonNullBranchDepths(CompPtrNonNullBranchCount)
                CompPtrNonNullBranchActive(CompPtrNonNullBranchIndex) = _
                    CompPtrNonNullBranchActive(CompPtrNonNullBranchCount)
                CompPtrNonNullBranchCount -= 1
            End If
        Next

        If Len(CompPtrNonNullBranchNameText) <> 0 AndAlso _
           CompPtrNonNullBranchCount < 32 Then
            CompPtrNonNullBranchCount += 1
            CompPtrNonNullBranchNames(CompPtrNonNullBranchCount) = _
                CompPtrNonNullBranchNameText
            CompPtrNonNullBranchDepths(CompPtrNonNullBranchCount) = CompIfDepth
            CompPtrNonNullBranchActive(CompPtrNonNullBranchCount) = -1
        End If

        If CompPtrPendingDeallocateLine <> 0 Then
            ' Compiler-owned released-value flow owns FBL-PTR-009.

            CompPtrPendingDeallocateName = ""
            CompPtrPendingDeallocateLine = 0
        End If

        ' Compiler execution edges and canonical pointer values own null flow.
        ' Typed allocation sizes, original LEN/SIZEOF inputs, managed pointees
        ' and canonical realloc assignments are handled by the memory pass.
        CompPtrPendingDeallocateName = CompPtrDeallocateTarget(CodeUpper)
        If Len(CompPtrPendingDeallocateName) > 0 Then
            CompPtrPendingDeallocateLine = LineNumber
        End If
        ' Typed local storage owners and result slots drive lifetime checks.
        ' Selected pointer expressions and address inputs own cast checks.
        ' Allocation capacities and pointer-element flow belong to native
        ' semantic passes. Variable spelling does not establish an array.
        CompPtrDeleteNameText = CompPtrDeleteTarget(CodeUpper)

        ' Parsed storage families own New/Delete mismatch checks.

        If Len(CompPtrPendingDeallocateName) <> 0 Then
            CompArrayRemoveName CompPtrAllocateNames, CompPtrPendingDeallocateName
            CompArrayRemoveName CompPtrNewNames, CompPtrPendingDeallocateName
        End If
        If Len(CompPtrDeleteNameText) <> 0 Then
            CompArrayRemoveName CompPtrAllocateNames, CompPtrDeleteNameText
            CompArrayRemoveName CompPtrNewNames, CompPtrDeleteNameText
        End If
        ' Original placement targets and selected destructors own cleanup advice.
        ' Canonical Clear arguments drive the zero-size and fill-byte checks.
        ' Typed EX operands and accepted assignments own representation checks.
        If Len(CompPtrDereferenceNameText) <> 0 Then
            CompArrayAddName CompPtrDereferencedNames, CompPtrDereferenceNameText
        End If
        ' The dispatcher invokes a classifier; it does not expose a credential. FB-LINTER: DISABLE-NEXT-LINE FBL008
        If CompSecSecretText(RawUpper, CodeUpper) Then ' credential classifier. FB-LINTER: DISABLE-LINE FBL-SEC-004 FBL-BUILD-003
            CompAdd FilePath, LineNumber, 1, "FBL-SEC-004", _
                "sec", "sensitive-text pattern.", _
                SeenRules(), SeenRuleCount
        End If
        ' The dispatcher invokes a classifier; it does not expose a credential. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-005 FBL008
        ' Selected native APIs own command, buffer, memory and signal advice.

        ' Compiler-selected append calls and BLK ownership own STR-008/015.
        ' Selected builtin assertion conditions and public headers own test advice.

        If CompSuppressNeedsTestMarker(RawUpper) Then
            CompAdd FilePath, LineNumber, 1, "FBL-TEST-004", _
                "test", "LINT:DISABLE line lacks a same-line TESTED or TEST: marker.", _
                SeenRules(), SeenRuleCount
        End If

        If CompDocExampleNeedsTestMarker(RawUpper) Then
            CompAdd FilePath, LineNumber, 1, "FBL-TEST-005", _
                "test", "Marked EXAMPLE line lacks a same-line TESTED or COVERED marker.", _
                SeenRules(), SeenRuleCount
        End If

        If Len(CodeUpper) > 0 Then
            CompPreviousCodeUpper = CodeUpper
            CompPrevLineWasComment = 0
        End If

        If CompStarts(CodeUpper, "#ENDMACRO") Then
            If CompIncludeCurrentMacroStartsDeclaration <> 0 AndAlso _
               Len(CompIncludeCurrentMacroName) > 0 Then
                CompArrayAddName CompIncludeDeclarationMacros, _
                    CompIncludeCurrentMacroName
            End If

            CompIncludeCurrentMacroName = ""
            CompIncludeCurrentMacroSawCode = 0
            CompIncludeCurrentMacroStartsDeclaration = 0
            CompIncludeInMacro = 0
        End If
        If CompStarts(CodeUpper, "END ENUM") Then CompIncludeInEnum = 0
        If IsRoutineEnd(CodeUpper) And CompIncludeInRoutine > 0 Then
            CompPairMutexBalance = 0
            CompPairFirstMutexLockLine = 0
            CompPairRoutineName = ""
            CompIncludeInRoutine -= 1
        End If

        If CompIncludePreprocContinuation <> 0 Then
            If CodeLineEndsWithContinuation(CodeUpper) = 0 Then
                CompIncludePreprocContinuation = 0
            End If
        ElseIf CompStarts(CodeUpper, "#") AndAlso _
               CodeLineEndsWithContinuation(CodeUpper) Then
            CompIncludePreprocContinuation = -1
        End If
    Loop

    SourceReaderClose Reader


    CompCheckMethodsWithoutInstanceUse FilePath, _
        SeenRules(), SeenRuleCount









    If Options.StrictHeaders <> 0 And CompHas(HeaderUpper, "TARGETS:") = 0 And _
        (ExtLower = ".bas" Or ExtLower = ".bi") Then

        CompAdd FilePath, 1, 1, "FBL-DOC-FILE-001", "doc-file", _
            "File header should state dialect, target, or profile assumptions.", _
            SeenRules(), SeenRuleCount
    End If




    If Options.StrictHeaders <> 0 And CompHas(HeaderUpper, UCase(FileNameOnly(FilePath))) = 0 And _
        (ExtLower = ".bas" Or ExtLower = ".bi") Then

        CompAdd FilePath, 1, 1, "FBL-DOC-FILE-005", "doc-file", _
            "File header should name the current file.", _
            SeenRules(), SeenRuleCount
    End If

    If CompHas(HeaderUpper, "PURPOSE: UTILITIES") Or CompHas(HeaderUpper, "PURPOSE: HELPERS") Then
        CompAdd FilePath, 1, 1, "FBL-DOC-FILE-006", "doc-file", _
            "File purpose should explain the real subsystem role.", _
            SeenRules(), SeenRuleCount
    End If

    If Options.StrictHeaders <> 0 And CompHas(HeaderUpper, "MODULE API") = 0 And _
        (ExtLower = ".bas" Or ExtLower = ".bi") Then

        CompAdd FilePath, 1, 1, "FBL-DOC-FILE-007", "doc-file", _
            "File header should document its module API boundary.", _
            SeenRules(), SeenRuleCount
    End If


End Sub
#EndIf

' end of fb_linter_comprehensive_rules.bi
