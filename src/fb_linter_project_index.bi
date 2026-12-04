'
' Project: fb-linter
' -----------------
'

' File: fb_linter_project_index.bi
'
' Purpose:
'
'     Build a lightweight project symbol and type index before the per-file
'     parser-backed checks run.
'
' Responsibilities:
'
'     - scan FreeBASIC source files already collected by the command line
'     - record public-looking procedures, macros, constants, enums, types, and
'       shared globals
'     - give parser-backed rules enough project context to avoid obvious
'       false positives in include-heavy source trees
'
' This file intentionally does NOT contain:
'
'     - full FreeBASIC semantic analysis
'     - overload resolution
'     - code generation or compiler replacement logic
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_PROJECT_INDEX_BI
#Define FB_LINTER_PROJECT_INDEX_BI

Type ProjectIndexEntry
    Name As String
    Kind As String
    SourcePath As String
    LineNumber As Integer
    ParamModes As String
    SideEffectWrites As String
    RoutineHeaderCount As Integer
    RoutineDefinitionCount As Integer
    RoutineHasPersistentWrite As Integer
    HashNext As Integer
End Type

Const PROJECT_INDEX_FIND_CACHE_SIZE = 4096
Const PROJECT_INDEX_HASH_SIZE = 65521
Const PROJECT_INDEX_SCANNED_PATH_HASH_SIZE = 65521
Const PROJECT_INDEX_INCLUDE_CACHE_SIZE = 8192
Const PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY = 64
' Continued type headers are metadata, so 8 KiB is ample while keeping the scanner bounded.
Const PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES = 8192
' Static locals beyond this cap are left unindexed rather than risking unbounded growth.
Const PROJECT_INDEX_MAX_ROUTINE_STATIC_NAMES = 4096

ReDim Shared ProjectIndexEntries(0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As ProjectIndexEntry
Dim Shared As Integer ProjectIndexEntryCount
Dim Shared As Integer ProjectIndexReady

ReDim Shared ProjectIndexScannedPaths(0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As String
ReDim Shared ProjectIndexScannedPathHashNext( _
    0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As Integer
ReDim Shared ProjectIndexScannedPathHashHeads( _
    0 To PROJECT_INDEX_SCANNED_PATH_HASH_SIZE - 1) As Integer
Dim Shared As Integer ProjectIndexScannedPathCount

' Completed scans and active recursion are separate: a cycle exists only when
' an include points to a file that is currently on the depth-first stack.
ReDim Shared ProjectIndexActiveIncludePathKeys( _
    0 To PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY - 1) As String
' The cumulative count identifies cycles whose edges are all unconditional.
ReDim Shared ProjectIndexActiveIncludeConditionalCounts( _
    0 To PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY - 1) As Integer
Dim Shared As Integer ProjectIndexActiveIncludePathCount
Dim Shared As Integer ProjectIndexActiveIncludePathCapacity

ReDim Shared ProjectIndexFindCacheKeys(0 To PROJECT_INDEX_FIND_CACHE_SIZE - 1) _
    As String
Dim Shared ProjectIndexFindCacheValues(0 To PROJECT_INDEX_FIND_CACHE_SIZE - 1) _
    As Integer
ReDim Shared ProjectIndexHashHeads(0 To PROJECT_INDEX_HASH_SIZE - 1) As Integer
ReDim Shared ProjectIndexIncludeCacheKeys( _
    0 To PROJECT_INDEX_INCLUDE_CACHE_SIZE - 1) As String
ReDim Shared ProjectIndexIncludeCacheValues( _
    0 To PROJECT_INDEX_INCLUDE_CACHE_SIZE - 1) As String

Declare Sub ProjectIndexScanFileRecursive(ByRef FilePath As String, _
    ByVal IncludeDepth As Integer, ByVal IncomingConditionalEdge As Integer)
Declare Sub ProjectIndexScanResolvedInclude(ByRef CurrentFile As String, _
    ByRef IncludePath As String, ByVal IncludeDepth As Integer, _
    ByVal LineNumber As Integer, ByVal IsConditionalEdge As Integer, _
    ByVal IsDirectLiteral As Integer)
Declare Sub ProjectIndexAdd(ByRef NameText As String, ByRef KindText As String, _
    ByRef SourcePath As String, ByVal LineNumber As Integer)

' -------------------------------------------------------------------------
' Lexical helpers
' -------------------------------------------------------------------------

Function ProjectIndexIsIdentStart(ByRef Ch As String) As Integer
    If (Ch >= "A") And (Ch <= "Z") Then Return -1
    If (Ch >= "a") And (Ch <= "z") Then Return -1
    If Ch = "_" Then Return -1

    Return 0
End Function

Function ProjectIndexIsIdentChar(ByRef Ch As String) As Integer
    If ProjectIndexIsIdentStart(Ch) Then Return -1
    If (Ch >= "0") And (Ch <= "9") Then Return -1

    Return 0
End Function

Function ProjectIndexDirectiveName(ByRef CodeUpper As String) As String
    Dim As Integer Position
    Dim As Integer StartPosition
    Dim As String Ch

    If Len(CodeUpper) = 0 OrElse Left(CodeUpper, 1) <> "#" Then Return ""

    Position = 2
    Do While Position <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Position += 1
    Loop

    StartPosition = Position
    Do While Position <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Position, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
        Position += 1
    Loop

    If Position = StartPosition Then Return ""
    Return Mid(CodeUpper, StartPosition, Position - StartPosition)
End Function

Function ProjectIndexDirectiveRemainder(ByRef CodeUpper As String) As String
    Dim As Integer Position
    Dim As String Ch

    If Len(CodeUpper) = 0 OrElse Left(CodeUpper, 1) <> "#" Then Return ""

    Position = 2
    Do While Position <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Position += 1
    Loop

    Do While Position <= Len(CodeUpper)
        Ch = Mid(CodeUpper, Position, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
        Position += 1
    Loop

    Return Trim(Mid(CodeUpper, Position))
End Function

Function ProjectIndexIncludeUsesDirectLiteral(ByRef LineText As String) As Integer
    Dim As String Work
    Dim As String Ch
    Dim As String Directive
    Dim As String TailText
    Dim As Integer Position
    Dim As Integer NameStart
    Dim As Integer QuoteEnd

    Work = LineText
    Position = 1
    Do While Position <= Len(Work)
        Ch = Mid(Work, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If Position > Len(Work) OrElse Mid(Work, Position, 1) <> "#" Then
        Return 0
    End If

    Position += 1
    Do While Position <= Len(Work)
        Ch = Mid(Work, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Position += 1
    Loop

    NameStart = Position
    Do While Position <= Len(Work)
        Ch = Mid(Work, Position, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
        Position += 1
    Loop

    Directive = UCase(Mid(Work, NameStart, Position - NameStart))
    If Directive <> "INCLUDE" Then Return 0

    Do While Position <= Len(Work)
        Ch = Mid(Work, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
        Position += 1
    Loop

    If UCase(Mid(Work, Position, 4)) = "ONCE" AndAlso _
       Position + 4 <= Len(Work) Then
        Ch = Mid(Work, Position + 4, 1)
        If Ch = " " OrElse Ch = Chr(9) Then
            Position += 4
            Do While Position <= Len(Work)
                Ch = Mid(Work, Position, 1)
                If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
                Position += 1
            Loop
        End If
    End If

    If Position > Len(Work) OrElse Mid(Work, Position, 1) <> Chr(34) Then
        Return 0
    End If

    QuoteEnd = InStr(Position + 1, Work, Chr(34))
    If QuoteEnd = 0 Then Return 0

    TailText = LTrim(Mid(Work, QuoteEnd + 1))
    If Len(TailText) = 0 Then Return -1
    If Left(TailText, 1) = "'" Then Return -1

    Return 0
End Function

Function ProjectIndexIsFreeBasicIncludeSource(ByRef FilePath As String) As Integer
    Select Case FileExtensionLower(FilePath)
        Case ".bas", ".bi"
            Return -1
    End Select

    Return 0
End Function

Function ProjectIndexFirstIdentifier(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As Integer StartPos
    Dim As String Ch

    I = 1

    Do While I <= Len(TextIn)
        Ch = Mid(TextIn, I, 1)
        If ProjectIndexIsIdentStart(Ch) Then Exit Do
        I += 1
    Loop

    If I > Len(TextIn) Then Return ""

    StartPos = I
    I += 1

    Do While I <= Len(TextIn)
        Ch = Mid(TextIn, I, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
        I += 1
    Loop

    Return UCase(Mid(TextIn, StartPos, I - StartPos))
End Function

Function ProjectIndexLastIdentifier(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As Integer EndPos
    Dim As String Ch

    I = Len(TextIn)

    Do While I > 0
        Ch = Mid(TextIn, I, 1)
        If ProjectIndexIsIdentChar(Ch) Then Exit Do
        I -= 1
    Loop

    If I <= 0 Then Return ""

    EndPos = I

    Do While I > 0
        Ch = Mid(TextIn, I, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
        I -= 1
    Loop

    Return UCase(Mid(TextIn, I + 1, EndPos - I))
End Function

Function ProjectIndexDeclaratorName(ByRef TextIn As String) As String
    Dim As String Work
    Dim As Integer ParenPos
    Dim As Integer AsPos

    Work = Trim(TextIn)
    ParenPos = InStr(Work, "(")

    If ParenPos <> 0 Then Work = Left(Work, ParenPos - 1)

    '
    ' FreeBASIC also accepts type-first ByRef declarations, for example:
    '
    '     Dim Shared ByRef As Integer value = *CPtr(Integer Ptr, 0)
    '
    ' The binding name follows the type in that form. Treat it separately
    ' before the normal name-first "name As type" split so project users of
    ' the shared reference resolve as a real declaration.
    '
    If StartsWithText(UCase(Work), "BYREF AS ") Then
        Work = Trim(Mid(Work, Len("BYREF AS ") + 1))
        Return ProjectIndexLastIdentifier(Work)
    End If

    AsPos = InStr(UCase(Work), " AS ")
    If AsPos <> 0 Then Work = Left(Work, AsPos - 1)

    If StartsWithText(UCase(Work), "AS ") Then
        Work = Trim(Mid(Work, 4))
    End If

    Return ProjectIndexLastIdentifier(Work)
End Function

Function ProjectIndexNameAfter(ByRef CodeUpper As String, _
    ByRef Marker As String) As String

    Dim As Integer MarkerPos

    MarkerPos = InStr(CodeUpper, Marker)
    If MarkerPos = 0 Then Return ""

    Return ProjectIndexFirstIdentifier(Mid(CodeUpper, MarkerPos + Len(Marker)))
End Function

Function ProjectIndexStripRoutineModifiers(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = Trim(CodeUpper)

    Do
        If StartsWithText(Work, "PRIVATE ") Then
            Work = Trim(Mid(Work, Len("PRIVATE ") + 1))
        ElseIf StartsWithText(Work, "PUBLIC ") Then
            Work = Trim(Mid(Work, Len("PUBLIC ") + 1))
        ElseIf StartsWithText(Work, "STATIC ") Then
            Work = Trim(Mid(Work, Len("STATIC ") + 1))
        ElseIf StartsWithText(Work, "EXTERN ") Then
            Work = Trim(Mid(Work, Len("EXTERN ") + 1))
        Else
            Exit Do
        End If
    Loop

    Return Work
End Function

Function ProjectIndexLineContinues(ByRef CodeUpper As String) As Integer
    Dim As String Work
    Dim As String PreviousChar

    Work = RTrim(CodeUpper)
    If Len(Work) = 0 Then Return 0

    If Right(Work, 1) = "_" And Len(Work) > 1 Then
        PreviousChar = Mid(Work, Len(Work) - 1, 1)

        If PreviousChar = " " Or PreviousChar = Chr(ASCII_HORIZONTAL_TAB) Then Return -1
    End If

    Return 0
End Function

Function ProjectIndexRemoveContinuation(ByRef CodeUpper As String) As String
    Dim As String Work

    Work = RTrim(CodeUpper)

    If Len(Work) <> 0 Then
        If Right(Work, 1) = "_" Then
            Work = RTrim(Left(Work, Len(Work) - 1))
        End If
    End If

    Return Work
End Function

Function ProjectIndexQuotedText(ByRef TextIn As String) As String
    Dim As Integer FirstQuote
    Dim As Integer SecondQuote

    FirstQuote = InStr(TextIn, Chr(ASCII_DOUBLE_QUOTE))
    If FirstQuote = 0 Then Return ""

    SecondQuote = InStr(FirstQuote + 1, TextIn, Chr(ASCII_DOUBLE_QUOTE))
    If SecondQuote = 0 Then Return ""

    Return Mid(TextIn, FirstQuote + 1, SecondQuote - FirstQuote - 1)
End Function

Function ProjectIndexNormalizePath(ByRef PathIn As String) As String
    Dim As String Work
    Dim As String PrefixText
    Dim As String SuffixText
    Dim As String ParentText
    Dim As Integer SegmentPos

    Work = ReplaceAll(PathIn, "/", "\")

    Do
        SegmentPos = InStr(Work, "\.\")
        If SegmentPos = 0 Then Exit Do

        Work = Left(Work, SegmentPos - 1) + Mid(Work, SegmentPos + 2)
    Loop

    Do
        SegmentPos = InStr(Work, "\..\")
        If SegmentPos = 0 Then Exit Do

        PrefixText = Left(Work, SegmentPos - 1)
        SuffixText = Mid(Work, SegmentPos + 4)
        ParentText = ParentDirectory(PrefixText)

        If Len(ParentText) = 0 Then Exit Do

        If Len(SuffixText) = 0 Then
            Work = ParentText
        Else
            Work = JoinPath(ParentText, SuffixText)
        End If
    Loop

    Return Work
End Function

Function ProjectIndexPathKey(ByRef PathIn As String) As String
    Return UCase(ProjectIndexNormalizePath(PathIn))
End Function

Function ProjectIndexActiveIncludePathIndex(ByRef FilePath As String) As Integer
    Dim As Integer I
    Dim As String SearchKey

    If ProjectIndexActiveIncludePathCount <= 0 Then Return -1

    SearchKey = ProjectIndexPathKey(FilePath)
    For I = ProjectIndexActiveIncludePathCount - 1 To 0 Step -1
        If ProjectIndexActiveIncludePathKeys(I) = SearchKey Then Return I
    Next I

    Return -1
End Function

Function ProjectIndexScannedPathHashSlot(ByRef PathKey As String) As Integer
    Dim As Integer I
    Dim As UInteger HashValue

    HashValue = 0

    For I = 1 To Len(PathKey)
        HashValue = ((HashValue * 131u) + CUInt(Asc(Mid(PathKey, I, 1)))) Mod _
                    CUInt(PROJECT_INDEX_SCANNED_PATH_HASH_SIZE)
    Next I

    Return CInt(HashValue)
End Function

Function ProjectIndexFileExists(ByRef FilePath As String) As Integer
    Dim As String ProbePath
    Dim As Integer AttributesEntry

    ProbePath = ProjectIndexNormalizePath(FilePath)
    AttributesEntry = fbGetAttr(ProbePath)
    If AttributesEntry = -1 Then Return 0
    If (AttributesEntry And fbDirectory) <> 0 Then Return 0

    Return -1
End Function

Function ProjectIndexIsAbsolutePath(ByRef FilePath As String) As Integer
    If Len(FilePath) >= 2 Then
        If Mid(FilePath, 2, 1) = ":" Then Return -1
    End If

    If Left(FilePath, 1) = "\" Or Left(FilePath, 1) = "/" Then Return -1

    Return 0
End Function

Function ProjectIndexPathIsSystemInclude(ByRef FilePath As String) As Integer
    Dim As String PathKey

    PathKey = ProjectIndexPathKey(FilePath)

#Ifdef __FB_WIN32__
    If StartsWithText(PathKey, "C:\FREEBASIC\INC\") Then Return -1
#Else
    If StartsWithText(PathKey, "/USR/INCLUDE/FREEBASIC/") Then Return -1
    If StartsWithText(PathKey, "/USR/LOCAL/INCLUDE/FREEBASIC/") Then Return -1
#Endif

    Return 0
End Function

Function ProjectIndexAlreadyScanned(ByRef FilePath As String) As Integer
    Dim As Integer I
    Dim As Integer HashEntry
    Dim As Integer HashSlot
    Dim As String SearchKey

    SearchKey = ProjectIndexPathKey(FilePath)
    HashSlot = ProjectIndexScannedPathHashSlot(SearchKey)
    HashEntry = ProjectIndexScannedPathHashHeads(HashSlot)

    Do While HashEntry <> 0
        I = HashEntry - 1

        If ProjectIndexScannedPaths(I) = SearchKey Then Return -1

        HashEntry = ProjectIndexScannedPathHashNext(I)
    Loop

    Return 0
End Function

'
' Include resolution reaches the filesystem several times for every include.
' Binding trees often repeat the same include from many declarations, so cache
' both successful and failed resolutions by including file and include text.
' The source path list is immutable while the project index is being built.
'
Function ProjectIndexIncludeCacheSlot(ByRef CacheKey As String) As Integer
    Dim As Integer I
    Dim As UInteger HashValue

    HashValue = 0

    For I = 1 To Len(CacheKey)
        HashValue = ((HashValue * 131u) + CUInt(Asc(Mid(CacheKey, I, 1)))) Mod _
                    CUInt(PROJECT_INDEX_INCLUDE_CACHE_SIZE)
    Next I

    Return CInt(HashValue)
End Function

Sub ProjectIndexRememberIncludeResolution(ByRef CacheKey As String, _
    ByVal CacheSlot As Integer, ByRef ResolvedPath As String)

    ProjectIndexIncludeCacheKeys(CacheSlot) = CacheKey
    ProjectIndexIncludeCacheValues(CacheSlot) = ResolvedPath
End Sub

Sub ProjectIndexRememberScanned(ByRef FilePath As String)
    Dim As Integer HashSlot
    Dim As Integer NewCapacity
    Dim As String PathKey

    If ProjectIndexScannedPathCount > UBound(ProjectIndexScannedPaths) Then
        NewCapacity = (UBound(ProjectIndexScannedPaths) * 2) + 256
        ReDim Preserve ProjectIndexScannedPaths( _
            0 To NewCapacity) As String
        ReDim Preserve ProjectIndexScannedPathHashNext( _
            0 To NewCapacity) As Integer
    End If

    PathKey = ProjectIndexPathKey(FilePath)
    HashSlot = ProjectIndexScannedPathHashSlot(PathKey)

    ProjectIndexScannedPaths(ProjectIndexScannedPathCount) = PathKey
    ProjectIndexScannedPathHashNext(ProjectIndexScannedPathCount) = _
        ProjectIndexScannedPathHashHeads(HashSlot)
    ProjectIndexScannedPathHashHeads(HashSlot) = _
        ProjectIndexScannedPathCount + 1
    ProjectIndexScannedPathCount += 1
End Sub

Function ProjectIndexResolveInclude(ByRef CurrentFile As String, _
    ByRef IncludeText As String) As String

    Dim As String IncludePath
    Dim As String CacheKey
    Dim As String CurrentDirectory
    Dim As String CandidatePath
    Dim As String AncestorDirectory
    Dim As Integer I
    Dim As Integer CacheSlot

    IncludePath = ReplaceAll(Trim(IncludeText), "/", "\")
    If Len(IncludePath) = 0 Then Return ""

    CacheKey = ProjectIndexPathKey(CurrentFile) + Chr(1) + IncludePath
    CacheSlot = ProjectIndexIncludeCacheSlot(CacheKey)

    If ProjectIndexIncludeCacheKeys(CacheSlot) = CacheKey Then
        Return ProjectIndexIncludeCacheValues(CacheSlot)
    End If

    If ProjectIndexIsAbsolutePath(IncludePath) Then
        If ProjectIndexFileExists(IncludePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, IncludePath
            Return IncludePath
        End If

        CandidatePath = ""
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return ""
    End If

    CurrentDirectory = ParentDirectory(CurrentFile)
    If Len(CurrentDirectory) <> 0 Then
        CandidatePath = JoinPath(CurrentDirectory, IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If
    End If

    AncestorDirectory = CurrentDirectory

    Do While Len(AncestorDirectory) <> 0
        CandidatePath = JoinPath(JoinPath(AncestorDirectory, "inc"), IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If

        '
        ' The FreeBASIC compiler tests keep fbcunit under tests\fbcunit\inc
        ' while individual test cases include "fbcunit.bi" directly.
        '
        CandidatePath = JoinPath(JoinPath(AncestorDirectory, "fbcunit\inc"), _
            IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If

        CandidatePath = JoinPath(JoinPath(AncestorDirectory, "src\compiler"), _
            IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If

        CandidatePath = JoinPath(AncestorDirectory, IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If

        If ParentDirectory(AncestorDirectory) = AncestorDirectory Then Exit Do
        AncestorDirectory = ParentDirectory(AncestorDirectory)
    Loop

    '
    ' Relative lint targets do not carry their project root in CurrentFile.
    ' Search the process working directory explicitly so running
    '
    '     fb_linter examples
    '
    ' resolves the same project includes as an absolute examples path.
    '
    CandidatePath = JoinPath(CurDir, IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If

    CandidatePath = JoinPath(JoinPath(CurDir, "inc"), IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If

    For I = 0 To SourcePathCount - 1
        CandidatePath = JoinPath(ParentDirectory(SourcePaths(I)), IncludePath)
        If ProjectIndexFileExists(CandidatePath) Then
            ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
            Return CandidatePath
        End If
    Next I

#Ifdef __FB_WIN32__
    CandidatePath = JoinPath("C:\FreeBASIC\inc", IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If

    CandidatePath = JoinPath("C:\FreeBASIC\inc\win", IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If
#Else
    CandidatePath = JoinPath("/usr/include/freebasic", IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If

    CandidatePath = JoinPath("/usr/local/include/freebasic", IncludePath)
    If ProjectIndexFileExists(CandidatePath) Then
        ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
        Return CandidatePath
    End If
#Endif

    CandidatePath = ""
    ProjectIndexRememberIncludeResolution CacheKey, CacheSlot, CandidatePath
    Return ""
End Function

Function ProjectIndexTokenLooksLikeCommand(ByRef TokenName As String) As Integer
    Select Case UCase(TokenName)
        Case "COMMENT", "DBLEQ", "EOF", "EOL", "EQ", "FIELDDEREF", "GE", _
             "GT", "ID", "LE", "LT", "NE", "NUMLIT", "REM", "STMTSEP", _
             "STRLIT", "STRLIT_ESC", "STRLIT_NOESC", "TOKENS"
            Return 0
    End Select

    If Len(TokenName) = 0 Then Return 0
    If Left(TokenName, Len("CVA_")) = "CVA_" Then Return 0
    If Left(TokenName, Len("VA_")) = "VA_" Then Return 0

    Return -1
End Function

Sub ProjectIndexLoadFbcCommandTableFrom(ByRef TokenFilePath As String)
    Dim As Integer FileNumber
    Dim As Integer InTokenEnum
    Dim As Integer PrefixPos
    Dim As String LineText
    Dim As String CodeUpper
    Dim As String TokenName
    Dim As Integer I
    Dim As String Ch

    If ProjectIndexFileExists(TokenFilePath) = 0 Then Exit Sub

    FileNumber = FreeFile

    If Open(TokenFilePath For Input As #FileNumber) <> 0 Then
        RecordInputOpenFailure TokenFilePath
        Exit Sub
    End If

    Do While Not Eof(FileNumber)
        Line Input #FileNumber, LineText
        CodeUpper = TrimUpperCode(LineText)

        If StartsWithText(CodeUpper, "ENUM FB_TOKEN") Then
            InTokenEnum = -1
            Continue Do
        End If

        If InTokenEnum <> 0 And StartsWithText(CodeUpper, "END ENUM") Then
            InTokenEnum = 0
            Exit Do
        End If

        If InTokenEnum = 0 Then Continue Do

        PrefixPos = InStr(CodeUpper, "FB_TK_")
        If PrefixPos = 0 Then Continue Do

        TokenName = ""
        I = PrefixPos + Len("FB_TK_")

        Do While I <= Len(CodeUpper)
            Ch = Mid(CodeUpper, I, 1)
            If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Do
            TokenName += Ch
            I += 1
        Loop

        If ProjectIndexTokenLooksLikeCommand(TokenName) Then
            ProjectIndexAdd TokenName, "COMMAND", TokenFilePath, 0
        End If
    Loop

    Close #FileNumber
End Sub

Sub ProjectIndexLoadFbcCommandTable()
    Dim As Integer I
    Dim As String CandidatePath
    Dim As String AncestorDirectory

    For I = 0 To SourcePathCount - 1
        If LCase(FileNameOnly(SourcePaths(I))) = "fbint.bi" Then
            ProjectIndexLoadFbcCommandTableFrom SourcePaths(I)
            Exit Sub
        End If
    Next I

    For I = 0 To SourcePathCount - 1
        AncestorDirectory = ParentDirectory(SourcePaths(I))

        Do While Len(AncestorDirectory) <> 0
            CandidatePath = JoinPath( _
                JoinPath(JoinPath(AncestorDirectory, "src"), "compiler"), _
                "fbint.bi")

            If ProjectIndexFileExists(CandidatePath) Then
                ProjectIndexLoadFbcCommandTableFrom CandidatePath
                Exit Sub
            End If

            If ParentDirectory(AncestorDirectory) = AncestorDirectory Then Exit Do
            AncestorDirectory = ParentDirectory(AncestorDirectory)
        Loop
    Next I
End Sub

Sub ProjectIndexScanFbcGlobals()
    Dim As Integer I
    Dim As String CandidatePath
    Dim As String AncestorDirectory
    Dim As String SrcDir

    For I = 0 To SourcePathCount - 1
        AncestorDirectory = ParentDirectory(SourcePaths(I))

        Do While Len(AncestorDirectory) <> 0
            SrcDir = JoinPath(JoinPath(AncestorDirectory, "src"), "compiler")
            CandidatePath = JoinPath(SrcDir, "fb.bas")

            If ProjectIndexFileExists(CandidatePath) Then
                ProjectIndexScanFileRecursive CandidatePath, 1, 0
                ProjectIndexScanFileRecursive JoinPath(SrcDir, "pp.bas"), 1, 0
                ProjectIndexScanFileRecursive JoinPath(SrcDir, "lex.bas"), 1, 0

                '' Older fbc trees used one parser.bas unit.  Current trees
                '' split parser implementation across parser-*.bas files and
                '' retain parser.bi as the public parser declaration unit.
                CandidatePath = JoinPath(SrcDir, "parser.bas")
                If ProjectIndexFileExists(CandidatePath) Then
                    ProjectIndexScanFileRecursive CandidatePath, 1, 0
                Else
                    ProjectIndexScanFileRecursive JoinPath(SrcDir, "parser.bi"), 1, 0
                End If

                ProjectIndexScanFileRecursive JoinPath(SrcDir, "ast.bas"), 1, 0
                ProjectIndexScanFileRecursive JoinPath(SrcDir, "ir.bas"), 1, 0
                ProjectIndexScanFileRecursive JoinPath(SrcDir, "symb.bas"), 1, 0
                Exit Sub
            End If

            If ParentDirectory(AncestorDirectory) = AncestorDirectory Then Exit Do
            AncestorDirectory = ParentDirectory(AncestorDirectory)
        Loop
    Next I
End Sub

' -------------------------------------------------------------------------
' Index storage
' -------------------------------------------------------------------------

Function ProjectIndexFindCacheSlot(ByRef CacheKey As String) As Integer
    Dim As Integer I
    Dim As Integer HashValue

    /'
        Project-index lookup cache

        Parser-backed checks ask the project index whether many tokens are
        known procedures, macros, types, or constants.  Large single-file
        programs repeat the same names constantly, and a linear scan of the
        full index for every token quickly dominates lint time.  This fixed
        cache is enabled only after ProjectIndexBuild finishes, so negative
        lookups cannot become stale while the index is still being populated.
    '/
    HashValue = 0
    For I = 1 To Len(CacheKey)
        HashValue = ((HashValue * 131) + Asc(Mid(CacheKey, I, 1))) Mod _
                    PROJECT_INDEX_FIND_CACHE_SIZE
    Next I

    Return HashValue
End Function

Function ProjectIndexHashSlot(ByRef NameText As String) As Integer
    Dim As Integer I
    Dim As UInteger HashValue

    HashValue = 0

    For I = 1 To Len(NameText)
        HashValue = ((HashValue * 131u) + CUInt(Asc(Mid(NameText, I, 1)))) Mod _
                    CUInt(PROJECT_INDEX_HASH_SIZE)
    Next I

    Return CInt(HashValue)
End Function

Function ProjectIndexFind(ByRef NameText As String, ByRef KindText As String) As Integer
    Dim As Integer I
    Dim As Integer CacheSlot
    Dim As Integer HashEntry
    Dim As Integer HashSlot
    Dim As String SearchName
    Dim As String SearchKind
    Dim As String CacheKey

    SearchName = UCase(Trim(NameText))
    SearchKind = UCase(Trim(KindText))

    If Len(SearchName) = 0 Then Return -1

    If ProjectIndexReady <> 0 Then
        CacheKey = SearchName + Chr(1) + SearchKind
        CacheSlot = ProjectIndexFindCacheSlot(CacheKey)
        If ProjectIndexFindCacheKeys(CacheSlot) = CacheKey Then
            Return ProjectIndexFindCacheValues(CacheSlot)
        End If
    End If

    HashSlot = ProjectIndexHashSlot(SearchName)
    HashEntry = ProjectIndexHashHeads(HashSlot)

    Do While HashEntry <> 0
        I = HashEntry - 1

        If ProjectIndexEntries(I).Name = SearchName Then
            If Len(SearchKind) = 0 Or ProjectIndexEntries(I).Kind = SearchKind Then
                If ProjectIndexReady <> 0 Then
                    ProjectIndexFindCacheKeys(CacheSlot) = CacheKey
                    ProjectIndexFindCacheValues(CacheSlot) = I
                End If
                Return I
            End If
        End If

        HashEntry = ProjectIndexEntries(I).HashNext
    Loop

    If ProjectIndexReady <> 0 Then
        ProjectIndexFindCacheKeys(CacheSlot) = CacheKey
        ProjectIndexFindCacheValues(CacheSlot) = -1
    End If

    Return -1
End Function

Sub ProjectIndexAdd(ByRef NameText As String, ByRef KindText As String, _
    ByRef SourcePath As String, ByVal LineNumber As Integer)

    Dim As String CleanName
    Dim As String CleanKind
    Dim As Integer HashSlot

    CleanName = UCase(Trim(NameText))
    CleanKind = UCase(Trim(KindText))

    If Len(CleanName) = 0 Then Exit Sub
    If ProjectIndexFind(CleanName, CleanKind) >= 0 Then Exit Sub

    If ProjectIndexEntryCount > UBound(ProjectIndexEntries) Then
        ReDim Preserve ProjectIndexEntries(0 To (UBound(ProjectIndexEntries) * 2) + 256) _
            As ProjectIndexEntry
    End If

    ProjectIndexEntries(ProjectIndexEntryCount).Name = CleanName
    ProjectIndexEntries(ProjectIndexEntryCount).Kind = CleanKind
    ProjectIndexEntries(ProjectIndexEntryCount).SourcePath = SourcePath
    ProjectIndexEntries(ProjectIndexEntryCount).LineNumber = LineNumber

    HashSlot = ProjectIndexHashSlot(CleanName)
    ProjectIndexEntries(ProjectIndexEntryCount).HashNext = _
        ProjectIndexHashHeads(HashSlot)
    ProjectIndexHashHeads(HashSlot) = ProjectIndexEntryCount + 1

    ProjectIndexEntryCount += 1
End Sub

Function ProjectIndexHasSymbol(ByRef NameText As String) As Integer
    If ProjectIndexFind(NameText, "") >= 0 Then Return -1
    Return 0
End Function

Function ProjectIndexHasType(ByRef NameText As String) As Integer
    If ProjectIndexFind(NameText, "TYPE") >= 0 Then Return -1
    If ProjectIndexFind(NameText, "ENUM") >= 0 Then Return -1

    Return 0
End Function

Sub ProjectIndexSetParamModes(ByRef NameText As String, ByRef ModesText As String)
    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "PROC")
    If EntryIndex < 0 Then EntryIndex = ProjectIndexFind(NameText, "MACRO")
    If EntryIndex < 0 Then Exit Sub

    ProjectIndexEntries(EntryIndex).ParamModes = UCase(Trim(ModesText))
End Sub

Sub ProjectIndexSetSideEffectWrites(ByRef NameText As String, _
    ByRef WritesText As String)

    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "MACRO")
    If EntryIndex < 0 Then Exit Sub

    ProjectIndexEntries(EntryIndex).SideEffectWrites = UCase(Trim(WritesText))
End Sub

Function ProjectIndexMacroSideEffectWrites(ByRef NameText As String) As String
    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "MACRO")
    If EntryIndex < 0 Then Return ""

    Return ProjectIndexEntries(EntryIndex).SideEffectWrites
End Function

Function ProjectIndexRoutineArgMayWrite(ByRef NameText As String, _
    ByVal ArgNumber As Integer) As Integer

    Dim As Integer EntryIndex
    Dim As String ModesText

    If ArgNumber <= 0 Then Return 0

    EntryIndex = ProjectIndexFind(NameText, "PROC")
    If EntryIndex < 0 Then EntryIndex = ProjectIndexFind(NameText, "MACRO")
    If EntryIndex < 0 Then Return 0

    ModesText = ProjectIndexEntries(EntryIndex).ParamModes
    If ArgNumber > Len(ModesText) Then Return 0

    If Mid(ModesText, ArgNumber, 1) = "R" Then Return -1

    Return 0
End Function

Sub ProjectIndexMarkRoutineHeader(ByRef NameText As String)
    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "PROC")
    If EntryIndex < 0 Then Exit Sub

    If ProjectIndexEntries(EntryIndex).RoutineHeaderCount < 2 Then
        ProjectIndexEntries(EntryIndex).RoutineHeaderCount += 1
    End If
End Sub

Sub ProjectIndexFinishFunctionDefinition(ByRef NameText As String, _
    ByVal HasPersistentWrite As Integer)

    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "PROC")
    If EntryIndex < 0 Then Exit Sub

    If ProjectIndexEntries(EntryIndex).RoutineDefinitionCount < 2 Then
        ProjectIndexEntries(EntryIndex).RoutineDefinitionCount += 1
    End If

    If ProjectIndexEntries(EntryIndex).RoutineDefinitionCount = 1 Then
        ProjectIndexEntries(EntryIndex).RoutineHasPersistentWrite = _
            HasPersistentWrite
    Else
        ProjectIndexEntries(EntryIndex).RoutineHasPersistentWrite = 0
    End If
End Sub

Function ProjectIndexFunctionHasPersistentWrite( _
    ByRef NameText As String) As Integer

    Dim As Integer EntryIndex

    EntryIndex = ProjectIndexFind(NameText, "PROC")
    If EntryIndex < 0 Then Return 0

    If ProjectIndexEntries(EntryIndex).RoutineHeaderCount <> 1 OrElse _
       ProjectIndexEntries(EntryIndex).RoutineDefinitionCount <> 1 OrElse _
       ProjectIndexEntries(EntryIndex).RoutineHasPersistentWrite = 0 Then
        Return 0
    End If

    Return -1
End Function

Sub ProjectIndexAddRoutineStaticName(ByRef StaticNames As String, _
    ByRef StaticNameCount As Integer, ByRef NameText As String)

    Dim As Integer I
    Dim As String CleanName
    Dim As String Ch

    CleanName = UCase(Trim(NameText))
    If Len(CleanName) = 0 OrElse CleanName = "AS" Then Exit Sub
    If StaticNameCount >= PROJECT_INDEX_MAX_ROUTINE_STATIC_NAMES Then Exit Sub
    If InStr("," + StaticNames, "," + CleanName + ",") <> 0 Then Exit Sub

    If ProjectIndexIsIdentStart(Left(CleanName, 1)) = 0 Then Exit Sub

    For I = 1 To Len(CleanName)
        Ch = Mid(CleanName, I, 1)
        If ProjectIndexIsIdentChar(Ch) = 0 Then Exit Sub
    Next I

    StaticNames += CleanName + ","
    StaticNameCount += 1
End Sub

Sub ProjectIndexCollectRoutineStaticNames(ByRef CodeUpper As String, _
    ByRef StaticNames As String, ByRef StaticNameCount As Integer)

    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer PartStart
    Dim As String Work
    Dim As String PartText
    Dim As String NameText
    Dim As String Ch

    Work = Trim(CodeUpper)
    If StartsWithText(Work, "DIM STATIC ") Then
        Work = Trim(Mid(Work, Len("DIM STATIC ") + 1))
    ElseIf StartsWithText(Work, "STATIC ") Then
        Work = Trim(Mid(Work, Len("STATIC ") + 1))
    Else
        Exit Sub
    End If

    ' The type-first form is ambiguous to this bounded declaration reader.
    If StartsWithText(Work, "AS ") Then Exit Sub

    PartStart = 1
    Depth = 0

    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = ","
        End If

        If Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" AndAlso Depth > 0 Then
            Depth -= 1
        ElseIf Ch = "," AndAlso Depth = 0 Then
            PartText = Trim(Mid(Work, PartStart, I - PartStart))
            NameText = ProjectIndexFirstIdentifier(PartText)
            ProjectIndexAddRoutineStaticName StaticNames, _
                StaticNameCount, NameText
            PartStart = I + 1
        End If
    Next I
End Sub

Function ProjectIndexRoutineLineWritesStatic(ByRef CodeUpper As String, _
    ByRef StaticNames As String) As Integer

    Dim As Integer EqualPos
    Dim As String LeftText
    Dim As String LeftCompact
    Dim As String Work
    Dim As String TargetName

    If Len(StaticNames) = 0 Then Return 0

    If StartsWithText(CodeUpper, "ERASE ") OrElse _
       StartsWithText(CodeUpper, "DELETE ") Then
        TargetName = ProjectIndexFirstIdentifier( _
            Mid(CodeUpper, InStr(CodeUpper, " ") + 1))
        If InStr("," + StaticNames, "," + TargetName + ",") <> 0 Then
            Return -1
        End If
        Return 0
    End If

    If StartsWithText(CodeUpper, "REDIM ") Then
        Work = Trim(Mid(CodeUpper, Len("REDIM ") + 1))
        If StartsWithText(Work, "PRESERVE ") Then
            Work = Trim(Mid(Work, Len("PRESERVE ") + 1))
        End If
        TargetName = ProjectIndexFirstIdentifier(Work)
        If InStr("," + StaticNames, "," + TargetName + ",") <> 0 Then
            Return -1
        End If
        Return 0
    End If

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Return 0

    If EqualPos > 1 Then
        Select Case Mid(CodeUpper, EqualPos - 1, 1)
            Case "<", ">", "!", "="
                Return 0
        End Select
    End If
    If EqualPos < Len(CodeUpper) Then
        If Mid(CodeUpper, EqualPos + 1, 1) = "=" Then Return 0
    End If

    LeftText = Trim(Left(CodeUpper, EqualPos - 1))
    LeftCompact = ReplaceAll(LeftText, " ", "")
    LeftCompact = ReplaceAll(LeftCompact, Chr(ASCII_HORIZONTAL_TAB), "")
    TargetName = ProjectIndexFirstIdentifier(LeftCompact)

    If InStr("," + StaticNames, "," + TargetName + ",") = 0 Then
        Return 0
    End If

    If LeftCompact = TargetName OrElse _
       StartsWithText(LeftCompact, TargetName + "(") OrElse _
       StartsWithText(LeftCompact, TargetName + ".") OrElse _
       StartsWithText(LeftCompact, TargetName + "->") OrElse _
       LeftCompact = TargetName + "+" OrElse _
       LeftCompact = TargetName + "-" OrElse _
       LeftCompact = TargetName + "*" OrElse _
       LeftCompact = TargetName + "/" OrElse _
       LeftCompact = TargetName + Chr(92) OrElse _
       LeftCompact = TargetName + "&" Then
        Return -1
    End If

    Return 0
End Function

Function ProjectIndexSignatureParamModes(ByRef SignatureUpper As String) As String
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer ModeCount
    Dim As Integer PartStart
    Dim As String ParamsText
    Dim As String PartText
    Dim As String ModesText
    Dim As String Ch

    OpenPos = InStr(SignatureUpper, "(")
    If OpenPos = 0 Then Return ""

    ClosePos = 0
    Depth = 0

    For I = OpenPos To Len(SignatureUpper)
        Ch = Mid(SignatureUpper, I, 1)

        If Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" Then
            Depth -= 1
            If Depth = 0 Then
                ClosePos = I
                Exit For
            End If
        End If
    Next I

    If ClosePos = 0 Then Return ""

    ParamsText = Mid(SignatureUpper, OpenPos + 1, ClosePos - OpenPos - 1)
    PartText = ""
    Depth = 0
    ModeCount = 0
    PartStart = 1
    ModesText = Space(Len(ParamsText) + 1)

    For I = 1 To Len(ParamsText) + 1
        If I <= Len(ParamsText) Then
            Ch = Mid(ParamsText, I, 1)
        Else
            Ch = ","
        End If

        If Ch = "(" Then Depth += 1
        If Ch = ")" And Depth > 0 Then Depth -= 1

        If Ch = "," And Depth = 0 Then
            PartText = UCase(Trim(Mid( _
                ParamsText, PartStart, I - PartStart _
            )))

            If Len(PartText) <> 0 Then
                ModeCount += 1
                If InStr(PartText, "BYVAL ") <> 0 Then
                    Mid(ModesText, ModeCount, 1) = "V"
                Else
                    Mid(ModesText, ModeCount, 1) = "R"
                End If
            End If

            PartStart = I + 1
        End If
    Next I

    Return Left(ModesText, ModeCount)
End Function

Sub ProjectIndexParseMacroSignature(ByRef SignatureUpper As String, _
    ByRef MacroName As String, ParamNames() As String, _
    ByRef ParamCount As Integer, ByRef ParamModes As String)

    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer PartStart
    Dim As String ParamsText
    Dim As String PartText
    Dim As String Ch
    Dim As String ParamName

    MacroName = ProjectIndexNameAfter(SignatureUpper, "#MACRO ")
    ParamCount = 0
    ParamModes = ""

    OpenPos = InStr(SignatureUpper, "(")
    If OpenPos = 0 Then Exit Sub

    ClosePos = 0
    Depth = 0

    For I = OpenPos To Len(SignatureUpper)
        Ch = Mid(SignatureUpper, I, 1)

        If Ch = "(" Then
            Depth += 1
        ElseIf Ch = ")" Then
            Depth -= 1
            If Depth = 0 Then
                ClosePos = I
                Exit For
            End If
        End If
    Next I

    If ClosePos = 0 Then Exit Sub

    ParamsText = Mid(SignatureUpper, OpenPos + 1, ClosePos - OpenPos - 1)
    PartText = ""
    Depth = 0
    PartStart = 1
    ParamModes = Space(Len(ParamsText) + 1)

    For I = 1 To Len(ParamsText) + 1
        If I <= Len(ParamsText) Then
            Ch = Mid(ParamsText, I, 1)
        Else
            Ch = ","
        End If

        If Ch = "(" Then Depth += 1
        If Ch = ")" And Depth > 0 Then Depth -= 1

        If Ch = "," And Depth = 0 Then
            PartText = Mid(ParamsText, PartStart, I - PartStart)
            ParamName = ProjectIndexFirstIdentifier(PartText)

            If Len(ParamName) <> 0 Then
                If ParamCount > UBound(ParamNames) Then
                    ReDim Preserve ParamNames(0 To (UBound(ParamNames) * 2) + 16) As String
                End If

                ParamNames(ParamCount) = UCase(ParamName)
                ParamCount += 1
                Mid(ParamModes, ParamCount, 1) = "V"
            End If

            PartStart = I + 1
        End If
    Next I

    ParamModes = Left(ParamModes, ParamCount)
End Sub

Sub ProjectIndexAddSideEffectName(ByRef WritesText As String, _
    ByRef NameText As String)

    Dim As String CleanName

    CleanName = UCase(Trim(NameText))
    If Len(CleanName) = 0 Then Exit Sub

    If InStr("," + WritesText + ",", "," + CleanName + ",") <> 0 Then Exit Sub

    If Len(WritesText) <> 0 Then WritesText += ","
    WritesText += CleanName
End Sub

Sub ProjectIndexMarkMacroParamWrites(ByRef CodeUpper As String, _
    ParamNames() As String, ByVal ParamCount As Integer, _
    ByRef ParamModes As String, ByRef SideEffectWrites As String)

    Dim As Integer I
    Dim As Integer EqualPos
    Dim As Integer MatchedParam
    Dim As String NameText
    Dim As String LeftText
    Dim As String TargetName

    For I = 0 To ParamCount - 1
        NameText = ParamNames(I)

        If StartsWithText(CodeUpper, NameText + " =") Or _
           StartsWithText(CodeUpper, NameText + "=") Then
            ParamModes = Left(ParamModes, I) + "R" + Mid(ParamModes, I + 2)
            MatchedParam = -1
        End If
    Next I

    If MatchedParam <> 0 Then Exit Sub

    EqualPos = InStr(CodeUpper, "=")
    If EqualPos = 0 Then Exit Sub

    LeftText = Trim(Left(CodeUpper, EqualPos - 1))
    TargetName = ProjectIndexFirstIdentifier(LeftText)

    If Len(TargetName) = 0 Then Exit Sub
    If TargetName = "IF" Or TargetName = "ELSEIF" Then Exit Sub

    ProjectIndexAddSideEffectName SideEffectWrites, TargetName
End Sub

' -------------------------------------------------------------------------
' Source indexing
' -------------------------------------------------------------------------

Sub ProjectIndexAddConstNames(ByRef CodeUpper As String, ByRef FilePath As String, _
    ByVal LineNumber As Integer)

    Dim As String Work
    Dim As Integer EqualPos
    Dim As Integer CommaPos
    Dim As String NameText
    Dim As Integer TypedLeading

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "CONST AS ") Then
        Work = Trim(Mid(Work, 10))
        TypedLeading = -1
    ElseIf StartsWithText(Work, "CONST ") Then
        Work = Trim(Mid(Work, 7))
    Else
        Exit Sub
    End If

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            NameText = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        Else
            NameText = Work
            Work = ""
        End If

        EqualPos = InStr(NameText, "=")
        If EqualPos <> 0 Then NameText = Left(NameText, EqualPos - 1)

        If TypedLeading <> 0 Then
            ProjectIndexAdd ProjectIndexLastIdentifier(NameText), _
                "CONST", FilePath, LineNumber
        Else
            ProjectIndexAdd ProjectIndexFirstIdentifier(NameText), _
                "CONST", FilePath, LineNumber
        End If
    Loop
End Sub

Sub ProjectIndexAddEnumNames(ByRef CodeUpper As String, ByRef FilePath As String, _
    ByVal LineNumber As Integer)

    Dim As String Work
    Dim As Integer CommaPos
    Dim As Integer EqualPos
    Dim As String PartText
    Dim As String NameText

    Work = Trim(ProjectIndexRemoveContinuation(CodeUpper))

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            PartText = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        Else
            PartText = Work
            Work = ""
        End If

        EqualPos = InStr(PartText, "=")
        If EqualPos <> 0 Then PartText = Left(PartText, EqualPos - 1)

        NameText = ProjectIndexFirstIdentifier(PartText)
        If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "CONST", _
            FilePath, LineNumber
    Loop
End Sub

Sub ProjectIndexAddSharedDimNames(ByRef CodeUpper As String, ByRef FilePath As String, _
    ByVal LineNumber As Integer)

    Dim As String Work
    Dim As Integer EqualPos
    Dim As Integer CommaPos
    Dim As String PartText
    Dim As String NameText

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "DIM SHARED AS ") Then
        Work = Trim(Mid(Work, 15))
        ' Skip the type name
        NameText = ProjectIndexFirstIdentifier(Work)
        If Len(NameText) <> 0 Then
            Dim As Integer NamePos = InStr(Work, NameText)
            If NamePos > 0 Then
                Work = Trim(Mid(Work, NamePos + Len(NameText)))
            End If
        End If
    ElseIf StartsWithText(Work, "DIM SHARED ") Then
        Work = Trim(Mid(Work, 12))
    ElseIf StartsWithText(Work, "COMMON SHARED ") Then
        Work = Trim(Mid(Work, 15))
    ElseIf StartsWithText(Work, "STATIC SHARED ") Then
        Work = Trim(Mid(Work, 15))
    ElseIf StartsWithText(Work, "REDIM SHARED ") Then
        Work = Trim(Mid(Work, 14))
    ElseIf StartsWithText(Work, "DIM ") Then
        Work = Trim(Mid(Work, 5))
    ElseIf StartsWithText(Work, "STATIC ") Then
        Work = Trim(Mid(Work, 8))
    Else
        Exit Sub
    End If

    If StartsWithText(Work, "AS ") Then
        Work = Trim(Mid(Work, 4))
        NameText = ProjectIndexFirstIdentifier(Work)

        If Len(NameText) <> 0 Then
            EqualPos = InStr(Work, " " + NameText)
            If EqualPos <> 0 Then Work = Trim(Mid(Work, EqualPos + Len(NameText) + 1))
        End If
    End If

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            PartText = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        Else
            PartText = Work
            Work = ""
        End If

        EqualPos = InStr(PartText, "=")
        If EqualPos <> 0 Then PartText = Left(PartText, EqualPos - 1)

        NameText = ProjectIndexDeclaratorName(PartText)
        If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "VAR", FilePath, LineNumber
    Loop
End Sub

Sub ProjectIndexAddTypeFieldNames(ByRef CodeUpper As String, ByRef FilePath As String, _
    ByVal LineNumber As Integer)

    Dim As String Work
    Dim As Integer CommaPos
    Dim As Integer AsPos
    Dim As Integer TabPos
    Dim As String PartText
    Dim As String NameText

    Work = Trim(CodeUpper)

    /'
        Type fields commonly align their AS clause with tabs.  Normalize only
        the declaration whitespace before looking for the AS token; this does
        not alter any identifier or initializer text recorded by the index.
    '/
    TabPos = InStr(Work, Chr(ASCII_HORIZONTAL_TAB))
    Do While TabPos <> 0
        Work = Left(Work, TabPos - 1) + " " + Mid(Work, TabPos + 1)
        TabPos = InStr(Work, Chr(ASCII_HORIZONTAL_TAB))
    Loop

    If StartsWithText(Work, "DECLARE ") Then
        Work = Trim(Mid(Work, 9))

        Do
            If StartsWithText(Work, "VIRTUAL ") Then
                Work = Trim(Mid(Work, 9))
            ElseIf StartsWithText(Work, "ABSTRACT ") Then
                Work = Trim(Mid(Work, 10))
            Else
                Exit Do
            End If
        Loop

        /'
            Type properties are callable members just like functions.  Their
            bodies are normally defined after the type block, where a simple
            project index cannot recover the property name from
            "TypeName.property" syntax.  Record the declaration here so
            inherited property access remains visible to parser-backed rules.
        '/
        If StartsWithText(Work, "PROPERTY ") Then
            NameText = ProjectIndexNameAfter(Work, "PROPERTY ")
            If Len(NameText) <> 0 Then
                ProjectIndexAdd NameText, "PROC", FilePath, LineNumber
            End If
        End If

        Exit Sub
    End If
    If StartsWithText(Work, "STATIC ") Then Work = Trim(Mid(Work, 8))
    If StartsWithText(Work, "DIM ") Then Work = Trim(Mid(Work, 5))

    If StartsWithText(Work, "AS ") Then
        Work = Trim(Mid(Work, 4))
    Else
        AsPos = InStr(Work, " AS ")
        If AsPos = 0 Then Exit Sub
        Work = Left(Work, AsPos - 1)
    End If

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            PartText = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        Else
            PartText = Work
            Work = ""
        End If

        /'
            A type field may use an explicit initializer.  The project index
            records the declarator, not the initializer expression: without
            this trim, "As Integer count = Any" would be indexed as ANY and
            implicit member references would be reported as undeclared.
        '/
        AsPos = InStr(PartText, "=")
        If AsPos <> 0 Then PartText = Left(PartText, AsPos - 1)

        NameText = ProjectIndexDeclaratorName(PartText)
        If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "MEMBER", FilePath, LineNumber
    Loop
End Sub

Sub ProjectIndexAddExternNames(ByRef CodeUpper As String, ByRef FilePath As String, _
    ByVal LineNumber As Integer)

    Dim As String Work
    Dim As Integer AsPos
    Dim As Integer CommaPos
    Dim As Integer ParenPos
    Dim As String PartText
    Dim As String NameText

    Work = Trim(CodeUpper)

    If StartsWithText(Work, "EXTERN ") = 0 Then Exit Sub

    Work = Trim(Mid(Work, 8))

    If StartsWithText(Work, "CONST ") Then Work = Trim(Mid(Work, 7))

    If StartsWithText(Work, "AS ") Then
        Work = Trim(Mid(Work, 4))
        NameText = ProjectIndexFirstIdentifier(Work)

        If Len(NameText) <> 0 Then
            AsPos = InStr(Work, " " + NameText)
            If AsPos <> 0 Then Work = Trim(Mid(Work, AsPos + Len(NameText) + 1))
        End If
    End If

    Do While Len(Trim(Work)) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos <> 0 Then
            PartText = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        Else
            PartText = Work
            Work = ""
        End If

        AsPos = InStr(PartText, " AS ")
        If AsPos <> 0 Then PartText = Left(PartText, AsPos - 1)

        ParenPos = InStr(PartText, "(")
        If ParenPos <> 0 Then PartText = Left(PartText, ParenPos - 1)

        NameText = ProjectIndexFirstIdentifier(PartText)
        If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "VAR", FilePath, LineNumber
    Loop
End Sub

Function ProjectIndexScanCHeaderLine(ByRef FilePath As String, _
    ByRef LineText As String, ByRef CodeUpper As String, _
    ByVal LineNumber As Integer) As Integer

    Dim As String IncludeText
    Dim As String IncludePath

    '
    ' C headers are not FreeBASIC source, but they can still define constants
    ' and macro guards that make the surrounding FreeBASIC include tree make
    ' sense.  Keep this pass intentionally narrow so C syntax does not leak
    ' into the FreeBASIC symbol index.
    '
    If StartsWithText(CodeUpper, "#IFDEF ") Then
        ProjectIndexAdd ProjectIndexNameAfter(CodeUpper, "#IFDEF "), _
            "MACRO", FilePath, LineNumber
        Return -1
    End If

    If StartsWithText(CodeUpper, "#IFNDEF ") Then
        ProjectIndexAdd ProjectIndexNameAfter(CodeUpper, "#IFNDEF "), _
            "MACRO", FilePath, LineNumber
        Return -1
    End If

    If StartsWithText(CodeUpper, "#DEFINE ") Then
        ProjectIndexAdd ProjectIndexNameAfter(CodeUpper, "#DEFINE "), _
            "MACRO", FilePath, LineNumber
        Return -1
    End If

    If StartsWithText(CodeUpper, "#INCLUDE") Then
        IncludeText = ProjectIndexQuotedText(LineText)
        IncludePath = ProjectIndexResolveInclude(FilePath, IncludeText)

        If Len(IncludePath) <> 0 Then
            ProjectIndexScanFileRecursive IncludePath, _
                ProjectIndexActiveIncludePathCount, 0
        End If
    End If

    Return -1
End Function

Sub ProjectIndexScanWindowsUmbrella(ByRef UmbrellaPath As String)
    Dim As String IncludePath

    '
    ' windows.bi is an umbrella binding.  Real FreeBASIC projects commonly
    ' expect the core Win32 constants, handle types, and service-control
    ' declarations through that umbrella include.
    '
    IncludePath = ProjectIndexResolveInclude(UmbrellaPath, "win\windef.bi")
    If Len(IncludePath) <> 0 Then
        ProjectIndexScanFileRecursive IncludePath, _
            ProjectIndexActiveIncludePathCount, 0
    End If

    IncludePath = ProjectIndexResolveInclude(UmbrellaPath, "win\winbase.bi")
    If Len(IncludePath) <> 0 Then
        ProjectIndexScanFileRecursive IncludePath, _
            ProjectIndexActiveIncludePathCount, 0
    End If

    IncludePath = ProjectIndexResolveInclude(UmbrellaPath, "win\winnt.bi")
    If Len(IncludePath) <> 0 Then
        ProjectIndexScanFileRecursive IncludePath, _
            ProjectIndexActiveIncludePathCount, 0
    End If

    IncludePath = ProjectIndexResolveInclude(UmbrellaPath, "win\winsvc.bi")
    If Len(IncludePath) <> 0 Then
        ProjectIndexScanFileRecursive IncludePath, _
            ProjectIndexActiveIncludePathCount, 0
    End If
End Sub

Sub ProjectIndexScanResolvedInclude(ByRef CurrentFile As String, _
    ByRef IncludePath As String, ByVal IncludeDepth As Integer, _
    ByVal LineNumber As Integer, ByVal IsConditionalEdge As Integer, _
    ByVal IsDirectLiteral As Integer)

    Dim As Integer ActivePathIndex

    If Len(IncludePath) = 0 Then Exit Sub

    If IsDirectLiteral <> 0 AndAlso _
       ProjectIndexIsFreeBasicIncludeSource(CurrentFile) AndAlso _
       ProjectIndexIsFreeBasicIncludeSource(IncludePath) AndAlso _
       ProjectIndexPathIsSystemInclude(CurrentFile) = 0 AndAlso _
       ProjectIndexPathIsSystemInclude(IncludePath) = 0 Then

        ActivePathIndex = ProjectIndexActiveIncludePathIndex(IncludePath)
        If ActivePathIndex >= 0 Then
            ' Bound recursion here. The compiler's actual include events
            ' own cycle findings, including skipped and conditional edges.
            Exit Sub
        End If
    End If

    ProjectIndexScanFileRecursive IncludePath, IncludeDepth, IsConditionalEdge
End Sub

' The project index uses one source pass so declarations and includes stay ordered. FB-LINTER: DISABLE-NEXT-LINE FBL110 FBL111
Sub ProjectIndexScanFile(ByRef FilePath As String)
    Dim As String ExtLower
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As String LineText
    Dim As String CodeUpper
    Dim As String SignatureUpper
    Dim As String Work
    Dim As String NameText
    Dim As String CurrentFunctionName
    Dim As String CurrentFunctionStaticNames
    Dim As Integer InRoutine
    Dim As Integer CurrentFunctionStaticNameCount
    Dim As Integer CurrentFunctionHasPersistentWrite
    Dim As Integer InEnum
    Dim As Integer InTypeBlock
    Dim As Integer InMacroDefinition
    Dim As Integer InConstContinuation
    Dim As String PendingTypeHeader
    Dim As Integer PendingTypeHeaderLength
    Dim As Integer PendingTypeHeaderLine
    Dim As Integer PendingTypeHeaderOverflow
    Dim As String PendingTypeField
    Dim As Integer PendingTypeFieldLength
    Dim As Integer PendingTypeFieldLine
    Dim As Integer PendingTypeFieldOverflow
    Dim As String IncludeText
    Dim As String IncludePath
    Dim As String DirectiveName
    Dim As String MacroName
    Dim As String MacroParamModes
    Dim As String MacroSideEffectWrites
    Dim As Integer IsCHeader
    Dim As Integer ConditionalDepth
    Dim As Integer IsDirectIncludeLiteral
    ReDim MacroParamNames(0 To INITIAL_MACRO_PARAM_CAPACITY - 1) As String
    Dim As Integer MacroParamCount

    ExtLower = FileExtensionLower(FilePath)

    '
    ' The project index feeds FreeBASIC parser-backed rules.  C headers are
    ' still scanned by the main linter for physical source hygiene, but they
    ' must not be parsed as FreeBASIC declarations or they pollute the symbol
    ' table with C syntax and cause false semantic warnings.
    '
    If ExtLower <> ".bas" And ExtLower <> ".bi" And ExtLower <> ".h" Then Exit Sub
    IsCHeader = (ExtLower = ".h")

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    ConditionalDepth = 0

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1

        CodeUpper = TrimUpperCode(LineText)
        If Len(CodeUpper) = 0 Then
            /'
                A continued constant may finish with a line containing only
                a string literal.  TrimUpperCode intentionally removes that
                value, but the empty physical line still terminates the
                declaration and must close continuation state.
            '/
            If InConstContinuation <> 0 Then InConstContinuation = 0
            Continue Do
        End If

        If IsCHeader <> 0 Then
            ProjectIndexScanCHeaderLine FilePath, LineText, CodeUpper, _
                LineNumber
            Continue Do
        End If

        If InMacroDefinition <> 0 Then
            If StartsWithText(CodeUpper, "#ENDMACRO") Then
                ProjectIndexSetParamModes MacroName, MacroParamModes
                ProjectIndexSetSideEffectWrites MacroName, MacroSideEffectWrites
                InMacroDefinition = 0
                MacroName = ""
                MacroParamModes = ""
                MacroSideEffectWrites = ""
                MacroParamCount = 0
            Else
                ProjectIndexMarkMacroParamWrites CodeUpper, MacroParamNames(), _
                    MacroParamCount, MacroParamModes, MacroSideEffectWrites
            End If
            Continue Do
        End If

        If InConstContinuation <> 0 Then
            ProjectIndexAddConstNames "CONST " + CodeUpper, FilePath, LineNumber

            If ProjectIndexLineContinues(CodeUpper) = 0 Then InConstContinuation = 0
            Continue Do
        End If

        DirectiveName = ProjectIndexDirectiveName(CodeUpper)
        Select Case DirectiveName
            Case "ENDIF"
                If ConditionalDepth > 0 Then ConditionalDepth -= 1
                Continue Do

            Case "ELSE", "ELSEIF", "ELSEIFDEF", "ELSEIFNDEF"
                Continue Do

            Case "IF", "IFDEF", "IFNDEF"
                If ConditionalDepth < 64 Then ConditionalDepth += 1
        End Select

        If DirectiveName = "IFDEF" Then
            ProjectIndexAdd ProjectIndexFirstIdentifier( _
                ProjectIndexDirectiveRemainder(CodeUpper)), _
                "MACRO", FilePath, LineNumber
            Continue Do
        End If

        If DirectiveName = "IFNDEF" Then
            ProjectIndexAdd ProjectIndexFirstIdentifier( _
                ProjectIndexDirectiveRemainder(CodeUpper)), _
                "MACRO", FilePath, LineNumber
            Continue Do
        End If

        If DirectiveName = "DEFINE" Then
            NameText = ProjectIndexFirstIdentifier( _
                ProjectIndexDirectiveRemainder(CodeUpper))
            ProjectIndexAdd NameText, "MACRO", FilePath, LineNumber
            Continue Do
        End If

        If DirectiveName = "MACRO" Then
            Work = "#MACRO " + ProjectIndexDirectiveRemainder(CodeUpper)
            ProjectIndexParseMacroSignature Work, MacroName, _
                MacroParamNames(), MacroParamCount, MacroParamModes
            MacroSideEffectWrites = ""
            ProjectIndexAdd MacroName, "MACRO", FilePath, LineNumber
            InMacroDefinition = -1
            Continue Do
        End If

        If DirectiveName = "INCLUDE" Then
            IncludeText = ProjectIndexQuotedText(LineText)
            IncludePath = ProjectIndexResolveInclude(FilePath, IncludeText)
            IsDirectIncludeLiteral = _
                ProjectIndexIncludeUsesDirectLiteral(LineText)

            If Len(IncludePath) <> 0 Then
                ProjectIndexScanResolvedInclude FilePath, IncludePath, _
                    ProjectIndexActiveIncludePathCount, _
                    LineNumber, IIf(ConditionalDepth > 0, -1, 0), _
                    IsDirectIncludeLiteral

                If LCase(FileNameOnly(IncludePath)) = "windows.bi" Then
                    ProjectIndexScanWindowsUmbrella IncludePath
                End If
            End If

            Continue Do
        End If

        /'
            A type header can use the same continuation syntax as a field
            declaration.  Index the completed header, not the standalone
            "TYPE _" line, or user-defined types such as Position never make
            it into the project symbol table.
        '/
        If Len(PendingTypeHeader) <> 0 Then
            Work = " " + ProjectIndexRemoveContinuation(CodeUpper)

            If PendingTypeHeaderLength + Len(Work) <= _
               PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES Then
                Mid(PendingTypeHeader, PendingTypeHeaderLength + 1, _
                    Len(Work)) = Work
                PendingTypeHeaderLength += Len(Work)
            ElseIf PendingTypeHeaderOverflow = 0 Then
                AddFinding FilePath, LineNumber, 1, "FBL002", _
                    SEVERITY_WARNING, "readability", _
                    "Continued type header exceeds project-index capacity."
                PendingTypeHeaderOverflow = -1
            End If

            If ProjectIndexLineContinues(CodeUpper) Then Continue Do

            Work = Left(PendingTypeHeader, PendingTypeHeaderLength)
            NameText = ProjectIndexFirstIdentifier( _
                Mid(Work, InStr(Work, " ") + 1))
            ProjectIndexAdd NameText, "TYPE", FilePath, _
                PendingTypeHeaderLine

            If InStr(Work, " AS ") = 0 Then InTypeBlock = -1

            PendingTypeHeader = ""
            PendingTypeHeaderLength = 0
            PendingTypeHeaderLine = 0
            PendingTypeHeaderOverflow = 0
            Continue Do
        End If

        Work = ProjectIndexStripRoutineModifiers(CodeUpper)
        If StartsWithText(Work, "ENUM ") Or Work = "ENUM" Then
            InEnum = -1
            NameText = ProjectIndexNameAfter(Work, "ENUM ")
            If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "ENUM", FilePath, LineNumber
            Continue Do
        End If

        If StartsWithText(CodeUpper, "END ENUM") Then
            InEnum = 0
            Continue Do
        End If

        If InEnum <> 0 Then
            ProjectIndexAddEnumNames CodeUpper, FilePath, LineNumber
            Continue Do
        End If

        If InTypeBlock <> 0 Then
            If StartsWithText(CodeUpper, "END TYPE") Or StartsWithText(CodeUpper, "END UNION") Then
                InTypeBlock = 0
                Continue Do
            End If

            /'
                FreeBASIC permits a type field declaration to continue across
                physical lines.  This is especially useful for long field
                names and grouped declarations, but indexing each physical
                line separately loses the member name and later makes an
                otherwise valid member access look undeclared.

                Keep the declaration intact until its final line, then feed
                the reconstructed statement to the normal field indexer.
            '/
            If Len(PendingTypeField) <> 0 Then
                Work = " " + ProjectIndexRemoveContinuation(CodeUpper)

                If PendingTypeFieldLength + Len(Work) <= _
                   PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES Then
                    Mid(PendingTypeField, PendingTypeFieldLength + 1, _
                        Len(Work)) = Work
                    PendingTypeFieldLength += Len(Work)
                ElseIf PendingTypeFieldOverflow = 0 Then
                    AddFinding FilePath, LineNumber, 1, "FBL002", _
                        SEVERITY_WARNING, "readability", _
                        "Continued type field exceeds project-index capacity."
                    PendingTypeFieldOverflow = -1
                End If

                If ProjectIndexLineContinues(CodeUpper) Then Continue Do

                Work = Left(PendingTypeField, PendingTypeFieldLength)
                ProjectIndexAddConstNames Work, FilePath, _
                    PendingTypeFieldLine
                ProjectIndexAddTypeFieldNames Work, FilePath, _
                    PendingTypeFieldLine
                PendingTypeField = ""
                PendingTypeFieldLength = 0
                PendingTypeFieldLine = 0
                PendingTypeFieldOverflow = 0
                Continue Do
            End If

            If ProjectIndexLineContinues(CodeUpper) Then
                Work = ProjectIndexRemoveContinuation(CodeUpper)
                PendingTypeField = Space( _
                    PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES _
                )
                PendingTypeFieldLength = Len(Work)

                If PendingTypeFieldLength > _
                   PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES Then
                    PendingTypeFieldLength = _
                        PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES
                    PendingTypeFieldOverflow = -1
                    AddFinding FilePath, LineNumber, 1, "FBL002", _
                        SEVERITY_WARNING, "readability", _
                        "Continued type field exceeds project-index capacity."
                End If

                Work = Left(Work, PendingTypeFieldLength)
                Mid(PendingTypeField, 1, Len(Work)) = Work
                PendingTypeFieldLine = LineNumber
                Continue Do
            End If

            ProjectIndexAddConstNames CodeUpper, FilePath, LineNumber
            ProjectIndexAddTypeFieldNames CodeUpper, FilePath, LineNumber
            Continue Do
        End If

        If StartsWithText(CodeUpper, "TYPE ") Or StartsWithText(CodeUpper, "UNION ") Then
            If ProjectIndexLineContinues(CodeUpper) Then
                Work = ProjectIndexRemoveContinuation(CodeUpper)
                PendingTypeHeader = Space( _
                    PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES _
                )
                PendingTypeHeaderLength = Len(Work)

                If PendingTypeHeaderLength > _
                   PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES Then
                    PendingTypeHeaderLength = _
                        PROJECT_INDEX_MAX_CONTINUED_TYPE_HEADER_BYTES
                    PendingTypeHeaderOverflow = -1
                    AddFinding FilePath, LineNumber, 1, "FBL002", _
                        SEVERITY_WARNING, "readability", _
                        "Continued type header exceeds project-index capacity."
                End If

                Work = Left(Work, PendingTypeHeaderLength)
                Mid(PendingTypeHeader, 1, Len(Work)) = Work
                PendingTypeHeaderLine = LineNumber
                Continue Do
            End If

            NameText = ProjectIndexFirstIdentifier(Mid(CodeUpper, InStr(CodeUpper, " ") + 1))
            ProjectIndexAdd NameText, "TYPE", FilePath, LineNumber

            If InStr(CodeUpper, " AS ") <> 0 Then
                ' Check for "type T as U" alias
                Dim As String AliasTarget = ProjectIndexLastIdentifier(CodeUpper)
                If Len(AliasTarget) <> 0 And AliasTarget <> NameText Then
                    ProjectIndexAdd NameText, "TYPE", FilePath, LineNumber
                End If
                Continue Do
            End If
            InTypeBlock = -1
            Continue Do
        End If

        If StartsWithText(CodeUpper, "NAMESPACE ") Then
            NameText = ProjectIndexFirstIdentifier(Mid(CodeUpper, 11))
            If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "NAMESPACE", FilePath, LineNumber
            Continue Do
        End If

        If StartsWithText(CodeUpper, "SUITE(") Or StartsWithText(CodeUpper, "SUITE (") Then
            NameText = ProjectIndexFirstIdentifier(Mid(CodeUpper, InStr(CodeUpper, "(") + 1))
            If Len(NameText) <> 0 Then ProjectIndexAdd NameText, "NAMESPACE", FilePath, LineNumber
            Continue Do
        End If

        If StartsWithText(CodeUpper, "END FUNCTION") Or StartsWithText(CodeUpper, "END SUB") Then
            If Len(CurrentFunctionName) <> 0 Then
                ProjectIndexFinishFunctionDefinition CurrentFunctionName, _
                    CurrentFunctionHasPersistentWrite
            End If

            InRoutine = 0
            CurrentFunctionName = ""
            CurrentFunctionStaticNames = ""
            CurrentFunctionStaticNameCount = 0
            CurrentFunctionHasPersistentWrite = 0
            Continue Do
        End If

        If InRoutine <> 0 AndAlso Len(CurrentFunctionName) <> 0 Then
            ProjectIndexCollectRoutineStaticNames CodeUpper, _
                CurrentFunctionStaticNames, _
                CurrentFunctionStaticNameCount
            If ProjectIndexRoutineLineWritesStatic(CodeUpper, _
                CurrentFunctionStaticNames) Then
                CurrentFunctionHasPersistentWrite = -1
            End If
        End If

        Work = ProjectIndexStripRoutineModifiers(CodeUpper)

        ' Inside a Function, "Function = value" assigns the result; it is not a new declaration.
        If InRoutine = 0 AndAlso _
           (StartsWithText(Work, "DECLARE FUNCTION ") Or _
            StartsWithText(Work, "DECLARE SUB ") Or _
            StartsWithText(Work, "FUNCTION ") Or _
            StartsWithText(Work, "SUB ")) Then
            SignatureUpper = CodeUpper

            Do While ProjectIndexLineContinues(SignatureUpper) And _
                SourceReaderEof(Reader) = 0
                SignatureUpper = ProjectIndexRemoveContinuation(SignatureUpper)
                SourceReaderLineInput Reader, LineText
                LineNumber += 1
                ' A declaration signature contains only its continued source lines. FB-LINTER: DISABLE-NEXT-LINE FBL503
                SignatureUpper += " " + TrimUpperCode(LineText)
            Loop

            Work = ProjectIndexStripRoutineModifiers(SignatureUpper)

            If StartsWithText(Work, "DECLARE FUNCTION ") Or StartsWithText(Work, "FUNCTION ") Then
                NameText = ProjectIndexNameAfter(Work, "FUNCTION ")
            Else
                NameText = ProjectIndexNameAfter(Work, "SUB ")
            End If

            ProjectIndexAdd NameText, "PROC", FilePath, LineNumber
            ProjectIndexMarkRoutineHeader NameText
            ProjectIndexSetParamModes NameText, _
                ProjectIndexSignatureParamModes(SignatureUpper)

            If StartsWithText(Work, "FUNCTION ") Or StartsWithText(Work, "SUB ") Then
                InRoutine = -1
                If StartsWithText(Work, "FUNCTION ") Then
                    CurrentFunctionName = NameText
                    CurrentFunctionStaticNames = ""
                    CurrentFunctionStaticNameCount = 0
                    CurrentFunctionHasPersistentWrite = 0
                Else
                    CurrentFunctionName = ""
                End If
            End If

            Continue Do
        End If

        If InRoutine = 0 Then
            ProjectIndexAddConstNames CodeUpper, FilePath, LineNumber
            ProjectIndexAddSharedDimNames CodeUpper, FilePath, LineNumber
            ProjectIndexAddExternNames CodeUpper, FilePath, LineNumber

            If StartsWithText(CodeUpper, "CONST ") And _
               ProjectIndexLineContinues(CodeUpper) Then
                InConstContinuation = -1
            End If
        End If
    Loop

    SourceReaderClose Reader
End Sub

Sub ProjectIndexScanFileRecursive(ByRef FilePath As String, _
    ByVal IncludeDepth As Integer, ByVal IncomingConditionalEdge As Integer)

    Dim As Integer NewCapacity
    Dim As Integer ActiveIndex
    Dim As String PathKey

    If IncludeDepth > 64 Then Exit Sub
    If IncludeDepth > 0 AndAlso ProjectIndexPathIsSystemInclude(FilePath) Then Exit Sub
    If ProjectIndexAlreadyScanned(FilePath) Then Exit Sub

    If ProjectIndexActiveIncludePathCount >= _
       ProjectIndexActiveIncludePathCapacity Then
        NewCapacity = (ProjectIndexActiveIncludePathCapacity * 2) + 64
        ReDim Preserve ProjectIndexActiveIncludePathKeys( _
            0 To NewCapacity - 1) As String
        ReDim Preserve ProjectIndexActiveIncludeConditionalCounts( _
            0 To NewCapacity - 1) As Integer
        ProjectIndexActiveIncludePathCapacity = NewCapacity
    End If

    ActiveIndex = ProjectIndexActiveIncludePathCount
    PathKey = ProjectIndexPathKey(FilePath)
    ProjectIndexActiveIncludePathKeys(ActiveIndex) = PathKey

    If ActiveIndex = 0 Then
        ProjectIndexActiveIncludeConditionalCounts(ActiveIndex) = 0
    Else
        ProjectIndexActiveIncludeConditionalCounts(ActiveIndex) = _
            ProjectIndexActiveIncludeConditionalCounts(ActiveIndex - 1) + _
            IIf(IncomingConditionalEdge = 0, 0, 1)
    End If

    ProjectIndexActiveIncludePathCount += 1

    ProjectIndexRememberScanned FilePath
    ProjectIndexScanFile FilePath
    ProjectIndexActiveIncludePathCount -= 1
End Sub

Sub ProjectIndexBuild()
    Dim As Integer I

    ReDim ProjectIndexEntries(0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As ProjectIndexEntry
    ProjectIndexEntryCount = 0
    ProjectIndexReady = 0
    ReDim ProjectIndexScannedPaths(0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As String
    ReDim ProjectIndexScannedPathHashNext( _
        0 To PROJECT_INDEX_INITIAL_CAPACITY - 1) As Integer
    ProjectIndexScannedPathCount = 0
    ReDim ProjectIndexScannedPathHashHeads( _
        0 To PROJECT_INDEX_SCANNED_PATH_HASH_SIZE - 1) As Integer
    ReDim ProjectIndexHashHeads(0 To PROJECT_INDEX_HASH_SIZE - 1) As Integer
    ReDim ProjectIndexActiveIncludePathKeys( _
        0 To PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY - 1) As String
    ReDim ProjectIndexActiveIncludeConditionalCounts( _
        0 To PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY - 1) As Integer
    ProjectIndexActiveIncludePathCount = 0
    ProjectIndexActiveIncludePathCapacity = _
        PROJECT_INDEX_INCLUDE_STACK_INITIAL_CAPACITY
    ReDim ProjectIndexFindCacheKeys(0 To PROJECT_INDEX_FIND_CACHE_SIZE - 1) _
        As String
    ReDim ProjectIndexIncludeCacheKeys( _
        0 To PROJECT_INDEX_INCLUDE_CACHE_SIZE - 1) As String
    ReDim ProjectIndexIncludeCacheValues( _
        0 To PROJECT_INDEX_INCLUDE_CACHE_SIZE - 1) As String

    ProjectIndexLoadFbcCommandTable
    ProjectIndexScanFbcGlobals

    For I = 0 To SourcePathCount - 1
        ProjectIndexScanFileRecursive SourcePaths(I), 0, 0
    Next I

    ProjectIndexReady = -1
End Sub
#EndIf

' end of fb_linter_project_index.bi
