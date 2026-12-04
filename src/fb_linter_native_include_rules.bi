' Project: fb-linter
' File: fb_linter_native_include_rules.bi
' Purpose: Review actual include directives, file loads and dependencies.
' Responsibilities: Invocation-local history, host identity and active cycles.
' This file intentionally does NOT evaluate directives or remove include lines.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_INCLUDE_RULES_BI
#Define FB_LINTER_NATIVE_INCLUDE_RULES_BI

#Ifdef __FB_WIN32__
#Include Once "fb_linter_native_paths.bi"
Type NativeIncludeFinalPath As Function Stdcall(ByVal As HANDLE, ByVal As LPWSTR, _
    ByVal As DWORD, ByVal As DWORD) As DWORD
#Else
#Include Once "crt/stdlib.bi"
Extern "c"
    Declare Function NativeIncludeRealPath Alias "realpath"(ByVal As Const ZString Ptr, _
        ByVal As ZString Ptr) As ZString Ptr
End Extern
#EndIf

' Bounds are consumer storage/work policy, not limits on accepted FB programs.
' A refusal discards this entire family's pending findings.
Const NATIVE_INCLUDE_ROW_LIMIT As LongInt = SCHEMA27_ROW_LIMIT
Const NATIVE_INCLUDE_EVENT_LIMIT As Integer = 100000
Const NATIVE_INCLUDE_KEY_LIMIT As LongInt = 8388608
Const NATIVE_INCLUDE_WORK_LIMIT As LongInt = 268435456

Type NativeIncludeNode
    Path As String
    PathKey As String
    CanonicalPath As String
    FirstEdge As Integer
    LastEdge As Integer
    OpenCount As Integer
    VisibleOpenCount As Integer
    FirstOpen As Integer
    Color As Integer
    IsSystem As Integer
End Type

Type NativeIncludeEvent
    RowIndex As LongInt
    ParentNode As Integer
    TargetNode As Integer
    NextEdge As Integer
    Opened As Integer
    Excluded As Integer
    Suppressed As Integer
    Site As FormalSpanFinding
End Type

Type NativeIncludeHistory
    KeyText As String
    EventIndex As Integer
    NextHash As Integer
End Type

' All tables and OS handles are owned by one synchronous root analysis.
' Windows names follow the compiler host, not the selected target ABI.
Function NativeIncludeCanonicalPath(ByRef FilePath As String, ByRef FailureText As String, ByVal RequireDirectory As Integer = 0) As String
    If Len(FilePath) = 0 OrElse InStr(FilePath, Chr(0)) Then
        FailureText = "include host path is invalid": Return ""
    End If
#Ifdef __FB_WIN32__
    ' Resolve the opened handle rather than normalizing a spelling. Reparse
    ' points are followed; no access to file contents is requested here.
    ' Dynamic lookup permits an honest refusal on hosts without this API.
    ' Windows declares dynamically loaded APIs through a generic FARPROC.
    ' Convert through Any Ptr before applying the documented signature.
    Dim As Any Ptr FinalPathAddress = CPtr(Any Ptr, _
        GetProcAddress(GetModuleHandleA("kernel32.dll"), "GetFinalPathNameByHandleW"))
    Dim As NativeIncludeFinalPath FinalPath = _
        CPtr(NativeIncludeFinalPath, FinalPathAddress)
    If FinalPath = 0 Then FailureText = "include canonical-path API is unavailable": Return ""
    ' Semantic paths can contain UTF-8 even when the current ANSI code page
    ' cannot represent the name. Use the same checked conversion as streams.
    Dim As UShort PathUnits(Any)
    If FblintPathWindowsUnits(FilePath, PathUnits()) = 0 Then
        FailureText = "include host path cannot be converted": Return ""
    End If
    ' Directory roots use the same checked wide-path resolver. Win32 requires
    ' backup semantics to open a directory handle for metadata-only queries.
    Dim As DWORD OpenFlags = FILE_ATTRIBUTE_NORMAL
    If RequireDirectory Then OpenFlags Or= FILE_FLAG_BACKUP_SEMANTICS
    Dim As HANDLE FileHandle = CreateFileW(Cast(WString Ptr, @PathUnits(0)), 0, _
        FILE_SHARE_READ Or FILE_SHARE_WRITE Or FILE_SHARE_DELETE, 0, OPEN_EXISTING, OpenFlags, 0)
    If FileHandle = INVALID_HANDLE_VALUE Then FailureText = "include host file cannot be opened": Return ""
    If RequireDirectory Then
        Dim As BY_HANDLE_FILE_INFORMATION Information
        If GetFileInformationByHandle(FileHandle, @Information) = 0 OrElse (Information.dwFileAttributes And FILE_ATTRIBUTE_DIRECTORY) = 0 Then
            CloseHandle(FileHandle)
            FailureText = "include host root is not an accessible directory": Return ""
        End If
    End If
    ' Win32 counts UTF-16 units, including space for the terminator, rather
    ' than bytes. A result at the capacity is a required size, not a path.
    Const PathCapacity As DWORD = 32768
    Dim As UShort ResolvedUnits(Any)
    ReDim ResolvedUnits(0 To PathCapacity - 1)
    Dim As DWORD PathLength = FinalPath(FileHandle, Cast(WString Ptr, @ResolvedUnits(0)), PathCapacity, 0)
    Dim As Integer Closed = CloseHandle(FileHandle)
    If Closed = 0 OrElse PathLength = 0 OrElse PathLength >= PathCapacity Then
        FailureText = "include canonical host path is unavailable": Return ""
    End If
    ' Return a lossless UTF-8 view to the existing identity tables. Converting
    ' through a BASIC WString assignment would use the host ANSI code page.
    Dim As Long ByteCount = WideCharToMultiByte(CP_UTF8, 0, Cast(WString Ptr, @ResolvedUnits(0)), PathLength, 0, 0, 0, 0)
    If ByteCount < 1 OrElse ByteCount > 32767 * 4 Then
        FailureText = "include canonical host path cannot be encoded": Return ""
    End If
    Dim As String ResultText = Space(ByteCount)
    If WideCharToMultiByte(CP_UTF8, 0, Cast(WString Ptr, @ResolvedUnits(0)), PathLength, _
       StrPtr(ResultText), ByteCount, 0, 0) <> ByteCount Then
        FailureText = "include canonical host path cannot be encoded": Return ""
    End If
    If Left(ResultText, 8) = "\\?\UNC\" Then
        ResultText = "\\" + Mid(ResultText, 9)
    ElseIf Left(ResultText, 4) = "\\?\" Then
        ResultText = Mid(ResultText, 5)
    End If
    Return ReplaceAll(ResultText, "/", "\")
#Else
    ' POSIX realpath(NULL) allocates its result. Preserve case and significant
    ' whitespace, and free the returned buffer on the successful path.
    Dim As ZString Ptr ResolvedPath = NativeIncludeRealPath(StrPtr(FilePath), 0)
    If ResolvedPath = 0 Then FailureText = "include canonical host path is unavailable": Return ""
    Dim As String ResultText = *ResolvedPath
    free ResolvedPath
    If RequireDirectory Then
        Dim As Integer AttributesEntry = fbGetAttr(ResultText)
        If AttributesEntry = -1 OrElse (AttributesEntry And fbDirectory) = 0 Then
            FailureText = "include host root is not an accessible directory": Return ""
        End If
    End If
    Return ResultText
#EndIf
End Function

' An explicit composition note is an ASCII policy marker. Search the same
' verified bytes used for locations, with the file's compiler-observed encoding.
' Requiring code-unit alignment prevents a match across unrelated wide chars.
Private Function NativeIncludeSourceNote(ByRef SourceBytes As String, ByRef EncodingText As String, ByRef NoteText As String) As Integer
    Dim As String EncodedNote
    Dim As Integer UnitWidth = 1, BigEndian
    Select Case EncodingText
    Case "utf-16le": UnitWidth = 2
    Case "utf-16be": UnitWidth = 2: BigEndian = -1
    Case "utf-32le": UnitWidth = 4
    Case "utf-32be": UnitWidth = 4: BigEndian = -1
    End Select
    For Position As Integer = 1 To Len(NoteText)
        Dim As String CharacterText = Mid(NoteText, Position, 1)
        If BigEndian Then EncodedNote += String(UnitWidth - 1, Chr(0))
        EncodedNote += CharacterText
        If BigEndian = 0 Then EncodedNote += String(UnitWidth - 1, Chr(0))
    Next Position
    Dim As String UpperBytes = UCase(SourceBytes)
    Dim As Integer Position = InStr(UpperBytes, EncodedNote)
    Do While Position > 0
        If (Position - 1) Mod UnitWidth = 0 Then Return -1
        Position = InStr(Position + 1, UpperBytes, EncodedNote)
    Loop
    Return 0
End Function

Function NativeIncludeCanonicalKey(ByRef CanonicalPath As String) As String
#Ifdef __FB_WIN32__
    Return UCase(CanonicalPath)
#Else
    Return CanonicalPath
#EndIf
End Function

' -------------------------------------------------------------------------
' Configured exemptions use case-sensitive regex search, like LLVM's policy
' -------------------------------------------------------------------------

Function NativeIncludeRegexCompile(ByRef ValueText As String, ByRef FailureText As String) As pcre2_code Ptr
    If Len(ValueText) > 4096 OrElse InStr(ValueText, Chr(0)) Then
        FailureText = "ignored include regex list exceeds 4096 bytes": Return 0
    End If
    Dim As Integer Position = 1, NextSeparator, PatternCount
    Dim As String PatternText, PartText
    Do
        NextSeparator = InStr(Position, ValueText, ";")
        If NextSeparator = 0 Then NextSeparator = Len(ValueText) + 1
        PartText = Trim(Mid(ValueText, Position, NextSeparator - Position))
        If Len(PartText) Then
            PatternCount += 1
            If PatternCount > 32 Then FailureText = "ignored include regex list exceeds 32 patterns": Return 0
            If Len(PatternText) Then PatternText += "|"
            PatternText += "(?:" + PartText + ")"
        End If
        Position = NextSeparator + 1
    Loop While NextSeparator <= Len(ValueText)
    If PatternCount = 0 Then PatternText = "(?!)"
    Dim As Long ErrorCode
    Dim As UInteger ErrorOffset
    Dim As pcre2_compile_context Ptr Context = pcre2_compile_context_create(0)
    If Context = 0 Then FailureText = "include regex allocation failed": Return 0
    pcre2_set_parens_nest_limit Context, 64
    Dim As pcre2_code Ptr Compiled = pcre2_compile(StrPtr(PatternText), Len(PatternText), _
        PCRE2_UTF Or PCRE2_UCP Or PCRE2_NEVER_BACKSLASH_C, @ErrorCode, @ErrorOffset, Context)
    pcre2_compile_context_free Context
    If Compiled = 0 Then FailureText = "invalid ignored include regex at byte " + LTrim(Str(ErrorOffset + 1))
    Return Compiled
End Function

Function NativeIncludeValidateRegex(ByRef OriginText As String, ByRef ValueText As String) As String
    Dim As String FailureText
    Dim As pcre2_code Ptr Compiled = NativeIncludeRegexCompile(ValueText, FailureText)
    If Compiled = 0 Then Print "fb-linter: "; OriginText; ": "; FailureText: End 2
    pcre2_code_free Compiled
    Return ValueText
End Function

Function NativeIncludeIgnored(ByRef State As NoteRegexState, ByRef Requested As String, _
    ByRef CanonicalPath As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IncludeIsRepeatable(Requested) OrElse IncludeIsRepeatable(CanonicalPath) Then Return -1
    If Len(Options.IgnoredIncludeFilesRegex) = 0 Then Return 0
    For Pass As Integer = 0 To 1
        Dim As String SubjectText = IIf(Pass = 0, Requested, CanonicalPath)
        WorkLeft -= CLngInt(Len(SubjectText) + 1) * (Len(Options.IgnoredIncludeFilesRegex) + 1)
        If WorkLeft < 0 Then FailureText = "include regex work budget exceeded": Return 0
        Dim As Long MatchResult = pcre2_match(State.Compiled, StrPtr(SubjectText), Len(SubjectText), _
            0, 0, State.Matches, State.Context)
        If MatchResult = PCRE2_ERROR_NOMATCH Then Continue For
        If MatchResult <= 0 Then FailureText = "include regex matching failed": Return 0
        Return -1
    Next Pass
    Return 0
End Function

' -------------------------------------------------------------------------
' Compiler-owned physical filenames or the actual invoking macro
' -------------------------------------------------------------------------

Function NativeIncludeSite(ByVal EventRow As LongInt, ByVal MacroRow As LongInt, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = Schema27Find("LOC", "include", Schema27Value(EventRow, 1), "directive")
    If LocationRow = 0 Then
        ' Macro-expanded filenames have no literal filename range. The native
        ' attempt identifies a real invocation, not a guessed line in its body.
        If MacroRow > 0 AndAlso Schema27Value(MacroRow, 4) = Schema27Value(EventRow, 2) AndAlso _
           Schema27Number(MacroRow, 11) = Schema27Number(EventRow, 8) Then
            Dim As FormalSpanFinding OneSite(0 To 0)
            If DeniedApiMacroSite(Schema27Number(MacroRow, 1), LocationRow, OneSite(0).NameText, WorkLeft, FailureText) = 0 Then Return 0
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            Site = OneSite(0): Return -1
        End If
        ' Command-line preincludes intentionally have no written directive.
        If Len(Schema27Value(EventRow, 7)) = 0 Then
            Dim As LongInt ParentRow = Schema27Find("SRC", Schema27Value(EventRow, 2))
            Site.Path = Schema27Value(Schema27Find("FILE", Schema27Value(ParentRow, 3)), 2)
            Site.LineNumber = 1: Site.ColumnNumber = 1: Return -1
        End If
        FailureText = "include invocation origin is unavailable": Return 0
    End If
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
        FailureText = "include physical filename range is unavailable": Return 0
    End If
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    If EndByte <= Cursor.Offset OrElse EndByte > Cursor.Limit Then
        FailureText = "include physical filename range is invalid": Return 0
    End If
    Cursor.Limit = EndByte
    Site.Path = Schema27Value(Cursor.FileRow, 2)
    Site.LineNumber = Cursor.LineNumber: Site.ColumnNumber = Cursor.ColumnNumber + 1
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(LocationRow, 7) OrElse Cursor.ColumnNumber <> Schema27Number(LocationRow, 8) Then
        FailureText = "include bytes disagree with physical coordinates": Return 0
    End If
    Return -1
End Function

Function NativeIncludeHistoryAt(ByRef KeyText As String, ByVal EventIndex As Integer, _
    History() As NativeIncludeHistory, Heads() As Integer, ByRef HistoryCount As Integer, _
    ByRef KeyBytes As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Bucket = Schema27Bucket(KeyText), EntryIndex = Heads(Bucket)
    WorkLeft -= Len(KeyText) + 1
    Do While EntryIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "include history work budget exceeded": Return 0
        If History(EntryIndex).KeyText = KeyText Then Return History(EntryIndex).EventIndex
        EntryIndex = History(EntryIndex).NextHash
    Loop
    If HistoryCount >= NATIVE_INCLUDE_EVENT_LIMIT * 2 OrElse Len(KeyText) > NATIVE_INCLUDE_KEY_LIMIT - KeyBytes Then
        FailureText = "include history storage budget exceeded": Return 0
    End If
    HistoryCount += 1: KeyBytes += Len(KeyText)
    If HistoryCount > UBound(History) Then ReDim Preserve History(0 To (UBound(History) * 2) + 1)
    History(HistoryCount).KeyText = KeyText: History(HistoryCount).EventIndex = EventIndex
    History(HistoryCount).NextHash = Heads(Bucket): Heads(Bucket) = HistoryCount
    Return 0
End Function

Sub NativeIncludeQueue(ByRef Site As FormalSpanFinding, ByRef RuleId As String, ByRef MessageText As String, _
    Pending() As FormalSpanFinding, Rules() As String, Messages() As String, ByRef PendingCount As Integer)
    PendingCount += 1
    If PendingCount > UBound(Pending) Then
        Dim As Integer NewCapacity = (UBound(Pending) * 2) + 1
        ReDim Preserve Pending(0 To NewCapacity): ReDim Preserve Rules(0 To NewCapacity)
        ReDim Preserve Messages(0 To NewCapacity)
    End If
    Pending(PendingCount) = Site: Rules(PendingCount) = RuleId: Messages(PendingCount) = MessageText
End Sub

' -------------------------------------------------------------------------
' One native invocation stream; independent literal, load and graph policies
' -------------------------------------------------------------------------

Sub RunNativeIncludeRuleChecks(ByRef RootPath As String)
    Dim As Integer CheckImplementations = RuleIsEnabled("FBL-INC-002", "inc")
    Dim As Integer CheckImplementationReview = RuleIsEnabled("FBL950", "preprocessor")
    Dim As Integer AnyImplementation = CheckImplementations Or CheckImplementationReview
    Dim As Integer CheckDuplicates = (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-INC-003", "inc") OrElse RuleIsEnabled("FBL-INC-004", "inc"))
    Dim As Integer CheckLoads = (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-INC-012", "inc")
    Dim As Integer CheckCycles = RuleIsEnabled("FBL-INC-011", "inc")
    Dim As Integer CheckSelf = (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-INC-013", "inc")
    If (AnyImplementation = 0 AndAlso CheckDuplicates = 0 AndAlso CheckLoads = 0 AndAlso CheckCycles = 0 AndAlso CheckSelf = 0) OrElse _
       Options.SemanticAnalysis = 0 OrElse LCase(Right(RootPath, 4)) <> ".bas" Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27Count("M") <> 1 OrElse _
       Schema27RowCount > NATIVE_INCLUDE_ROW_LIMIT OrElse _
       IncludeDependenciesComplete = 0 OrElse Schema27Count("INC") > NATIVE_INCLUDE_EVENT_LIMIT Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: complete native include observations unavailable for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = NATIVE_INCLUDE_WORK_LIMIT, ByteCount, KeyBytes
    Dim As Integer FileCount, NodeCount, EventCount, PendingCount, HistoryCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As NoteRegexState RegexState
    RegexState.Compiled = NativeIncludeRegexCompile(Options.IgnoredIncludeFilesRegex, FailureText)
    If RegexState.Compiled <> 0 Then
        RegexState.Matches = pcre2_match_data_create_from_pattern(RegexState.Compiled, 0)
        RegexState.Context = pcre2_match_context_create(0)
        If RegexState.Matches = 0 OrElse RegexState.Context = 0 Then FailureText = "include regex allocation failed"
        If Len(FailureText) = 0 Then
            pcre2_set_match_limit RegexState.Context, 100000
            pcre2_set_recursion_limit RegexState.Context, 256
        End If
    End If
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As NativeIncludeNode Nodes(Any)
    Dim As NativeIncludeEvent Events(Any)
    Dim As NativeIncludeHistory History(Any)
    Dim As Integer HistoryHeads(0 To SCHEMA27_HASH_SIZE - 1)
    Dim As String CapturedPaths(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer CapturedNodes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt FileNodes(Any), SourceNodes(Any), SourceEpochs(Any), SourceMacros(Any), PendingOpens(Any)
    ReDim Nodes(0 To FileCount): ReDim Events(0 To Schema27Count("INC")): ReDim History(0 To 63)
    ReDim FileNodes(0 To Schema27RowCount): ReDim SourceNodes(0 To Schema27RowCount)
    ReDim SourceEpochs(0 To Schema27RowCount): ReDim SourceMacros(0 To Schema27RowCount)
    ReDim PendingOpens(0 To Schema27RowCount)
    Dim As UByte ImplementationAllowed(0 To Schema27RowCount)
    Dim As UByte FileImplementationAllowed(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Rules(Any), Messages(Any)
    ReDim Pending(0 To 63): ReDim Rules(0 To 63): ReDim Messages(0 To 63)
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 1 To FileCount
        If Len(FailureText) Then Exit For
        Dim As String FilePath = Schema27Value(VerifiedFiles(Slot), 2)
        ' Cache only an identical captured spelling. Lexically erasing ..
        ' before resolving a symbolic-link directory can merge different files.
        CapturedPaths(Slot) = FilePath
        If AnyImplementation Then
            ' This is an explicit source policy note, not evidence about
            ' program behavior. Its bytes belong to the verified revision.
            WorkLeft -= Len(SourceBytes(Slot)) + 1
            FileImplementationAllowed(Slot) = (NativeIncludeSourceNote(SourceBytes(Slot), Schema27Value(VerifiedFiles(Slot), 5), "FBLINT-ALLOW-BAS-INCLUDES") <> 0)
        End If
        Dim As Integer EarlierSlot
        For Previous As Integer = 1 To Slot - 1
            WorkLeft -= 1
            If CapturedPaths(Previous) = CapturedPaths(Slot) Then EarlierSlot = Previous: Exit For
        Next Previous
        If EarlierSlot > 0 Then
            CapturedNodes(Slot) = CapturedNodes(EarlierSlot)
        Else
            Dim As String CanonicalPath = NativeIncludeCanonicalPath(FilePath, FailureText)
            If Len(FailureText) Then Exit For
            Dim As String CanonicalKey = NativeIncludeCanonicalKey(CanonicalPath)
            Dim As Integer NodeIndex
            For Index As Integer = 1 To NodeCount
                WorkLeft -= 1
                If Nodes(Index).PathKey = CanonicalKey Then NodeIndex = Index: Exit For
            Next Index
            If NodeIndex = 0 Then
                NodeCount += 1: NodeIndex = NodeCount
                Nodes(NodeIndex).Path = FilePath: Nodes(NodeIndex).PathKey = CanonicalKey
                Nodes(NodeIndex).CanonicalPath = CanonicalPath
                Nodes(NodeIndex).IsSystem = ProjectIndexPathIsSystemInclude(FilePath) Or _
                    ProjectIndexPathIsSystemInclude(CanonicalPath)
            End If
            CapturedNodes(Slot) = NodeIndex
        End If
        FileNodes(VerifiedFiles(Slot)) = CapturedNodes(Slot)
    Next Slot
    For RowIndex As LongInt = 1 To Schema27RowCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "include observation work budget exceeded": Exit For
        Dim As String TagText = FblintTsvField(Schema27LineText(RowIndex), 0)
        Dim As LongInt SourceRow
        Select Case TagText
        Case "SRC"
            Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(RowIndex, 3))
            SourceNodes(RowIndex) = FileNodes(FileRow)
            If SourceNodes(RowIndex) = 0 Then FailureText = "include source file identity is unavailable": Exit For
            For Slot As Integer = 1 To FileCount
                WorkLeft -= 1
                If VerifiedFiles(Slot) = FileRow Then ImplementationAllowed(RowIndex) = FileImplementationAllowed(Slot): Exit For
            Next Slot
            SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 2))
            If SourceRow > 0 Then
                Dim As Integer OpeningIndex = PendingOpens(SourceRow)
                If OpeningIndex < 1 OrElse Events(OpeningIndex).TargetNode <> SourceNodes(RowIndex) Then
                    FailureText = "opened include lacks its native directive receipt": Exit For
                End If
                PendingOpens(SourceRow) = 0
            End If
        Case "ML"
            SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
            Select Case Schema27Value(RowIndex, 3)
            Case "define", "identical", "undef", "undef-missing": SourceEpochs(SourceRow) += 1
            End Select
            ' Android single-unit packaging is an existing explicit exemption.
            ' Only an actual active definition grants it, not an inactive line.
            If Schema27Value(RowIndex, 3) = "define" AndAlso Left(Schema27Value(RowIndex, 6), 11) = "FB_ANDROID_" Then ImplementationAllowed(SourceRow) = 1
        Case "MI"
            If Schema27Value(RowIndex, 2) = "0" AndAlso Schema27Value(RowIndex, 7) = "normal" Then _
                SourceMacros(Schema27Find("SRC", Schema27Value(RowIndex, 4))) = RowIndex
        Case "SRE"
            SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 1))
            If PendingOpens(SourceRow) <> 0 Then FailureText = "opened include has no matching source invocation": Exit For
        Case "INC"
            SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 2))
            Dim As String Outcome = Schema27Value(RowIndex, 5)
            If Outcome <> "opened" AndAlso Outcome <> "include-once" AndAlso Outcome <> "pragma-once" Then
                FailureText = "include stream contains an unsuccessful directive": Exit For
            End If
            Dim As String Requested = Schema27Value(RowIndex, 3), Resolved = Schema27Value(RowIndex, 4)
            Dim As Integer TargetNode
            For Slot As Integer = 1 To FileCount
                WorkLeft -= 1
                If CapturedPaths(Slot) = Resolved Then TargetNode = CapturedNodes(Slot): Exit For
            Next Slot
            If TargetNode = 0 Then
                ' A skipped alias need not have its own FILE row. Resolve it
                ' against the already verified canonical vertices instead.
                Dim As String CanonicalPath = NativeIncludeCanonicalPath(Resolved, FailureText)
                If Len(FailureText) Then Exit For
                Dim As String CanonicalKey = NativeIncludeCanonicalKey(CanonicalPath)
                For Index As Integer = 1 To NodeCount
                    WorkLeft -= 1
                    If Nodes(Index).PathKey = CanonicalKey Then TargetNode = Index: Exit For
                Next Index
            End If
            If TargetNode = 0 OrElse IncludeDependencyAt(Nodes(TargetNode).Path) < 0 Then
                FailureText = "include target lacks a captured opened dependency": Exit For
            End If
            EventCount += 1
            With Events(EventCount)
                .RowIndex = RowIndex: .ParentNode = SourceNodes(SourceRow): .TargetNode = TargetNode
                .Opened = (Outcome = "opened")
                .Excluded = Nodes(.ParentNode).IsSystem Or Nodes(TargetNode).IsSystem Or _
                    NativeIncludeIgnored(RegexState, Requested, Nodes(TargetNode).CanonicalPath, WorkLeft, FailureText)
                If .Opened Then
                    If PendingOpens(SourceRow) <> 0 Then FailureText = "include invocations overlap without a source receipt": Exit For
                    PendingOpens(SourceRow) = EventCount
                End If
                If Len(FailureText) Then Exit For
                If .Excluded Then Continue For
                If NativeIncludeSite(RowIndex, SourceMacros(SourceRow), .Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                If AnyImplementation AndAlso ImplementationAllowed(SourceRow) = 0 AndAlso _
                   LCase(Right(Resolved, 4)) = ".bas" AndAlso Len(Schema27Value(RowIndex, 7)) Then
                    Dim As String MessageText = "Active include resolves to implementation source '" + Resolved + "'."
                    If CheckImplementations Then _
                        NativeIncludeQueue .Site, "FBL-INC-002", MessageText, Pending(), Rules(), Messages(), PendingCount
                    If CheckImplementationReview Then _
                        NativeIncludeQueue .Site, "FBL950", MessageText, Pending(), Rules(), Messages(), PendingCount
                End If
                If CheckSelf AndAlso .ParentNode = .TargetNode Then
                    Dim As String MessageText = "Active include directly refers to its own canonical host source file '" + _
                        Nodes(TargetNode).Path + "'. Once/guard protection may prevent reinsertion; this is a self-dependency, not an indirect-cycle claim."
                    NativeIncludeQueue .Site, "FBL-INC-013", MessageText, Pending(), Rules(), Messages(), PendingCount
                End If
                If .Opened AndAlso CheckLoads Then
                    .Suppressed = ContractIncludedSuppressed(.Site.Path, .Site.LineNumber, "FBL-INC-012")
                    Nodes(TargetNode).OpenCount += 1
                    If .Suppressed = 0 Then
                        Nodes(TargetNode).VisibleOpenCount += 1
                        If Nodes(TargetNode).FirstOpen = 0 Then Nodes(TargetNode).FirstOpen = EventCount
                    End If
                End If
                If CheckCycles Then
                    If Nodes(.ParentNode).FirstEdge = 0 Then Nodes(.ParentNode).FirstEdge = EventCount
                    If Nodes(.ParentNode).LastEdge > 0 Then Events(Nodes(.ParentNode).LastEdge).NextEdge = EventCount
                    Nodes(.ParentNode).LastEdge = EventCount
                End If
            End With
            ' A physical LOC distinguishes literals from expanded path tokens,
            ' including remapped source whose logical physical flag is false.
            If CheckDuplicates AndAlso Schema27Find("LOC", "include", Schema27Value(RowIndex, 1), "directive") > 0 Then
                Dim As String ContextKey = Schema27Value(SourceRow, 1), EpochKey = LTrim(Str(SourceEpochs(SourceRow)))
                Dim As String LiteralKey = Schema27Key("include-spelling", ContextKey, EpochKey, Requested)
                Dim As String HostKey = Schema27Key("include-host", ContextKey, EpochKey, LTrim(Str(TargetNode)))
                Dim As Integer PriorLiteral = NativeIncludeHistoryAt(LiteralKey, EventCount, History(), HistoryHeads(), HistoryCount, KeyBytes, WorkLeft, FailureText)
                Dim As Integer PriorHost = NativeIncludeHistoryAt(HostKey, EventCount, History(), HistoryHeads(), HistoryCount, KeyBytes, WorkLeft, FailureText)
                Dim As Integer PreviousIndex = IIf(PriorLiteral > 0, PriorLiteral, PriorHost)
                If PreviousIndex > 0 Then
                    Dim As String MessageText = "Active include repeats a compiler-opened file or filename first included at " + _
                        Events(PreviousIndex).Site.Path + ", line " + LTrim(Str(Events(PreviousIndex).Site.LineNumber)) + _
                        "; review the duplicate directive, not an automatic removal."
                    If RuleIsEnabled("FBL-INC-004", "inc") Then _
                        NativeIncludeQueue Events(EventCount).Site, "FBL-INC-004", MessageText, Pending(), Rules(), Messages(), PendingCount
                    If PriorHost > 0 AndAlso Requested <> Schema27Value(Events(PriorHost).RowIndex, 3) AndAlso _
                       RuleIsEnabled("FBL-INC-003", "inc") Then
                        MessageText = "Alternate include spelling reaches the same canonical host file first included at " + _
                            Events(PriorHost).Site.Path + ", line " + LTrim(Str(Events(PriorHost).Site.LineNumber)) + "."
                        NativeIncludeQueue Events(EventCount).Site, "FBL-INC-003", MessageText, Pending(), Rules(), Messages(), PendingCount
                    End If
                End If
            End If
        End Select
    Next RowIndex
    If CheckLoads AndAlso Len(FailureText) = 0 Then
        For EventIndex As Integer = 1 To EventCount
            With Events(EventIndex)
                If .Excluded OrElse .Opened = 0 OrElse Nodes(.TargetNode).OpenCount < 2 Then Continue For
                If .Suppressed Then
                    ' Consume only a real repeated-load exemption, not an
                    ' unused suppression on a file which was loaded once.
                    FindingIsSuppressed .Site.Path, .Site.LineNumber, "FBL-INC-012"
                    Continue For
                End If
                If Nodes(.TargetNode).VisibleOpenCount < 2 OrElse Nodes(.TargetNode).FirstOpen = EventIndex Then Continue For
                Dim As Integer FirstIndex = Nodes(.TargetNode).FirstOpen
                Dim As String MessageText = "Compiler actually loaded '" + Nodes(.TargetNode).Path + _
                    "' more than once in this root; first loaded at " + Events(FirstIndex).Site.Path + ":" + _
                    LTrim(Str(Events(FirstIndex).Site.LineNumber)) + ". Guards/once skips are not loads; configure intentional repeats."
                NativeIncludeQueue .Site, "FBL-INC-012", MessageText, Pending(), Rules(), Messages(), PendingCount
            End With
        Next EventIndex
    End If
    ' Iterative DFS visits all observed dependency edges, not just the current
    ' include stack. Once-protected edges remain dependencies; a diamond is
    ' not a cycle. Each reachable cyclic component has a gray-target edge.
    If CheckCycles AndAlso Len(FailureText) = 0 Then
        Dim As Integer StackNodes(Any), StackEdges(Any), Depth
        ReDim StackNodes(0 To NodeCount): ReDim StackEdges(0 To NodeCount)
        For StartNode As Integer = 1 To NodeCount
            If Nodes(StartNode).Color <> 0 Then Continue For
            Depth = 1: StackNodes(Depth) = StartNode: StackEdges(Depth) = Nodes(StartNode).FirstEdge
            Nodes(StartNode).Color = 1
            Do While Depth > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "include graph work budget exceeded": Exit Do
                Dim As Integer EdgeIndex = StackEdges(Depth)
                If EdgeIndex = 0 Then
                    Nodes(StackNodes(Depth)).Color = 2: Depth -= 1: Continue Do
                End If
                StackEdges(Depth) = Events(EdgeIndex).NextEdge
                Dim As Integer TargetNode = Events(EdgeIndex).TargetNode
                If Nodes(TargetNode).Color = 0 Then
                    Depth += 1: StackNodes(Depth) = TargetNode: StackEdges(Depth) = Nodes(TargetNode).FirstEdge
                    Nodes(TargetNode).Color = 1
                ElseIf Nodes(TargetNode).Color = 1 Then
                    Dim As String MessageText = "Compiler-observed include dependency closes a cycle through '" + _
                        Nodes(TargetNode).Path + "'. Guards and include-once may prevent reinsertion but do not remove this dependency."
                    NativeIncludeQueue Events(EdgeIndex).Site, "FBL-INC-011", MessageText, Pending(), Rules(), Messages(), PendingCount
                End If
            Loop
            If Len(FailureText) Then Exit For
        Next StartNode
    End If
    NoteRegexClose RegexState
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
    Else
        For Index As Integer = 1 To PendingCount
            Dim As String CategoryText = IIf(Rules(Index) = "FBL950", "preprocessor", "inc")
            ContractReportAt RootPath, Pending(Index).Path, Pending(Index).LineNumber, _
                Pending(Index).ColumnNumber - 1, Rules(Index), CategoryText, Messages(Index)
        Next Index
    End If
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources: Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_native_include_rules.bi
