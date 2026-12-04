'
' Project: fb-linter
' ------------------
'

' File: fb_linter_parser_rules.bi
'
' Purpose:
'
'     Provide parser-backed linter checks that need more context than a
'     single text line can safely provide.
'
' Responsibilities:
'
'     - build a lightweight source model for FreeBASIC files
'     - track local and global symbols
'     - track simple data-flow, resource, pointer, and ABI risks
'     - emit stable diagnostics for deeper semantic checks
'
' This file intentionally does NOT contain:
'
'     - command-line parsing
'     - output formatting
'     - directory traversal
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_PARSER_RULES_BI
#Define FB_LINTER_PARSER_RULES_BI

Type ParserSymbol
    Name As String
    Scope As String
    DeclLine As Integer
    Assigned As Integer
    ImplicitInitialized As Integer
    ReadSeen As Integer
    WrittenSeen As Integer
    IsPointer As Integer
    IsParameter As Integer
    IsGlobal As Integer
    WarnOnShadow As Integer
    WarnedReadBeforeWrite As Integer
    WarnedAfterFree As Integer
End Type

Type ParserExternalDecl
    Name As String
    LineNumber As Integer
    CallingConvention As String
End Type

Type ParserArrayDecl
    Name As String
    Scope As String
    LineNumber As Integer
    DimensionCount As Integer
    HasKnownBounds As Integer
    LowBounds(0 To 7) As LongInt
    HighBounds(0 To 7) As LongInt
End Type


Declare Function ParserFindMatchingParen(ByRef TextIn As String, _
    ByVal OpenPos As Integer) As Integer
Declare Function ParserTakeTopLevelPart(ByRef WorkText As String) As String
Declare Function ParserIsStatementBuiltinLValue(ByRef LeftText As String) _
    As Integer

' -------------------------------------------------------------------------
' Lexical helpers
' -------------------------------------------------------------------------

Function ParserIsIdentStart(ByRef Ch As String) As Integer
    If (Ch >= "A") And (Ch <= "Z") Then Return -1
    If (Ch >= "a") And (Ch <= "z") Then Return -1
    If Ch = "_" Then Return -1

    Return 0
End Function

Function ParserIsIdentChar(ByRef Ch As String) As Integer
    If ParserIsIdentStart(Ch) Then Return -1
    If (Ch >= "0") And (Ch <= "9") Then Return -1

    Return 0
End Function

Function ParserSymbolHasValueRead(ByRef CodeUpper As String, _
    ByRef SymbolName As String) As Integer

    Dim As Integer SearchFrom = 1
    Dim As Integer MatchPos
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As String BeforeText

    Do
        MatchPos = InStr(SearchFrom, CodeUpper, SymbolName)

        If MatchPos = 0 Then Exit Do

        BeforePos = MatchPos - 1
        AfterPos = MatchPos + Len(SymbolName)

        If BeforePos > 0 Then
            If ParserIsIdentChar(Mid(CodeUpper, BeforePos, 1)) Then
                SearchFrom = MatchPos + Len(SymbolName)
                Continue Do
            End If
        End If

        If AfterPos <= Len(CodeUpper) Then
            If ParserIsIdentChar(Mid(CodeUpper, AfterPos, 1)) Then
                SearchFrom = MatchPos + Len(SymbolName)
                Continue Do
            End If
        End If

        Do While BeforePos > 0
            If Mid(CodeUpper, BeforePos, 1) <> " " And _
               Mid(CodeUpper, BeforePos, 1) <> Chr(9) Then
                Exit Do
            End If

            BeforePos -= 1
        Loop

        If BeforePos <= 0 OrElse Mid(CodeUpper, BeforePos, 1) <> "@" Then
            BeforeText = RTrim(Left(CodeUpper, MatchPos - 1))

            If Len(BeforeText) < Len("VARPTR(") OrElse _
               Right(BeforeText, Len("VARPTR(")) <> "VARPTR(" Then
                Return -1
            End If
        End If

        SearchFrom = MatchPos + Len(SymbolName)
    Loop

    Return 0
End Function

Function ParserIsStatementBuiltinLValue(ByRef LeftText As String) As Integer
    Dim Work As String = UCase(Trim(LeftText))

    /'
        FreeBASIC supports statement-style string writes such as:

            Mid(buffer, start, length) = value

        The parser-backed assignment pass must not treat that left side as an
        undeclared array or function named MID.  The arguments are still reads,
        but the assignment target is the runtime string statement itself.
    '/
    If StartsWithText(Work, "MID(") Or StartsWithText(Work, "MID$(") Then
        Return -1
    End If

    Return 0
End Function

Function ParserIsTypeWord(ByRef TokenText As String) As Integer
    Select Case UCase(TokenText)
        Case "ANY", "BOOLEAN", "BYTE", "DOUBLE", "INTEGER", "LONG", _
             "LONGINT", "SHORT", "SINGLE", "STRING", "UBYTE", "UINT", _
             "UINTEGER", "ULONG", "ULONGINT", "UNSIGNED", "USHORT", _
             "ZSTRING", "WSTRING", "PTR"
            Return -1
    End Select

    Return 0
End Function

Function ParserIsKeyword(ByRef TokenText As String) As Integer
    Select Case UCase(TokenText)
        Case "ACCESS", "ALIAS", "AND", "ANDALSO", "APPEND", "AS", _
             "BINARY", "BYREF", "BYVAL", "CASE", "CDECL", "CLOSE", _
             "COLOR", "COMMON", "CONST", "CONSTRUCTOR", "CONTINUE", "DECLARE", "DEFINED", _
             "DEFBYTE", "DEFDBL", "DESTRUCTOR", "DEFINT", "DEFLNG", "DEFLNGINT", _
             "DEFSHORT", "DEFSNG", "DEFSTR", "DEFUBYTE", "DEFUINT", _
             "DEFULNG", "DEFULNGINT", "DEFUSHORT", "DIM", "DO", _
             "DYNAMIC", "ELSE", "ELSEIF", "END", "ENDIF", "ENDMACRO", "ERASE", _
             "ENUM", "EXIT", "EXPLICIT", "EXPORT", "FOR", "FUNCTION", _
             "GET", "GOSUB", "GOTO", "IF", "IFDEF", "IFNDEF", "IMP", "IMPORT", _
             "INCLUDE", "INPUT", "IS", "KILL", "LET", "LIB", "LINE", _
             "LOCAL", "LOOP", "MACRO", "NEXT", "NOT", "ON", "OPEN", "OPTION", "OR", _
             "OPERATOR", "ORELSE", "OUTPUT", "PRESERVE", "PRIVATE", "PROTECTED", "PROPERTY", "PUT", _
             "PUBLIC", "RANDOM", "READ", "REDIM", "RESTORE", "RESUME", "RETURN", _
             "ASM", "DEFINE", "EQV", "MOD", "SCOPE", "SELECT", "SETENVIRON", _
             "SHARED", "SHL", "SHR", "STATIC", _
             "STEP", "STDCALL", "SUB", "SYSTEM", "THEN", "THIS", "TO", "TYPE", "UNION", _
             "UNTIL", "USING", "VAR", "WEND", "WHILE", "WITH", "WRITE", _
             "XOR", "TRUE", "FALSE", "NAMESPACE", "DATA", "TCP", "SERVER", "REM"
            Return -1
    End Select

    If ParserIsTypeWord(TokenText) Then Return -1

    Return 0
End Function

Function ParserIsBuiltin(ByRef TokenText As String) As Integer
    Dim As String TokenUpper
    Dim As Integer TokenIndex

    TokenUpper = UCase(TokenText)

    /' The tokenizer separates the exponent suffix of literals such as 1e100. '/
    If Left(TokenUpper, 1) = "E" And Len(TokenUpper) > 1 Then
        For TokenIndex = 2 To Len(TokenUpper)
            If Mid(TokenUpper, TokenIndex, 1) < "0" Or _
               Mid(TokenUpper, TokenIndex, 1) > "9" Then Exit For
        Next TokenIndex
        If TokenIndex > Len(TokenUpper) Then Return -1
    End If

    If Left(TokenUpper, Len("SC_")) = "SC_" Then Return -1
    If Left(TokenUpper, Len("EVENT_")) = "EVENT_" Then Return -1
    If Left(TokenUpper, Len("XPAD_")) = "XPAD_" Then Return -1
    If Left(TokenUpper, Len("BUTTON_")) = "BUTTON_" Then Return -1

    Select Case TokenUpper
        Case "ABS", "ALLOCATE", "ASSERT", "ASC", "BEEP", "BF", "BLOAD", _
             "CALLOCATE", "CAST", "CHR", "CIRCLE", "CLEAR", "COMMAND", "COS", _
             "CONDBROADCAST", "CONDCREATE", "CONDDESTROY", "CONDSIGNAL", "CONDWAIT", _
             "CBOOL", "CDBL", "CINT", "CLNG", "CLNGINT", "CPTR", _
             "CSNG", "CUBYTE", "CUINT", "CULNG", "CULNGINT", "CULONG", _
             "CUSHORT", "CVPTR", "CHDIR", "CLS", "CURDIR", _
             "DATE", "DEALLOCATE", "DELETE", "DIR", "DRAW", _
             "ENVIRON", "EOF", "ERL", "ERR", "ERROR", "EXEPATH", _
             "FIX", "FLUSH", "FREE", "FREEFILE", "GETJOYSTICK", "GETMOUSE", _
             "HEX", "IIF", "IMAGEINFO", "INKEY", "INSTR", "INT", _
             "IMAGECREATE", "IMAGEDESTROY", _
             "LBOUND", "LCASE", "LEFT", "LEN", "LINE", "LOCATE", "LOF", "LOC", _
             "LSET", "LTRIM", "MEMCPY", _
             "MKDIR", _
             "MEMMOVE", "MEMSET", "MID", "MUTEXCREATE", "MUTEXDESTROY", _
             "MUTEXLOCK", "MUTEXUNLOCK", "NEW", "NULL", "PRINT", _
             "RANDOMIZE", "REALLOCATE", "RIGHT", "RND", "RTRIM", _
             "BALANCE", "CHANNEL", "ENVELOPE", "INSTRUMENT", _
             "MULTIKEY", "NOTE", "NOISE", "OCTAVE", "PAINT", "PALETTE", "PAN", _
             "PLAY", "PMAP", "POINT", "PRESET", "PSET", "RGB", "RGBA", _
             "RMDIR", "RSET", "SCREEN", "SCREENCOPY", "SCREENCONTROL", _
             "SCREENINFO", "SCREENLOCK", "SCREENPTR", "SCREENRES", "SCREENSET", _
             "SCREENSYNC", "SCREENUNLOCK", "SEEK", "SETMOUSE", "SHELL", _
             "PROCPTR", "SADD", "SIN", "SIZEOF", "SLEEP", "SOUND", "SPACE", _
             "SQR", "STR", "STRING", "STRPTR", "TAN", "TRANS", "VARPTR", _
             "SWAP", "TEMPO", "THREADCREATE", "THREADDETACH", "THREADWAIT", _
             "TIME", "TIMER", "TONE", "TRIM", _
             "VIEW", "WIDTH", "WINDOW", _
             "TYPEOF", "UBOUND", "UCASE", "VAL", "VALINT", "VOICE", "VOLUME", _
             "VOL", "WAVE", "WINDOWTITLE", "CSRLIN", _
             "CF_TEXT", "FBNORMAL", "FBREADONLY", "FBDIRECTORY", "FBHIDDEN", _
             "FBRONLY", "FBSYSTEM", "FBARCHIVE", _
             "AF_INET", "SOCK_STREAM", "IPPROTO_TCP", "SOCKADDR", _
             "SO_RCVBUF", "SO_SNDBUF", "ERRNO", "PTHREAD_MUTEX_RECURSIVE", _
             "OPENFILENAMEA", "HWND", "OFN_FILEMUSTEXIST", "OFN_PATHMUSTEXIST", _
             "OFN_HIDEREADONLY", "OFN_NOCHANGEDIR", "SW_SHOWNORMAL", "LONG_PTR"
            Return -1
    End Select

    Return 0
End Function

Function ParserIsPreprocessorLine(ByRef CodeUpper As String) As Integer
    If Len(CodeUpper) = 0 Then Return 0
    If Left(CodeUpper, 1) = "#" Then Return -1

    Return 0
End Function

Function ParserLineIsRemComment(ByRef LineText As String) As Integer
    Dim As String Work
    Dim As String NextChar

    Work = TrimCodeWhitespace(LineText)

    If Len(Work) < Len("REM") Then Return 0
    If Left(Work, Len("REM")) <> "REM" Then Return 0

    If Len(Work) = Len("REM") Then Return -1

    NextChar = Mid(Work, 4, 1)

    If (NextChar >= "A" And NextChar <= "Z") Or _
       (NextChar >= "a" And NextChar <= "z") Or _
       (NextChar >= "0" And NextChar <= "9") Or _
       NextChar = "_" Then
        Return 0
    End If

    Return -1
End Function

Function ParserIsMemberToken(ByRef CodeUpper As String, ByRef TokenText As String) As Integer
    Dim As Integer TokenPos
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As Integer SawMember
    Dim As String BeforeChar
    Dim As String BeforeBeforeChar
    Dim As String AfterChar

    TokenPos = InStr(CodeUpper, TokenText)

    Do While TokenPos <> 0
        BeforePos = TokenPos - 1
        AfterPos = TokenPos + Len(TokenText)
        BeforeChar = ""
        BeforeBeforeChar = ""
        AfterChar = ""

        If BeforePos >= 1 Then BeforeChar = Mid(CodeUpper, BeforePos, 1)
        If BeforePos >= 2 Then BeforeBeforeChar = Mid(CodeUpper, BeforePos - 1, 1)
        If AfterPos <= Len(CodeUpper) Then AfterChar = Mid(CodeUpper, AfterPos, 1)

        If (BeforePos < 1 Or ParserIsIdentChar(BeforeChar) = 0) And _
           (AfterPos > Len(CodeUpper) Or ParserIsIdentChar(AfterChar) = 0) Then

            If BeforeChar = "." Or _
               (BeforeChar = ">" And BeforeBeforeChar = "-") Then
                SawMember = -1
            Else
                Return 0
            End If
        End If

        TokenPos = InStr(TokenPos + Len(TokenText), CodeUpper, TokenText)
    Loop

    If SawMember <> 0 Then Return -1

    Return 0
End Function

Function ParserTokenIsFirstCallArgument(ByRef CodeUpper As String, _
    ByRef CallName As String, ByRef TokenText As String) As Integer

    Dim As Integer CallPos
    Dim As Integer ScanPos
    Dim As String Ch
    Dim As String ArgText
    Dim As String SearchText

    SearchText = UCase(CallName) + "("
    CallPos = InStr(CodeUpper, SearchText)

    Do While CallPos <> 0
        ScanPos = CallPos + Len(SearchText)

        Do While ScanPos <= Len(CodeUpper)
            Ch = Mid(CodeUpper, ScanPos, 1)
            If Ch <> " " And Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
            ScanPos += 1
        Loop

        ArgText = ""

        Do While ScanPos <= Len(CodeUpper)
            Ch = Mid(CodeUpper, ScanPos, 1)
            If ParserIsIdentChar(Ch) = 0 Then Exit Do
            ArgText += Ch
            ScanPos += 1
        Loop

        If ArgText = TokenText Then Return -1

        CallPos = InStr(CallPos + Len(SearchText), CodeUpper, SearchText)
    Loop

    Return 0
End Function

Function ParserTokenIsOnBranchLabel(ByRef CodeUpper As String, _
    ByRef TokenText As String) As Integer

    Dim As Integer BranchPos
    Dim As String Work
    Dim As String PartText
    Dim As String NameText

    If StartsWithText(CodeUpper, "ON ") = 0 Then Return 0

    BranchPos = InStr(CodeUpper, " GOTO ")
    If BranchPos = 0 Then BranchPos = InStr(CodeUpper, " GOSUB ")
    If BranchPos = 0 Then Return 0

    Work = Mid(CodeUpper, BranchPos + Len(" GOTO "))

    Do While Len(Trim(Work)) <> 0
        PartText = ParserTakeTopLevelPart(Work)
        NameText = ProjectIndexFirstIdentifier(PartText)

        If NameText = TokenText Then Return -1
    Loop

    Return 0
End Function

Function ParserSfxRootHasCommand(ByRef CodeUpper As String, _
    ByRef RootName As String, ByRef CommandName As String) As Integer

    Dim As String Work
    Dim As String RootText

    Work = " " + CodeUpper + " "
    RootText = UCase(RootName)
    CommandName = UCase(CommandName)

    If InStr(Work, " " + RootText + " " + CommandName) <> 0 Then Return -1
    If InStr(Work, " " + RootText + "(" + CommandName) <> 0 Then Return -1
    If InStr(Work, " " + RootText + " (" + CommandName) <> 0 Then Return -1

    Return 0
End Function

' Sound-effect command roots are maintained as one explicit compatibility table. FB-LINTER: DISABLE-NEXT-LINE FBL111
Function ParserSfxRootIsPresent(ByRef CodeUpper As String, _
    ByRef RootName As String) As Integer

    Select Case UCase(RootName)
    Case "MUSIC"
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "LOAD") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "PLAY") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "LOOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "STOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "PAUSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "RESUME") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "STATUS") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", "POSITION") Then Return -1
    Case "SFX"
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "LOAD") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "PLAY") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "LOOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "STOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "PAUSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "RESUME") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "STATUS") Then Return -1
    Case "MIDI"
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "OPEN") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "CLOSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "PLAY") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "STOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "PAUSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "RESUME") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", "SEND") Then Return -1
    Case "DEVICE"
        If ParserSfxRootHasCommand(CodeUpper, "DEVICE", "LIST") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "DEVICE", "SELECT") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "DEVICE", "INFO") Then Return -1
    Case "CAPTURE"
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "START") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "STOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "PAUSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "RESUME") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "STATUS") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "SAVE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "AVAILABLE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", "READ") Then Return -1
    End Select

    Return 0
End Function

Function ParserTokenIsSfxCommandWord(ByRef CodeUpper As String, _
    ByRef TokenText As String) As Integer

    Select Case TokenText
    Case "MUSIC", "SFX", "MIDI", "DEVICE", "CAPTURE"
        If ParserSfxRootIsPresent(CodeUpper, TokenText) Then Return -1
    Case "LOAD"
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", TokenText) Then Return -1
    Case "PLAY", "LOOP"
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", TokenText) Then Return -1
    Case "STOP", "PAUSE", "RESUME", "STATUS"
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", TokenText) Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", TokenText) Then Return -1
    Case "CHANNEL"
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "STOP") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "PAUSE") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "RESUME") Then Return -1
        If ParserSfxRootHasCommand(CodeUpper, "SFX", "STATUS") Then Return -1
    Case "OPEN", "CLOSE", "SEND"
        If ParserSfxRootHasCommand(CodeUpper, "MIDI", TokenText) Then Return -1
    Case "LIST", "INFO"
        If ParserSfxRootHasCommand(CodeUpper, "DEVICE", TokenText) Then Return -1
    Case "START", "SAVE", "AVAILABLE", "READ"
        If ParserSfxRootHasCommand(CodeUpper, "CAPTURE", TokenText) Then Return -1
    Case "POSITION"
        If ParserSfxRootHasCommand(CodeUpper, "MUSIC", TokenText) Then Return -1
    End Select

    Return 0
End Function

Function ParserTokenIsGraphicsModeWord(ByRef CodeUpper As String, _
    ByRef TokenText As String) As Integer

    Dim As String Work

    Work = " " + CodeUpper + " "

    If TokenText = "B" Then
        If InStr(Work, " LINE ") <> 0 Then
            If InStr(Work, ", B ") <> 0 Then Return -1
            If InStr(Work, ",B ") <> 0 Then Return -1
        End If
    End If

    If TokenText = "F" Then
        If InStr(Work, " CIRCLE ") <> 0 Then
            If InStr(Work, ", F ") <> 0 Then Return -1
            If InStr(Work, ",F ") <> 0 Then Return -1
        End If
    End If

    Return 0
End Function

Function ParserCommonPrefixLength(ByRef LeftName As String, _
    ByRef RightName As String) As Integer

    Dim As Integer I
    Dim As Integer MaxI

    MaxI = Len(LeftName)
    If Len(RightName) < MaxI Then MaxI = Len(RightName)

    For I = 1 To MaxI
        If Mid(LeftName, I, 1) <> Mid(RightName, I, 1) Then Return I - 1
    Next I

    Return MaxI
End Function

Function ParserLooksLikeKnownTypo(ByRef TokenText As String, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer, _
    ByRef ScopeText As String) As Integer

    Dim As Integer I
    Dim As Integer LengthDiff
    Dim As Integer PrefixLength

    If Len(TokenText) < 4 Then Return 0

    For I = 0 To SymbolCount - 1
        If Symbols(I).Scope = ScopeText Or Symbols(I).IsGlobal <> 0 Then
            LengthDiff = Abs(Len(TokenText) - Len(Symbols(I).Name))
            PrefixLength = ParserCommonPrefixLength(TokenText, Symbols(I).Name)

            If LengthDiff <= 2 And PrefixLength >= 4 Then Return -1
        End If
    Next I

    Return 0
End Function

Function ParserTokenLooksNumericSuffix(ByRef CodeUpper As String, _
    ByRef TokenText As String) As Integer

    Dim As Integer TokenPos
    Dim As Integer AfterPos
    Dim As String BeforeChar
    Dim As String AfterChar

    Select Case TokenText
        Case "E", "F", "L", "LL", "UL", "ULL", "U"
        Case Else
            Return 0
    End Select

    TokenPos = InStr(CodeUpper, TokenText)

    Do While TokenPos <> 0
        AfterPos = TokenPos + Len(TokenText)

        If TokenPos > 1 Then
            BeforeChar = Mid(CodeUpper, TokenPos - 1, 1)
        Else
            BeforeChar = ""
        End If

        If AfterPos <= Len(CodeUpper) Then
            AfterChar = Mid(CodeUpper, AfterPos, 1)
        Else
            AfterChar = ""
        End If

        If BeforeChar >= "0" And BeforeChar <= "9" Then
            If Len(AfterChar) = 0 Or ParserIsIdentChar(AfterChar) = 0 Then
                Return -1
            End If
        End If

        TokenPos = InStr(TokenPos + Len(TokenText), CodeUpper, TokenText)
    Loop

    Return 0
End Function

' Undeclared-name filtering centralizes parser and project-index exceptions. FB-LINTER: DISABLE-NEXT-LINE FBL111
Function ParserShouldWarnUndeclared(ByRef CodeUpper As String, _
    ByRef TokenText As String, ByVal FileUsesIncludes As Integer, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer, _
    ByRef ScopeText As String) As Integer

    If Len(TokenText) = 0 Then Return 0
    If ParserIsKeyword(TokenText) Then Return 0
    If ParserIsBuiltin(TokenText) Then Return 0

    /'
        The project index intentionally avoids recursively indexing the full
        FreeBASIC SDK.  These stable graphics, C runtime, Winsock, and Win32
        declarations are supplied by direct system headers, not application
        identifiers that the linter should demand a local declaration for.
    '/
    Select Case TokenText
        Case "ALPHA", "BSAVE", "CREATE_NO_WINDOW", "CUSTOM", _
             "FILE_ATTRIBUTE_NORMAL", "FILE_SHARE_READ", _
             "FILE_SHARE_WRITE", "FPUTS", "GENERIC_READ", "GLOBALFREE", _
             "GLOBALUNLOCK", "GMEM_MOVEABLE", "GMEM_ZEROINIT", _
             "HANDLE_FLAG_INHERIT", "IN_ADDR", "INADDR_ANY", "INFINITE", _
             "INVALID_HANDLE_VALUE", "OPEN_EXISTING", "PALETTE_COLOR", _
             "PCLOSE", "STARTF_USESTDHANDLES", "WINSOCK_VERSION"
            Return 0
    End Select
    If ParserTokenLooksNumericSuffix(CodeUpper, TokenText) Then Return 0
    If ParserTokenIsSfxCommandWord(CodeUpper, TokenText) Then Return 0
    If ParserTokenIsGraphicsModeWord(CodeUpper, TokenText) Then Return 0
    If TokenText = "LL" Or TokenText = "ULL" Or _
       TokenText = "UL" Or TokenText = "U" Then Return 0
    If TokenText = "FB" And InStr(CodeUpper, "FB.") <> 0 Then Return 0
    If ParserTokenIsFirstCallArgument(CodeUpper, "PROCLOOKUP", TokenText) Then
        If ProjectIndexReady <> 0 Then
            If ProjectIndexHasSymbol("FB_RTL_" + TokenText) Or _
               ProjectIndexHasSymbol("FB_RTL_IDX_" + TokenText) Then
                Return 0
            End If
        End If
    End If
    If ParserTokenIsFirstCallArgument(CodeUpper, "EMIT_CBENTRY", TokenText) Then
        If ProjectIndexReady <> 0 Then
            If ProjectIndexHasSymbol("_EMIT" + TokenText) Then Return 0
        End If
    End If
    If InStr(CodeUpper, "GOTO " + TokenText) <> 0 Then Return 0
    If InStr(CodeUpper, "GOSUB " + TokenText) <> 0 Then Return 0
    If ParserTokenIsOnBranchLabel(CodeUpper, TokenText) Then Return 0
    If InStr(CodeUpper, "RESTORE " + TokenText) <> 0 Then Return 0
    If InStr(CodeUpper, TokenText + ":") <> 0 Then Return 0
    If Left(TokenText, 2) = "__" And Right(TokenText, 2) = "__" Then Return 0
    If ParserIsMemberToken(CodeUpper, TokenText) Then Return 0
    If ProjectIndexReady <> 0 Then
        If ProjectIndexHasSymbol(TokenText) Then Return 0
    End If

    '
    ' Include-heavy files used to be mostly blind to undeclared-symbol issues.
    ' The project index now recursively reads visible #include/#include once
    ' files, so an unresolved identifier in an include-heavy translation unit
    ' should be treated like any other unresolved identifier.
    '
    If FileUsesIncludes <> 0 And ProjectIndexReady = 0 Then
        Return ParserLooksLikeKnownTypo(TokenText, Symbols(), SymbolCount, _
            ScopeText)
    End If

    Return -1
End Function

Function ParserLineContinues(ByRef CodeUpper As String) As Integer
    Dim As String Work
    Dim As String PreviousChar

    Work = RTrim(CodeUpper)
    If Len(Work) = 0 Then Return 0

    If Right(Work, 1) = "_" And Len(Work) > 1 Then
        PreviousChar = Mid(Work, Len(Work) - 1, 1)

        If PreviousChar = " " Or PreviousChar = Chr(ASCII_HORIZONTAL_TAB) Then Return -1
        If PreviousChar = "," Then Return -1
    End If

    Return 0
End Function

Function ParserRemoveContinuationMarker(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = RTrim(CodeUpper)

    If CodeLineEndsWithContinuation(Work) Then Work = RTrim(Left(Work, Len(Work) - 1))

    Return Work
End Function

Function ParserExtractNameAfter(ByRef CodeUpper As String, _
    ByRef Marker As String) As String

    Dim As Integer StartPos
    Dim As Integer I
    Dim As String Ch
    Dim As String Result

    StartPos = InStr(CodeUpper, Marker)
    If StartPos = 0 Then Return ""

    I = StartPos + Len(Marker)

    Do While I <= Len(CodeUpper)
        Ch = Mid(CodeUpper, I, 1)
        If Ch <> " " Then Exit Do
        I += 1
    Loop

    Do While I <= Len(CodeUpper)
        Ch = Mid(CodeUpper, I, 1)
        If ParserIsIdentChar(Ch) = 0 Then Exit Do
        Result += Ch
        I += 1
    Loop

    Return Result
End Function

Function ParserStripRoutineStartModifiers(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = Trim(CodeUpper)

    Do
        If StartsWithText(Work, "PRIVATE ") Then
            Work = Trim(Mid(Work, 9))
        ElseIf StartsWithText(Work, "PUBLIC ") Then
            Work = Trim(Mid(Work, 8))
        ElseIf StartsWithText(Work, "STATIC ") Then
            Work = Trim(Mid(Work, 8))
        ElseIf StartsWithText(Work, "CONST ") Then
            Work = Trim(Mid(Work, 7))
        ElseIf StartsWithText(Work, "VIRTUAL ") Then
            Work = Trim(Mid(Work, 9))
        ElseIf StartsWithText(Work, "ABSTRACT ") Then
            Work = Trim(Mid(Work, 10))
        Else
            Exit Do
        End If
    Loop

    Return Work
End Function

Function ParserRoutineStartKind(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = ParserStripRoutineStartModifiers(CodeUpper)

    If StartsWithText(Work, "DECLARE ") Then Return ""
    If StartsWithText(Work, "FUNCTION ") And _
       StartsWithText(Work, "FUNCTION =") = 0 Then Return "FUNCTION"
    If StartsWithText(Work, "SUB ") Then Return "SUB"
    If StartsWithText(Work, "PROPERTY ") Then Return "PROPERTY"
    If StartsWithText(Work, "CONSTRUCTOR ") Then Return "CONSTRUCTOR"
    If StartsWithText(Work, "DESTRUCTOR ") Then Return "DESTRUCTOR"
    If StartsWithText(Work, "OPERATOR ") Then Return "OPERATOR"

    Return ""
End Function

Function ParserRoutineStartName(ByRef CodeUpper As String, _
    ByRef KindText As String) As String

    Dim As String Work
    Dim As String NameText

    Work = ParserStripRoutineStartModifiers(CodeUpper)

    Select Case KindText
    Case "FUNCTION"
        NameText = ParserExtractNameAfter(Work, "FUNCTION ")
    Case "SUB"
        NameText = ParserExtractNameAfter(Work, "SUB ")
    Case "PROPERTY"
        NameText = ParserExtractNameAfter(Work, "PROPERTY ")
    Case "CONSTRUCTOR"
        NameText = ParserExtractNameAfter(Work, "CONSTRUCTOR ")
    Case "DESTRUCTOR"
        NameText = ParserExtractNameAfter(Work, "DESTRUCTOR ")
    Case "OPERATOR"
        NameText = ParserExtractNameAfter(Work, "OPERATOR ")
    End Select

    If Len(NameText) = 0 And KindText = "OPERATOR" Then Return "OPERATOR"
    Return NameText
End Function

Function ParserRoutineEndKeyword(ByRef KindText As String) As String
    Select Case KindText
    Case "FUNCTION"
        Return "FUNCTION"
    Case "SUB"
        Return "SUB"
    Case "PROPERTY"
        Return "PROPERTY"
    Case "CONSTRUCTOR"
        Return "CONSTRUCTOR"
    Case "DESTRUCTOR"
        Return "DESTRUCTOR"
    Case "OPERATOR"
        Return "OPERATOR"
    End Select

    Return ""
End Function

Function ParserRoutineLineEnds(ByRef CodeUpper As String, _
    ByRef KindText As String) As Integer

    Dim As String EndKeyword

    EndKeyword = ParserRoutineEndKeyword(KindText)
    If Len(EndKeyword) = 0 Then Return 0

    If InStr(CodeUpper, ": END " + EndKeyword) <> 0 Then Return -1
    If InStr(CodeUpper, ":END " + EndKeyword) <> 0 Then Return -1

    Return 0
End Function

Sub ParserCollectTokens(ByRef CodeText As String, Tokens() As String, _
    ByRef TokenCount As Integer)

    Dim As Integer I
    Dim As Integer StartPos
    Dim As Integer EscapedString
    Dim As String Ch
    Dim As String TokenText

    ReDim Tokens(0 To INITIAL_PARSER_TOKEN_CAPACITY - 1) As String
    TokenCount = 0
    I = 1

    Do While I <= Len(CodeText)
        Ch = Mid(CodeText, I, 1)

        If Ch = Chr(34) Then
            EscapedString = 0
            If I > 1 Then
                If Mid(CodeText, I - 1, 1) = "!" Then EscapedString = -1
            End If

            I += 1

            Do While I <= Len(CodeText)
                Ch = Mid(CodeText, I, 1)

                If EscapedString <> 0 And Ch = "\" Then
                    I += 2
                    Continue Do
                End If

                If Ch = Chr(34) Then
                    If I < Len(CodeText) Then
                        If Mid(CodeText, I + 1, 1) = Chr(34) Then
                            I += 2
                            Continue Do
                        End If
                    End If

                    I += 1
                    Exit Do
                End If

                I += 1
            Loop

            Continue Do
        End If

        If ParserIsIdentStart(Ch) Then
            StartPos = I
            I += 1

            Do While I <= Len(CodeText)
                Ch = Mid(CodeText, I, 1)
                If ParserIsIdentChar(Ch) = 0 Then Exit Do
                I += 1
            Loop

            TokenText = UCase(Mid(CodeText, StartPos, I - StartPos))

            If StartPos > 1 Then
                If Mid(CodeText, StartPos - 1, 1) = "&" Then Continue Do
            End If

            If TokenCount > UBound(Tokens) Then
                ReDim Preserve Tokens(0 To (UBound(Tokens) * 2) + 16) As String
            End If

            Tokens(TokenCount) = TokenText
            TokenCount += 1
        Else
            I += 1
        End If
    Loop
End Sub

' -------------------------------------------------------------------------
' Symbol and declaration model
' -------------------------------------------------------------------------

Function ParserFindSymbol(Symbols() As ParserSymbol, _
    ByVal SymbolCount As Integer, ByRef NameText As String, _
    ByRef ScopeText As String, ByVal IncludeGlobal As Integer) As Integer

    Dim As Integer I

    For I = SymbolCount - 1 To 0 Step -1
        If Symbols(I).Name = NameText Then
            If Symbols(I).Scope = ScopeText Then Return I
            If IncludeGlobal <> 0 And Symbols(I).IsGlobal <> 0 Then Return I
        End If
    Next I

    Return -1
End Function

Sub ParserAddSymbol(Symbols() As ParserSymbol, ByRef SymbolCount As Integer, _
    ByRef FilePath As String, ByRef NameText As String, ByRef ScopeText As String, _
    ByVal LineNumber As Integer, ByVal IsPointer As Integer, _
    ByVal IsParameter As Integer, ByVal IsGlobal As Integer, _
    ByVal WarnOnShadow As Integer)

    Dim As Integer Existing

    If Len(NameText) = 0 Then Exit Sub
    If ParserIsKeyword(NameText) Then Exit Sub
    If ParserIsBuiltin(NameText) Then Exit Sub

    Existing = ParserFindSymbol(Symbols(), SymbolCount, NameText, ScopeText, 0)
    If Existing >= 0 Then Exit Sub

    If SymbolCount > UBound(Symbols) Then
        ReDim Preserve Symbols(0 To (UBound(Symbols) * 2) + 16) As ParserSymbol
    End If

    Symbols(SymbolCount).Name = NameText
    Symbols(SymbolCount).Scope = ScopeText
    Symbols(SymbolCount).DeclLine = LineNumber
    If IsParameter <> 0 Then
        Symbols(SymbolCount).Assigned = -1
    Else
        Symbols(SymbolCount).Assigned = 0
    End If
    Symbols(SymbolCount).ImplicitInitialized = 0
    Symbols(SymbolCount).ReadSeen = 0
    Symbols(SymbolCount).WrittenSeen = 0
    Symbols(SymbolCount).IsPointer = IsPointer
    Symbols(SymbolCount).IsParameter = IsParameter
    Symbols(SymbolCount).IsGlobal = IsGlobal
    Symbols(SymbolCount).WarnOnShadow = WarnOnShadow
    Symbols(SymbolCount).WarnedReadBeforeWrite = 0
    Symbols(SymbolCount).WarnedAfterFree = 0
    SymbolCount += 1
End Sub

Sub ParserMarkSymbolAssigned(Symbols() As ParserSymbol, _
    ByVal SymbolCount As Integer, ByRef NameText As String, _
    ByRef ScopeText As String)

    Dim As Integer SymbolIndex

    SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, NameText, ScopeText, -1)

    If SymbolIndex >= 0 Then
        Symbols(SymbolIndex).Assigned = -1
        Symbols(SymbolIndex).ImplicitInitialized = 0

        If Symbols(SymbolIndex).IsParameter <> 0 Then
            Symbols(SymbolIndex).WrittenSeen = -1
        End If
    End If
End Sub

Sub ParserMarkSymbolImplicitInitialized(Symbols() As ParserSymbol, _
    ByVal SymbolCount As Integer, ByRef NameText As String, _
    ByRef ScopeText As String)

    Dim As Integer SymbolIndex

    SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, NameText, ScopeText, -1)

    If SymbolIndex >= 0 Then
        Symbols(SymbolIndex).Assigned = -1
        Symbols(SymbolIndex).ImplicitInitialized = -1
    End If
End Sub

Function ParserPlainArgumentName(ByRef ArgText As String) As String
    Dim As String Work
    Dim As String NameText

    Work = UCase(Trim(ArgText))
    If Len(Work) = 0 Then Return ""

    If Left(Work, 1) = "@" Then
        NameText = ProjectIndexFirstIdentifier(Mid(Work, 2))
        If Work = "@" + NameText Then Return NameText
        If StartsWithText(Work, "@" + NameText + "(") Then Return NameText
        Return ""
    End If

    NameText = ProjectIndexFirstIdentifier(Work)
    If Len(NameText) = 0 Then Return ""

    If Work = NameText Then Return NameText

    If Work = NameText + "()" Then
        Return NameText
    End If

    If StartsWithText(Work, NameText + "(") Then
        Return NameText
    End If

    Return ""
End Function

Function ParserLastIdentifier(ByRef TextIn As String) As String
    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount

    ParserCollectTokens TextIn, Tokens(), TokenCount
    If TokenCount <= 0 Then Return ""

    Return Tokens(TokenCount - 1)
End Function

Function ParserLastDeclaratorIdentifier(ByRef TextIn As String) As String
    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As Integer ParenPos
    Dim As String BeforeParen

    ParenPos = InStr(TextIn, "(")
    If ParenPos > 1 Then
        BeforeParen = Left(TextIn, ParenPos - 1)
        ParserCollectTokens BeforeParen, Tokens(), TokenCount

        For I = TokenCount - 1 To 0 Step -1
            If ParserIsKeyword(Tokens(I)) = 0 And _
               ParserIsBuiltin(Tokens(I)) = 0 And _
               ParserIsTypeWord(Tokens(I)) = 0 Then
                Return Tokens(I)
            End If
        Next I
    End If

    ParserCollectTokens TextIn, Tokens(), TokenCount

    For I = TokenCount - 1 To 0 Step -1
        If ParserIsKeyword(Tokens(I)) = 0 And _
           ParserIsBuiltin(Tokens(I)) = 0 And _
           ParserIsTypeWord(Tokens(I)) = 0 Then
            Return Tokens(I)
        End If
    Next I

    Return ""
End Function

Function ParserTakeTopLevelPart(ByRef WorkText As String) As String
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch
    Dim As String PartText

    For I = 1 To Len(WorkText)
        Ch = Mid(WorkText, I, 1)

        If Ch = Chr(34) Then
            InString = Not InString
        ElseIf InString = 0 Then
            If Ch = "(" Or Ch = "{" Then
                Depth += 1
            ElseIf (Ch = ")" Or Ch = "}") And Depth > 0 Then
                Depth -= 1
            ElseIf Ch = "," And Depth = 0 Then
                PartText = Left(WorkText, I - 1)
                WorkText = Mid(WorkText, I + 1)
                Return PartText
            End If
        End If
    Next I

    PartText = WorkText
    WorkText = ""

    Return PartText
End Function

Function ParserTakeTopLevelStatement(ByRef WorkText As String) As String
    Dim As Integer I
    Dim As Integer Depth
    Dim As String Ch
    Dim As String PartText

    WorkText = LTrim(WorkText)

    For I = 1 To Len(WorkText)
        Ch = Mid(WorkText, I, 1)

        If Ch = "(" Or Ch = "{" Then
            Depth += 1
        ElseIf Ch = ")" Or Ch = "}" Then
            If Depth > 0 Then Depth -= 1
        ElseIf Ch = ":" And Depth = 0 Then
            PartText = Trim(Left(WorkText, I - 1))
            WorkText = Mid(WorkText, I + 1)
            Return PartText
        End If
    Next I

    PartText = Trim(WorkText)
    WorkText = ""

    Return PartText
End Function

Function ParserDeclaratorHasAssignedStorage(ByRef PartText As String, _
    ByVal ForceInitialized As Integer) As Integer

    Dim As Integer EqualPos
    Dim As Integer OpenPos
    Dim As String Work
    Dim As String LeftDecl
    Dim As String InitializerText

    Work = UCase(Trim(PartText))
    EqualPos = InStr(Work, "=")

    If EqualPos = 0 Then Return 2

    LeftDecl = Trim(Left(Work, EqualPos - 1))
    InitializerText = Trim(Mid(Work, EqualPos + 1))

    If InitializerText = "ANY" Then Return 0
    If StartsWithText(InitializerText, "ANY ") Then Return 0

    OpenPos = InStr(LeftDecl, "(")
    If OpenPos <> 0 Then
        '
        ' A whole-array initializer creates a usable array descriptor even
        ' though the individual elements are not modeled here.  Plain arrays
        ' without an initializer are still treated as unassigned by the local
        ' value-flow checks.
        '
        Return -1
    End If

    Return -1
End Function

' Comparison syntax requires an ordered token-level exception table. FB-LINTER: DISABLE-NEXT-LINE FBL111
Function ParserStatementMayContainComparisonEquals(ByRef StatementText As String) As Integer
    Dim As String Work

    Work = UCase(LTrim(StatementText))

    If StartsWithText(Work, "IF ") Then Return -1
    If StartsWithText(Work, "IF(") Then Return -1
    If StartsWithText(Work, "IF (") Then Return -1

    If StartsWithText(Work, "ELSEIF ") Then Return -1
    If StartsWithText(Work, "ELSEIF(") Then Return -1
    If StartsWithText(Work, "ELSEIF (") Then Return -1

    If StartsWithText(Work, "WHILE ") Then Return -1
    If StartsWithText(Work, "WHILE(") Then Return -1
    If StartsWithText(Work, "WHILE (") Then Return -1

    If StartsWithText(Work, "DO WHILE") Then Return -1
    If StartsWithText(Work, "LOOP WHILE") Then Return -1
    If StartsWithText(Work, "LOOP UNTIL") Then Return -1
    If StartsWithText(Work, "UNTIL ") Then Return -1
    If StartsWithText(Work, "UNTIL(") Then Return -1
    If StartsWithText(Work, "UNTIL (") Then Return -1

    If StartsWithText(Work, "CASE ") Then Return -1
    If StartsWithText(Work, "ASSERT(") Then Return -1
    If StartsWithText(Work, "ASSERT (") Then Return -1
    If StartsWithText(Work, "RETURN ") Then Return -1
    If StartsWithText(Work, "RETURN(") Then Return -1
    If StartsWithText(Work, "RETURN (") Then Return -1

    Return 0
End Function

Function ParserFindTopLevelAssignmentEqual(ByRef StatementText As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch
    Dim As String PreviousChar
    Dim As String NextChar

    For I = 1 To Len(StatementText)
        Ch = Mid(StatementText, I, 1)

        If Ch = Chr(34) Then
            If InString <> 0 And I < Len(StatementText) Then
                If Mid(StatementText, I + 1, 1) = Chr(34) Then
                    I += 1
                    Continue For
                End If
            End If

            InString = Not InString
        ElseIf InString = 0 Then
            If Ch = "(" Or Ch = "{" Or Ch = "[" Then
                Depth += 1
            ElseIf Ch = ")" Or Ch = "}" Or Ch = "]" Then
                If Depth > 0 Then Depth -= 1
            ElseIf Ch = "=" And Depth = 0 Then
                PreviousChar = ""
                NextChar = ""

                If I > 1 Then PreviousChar = Mid(StatementText, I - 1, 1)
                If I < Len(StatementText) Then NextChar = Mid(StatementText, I + 1, 1)

                If PreviousChar <> "<" And _
                   PreviousChar <> ">" And _
                   NextChar <> ">" Then
                    Return I
                End If
            End If
        End If
    Next I

    Return 0
End Function

Sub ParserMarkExpressionReads(ByRef FilePath As String, ByRef ExpressionUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer)

    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As Integer SymbolIndex

    ParserCollectTokens ExpressionUpper, Tokens(), TokenCount

    For I = 0 To TokenCount - 1
        If ParserIsMemberToken(ExpressionUpper, Tokens(I)) Then Continue For

        SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, Tokens(I), _
            ScopeText, -1)

        If SymbolIndex >= 0 Then
            If ParserSymbolHasValueRead(ExpressionUpper, _
               Symbols(SymbolIndex).Name) = 0 Then
                Symbols(SymbolIndex).ReadSeen = -1
                Continue For
            End If

            Symbols(SymbolIndex).ReadSeen = -1


        End If
    Next I
End Sub

Sub ParserMarkDeclarationInitializerReads(ByRef FilePath As String, _
    ByRef CodeUpper As String, ByVal LineNumber As Integer, _
    ByRef ScopeText As String, Symbols() As ParserSymbol, _
    ByVal SymbolCount As Integer)

    Dim As String Work
    Dim As String PartText
    Dim As String RightText
    Dim As Integer EqualPos

    If StartsWithText(CodeUpper, "DIM ") = 0 And _
       StartsWithText(CodeUpper, "STATIC ") = 0 And _
       StartsWithText(CodeUpper, "COMMON SHARED ") = 0 And _
       StartsWithText(CodeUpper, "VAR ") = 0 And _
       StartsWithText(CodeUpper, "STATIC VAR ") = 0 Then
        Exit Sub
    End If

    Work = CodeUpper

    Do While Len(Trim(Work)) <> 0
        PartText = ParserTakeTopLevelPart(Work)
        EqualPos = InStr(PartText, "=")

        If EqualPos <> 0 Then
            RightText = Mid(PartText, EqualPos + 1)

            If Len(Trim(RightText)) <> 0 Then
                ParserMarkExpressionReads FilePath, RightText, LineNumber, _
                    ScopeText, Symbols(), SymbolCount
            End If
        End If
    Loop
End Sub

Function ParserLineUsesSymbolAsValue(ByRef CodeUpper As String, _
    ByRef NameText As String) As Integer

    Dim As String Work

    If Len(NameText) = 0 Then Return 0
    If StartsWithText(CodeUpper, "DIM ") Then Return 0
    If StartsWithText(CodeUpper, "STATIC ") Then Return 0
    If StartsWithText(CodeUpper, "REDIM ") Then Return 0
    If StartsWithText(CodeUpper, "COMMON SHARED ") Then Return 0

    Work = " " + CodeUpper + " "

    If InStr(Work, "( " + NameText + " ") <> 0 Then Return -1
    If InStr(Work, "(" + NameText + " ") <> 0 Then Return -1
    If InStr(Work, "( " + NameText + ")") <> 0 Then Return -1
    If InStr(Work, "(" + NameText + ")") <> 0 Then Return -1

    If InStr(Work, ", " + NameText + " ") <> 0 Then Return -1
    If InStr(Work, "," + NameText + " ") <> 0 Then Return -1
    If InStr(Work, " " + NameText + ",") <> 0 Then Return -1
    If InStr(Work, " " + NameText + " )") <> 0 Then Return -1
    If InStr(Work, " " + NameText + ")") <> 0 Then Return -1
    If InStr(Work, " " + NameText + " _") <> 0 Then Return -1

    Return 0
End Function








Function ParserFirstCallArgument(ByRef CodeUpper As String, _
    ByRef CallName As String) As String

    Dim As Integer CallPos
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As String SearchText

    SearchText = UCase(CallName) + "("
    CallPos = InStr(CodeUpper, SearchText)
    If CallPos = 0 Then Return ""

    OpenPos = CallPos + Len(UCase(CallName))
    ClosePos = ParserFindMatchingParen(CodeUpper, OpenPos)
    If ClosePos = 0 Then Return ""

    Return Trim(Mid(CodeUpper, OpenPos + 1, ClosePos - OpenPos - 1))
End Function

Function ParserKnownCallArgMayWrite(ByRef CallName As String, _
    ByVal ArgNumber As Integer) As Integer

    Select Case UCase(CallName)
        Case "EMITGETRESULTREG"
            If ArgNumber = EMIT_GET_RESULT_REG_FIRST_WRITTEN_ARG Or _
               ArgNumber = EMIT_GET_RESULT_REG_SECOND_WRITTEN_ARG Then Return -1

        Case "GETVREG"
            If ArgNumber = GET_VREG_WRITTEN_ARG Then Return -1

        Case "HGETID"
            If ArgNumber = HGETID_WRITTEN_ARG Then Return -1

        Case "HGETVREG"
            If ArgNumber >= 2 And ArgNumber <= 4 Then Return -1

        Case "HMATCHEXPRESSIONEX"
            If ArgNumber = 1 Then Return -1

        Case "HSTR2LONG", "HWSTR2LONG"
            If ArgNumber = 2 Then Return -1

        Case "VARIANTINIT"
            If ArgNumber = 1 Then Return -1
    End Select

    Return 0
End Function

Function ParserCallHasKnownOutput(ByRef CallName As String) As Integer
    Select Case UCase(CallName)
        Case "EMITGETRESULTREG", "GETVREG", "HGETID", "HGETVREG", _
             "HMATCHEXPRESSIONEX", "HSTR2LONG", "HWSTR2LONG", "VARIANTINIT"
            Return -1
    End Select

    Return 0
End Function



Sub ParserMarkIoStatementOutputs(ByRef CodeUpper As String, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer, _
    ByRef ScopeText As String)

    Dim As String Work
    Dim As String PartText
    Dim As String LastPart
    Dim As String NameText
    Dim As Integer CommaPos
    Dim As Integer OpenPos
    Dim As Integer ClosePos

    If StartsWithText(CodeUpper, "LINE INPUT #") Then
        CommaPos = InStr(CodeUpper, ",")
        If CommaPos <> 0 Then
            NameText = ProjectIndexFirstIdentifier(Mid(CodeUpper, CommaPos + 1))
            ParserMarkSymbolAssigned Symbols(), SymbolCount, NameText, ScopeText
        End If

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "INPUT #") Or _
       StartsWithText(CodeUpper, "GET #") Or _
       InStr(CodeUpper, "GET(") <> 0 Then
        If InStr(CodeUpper, "GET(") <> 0 Then
            OpenPos = InStr(CodeUpper, "GET") + Len("GET")
            ClosePos = ParserFindMatchingParen(CodeUpper, OpenPos)
            If ClosePos = 0 Then Exit Sub
            Work = Mid(CodeUpper, OpenPos + 1, ClosePos - OpenPos - 1)
        Else
            Work = CodeUpper
        End If
        LastPart = ""

        Do While Len(Trim(Work)) <> 0
            PartText = ParserTakeTopLevelPart(Work)
            If Len(Trim(PartText)) <> 0 Then LastPart = PartText
        Loop

        NameText = ProjectIndexFirstIdentifier(LastPart)
        ParserMarkSymbolAssigned Symbols(), SymbolCount, NameText, ScopeText
    End If
End Sub

Sub ParserMarkMacroSideEffectOutputs(ByRef MacroName As String, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer, _
    ByRef ScopeText As String)

    Dim As String Work
    Dim As Integer CommaPos
    Dim As String NameText

    Work = ProjectIndexMacroSideEffectWrites(MacroName)

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos = 0 Then
            NameText = Trim(Work)
            Work = ""
        Else
            NameText = Trim(Left(Work, CommaPos - 1))
            Work = Mid(Work, CommaPos + 1)
        End If

        ParserMarkSymbolAssigned Symbols(), SymbolCount, NameText, ScopeText
    Loop
End Sub

Function ParserFindMatchingParen(ByRef TextIn As String, ByVal OpenPos As Integer) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As String Ch

    If OpenPos <= 0 Or OpenPos > Len(TextIn) Then Return 0
    If Mid(TextIn, OpenPos, 1) <> "(" Then Return 0

    '
    ' Routine parameter lists can contain array parameter syntax such as
    ' "values() as integer".  A simple search for the first closing
    ' parenthesis mistakes that array suffix for the end of the routine
    ' declaration, so walk the text and balance nested parentheses.
    '
    Depth = 0
    For I = OpenPos To Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" Then
            Depth -= 1

            If Depth = 0 Then
                Return I
            End If
        End If
    Next I

    Return 0
End Function

Sub ParserMarkByRefCallOutputs(ByRef CodeUpper As String, _
    Symbols() As ParserSymbol, ByVal SymbolCount As Integer, _
    ByRef ScopeText As String)

    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As Integer CallPos
    Dim As Integer ScanPos
    Dim As Integer Depth
    Dim As Integer ArgNumber
    Dim As Integer ArgStart
    Dim As String Ch
    Dim As String ArgText
    Dim As String ArgName

    If ProjectIndexReady = 0 Then Exit Sub

    ParserCollectTokens CodeUpper, Tokens(), TokenCount

    For I = 0 To TokenCount - 1
        If InStr(CodeUpper, Tokens(I) + "(") = 0 Then Continue For

        If ProjectIndexFind(Tokens(I), "PROC") < 0 And _
           ProjectIndexFind(Tokens(I), "MACRO") < 0 And _
           ParserCallHasKnownOutput(Tokens(I)) = 0 Then Continue For

        CallPos = InStr(CodeUpper, Tokens(I) + "(")

        Do While CallPos <> 0
            ScanPos = CallPos + Len(Tokens(I)) + 1
            Depth = 1
            ArgNumber = 1
            ArgStart = ScanPos

            Do While ScanPos <= Len(CodeUpper) And Depth > 0
                Ch = Mid(CodeUpper, ScanPos, 1)

                If Ch = "(" Then
                    Depth += 1
                ElseIf Ch = ")" Then
                    Depth -= 1
                End If

                If (Ch = "," And Depth = 1) Or Depth = 0 Then
                    ArgText = Mid(CodeUpper, ArgStart, ScanPos - ArgStart)
                    ArgName = ParserPlainArgumentName(ArgText)

                    If Len(ArgName) <> 0 Then
                        If ProjectIndexRoutineArgMayWrite(Tokens(I), ArgNumber) Or _
                           ParserKnownCallArgMayWrite(Tokens(I), ArgNumber) Then
                            ParserMarkSymbolAssigned Symbols(), SymbolCount, ArgName, _
                                ScopeText
                        End If
                    End If

                    ArgNumber += 1
                    ArgStart = ScanPos + 1
                End If

                ScanPos += 1
            Loop

            CallPos = InStr(CallPos + Len(Tokens(I)) + 1, CodeUpper, Tokens(I) + "(")
        Loop
    Next I
End Sub

' Declaration forms are parsed together so every modifier follows the same symbol policy. FB-LINTER: DISABLE-NEXT-LINE FBL110 FBL111
Sub ParserParseDeclaration(ByRef FilePath As String, ByRef CodeUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Symbols() As ParserSymbol, ByRef SymbolCount As Integer)

    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As Integer IsPointer
    Dim As Integer IsGlobal
    Dim As Integer WarnOnShadow
    Dim As Integer AfterDeclarationStart
    Dim As String TokenText
    Dim As String Work
    Dim As Integer CutPos
    Dim As Integer HasInitializer
    Dim As Integer ForceInitialized
    Dim As Integer DeclaresLoopLocal
    Dim As Integer CommaPos
    Dim As Integer SymbolIndex
    Dim As String PartText

    Work = CodeUpper
    If StartsWithText(Work, "PRIVATE ") Then Work = Trim(Mid(Work, 9))
    If StartsWithText(Work, "PUBLIC ") Then Work = Trim(Mid(Work, 8))

    '
    ' Access modifiers precede every ordinary declaration form in FreeBASIC.
    ' Parse the stripped statement through the same path so forms such as
    ' "Private Dim Shared value As Integer" do not lose their symbols. Keep
    ' CodeUpper unchanged because later checks still need the source modifier.
    '
    If Work <> CodeUpper Then
        ParserParseDeclaration FilePath, Work, LineNumber, ScopeText, _
            Symbols(), SymbolCount
        Exit Sub
    End If

    If StartsWithText(Work, "DECLARE ") Then Exit Sub
    If StartsWithText(Work, "TYPE ") Then Exit Sub
    If StartsWithText(Work, "END TYPE") Then Exit Sub

    If StartsWithText(Work, "CONST ") Then
        Work = Trim(Mid(Work, 7))
        IsGlobal = 0
        If Len(ScopeText) = 0 Then IsGlobal = -1
        WarnOnShadow = IsGlobal

        Do While Len(Trim(Work)) <> 0
            PartText = ParserTakeTopLevelPart(Work)

            CutPos = InStr(PartText, "=")
            If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

            TokenText = ProjectIndexDeclaratorName(PartText)
            If Len(TokenText) = 0 Then TokenText = ProjectIndexFirstIdentifier(PartText)

            If ParserIsKeyword(TokenText) = 0 And _
               ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, 0, 0, IsGlobal, WarnOnShadow
                ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                    ScopeText
            End If
        Loop

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "FBRESTARTABLESTATICVARIABLE(") Then
        Work = Mid(CodeUpper, Len("FBRESTARTABLESTATICVARIABLE(") + 1)
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            Work = Mid(Work, CommaPos + 1)
            CommaPos = InStr(Work, ",")
            If CommaPos <> 0 Then Work = Left(Work, CommaPos - 1)

            TokenText = ProjectIndexFirstIdentifier(Work)
            If ParserIsKeyword(TokenText) = 0 And _
               ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, 0, 0, 0, 0
                ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                    ScopeText
            End If
        End If

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "VAR ") Or _
       StartsWithText(CodeUpper, "STATIC VAR ") Then
        Work = CodeUpper

        If StartsWithText(Work, "STATIC VAR ") Then
            Work = Trim(Mid(Work, 12))
        Else
            Work = Trim(Mid(Work, 5))
        End If

        IsGlobal = 0
        If Len(ScopeText) = 0 Then IsGlobal = -1

        Do While Len(Trim(Work)) <> 0
            PartText = ParserTakeTopLevelPart(Work)

            HasInitializer = ParserDeclaratorHasAssignedStorage(PartText, 0)

            CutPos = InStr(PartText, "=")
            If CutPos <> 0 Then
                PartText = Left(PartText, CutPos - 1)
            End If

            If StartsWithText(CodeUpper, "STATIC VAR ") Then HasInitializer = -1

            CutPos = InStr(PartText, "(")
            If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

            If StartsWithText(Trim(PartText), "BYREF ") Then
                PartText = Trim(Mid(Trim(PartText), 7))
            End If

            TokenText = ProjectIndexFirstIdentifier(PartText)

            If ParserIsKeyword(TokenText) = 0 And _
               ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, 0, 0, IsGlobal, 0

                If HasInitializer = -1 Then
                    ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                        ScopeText
                End If
            End If
        Loop

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "FOR ") Then
        '
        ' FreeBASIC allows loop locals such as "for i as integer = 0 to n".
        ' Treat the loop variable as assigned at the loop header so ordinary
        ' loop bodies do not look like undeclared or read-before-write code.
        ' The range expressions still participate in the remaining parser
        ' policies. Native binding rules own unused-local diagnostics.
        '
        Work = Trim(Mid(CodeUpper, 5))
        DeclaresLoopLocal = (InStr(Work, " AS ") <> 0)
        CutPos = InStr(Work, "=")
        If CutPos <> 0 Then
            ParserMarkExpressionReads FilePath, Mid(Work, CutPos + 1), _
                LineNumber, ScopeText, Symbols(), SymbolCount
            Work = Left(Work, CutPos - 1)
        End If
        CutPos = InStr(Work, " AS ")
        If CutPos <> 0 Then Work = Left(Work, CutPos - 1)

        TokenText = ProjectIndexFirstIdentifier(Work)
        If Len(TokenText) <> 0 And _
           ParserIsKeyword(TokenText) = 0 And _
           ParserIsBuiltin(TokenText) = 0 Then
            If DeclaresLoopLocal <> 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, 0, 0, 0, 0
            End If
            ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                ScopeText
        End If

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "DIM ") = 0 And _
       StartsWithText(CodeUpper, "STATIC ") = 0 And _
       StartsWithText(CodeUpper, "COMMON SHARED ") = 0 And _
       StartsWithText(CodeUpper, "REDIM ") = 0 Then
        Exit Sub
    End If

    ParserCollectTokens CodeUpper, Tokens(), TokenCount

    IsPointer = 0
    IsGlobal = 0
    WarnOnShadow = 0
    AfterDeclarationStart = 0

    If Len(ScopeText) = 0 Then IsGlobal = -1
    If InStr(CodeUpper, " SHARED ") <> 0 Then
        IsGlobal = -1
        WarnOnShadow = -1
    End If
    If StartsWithText(CodeUpper, "COMMON SHARED ") Then
        IsGlobal = -1
        WarnOnShadow = -1
    End If
    Work = CodeUpper
    CutPos = ParserFindTopLevelAssignmentEqual(Work)
    If CutPos <> 0 Then Work = Left(Work, CutPos - 1)
    If InStr(Work, " PTR") <> 0 Or InStr(Work, "ANY PTR") <> 0 Then IsPointer = -1
    HasInitializer = -1
    ForceInitialized = 0
    If StartsWithText(CodeUpper, "STATIC ") Then ForceInitialized = -1

    If StartsWithText(CodeUpper, "REDIM ") Then
        Work = Trim(Mid(CodeUpper, 7))

        If StartsWithText(Work, "PRESERVE ") Then
            Work = Trim(Mid(Work, 10))
        End If

        If StartsWithText(Work, "SHARED ") Then
            IsGlobal = -1
            WarnOnShadow = -1
            Work = Trim(Mid(Work, 8))
        End If

        '
        ' ReDim can target a UDT member through This, a pointer, or an active
        ' With block.  That storage belongs to the object and can legitimately
        ' be consumed by another method, so it is not a local symbol in the
        ' current routine's data-flow scope.
        '
        PartText = Work
        CutPos = InStr(PartText, "(")
        If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

        If InStr(PartText, ".") <> 0 Or InStr(PartText, "->") <> 0 Then
            Exit Sub
        End If

        TokenText = ParserLastDeclaratorIdentifier(Work)

        If ParserIsKeyword(TokenText) = 0 And _
           ParserIsBuiltin(TokenText) = 0 Then
            If IsGlobal = 0 And Len(ScopeText) <> 0 And _
               ParserFindSymbol(Symbols(), SymbolCount, TokenText, "", 0) >= 0 Then
                ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                    ScopeText
                Exit Sub
            End If

            ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                ScopeText, LineNumber, IsPointer, 0, IsGlobal, WarnOnShadow
            ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                ScopeText
        End If

        Exit Sub
    End If

    If StartsWithText(CodeUpper, "DIM AS ") Or _
       StartsWithText(CodeUpper, "STATIC AS ") Then
        Work = CodeUpper

        If StartsWithText(Work, "DIM AS ") Then
            Work = Trim(Mid(Work, 8))
        Else
            Work = Trim(Mid(Work, 11))
        End If

        Do While Len(Trim(Work)) <> 0
            PartText = ParserTakeTopLevelPart(Work)
            HasInitializer = ParserDeclaratorHasAssignedStorage(PartText, _
                ForceInitialized)

            CutPos = InStr(PartText, "=")
            If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

            TokenText = ParserLastDeclaratorIdentifier(PartText)

            If ParserIsKeyword(TokenText) = 0 And _
               ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, IsPointer, 0, IsGlobal, WarnOnShadow
                If HasInitializer = 2 Then
                    ParserMarkSymbolImplicitInitialized Symbols(), SymbolCount, _
                        TokenText, ScopeText
                ElseIf HasInitializer <> 0 Then
                    ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                        ScopeText
                End If
            End If
        Loop

        Exit Sub
    End If

    If (StartsWithText(CodeUpper, "DIM ") Or StartsWithText(CodeUpper, "STATIC ")) And _
       InStr(CodeUpper, " AS ") <> 0 Then
        Work = CodeUpper

        If StartsWithText(Work, "DIM ") Then
            Work = Trim(Mid(Work, 5))
        Else
            Work = Trim(Mid(Work, 8))
        End If

        If StartsWithText(Work, "SHARED ") Then
            IsGlobal = -1
            WarnOnShadow = -1
            Work = Trim(Mid(Work, 8))
        End If

        Do While Len(Trim(Work)) <> 0
            PartText = ParserTakeTopLevelPart(Work)
            HasInitializer = ParserDeclaratorHasAssignedStorage(PartText, _
                ForceInitialized)

            CutPos = InStr(PartText, "=")
            If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

            If StartsWithText(Trim(PartText), "BYREF AS ") Then
                '
                ' In the type-first ByRef form the declaration name follows
                ' the type, unlike ordinary "name As type" declarations.
                ' ProjectIndexDeclaratorName handles both forms consistently.
                '
                TokenText = ProjectIndexDeclaratorName(PartText)
            Else
                CutPos = InStr(PartText, " AS ")
                If CutPos <> 0 Then PartText = Left(PartText, CutPos - 1)

                TokenText = ParserLastDeclaratorIdentifier(PartText)
            End If

            If ParserIsKeyword(TokenText) = 0 And _
               ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, IsPointer, 0, IsGlobal, WarnOnShadow
                If HasInitializer = 2 Then
                    ParserMarkSymbolImplicitInitialized Symbols(), SymbolCount, _
                        TokenText, ScopeText
                ElseIf HasInitializer <> 0 Then
                    ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                        ScopeText
                End If
            End If
        Loop

        Exit Sub
    End If

    For I = 0 To TokenCount - 1
        TokenText = Tokens(I)

        If TokenText = "DIM" Or TokenText = "STATIC" Or _
           TokenText = "COMMON" Or TokenText = "SHARED" Then
            AfterDeclarationStart = -1
        ElseIf AfterDeclarationStart <> 0 Then
            If ParserIsKeyword(TokenText) = 0 And ParserIsBuiltin(TokenText) = 0 Then
                ParserAddSymbol Symbols(), SymbolCount, FilePath, TokenText, _
                    ScopeText, LineNumber, IsPointer, 0, IsGlobal, WarnOnShadow
                If HasInitializer = 2 Then
                    ParserMarkSymbolImplicitInitialized Symbols(), SymbolCount, _
                        TokenText, ScopeText
                ElseIf HasInitializer <> 0 Then
                    ParserMarkSymbolAssigned Symbols(), SymbolCount, TokenText, _
                        ScopeText
                End If
            End If
        End If
    Next I
End Sub

Sub ParserAddArray(Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer, _
    ByRef ArrayInfo As ParserArrayDecl)

    If ArrayCount > UBound(Arrays) Then
        ReDim Preserve Arrays(0 To (UBound(Arrays) * 2) + 16) As ParserArrayDecl
    End If

    Arrays(ArrayCount) = ArrayInfo
    ArrayCount += 1
End Sub

Function ParserIsIntegerLiteral(ByRef TextIn As String) As Integer
    Dim As String Work
    Dim As Integer I
    Dim As String Ch

    Work = Trim(TextIn)
    If Len(Work) = 0 Then Return 0

    If Left(Work, 1) = "-" Then
        If Len(Work) = 1 Then Return 0
        I = 2
    Else
        I = 1
    End If

    Do While I <= Len(Work)
        Ch = Mid(Work, I, 1)
        If Ch < "0" Or Ch > "9" Then Return 0
        I += 1
    Loop

    Return -1
End Function

Function ParserIntegerLiteralValue(ByRef TextIn As String, _
    ByRef ValueOut As LongInt) As Integer

    Dim As String WorkText
    Dim As String DigitsText
    Dim As String MaximumText
    Dim As Integer IsNegative

    WorkText = Trim(TextIn)
    If ParserIsIntegerLiteral(WorkText) = 0 Then Return 0

    IsNegative = 0
    DigitsText = WorkText
    If Left(DigitsText, 1) = "-" Then
        IsNegative = -1
        DigitsText = Mid(DigitsText, 2)
    End If

    Do While Len(DigitsText) > 1 AndAlso Left(DigitsText, 1) = "0"
        DigitsText = Mid(DigitsText, 2)
    Loop

    MaximumText = "9223372036854775807"
    If IsNegative <> 0 Then MaximumText = "9223372036854775808"

    If Len(DigitsText) > Len(MaximumText) Then Return 0
    If Len(DigitsText) = Len(MaximumText) AndAlso _
       DigitsText > MaximumText Then Return 0

    If IsNegative <> 0 AndAlso _
       DigitsText = "9223372036854775808" Then
        ' Spell the signed minimum as two representable operations.
        ValueOut = -9223372036854775807 - 1
    Else
        ValueOut = ValLng(WorkText)
    End If

    Return -1
End Function

Function ParserArrayNameBeforeParen(ByRef PartText As String, _
    ByVal OpenPos As Integer) As String

    Dim As Integer NameEnd
    Dim As Integer NameStart
    Dim As String TypeSuffix
    Dim As String BaseName
    Dim As String ArrayName
    Dim As String Ch

    If OpenPos <= 1 Or OpenPos > Len(PartText) Then Return ""

    NameEnd = OpenPos - 1
    Do While NameEnd > 0 AndAlso _
        (Mid(PartText, NameEnd, 1) = " " Or _
         Mid(PartText, NameEnd, 1) = Chr(9))
        NameEnd -= 1
    Loop

    If NameEnd <= 0 Then Return ""

    TypeSuffix = ""
    Ch = Mid(PartText, NameEnd, 1)
    If Ch = "%" Or Ch = "&" Or Ch = "!" Or _
       Ch = "#" Or Ch = "$" Then
        TypeSuffix = Ch
        NameEnd -= 1
    End If

    NameStart = NameEnd
    Do While NameStart > 0
        If ParserIsIdentChar(Mid(PartText, NameStart, 1)) = 0 Then Exit Do
        NameStart -= 1
    Loop

    BaseName = UCase(Mid(PartText, NameStart + 1, _
        NameEnd - NameStart))
    If Len(BaseName) = 0 Then Return ""

    ' The first parenthesis in a scalar function-pointer or initializer type
    ' is not an array suffix. The compiler-resolved declarator name must be
    ' the identifier immediately before the array's opening parenthesis.
    If BaseName <> ProjectIndexDeclaratorName(PartText) Then Return ""

    ArrayName = BaseName + TypeSuffix
    Return ArrayName
End Function

Sub ParserParseArrayBounds(ByRef BoundsText As String, _
    ByVal DefaultLowerBound As Integer, _
    ByVal DefaultLowerBoundKnown As Integer, _
    ByRef ArrayInfo As ParserArrayDecl)

    Dim As String WorkText
    Dim As String PartText
    Dim As String LowText
    Dim As String HighText
    Dim As Integer ToPos
    Dim As Integer DimensionIndex
    Dim As LongInt LowValue
    Dim As LongInt HighValue

    ArrayInfo.DimensionCount = 0
    ArrayInfo.HasKnownBounds = 0

    For DimensionIndex = 0 To 7
        ArrayInfo.LowBounds(DimensionIndex) = 0
        ArrayInfo.HighBounds(DimensionIndex) = 0
    Next DimensionIndex

    WorkText = BoundsText
    If Len(Trim(WorkText)) = 0 Then Exit Sub

    Do While Len(Trim(WorkText)) <> 0
        If ArrayInfo.DimensionCount > 7 Then Exit Sub

        PartText = Trim(ParserTakeTopLevelPart(WorkText))
        If Len(PartText) = 0 Then Exit Sub

        ToPos = InStr(PartText, " TO ")
        If ToPos <> 0 Then
            LowText = Trim(Left(PartText, ToPos - 1))
            HighText = Trim(Mid(PartText, ToPos + 4))

            If ParserIntegerLiteralValue(LowText, LowValue) = 0 OrElse _
               ParserIntegerLiteralValue(HighText, HighValue) = 0 Then
                Exit Sub
            End If
        Else
            If DefaultLowerBoundKnown = 0 Then Exit Sub
            If ParserIntegerLiteralValue(PartText, HighValue) = 0 Then
                Exit Sub
            End If
            LowValue = DefaultLowerBound
        End If

        If HighValue < LowValue Then Exit Sub

        ArrayInfo.LowBounds(ArrayInfo.DimensionCount) = LowValue
        ArrayInfo.HighBounds(ArrayInfo.DimensionCount) = HighValue
        ArrayInfo.DimensionCount += 1
    Loop

    If ArrayInfo.DimensionCount > 0 Then ArrayInfo.HasKnownBounds = -1
End Sub

Sub ParserRecordArrayDeclarator(ByRef PartText As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer, _
    ByVal ArraysAreDynamic As Integer, ByVal ArrayBase As Integer, _
    ByVal ArrayBaseKnown As Integer, ByVal InConditional As Integer, _
    ByVal AlwaysDynamic As Integer)

    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer EqualPos
    Dim As String NameText
    Dim As String BoundsText
    Dim As ParserArrayDecl ArrayInfo

    OpenPos = InStr(PartText, "(")
    If OpenPos = 0 Then Exit Sub

    EqualPos = ParserFindTopLevelAssignmentEqual(PartText)
    If EqualPos > 0 AndAlso EqualPos < OpenPos Then Exit Sub

    NameText = ParserArrayNameBeforeParen(PartText, OpenPos)
    If Len(NameText) = 0 Then Exit Sub

    ClosePos = ParserFindMatchingParen(PartText, OpenPos)
    If ClosePos = 0 Then Exit Sub

    ArrayInfo.Name = NameText
    ArrayInfo.Scope = ScopeText
    ArrayInfo.LineNumber = LineNumber

    BoundsText = Trim(Mid(PartText, OpenPos + 1, _
        ClosePos - OpenPos - 1))

    If ArraysAreDynamic = 0 AndAlso InConditional = 0 AndAlso _
       AlwaysDynamic = 0 Then
        ParserParseArrayBounds BoundsText, ArrayBase, ArrayBaseKnown, _
            ArrayInfo
    End If

    ParserAddArray Arrays(), ArrayCount, ArrayInfo
End Sub

Sub ParserParseArrayDeclaration(ByRef CodeUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer, _
    ByVal ArraysAreDynamic As Integer, ByVal ArrayBase As Integer, _
    ByVal ArrayBaseKnown As Integer, ByVal InConditional As Integer)

    Dim As String WorkText
    Dim As String PartText
    Dim As Integer AlwaysDynamic

    WorkText = Trim(CodeUpper)

    If StartsWithText(WorkText, "PRIVATE ") OrElse _
       StartsWithText(WorkText, "PUBLIC ") Then
        ParserParseArrayDeclaration(Trim(Mid(WorkText, InStr(WorkText, " ") + 1)), _
            LineNumber, ScopeText, Arrays(), ArrayCount, ArraysAreDynamic, _
            ArrayBase, ArrayBaseKnown, InConditional)
        Exit Sub
    End If

    AlwaysDynamic = 0
    If StartsWithText(WorkText, "DIM ") Then
        WorkText = Trim(Mid(WorkText, 5))
    ElseIf StartsWithText(WorkText, "STATIC ") Then
        WorkText = Trim(Mid(WorkText, 8))
        If StartsWithText(WorkText, "VAR ") Then Exit Sub
    ElseIf StartsWithText(WorkText, "REDIM ") Then
        WorkText = Trim(Mid(WorkText, 7))
        AlwaysDynamic = -1
    ElseIf StartsWithText(WorkText, "COMMON ") Then
        WorkText = Trim(Mid(WorkText, 8))
        AlwaysDynamic = -1
    ElseIf StartsWithText(WorkText, "EXTERN ") Then
        WorkText = Trim(Mid(WorkText, 8))
        AlwaysDynamic = -1
    Else
        Exit Sub
    End If

    ' Each declaration part is independent. A scalar with a function-pointer
    ' type is excluded because its parenthesis does not follow its name.
    WorkText = ParserTakeTopLevelStatement(WorkText)
    Do While Len(Trim(WorkText)) <> 0
        PartText = Trim(ParserTakeTopLevelPart(WorkText))
        If Len(PartText) = 0 Then Continue Do

        ParserRecordArrayDeclarator PartText, LineNumber, ScopeText, _
            Arrays(), ArrayCount, ArraysAreDynamic, ArrayBase, _
            ArrayBaseKnown, InConditional, AlwaysDynamic
    Loop
End Sub

Sub ParserRecordUnknownArray(ByRef NameText As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer)

    Dim As ParserArrayDecl ArrayInfo
    Dim As Integer I

    If Len(NameText) = 0 Then Exit Sub

    ArrayInfo.Name = UCase(NameText)
    ArrayInfo.Scope = ScopeText
    ArrayInfo.LineNumber = LineNumber
    ArrayInfo.DimensionCount = 0
    ArrayInfo.HasKnownBounds = 0

    For I = 0 To 7
        ArrayInfo.LowBounds(I) = 0
        ArrayInfo.HighBounds(I) = 0
    Next I

    ParserAddArray Arrays(), ArrayCount, ArrayInfo
End Sub

Sub ParserParseArrayParameters(ByRef CodeUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer)

    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer ArrayOpenPos
    Dim As Integer ArrayClosePos
    Dim As String ParamsText
    Dim As String PartText
    Dim As String BoundsText
    Dim As String NameText

    OpenPos = InStr(CodeUpper, "(")
    ClosePos = ParserFindMatchingParen(CodeUpper, OpenPos)
    If OpenPos = 0 OrElse ClosePos = 0 Then Exit Sub

    ParamsText = Mid(CodeUpper, OpenPos + 1, ClosePos - OpenPos - 1)

    Do While Len(Trim(ParamsText)) <> 0
        PartText = Trim(ParserTakeTopLevelPart(ParamsText))
        If Len(PartText) = 0 Then Continue Do

        ArrayOpenPos = InStr(PartText, "(")
        If ArrayOpenPos = 0 Then Continue Do

        NameText = ParserArrayNameBeforeParen(PartText, ArrayOpenPos)
        If Len(NameText) = 0 Then Continue Do

        ArrayClosePos = ParserFindMatchingParen(PartText, ArrayOpenPos)
        If ArrayClosePos = 0 Then Continue Do

        BoundsText = UCase(Trim(Mid(PartText, ArrayOpenPos + 1, _
            ArrayClosePos - ArrayOpenPos - 1)))
        If Len(BoundsText) <> 0 AndAlso _
           BoundsText <> "ANY" AndAlso _
           StartsWithText(BoundsText, "ANY,") = 0 Then
            Continue Do
        End If

        ParserRecordUnknownArray NameText, LineNumber, ScopeText, _
            Arrays(), ArrayCount
    Loop
End Sub

Sub ParserInvalidateErasedArrays(ByRef CodeUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer)

    Dim As String WorkText
    Dim As String PartText
    Dim As String NameText
    Dim As Integer I
    Dim As Integer ArrayIndex

    If StartsWithText(CodeUpper, "ERASE ") = 0 Then Exit Sub

    WorkText = Trim(Mid(CodeUpper, 7))
    WorkText = ParserTakeTopLevelStatement(WorkText)

    Do While Len(Trim(WorkText)) <> 0
        PartText = Trim(ParserTakeTopLevelPart(WorkText))
        If Len(PartText) = 0 Then Continue Do

        If InStr(PartText, ".") <> 0 OrElse _
           InStr(PartText, "->") <> 0 OrElse _
           InStr(PartText, "(") <> 0 Then
            Continue Do
        End If

        NameText = ProjectIndexFirstIdentifier(PartText)

        ArrayIndex = -1
        If Len(ScopeText) <> 0 Then
            For I = ArrayCount - 1 To 0 Step -1
                If UCase(Arrays(I).Name) = UCase(NameText) AndAlso _
                   UCase(Arrays(I).Scope) = UCase(ScopeText) Then
                    ArrayIndex = I
                    Exit For
                End If
            Next I
        End If

        If ArrayIndex < 0 Then
            For I = ArrayCount - 1 To 0 Step -1
                If UCase(Arrays(I).Name) = UCase(NameText) AndAlso _
                   Len(Arrays(I).Scope) = 0 Then
                    ArrayIndex = I
                    Exit For
                End If
            Next I
        End If

        ' Erase clears fixed-array contents but leaves their bounds intact.
        ' Dynamic arrays lose their current bounds and must stay unknown.
        If ArrayIndex >= 0 AndAlso _
           Arrays(ArrayIndex).HasKnownBounds <> 0 Then
            Continue Do
        End If

        ParserRecordUnknownArray NameText, LineNumber, ScopeText, _
            Arrays(), ArrayCount
    Loop
End Sub

Sub ParserParseParameters(ByRef FilePath As String, ByRef CodeUpper As String, _
    ByVal LineNumber As Integer, ByRef ScopeText As String, _
    Symbols() As ParserSymbol, ByRef SymbolCount As Integer)

    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As String ParamsText
    Dim As String PartText
    Dim As Integer CommaPos
    ReDim ParamTokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As String ParamName
    Dim As Integer IsPointer

    OpenPos = InStr(CodeUpper, "(")
    ClosePos = ParserFindMatchingParen(CodeUpper, OpenPos)
    If OpenPos = 0 Or ClosePos = 0 Then Exit Sub

    ParamsText = Mid(CodeUpper, OpenPos + 1, ClosePos - OpenPos - 1)

    Do While Len(Trim(ParamsText)) <> 0
        CommaPos = InStr(ParamsText, ",")
        If CommaPos = 0 Then
            PartText = Trim(ParamsText)
            ParamsText = ""
        Else
            PartText = Trim(Left(ParamsText, CommaPos - 1))
            ParamsText = Mid(ParamsText, CommaPos + 1)
        End If

        ParserCollectTokens PartText, ParamTokens(), TokenCount
        ParamName = ""
        IsPointer = 0

        For I = 0 To TokenCount - 1
            If ParamTokens(I) = "AS" Then Exit For
            If ParserIsKeyword(ParamTokens(I)) = 0 And ParserIsBuiltin(ParamTokens(I)) = 0 Then
                ParamName = ParamTokens(I)
            End If
        Next I

        If InStr(PartText, " PTR") <> 0 Or InStr(PartText, "ANY PTR") <> 0 Then
            IsPointer = -1
        End If

        ParserAddSymbol Symbols(), SymbolCount, FilePath, ParamName, ScopeText, _
            LineNumber, IsPointer, -1, 0, 0
    Loop
End Sub

' -------------------------------------------------------------------------
' Resource and ABI checks
' -------------------------------------------------------------------------

Sub ParserAddExternalDecl(Decls() As ParserExternalDecl, _
    ByRef DeclCount As Integer, ByRef NameText As String, _
    ByVal LineNumber As Integer, ByRef CallingConvention As String)

    If Len(NameText) = 0 Then Exit Sub

    If DeclCount > UBound(Decls) Then
        ReDim Preserve Decls(0 To (UBound(Decls) * 2) + 16) As ParserExternalDecl
    End If

    Decls(DeclCount).Name = NameText
    Decls(DeclCount).LineNumber = LineNumber
    Decls(DeclCount).CallingConvention = CallingConvention
    DeclCount += 1
End Sub

Function ParserCallingConvention(ByRef CodeUpper As String) As String
    If InStr(CodeUpper, " CDECL ") <> 0 Then Return "CDECL"
    If InStr(CodeUpper, " STDCALL ") <> 0 Then Return "STDCALL"
    Return "DEFAULT"
End Function







Function ParserSourceLineIsAscii(ByRef LineText As String) As Integer
    Dim As Integer Cursor

    For Cursor = 1 To Len(LineText)
        If Asc(Mid(LineText, Cursor, 1)) > 127 Then Return 0
    Next Cursor

    Return -1
End Function


Sub ParserReportUnusedPrivateFields(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef LineText As String)

    Dim As LongInt BindingCursor
    Dim As LongInt BindingSymbolId
    Dim As LongInt BindingStartColumn
    Dim As LongInt BindingEndColumn
    Dim As LongInt SymbolClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As String FieldName
    Dim As String FindingMessage

    If SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-DATA-007", "data-flow") = 0 OrElse _
       ParserSourceLineIsAscii(LineText) = 0 Then
        Exit Sub
    End If

    BindingCursor = 0
    Do
        BindingSymbolId = _
            FblintSemanticNextUnreferencedBindingDeclarationOnLine( _
                FilePath, LineNumber, BindingCursor, _
                BindingStartColumn, BindingEndColumn)
        If BindingSymbolId = 0 Then Exit Do

        If FblintSemanticSymbolCompilerAttributesForId( _
           BindingSymbolId, SymbolClassId, SymbolAttributes, _
           ProcedureAttributes, DataTypeId, SubTypeId) = 0 OrElse _
           SymbolClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           (SymbolAttributes And _
               FBLINT_SEMANTIC_SYMBOL_ATTRIB_VIS_PRIVATE) = 0 Then
            Continue Do
        End If

        If BindingStartColumn < 0 OrElse _
           BindingEndColumn <= BindingStartColumn OrElse _
           BindingEndColumn > Len(LineText) OrElse _
           BindingStartColumn > 2147483646 Then
            Continue Do
        End If

        FieldName = Mid(LineText, BindingStartColumn + 1, _
            BindingEndColumn - BindingStartColumn)
        If Len(FieldName) = 0 OrElse _
           ParserIsIdentStart(Left(FieldName, 1)) = 0 Then
            Continue Do
        End If

        FindingMessage = "Private TYPE field '" + FieldName + _
            "' has no compiler-resolved references in this translation unit; " + _
            "verify external or layout uses before removing it."
        AddFinding FilePath, LineNumber, BindingStartColumn + 1, _
            "FBL-DATA-007", SEVERITY_WARNING, "data-flow", _
            FindingMessage
    Loop
End Sub



Sub ParserFinishScope(ByRef FilePath As String, _
    ByRef ScopeText As String, Symbols() As ParserSymbol, _
    ByVal SymbolCount As Integer, _
    ByRef LockDepth As Integer, _
    ByVal LockLine As Integer)


    LockDepth = 0
End Sub

Sub ParserPruneFinishedScope( _
    ByRef ScopeText As String, _
    Symbols() As ParserSymbol, ByRef SymbolCount As Integer, _
    Arrays() As ParserArrayDecl, ByRef ArrayCount As Integer)

    Dim As Integer I
    Dim As Integer OutIndex

    If Len(ScopeText) = 0 Then Exit Sub

    /'
        Parser lifetime model

        The parser tracks locals so it can report read-before-write,
        assigned-but-unread, use-after-free, array-bound, and resource leaks
        inside one routine.  Once ParserFinishScope has emitted those
        diagnostics, non-shared locals from that routine are dead parser state.

        Keeping all finished locals made large single-file programs pay for
        every old routine on every later token lookup.  Pruning here preserves
        global and shared symbols while keeping parser-backed checks roughly
        proportional to the active routine instead of the whole file history.
    '/

    OutIndex = 0
    For I = 0 To SymbolCount - 1
        If Symbols(I).Scope <> ScopeText Or Symbols(I).IsGlobal <> 0 Then
            If OutIndex <> I Then Symbols(OutIndex) = Symbols(I)
            OutIndex += 1
        End If
    Next I
    SymbolCount = OutIndex

    OutIndex = 0
    For I = 0 To ArrayCount - 1
        If Arrays(I).Scope <> ScopeText Then
            If OutIndex <> I Then Arrays(OutIndex) = Arrays(I)
            OutIndex += 1
        End If
    Next I
    ArrayCount = OutIndex

End Sub

' -------------------------------------------------------------------------
' Parser-backed scan
' -------------------------------------------------------------------------

Sub RunParserBackedChecks(ByRef FilePath As String)
    Dim As String ExtLower
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As String LineText
    Dim As String CodeUpper
    Dim As String CurrentScope
    Dim As String RoutineName
    Dim As String DefinitionCallingConvention
    ReDim Tokens(0 To 0) As String
    Dim As Integer TokenCount
    Dim As Integer I
    Dim As Integer J
    Dim As Integer SymbolIndex
    Dim As Integer EqualPos
    Dim As String LeftText
    Dim As String RightText
    Dim As Integer ScopeLockDepth
    Dim As Integer ScopeLockLine
    Dim As Integer FileUsesIncludes
    Dim As String SignatureUpper
    Dim As Integer SignatureStartLine
    Dim As Integer InEnum
    Dim As String PendingCodeUpper
    Dim As Integer PendingContinuation
    Dim As Integer InPreprocessorContinuation
    Dim As Integer InBlockComment
    Dim As Integer InMacroDefinition
    Dim As Integer InTypeBlock
    Dim As Integer InAsmBlock
    Dim As String RawTrim
    Dim As String ScanWork
    Dim As String StatementText
    Dim As String ReadCode
    Dim As String RoutineKind
    Dim As String RawUpper
    Dim As Integer ParserArraysAreDynamic
    Dim As Integer ParserArrayBase
    Dim As Integer ParserArrayBaseKnown
    Dim As Integer ParserPreprocessorDepth
    Dim As Integer LeftIsIndirectWrite
    Dim As Integer LeftIsIndexedWrite
    Dim As Integer LeftReadsExistingValue
    Dim As Integer LeftWritesLocalAggregate

    ReDim Symbols(0 To PARSER_INITIAL_SYMBOL_CAPACITY - 1) As ParserSymbol
    Dim As Integer SymbolCount
    ReDim Decls(0 To PARSER_INITIAL_DECL_CAPACITY - 1) As ParserExternalDecl
    Dim As Integer DeclCount
    ReDim DefNames(0 To PARSER_INITIAL_DECL_CAPACITY - 1) As String
    ReDim DefConventions(0 To PARSER_INITIAL_DECL_CAPACITY - 1) As String
    ReDim DefLines(0 To PARSER_INITIAL_DECL_CAPACITY - 1) As Integer
    Dim As Integer DefCount
    ReDim Arrays(0 To PARSER_INITIAL_DECL_CAPACITY - 1) As ParserArrayDecl
    Dim As Integer ArrayCount

    ExtLower = FileExtensionLower(FilePath)
    If ExtLower <> ".bas" And ExtLower <> ".bi" Then Exit Sub

    FblintAnalyzeSemantics FilePath, 0

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    LineNumber = 0
    CurrentScope = ""
    RoutineName = ""
    ScopeLockDepth = 0
    ScopeLockLine = 0
    FileUsesIncludes = 0
    ParserArraysAreDynamic = 0
    ParserArrayBase = 0
    ParserArrayBaseKnown = -1
    ParserPreprocessorDepth = 0

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1
        If TraceEnabled() <> 0 AndAlso (LineNumber Mod TRACE_PROGRESS_INTERVAL) = 0 Then
            TraceLog "parser line" + Str(LineNumber) + ": " + FilePath
        End If
        RawTrim = TrimCodeWhitespace(LineText)

        If InBlockComment <> 0 Then
            If InStr(RawTrim, "'/") <> 0 Then InBlockComment = 0
            Continue Do
        End If

        If Left(RawTrim, 2) = "/'" Then
            If InStr(3, RawTrim, "'/") = 0 Then InBlockComment = -1
            Continue Do
        End If

        RawUpper = UCase(Trim(RawTrim))
        If RawUpper = "'" + "$DYNAMIC" OrElse _
           RawUpper = "REM $DYNAMIC" Then
            ParserArraysAreDynamic = -1
            If ParserPreprocessorDepth <> 0 Then
                ParserArrayBaseKnown = 0
            End If
        ElseIf RawUpper = "'" + "$STATIC" OrElse _
               RawUpper = "REM $STATIC" Then
            If ParserPreprocessorDepth = 0 Then
                ParserArraysAreDynamic = 0
            Else
                ParserArraysAreDynamic = -1
            End If
        End If

        /'
            REM is the older BASIC comment statement. It consumes the rest
            of the physical line, so skip it before token collection while
            still processing the array-allocation metacommands above.
        '/
        If ParserLineIsRemComment(RawTrim) Then Continue Do

        CodeUpper = TrimUpperCode(LineText)


        Select Case CodeUpper
        Case "OPTION DYNAMIC"
            ParserArraysAreDynamic = -1
        Case "OPTION STATIC"
            If ParserPreprocessorDepth = 0 Then
                ParserArraysAreDynamic = 0
            Else
                ParserArraysAreDynamic = -1
            End If
        Case "OPTION BASE 0"
            If ParserPreprocessorDepth = 0 Then
                ParserArrayBase = 0
                ParserArrayBaseKnown = -1
            Else
                ParserArrayBaseKnown = 0
            End If
        Case "OPTION BASE 1"
            If ParserPreprocessorDepth = 0 Then
                ParserArrayBase = 1
                ParserArrayBaseKnown = -1
            Else
                ParserArrayBaseKnown = 0
            End If
        End Select

        If Len(CodeUpper) = 0 Then Continue Do

        If InAsmBlock <> 0 Then
            If StartsWithText(CodeUpper, "END ASM") Then InAsmBlock = 0
            Continue Do
        End If

        If CodeUpper = "ASM" Or StartsWithText(CodeUpper, "ASM ") Then
            InAsmBlock = -1
            Continue Do
        End If

        If InPreprocessorContinuation <> 0 Then
            If ParserLineContinues(CodeUpper) Then
                InPreprocessorContinuation = -1
            Else
                InPreprocessorContinuation = 0
            End If

            Continue Do
        End If

        If InMacroDefinition <> 0 Then
            If StartsWithText(CodeUpper, "#ENDMACRO") Then InMacroDefinition = 0
            Continue Do
        End If

        If ParserIsPreprocessorLine(CodeUpper) Then
            If StartsWithText(CodeUpper, "#INCLUDE") Then FileUsesIncludes = -1
            If StartsWithText(CodeUpper, "#MACRO ") Then InMacroDefinition = -1
            If StartsWithText(CodeUpper, "#IF ") OrElse _
               StartsWithText(CodeUpper, "#IFDEF ") OrElse _
               StartsWithText(CodeUpper, "#IFNDEF ") Then
                ParserPreprocessorDepth += 1
            ElseIf StartsWithText(CodeUpper, "#ENDIF") AndAlso _
                   ParserPreprocessorDepth > 0 Then
                ParserPreprocessorDepth -= 1
            End If
            If ParserLineContinues(CodeUpper) Then InPreprocessorContinuation = -1
            PendingContinuation = 0
            PendingCodeUpper = ""
            Continue Do
        End If

        If StartsWithText(CodeUpper, "DEFINED(") Or _
           StartsWithText(CodeUpper, "AND DEFINED(") Or _
           StartsWithText(CodeUpper, "OR DEFINED(") Then
            Continue Do
        End If

        If PendingContinuation <> 0 Then
            ' A pending statement contains only its continued source lines. FB-LINTER: DISABLE-NEXT-LINE FBL503
            PendingCodeUpper += " " + ParserRemoveContinuationMarker(CodeUpper)

            If ParserLineContinues(CodeUpper) Then
                Continue Do
            End If

            CodeUpper = Trim(PendingCodeUpper)
            PendingCodeUpper = ""
            PendingContinuation = 0
        ElseIf ParserLineContinues(CodeUpper) Then
            PendingCodeUpper = ParserRemoveContinuationMarker(CodeUpper)
            PendingContinuation = -1
            Continue Do
        End If

        ParserCollectTokens CodeUpper, Tokens(), TokenCount
        If TokenCount > 0 Then

            If InStr(CodeUpper, Tokens(0) + "(") <> 0 And _
               ProjectIndexFind(Tokens(0), "MACRO") >= 0 Then
                If Tokens(0) <> "FBRESTARTABLESTATICVARIABLE" Then
                    If Len(CurrentScope) <> 0 Then
                        For I = 1 To TokenCount - 1
                            If ParserIsKeyword(Tokens(I)) = 0 And _
                               ParserIsBuiltin(Tokens(I)) = 0 Then
                                If ParserIsMemberToken(CodeUpper, Tokens(I)) = 0 Then
                                    SymbolIndex = ParserFindSymbol(Symbols(), _
                                        SymbolCount, Tokens(I), CurrentScope, -1)
                                    If SymbolIndex >= 0 Then
                                        Symbols(SymbolIndex).ReadSeen = -1
                                    End If
                                End If
                            End If
                        Next I

                        ParserMarkByRefCallOutputs CodeUpper, Symbols(), _
                            SymbolCount, CurrentScope
                        ParserMarkMacroSideEffectOutputs Tokens(0), Symbols(), _
                            SymbolCount, CurrentScope
                    End If
                    Continue Do
                End If
            End If
        End If

        If TokenCount > 0 Then
            If Tokens(0) = "TYPE" Or Tokens(0) = "UNION" Then
                InTypeBlock = -1
                Continue Do
            End If

            If TokenCount > 1 Then
                If Tokens(0) = "END" And _
                   (Tokens(1) = "TYPE" Or Tokens(1) = "UNION") Then
                    InTypeBlock = 0
                    Continue Do
                End If
            End If
        End If

        If InTypeBlock <> 0 Then
            If ExtLower = ".bas" Then
                ParserReportUnusedPrivateFields FilePath, LineNumber, _
                    LineText
            End If
            Continue Do
        End If

        ScanWork = ParserStripRoutineStartModifiers(CodeUpper)
        If StartsWithText(ScanWork, "ENUM ") Or ScanWork = "ENUM" Then
            InEnum = -1
            Continue Do
        ElseIf StartsWithText(CodeUpper, "END ENUM") Then
            InEnum = 0
            Continue Do
        End If

        If InEnum <> 0 Then Continue Do

        If StartsWithText(CodeUpper, "DECLARE FUNCTION ") Or _
           StartsWithText(CodeUpper, "DECLARE SUB ") Then
            SignatureUpper = CodeUpper
            SignatureStartLine = LineNumber

            Do While ParserLineContinues(SignatureUpper) And _
                SourceReaderEof(Reader) = 0
                SignatureUpper = ParserRemoveContinuationMarker(SignatureUpper)
                SourceReaderLineInput Reader, LineText
                LineNumber += 1
                CodeUpper = TrimUpperCode(LineText)
                ' A declaration signature contains only its continued source lines. FB-LINTER: DISABLE-NEXT-LINE FBL503
                SignatureUpper += " " + CodeUpper
            Loop

            RoutineName = ParserExtractNameAfter(SignatureUpper, "FUNCTION ")
            If Len(RoutineName) = 0 Then
                RoutineName = ParserExtractNameAfter(SignatureUpper, "SUB ")
            End If

            DefinitionCallingConvention = ParserCallingConvention(SignatureUpper)
            ParserAddExternalDecl Decls(), DeclCount, RoutineName, _
                SignatureStartLine, DefinitionCallingConvention
        ElseIf Len(ParserRoutineStartKind(CodeUpper)) <> 0 Then
            SignatureUpper = CodeUpper
            SignatureStartLine = LineNumber

            Do While ParserLineContinues(SignatureUpper) And _
                SourceReaderEof(Reader) = 0
                SignatureUpper = ParserRemoveContinuationMarker(SignatureUpper)
                SourceReaderLineInput Reader, LineText
                LineNumber += 1
                CodeUpper = TrimUpperCode(LineText)
                ' A declaration signature contains only its continued source lines. FB-LINTER: DISABLE-NEXT-LINE FBL503
                SignatureUpper += " " + CodeUpper
            Loop

            If Len(CurrentScope) <> 0 Then
                ParserFinishScope FilePath, CurrentScope, _
                    Symbols(), SymbolCount, _
                    ScopeLockDepth, ScopeLockLine
                ParserPruneFinishedScope CurrentScope, Symbols(), SymbolCount, _
                    Arrays(), ArrayCount
            End If

            RoutineKind = ParserRoutineStartKind(SignatureUpper)
            RoutineName = ParserRoutineStartName(SignatureUpper, RoutineKind)

            CurrentScope = RoutineName
            DefinitionCallingConvention = ParserCallingConvention(SignatureUpper)

            If DefCount > UBound(DefNames) Then
                ReDim Preserve DefNames(0 To (UBound(DefNames) * 2) + 16) As String
                ReDim Preserve DefConventions(0 To UBound(DefNames)) As String
                ReDim Preserve DefLines(0 To UBound(DefNames)) As Integer
            End If

            DefNames(DefCount) = RoutineName
            DefConventions(DefCount) = DefinitionCallingConvention
            DefLines(DefCount) = SignatureStartLine
            DefCount += 1

            ParserParseParameters FilePath, SignatureUpper, SignatureStartLine, _
                CurrentScope, Symbols(), SymbolCount
            ParserParseArrayParameters SignatureUpper, SignatureStartLine, _
                CurrentScope, Arrays(), ArrayCount

            If ParserRoutineLineEnds(SignatureUpper, RoutineKind) Then
                ParserFinishScope FilePath, CurrentScope, _
                    Symbols(), SymbolCount, _
                    ScopeLockDepth, ScopeLockLine
                ParserPruneFinishedScope CurrentScope, Symbols(), SymbolCount, _
                    Arrays(), ArrayCount
                CurrentScope = ""
                RoutineName = ""
            End If
        ElseIf StartsWithText(CodeUpper, "END FUNCTION") Or _
              StartsWithText(CodeUpper, "END SUB") Or _
              StartsWithText(CodeUpper, "END PROPERTY") Or _
              StartsWithText(CodeUpper, "END CONSTRUCTOR") Or _
              StartsWithText(CodeUpper, "END DESTRUCTOR") Or _
              StartsWithText(CodeUpper, "END OPERATOR") Then
            ParserFinishScope FilePath, CurrentScope, _
                Symbols(), SymbolCount, _
                ScopeLockDepth, ScopeLockLine
            ParserPruneFinishedScope CurrentScope, Symbols(), SymbolCount, _
                Arrays(), ArrayCount
            CurrentScope = ""
            RoutineName = ""
        Else
            If Len(CurrentScope) = 0 AndAlso ExtLower = ".bas" Then
                ParserReportUnusedPrivateFields FilePath, LineNumber, _
                    LineText
            End If

            ParserParseDeclaration FilePath, CodeUpper, LineNumber, CurrentScope, _
                Symbols(), SymbolCount
            ParserParseArrayDeclaration CodeUpper, LineNumber, CurrentScope, _
                Arrays(), ArrayCount, ParserArraysAreDynamic, _
                ParserArrayBase, ParserArrayBaseKnown, _
                ParserPreprocessorDepth
            ParserInvalidateErasedArrays CodeUpper, LineNumber, CurrentScope, _
                Arrays(), ArrayCount

            If Len(CurrentScope) = 0 Then
                Continue Do
            End If


            If StartsWithText(CodeUpper, "ELSE") Then
                For I = 0 To SymbolCount - 1
                    If Symbols(I).Scope = CurrentScope Then
                    End If
                Next I
            End If

            If StartsWithText(CodeUpper, "DIM ") Or _
               StartsWithText(CodeUpper, "STATIC ") Or _
               StartsWithText(CodeUpper, "COMMON SHARED ") Or _
               StartsWithText(CodeUpper, "VAR ") Or _
               StartsWithText(CodeUpper, "STATIC VAR ") Or _
               StartsWithText(CodeUpper, "FOR ") Then
                ParserMarkByRefCallOutputs CodeUpper, Symbols(), SymbolCount, _
                    CurrentScope
                ParserMarkDeclarationInitializerReads FilePath, CodeUpper, _
                    LineNumber, CurrentScope, Symbols(), SymbolCount
                ParserMarkIoStatementOutputs CodeUpper, Symbols(), SymbolCount, _
                    CurrentScope
                Continue Do
            End If

            ' Compiler-selected screen operations own scoped lock balance.

            If StartsWithText(CodeUpper, "WITH ") Then
                StatementText = ProjectIndexFirstIdentifier(Mid(CodeUpper, 6))
                SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, _
                    StatementText, CurrentScope, -1)

                If SymbolIndex >= 0 Then
                    Symbols(SymbolIndex).Assigned = -1
                    Symbols(SymbolIndex).ReadSeen = -1
                End If
            End If

            ReadCode = ""
            ScanWork = CodeUpper

            Do While Len(Trim(ScanWork)) <> 0
                StatementText = ParserTakeTopLevelStatement(ScanWork)
                If Len(StatementText) = 0 Then Continue Do
                If StatementText = "NEXT" OrElse _
                   StartsWithText(StatementText, "NEXT ") Then
                    Continue Do
                End If

                EqualPos = ParserFindTopLevelAssignmentEqual(StatementText)

                If EqualPos <> 0 And _
                   ParserStatementMayContainComparisonEquals(StatementText) = 0 Then
                    LeftText = Trim(Left(StatementText, EqualPos - 1))
                    RightText = Mid(StatementText, EqualPos + 1)

                    If ParserIsStatementBuiltinLValue(LeftText) <> 0 Then
                        ParserMarkExpressionReads FilePath, LeftText, _
                            LineNumber, CurrentScope, Symbols(), SymbolCount
                        ' The clause reader is bounded by one continued statement. FB-LINTER: DISABLE-NEXT-LINE FBL503
                        ReadCode += " " + RightText
                        Continue Do
                    End If

                    LeftIsIndirectWrite = 0
                    LeftIsIndexedWrite = 0
                    LeftReadsExistingValue = 0
                    LeftWritesLocalAggregate = 0

                    If Left(Trim(LeftText), 1) = "*" Or _
                       InStr(LeftText, "->") <> 0 Or _
                       InStr(LeftText, ".") <> 0 Or _
                       InStr(LeftText, "(") <> 0 Or _
                       InStr(LeftText, "[") <> 0 Then
                        LeftIsIndirectWrite = -1
                    End If
                    If InStr(LeftText, ".") <> 0 And _
                       InStr(LeftText, "->") = 0 Then
                        LeftWritesLocalAggregate = -1
                    End If
                    If InStr(LeftText, "(") <> 0 And _
                       InStr(LeftText, "->") = 0 And _
                       InStr(LeftText, ".") = 0 Then
                        LeftIsIndexedWrite = -1
                    End If
                    If InStr(LeftText, "[") <> 0 And _
                       InStr(LeftText, "->") = 0 And _
                       InStr(LeftText, ".") = 0 Then
                        LeftIsIndexedWrite = -1
                    End If

                    If Right(Trim(LeftText), 1) = "+" Or _
                       Right(Trim(LeftText), 1) = "-" Or _
                       Right(Trim(LeftText), 1) = "*" Or _
                       Right(Trim(LeftText), 1) = "/" Or _
                       Right(Trim(LeftText), 1) = "\" Or _
                       Right(Trim(LeftText), 1) = "^" Or _
                       Right(Trim(LeftText), 1) = "&" Then
                        LeftReadsExistingValue = -1
                    End If

                    ParserCollectTokens LeftText, Tokens(), TokenCount
                    If TokenCount > 0 Then
                        If LeftIsIndirectWrite <> 0 Then
                            For I = 0 To TokenCount - 1
                                SymbolIndex = ParserFindSymbol(Symbols(), _
                                    SymbolCount, Tokens(I), CurrentScope, -1)

                                If SymbolIndex >= 0 Then
                                    Symbols(SymbolIndex).ReadSeen = -1
                                    If LeftWritesLocalAggregate <> 0 Then
                                        Symbols(SymbolIndex).Assigned = -1
                                    End If
                                End If
                            Next I
                        End If

                        SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, _
                            Tokens(0), CurrentScope, -1)
                        If SymbolIndex >= 0 Then
                            If Symbols(SymbolIndex).IsParameter <> 0 Then
                                Symbols(SymbolIndex).WrittenSeen = -1
                            End If

                            If LeftIsIndexedWrite <> 0 Then
                                Symbols(SymbolIndex).Assigned = -1
                                Symbols(SymbolIndex).ReadSeen = -1
                            ElseIf LeftIsIndirectWrite <> 0 Then
                                Symbols(SymbolIndex).ReadSeen = -1
                                If LeftWritesLocalAggregate <> 0 Then
                                    Symbols(SymbolIndex).Assigned = -1
                                End If
                            Else
                                Symbols(SymbolIndex).Assigned = -1
                                If LeftReadsExistingValue <> 0 Then
                                    Symbols(SymbolIndex).ReadSeen = -1
                                End If
                            End If
                        End If

                    End If

                    ReadCode += " " + RightText
                Else
                    ReadCode += " " + StatementText
                End If
            Loop

            ParserCollectTokens ReadCode, Tokens(), TokenCount

            ParserMarkByRefCallOutputs CodeUpper, Symbols(), SymbolCount, _
                CurrentScope
            ParserMarkIoStatementOutputs CodeUpper, Symbols(), SymbolCount, _
                CurrentScope

            For I = 0 To TokenCount - 1
                If ParserIsMemberToken(CodeUpper, Tokens(I)) Then
                    Continue For
                End If

                SymbolIndex = ParserFindSymbol(Symbols(), SymbolCount, _
                    Tokens(I), CurrentScope, -1)

                If SymbolIndex >= 0 Then
                    If ParserSymbolHasValueRead(ReadCode, _
                       Symbols(SymbolIndex).Name) = 0 Then
                        Symbols(SymbolIndex).ReadSeen = -1
                        Continue For
                    End If

                    Symbols(SymbolIndex).ReadSeen = -1




                End If
            Next I

            For I = 0 To SymbolCount - 1
                If Symbols(I).Scope = CurrentScope Then
                    If ParserLineUsesSymbolAsValue(CodeUpper, Symbols(I).Name) Then
                        Symbols(I).ReadSeen = -1
                    End If
                End If
            Next I

            ' Compiler-owned lifetime rules own released-pointer uses and local returns.
        End If
    Loop

    SourceReaderClose Reader

    If Len(CurrentScope) <> 0 Then
        ParserFinishScope FilePath, CurrentScope, _
            Symbols(), SymbolCount, _
            ScopeLockDepth, ScopeLockLine
        ParserPruneFinishedScope CurrentScope, Symbols(), SymbolCount, _
            Arrays(), ArrayCount
    End If

End Sub
#EndIf

' end of fb_linter_parser_rules.bi
