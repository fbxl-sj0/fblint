' Project: fb-linter header guard policy
' File: fb_linter_header_guard_policy.bi
' Purpose: Check physical headers against the LLVM path-derived guard convention.
' Responsibilities: Native guard ownership, exact trivia, names and atomic advice.
' This file intentionally does NOT evaluate conditions, expand macros or rename them.
#Ifndef FB_LINTER_HEADER_GUARD_POLICY_BI
#Define FB_LINTER_HEADER_GUARD_POLICY_BI

' These are per-root analysis bounds, not compiler language limits. No state
' survives a context switch. The existing source verifier owns the byte budget.
Const HEADER_GUARD_WORK_LIMIT As LongInt = 268435456
Const HEADER_GUARD_SOURCE_LIMIT As Integer = 100000

Type HeaderGuardFile
    FileRow As LongInt
    SourceRow As LongInt
    BranchRow As LongInt
    ProbeRow As LongInt
    DefinitionRow As LongInt
    EndRow As LongInt
    HasAlternative As Integer
    HasUndef As Integer
    OnceFlag As Integer
    IsHeader As Integer
End Type

' -------------------------------------------------------------------------
' Native observation closure and path convention
' -------------------------------------------------------------------------

Private Function HeaderGuardEventClosure(ByRef WorkLeft As LongInt) As Integer
    Dim As String Tags(0 To 4) = {"PPB", "PPD", "PPE", "PPT", "ML"}
    Dim As LongInt Counts(Any, Any), Receipts(Any)
    Dim As LongInt ModuleCount = Schema27Count("M")
    If ModuleCount < 1 OrElse ModuleCount > HEADER_GUARD_SOURCE_LIMIT Then Return 0
    ReDim Counts(1 To ModuleCount, 0 To 4), Receipts(1 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "counted-preprocessor-events"), 3) <> "available" Then Return 0
    Next ModuleOrdinal
    For EventSlot As Integer = 0 To 4
        Dim As LongInt RowIndex = Schema27First(Tags(EventSlot))
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then Return 0
            Counts(ModuleOrdinal, EventSlot) += 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next EventSlot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("preprocessor-event-counts:")) = "preprocessor-event-counts:" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse _
               Mid(KeyText, Len("preprocessor-event-counts:") + 1) <> LTrim(Str(ModuleOrdinal)) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Receipts(ModuleOrdinal) <> 0 OrElse FblintTsvFieldCount(Payload) <> 5 Then Return 0
            For EventSlot As Integer = 0 To 4
                Dim As LongInt CountValue
                If AssignmentInputDecimal(FblintTsvField(Payload, EventSlot), 0, CountValue) = 0 OrElse _
                   CountValue <> Counts(ModuleOrdinal, EventSlot) Then Return 0
            Next EventSlot
            Receipts(ModuleOrdinal) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Receipts(ModuleOrdinal) = 0 Then Return 0
    Next ModuleOrdinal
    Return -1
End Function

Function ParseHeaderGuardRoot(ByRef ValueText As String) As String
    ' Like compiler include directories, relative policy roots use the process
    ' working directory. Preserve lexical path identity, not a target ABI or a
    ' guessed symlink destination. The trailing separator bounds the scope.
    Dim As String RootText
    If Len(ValueText) > 0 AndAlso Len(ValueText) <= 32767 AndAlso InStr(ValueText, Chr(0)) = 0 AndAlso _
       InStr(ValueText, Chr(10)) = 0 AndAlso InStr(ValueText, Chr(13)) = 0 Then
        ' fbGetAttr rejects a trailing separator on ordinary Windows folders.
        ' Normalize it before validation, without changing the requested scope.
        Dim As String HostPath = IncludeHostPathKey(ValueText)
        If Len(HostPath) AndAlso PathIsDirectory(HostPath) Then RootText = ReplaceAll(HostPath, Chr(92), "/")
    End If
    If Len(RootText) = 0 Then
        Print "fb-linter: header-guard-root requires an existing host directory that can be resolved": End 2
    End If
    RootText = RTrim(RootText, "/")
    Return RootText + "/"
End Function

Private Function HeaderGuardCleanPath(ByRef PathText As String) As String
#Ifdef __FB_WIN32__
    ' Match LLVM's lexical dot removal while retaining component case for its
    ' historic include/clang/flang rules. ComparablePath deliberately folds
    ' Windows case and therefore cannot supply the naming-policy spelling.
    Dim As ZString * 32768 AbsolutePath
    Dim As DWORD RequiredBytes = GetFullPathNameA(StrPtr(PathText), SizeOf(AbsolutePath), @AbsolutePath, 0)
    If RequiredBytes = 0 OrElse RequiredBytes >= SizeOf(AbsolutePath) Then Return ""
    Return ReplaceAll(AbsolutePath, Chr(92), "/")
#Else
    Return IncludeHostPathKey(PathText)
#EndIf
End Function

Private Function HeaderGuardScopedPath(ByVal PathText As String) As String
    PathText = HeaderGuardCleanPath(PathText)
    If Len(Options.HeaderGuardRoot) = 0 Then Return PathText
    Dim As String PrefixText = Left(PathText, Len(Options.HeaderGuardRoot))
#Ifdef __FB_WIN32__
    If UCase(PrefixText) <> UCase(Options.HeaderGuardRoot) Then Return ""
#Else
    If PrefixText <> Options.HeaderGuardRoot Then Return ""
#EndIf
    Return Mid(PathText, Len(Options.HeaderGuardRoot) + 1)
End Function

Function HeaderGuardPreferredName(ByVal PathText As String) As String
    ' LLVM's historic include/, tools/clang/, llvm-project/, clang and flang
    ' adjustments are ordered and case-sensitive. The compiler FILE supplies
    ' the actual absolute physical path, never a #LINE display name.
    PathText = HeaderGuardScopedPath(PathText)
    If Len(PathText) = 0 Then Return ""
    Dim As Integer Position = InStrRev(PathText, "include/")
    If Position Then PathText = Mid(PathText, Position + Len("include/"))
    Position = InStrRev(PathText, "tools/clang/")
    If Position Then PathText = Mid(PathText, Position + Len("tools/"))
    Position = InStrRev(PathText, "/llvm-project/")
    If Position Then PathText = Left(PathText, Position - 1) + "/llvm/" + Mid(PathText, Position + Len("/llvm-project/"))
    Position = InStrRev(PathText, "llvm/")
    If Position Then PathText = Mid(PathText, Position)
    If Left(PathText, 5) = "clang" Then PathText = "LLVM_" + PathText
    If Left(PathText, 5) = "flang" Then PathText = "FORTRAN" + Mid(PathText, 6)
    Dim As String IdentityText = PathText
    For Index As Integer = 1 To Len(PathText)
        Dim As Integer Code = Asc(PathText, Index)
        If (Code >= 65 AndAlso Code <= 90) OrElse (Code >= 97 AndAlso Code <= 122) OrElse _
           (Code >= 48 AndAlso Code <= 57) OrElse Code = 95 Then Continue For
        ' BASIC cannot use a drive colon, Unicode byte or other punctuation
        ' in a macro name. Preserve LLVM's mapping and sanitize the remainder.
        PathText[Index - 1] = 95
    Next Index
    PathText = UCase(LTrim(PathText, "_"))
    If Len(PathText) = 0 Then PathText = "FB_HEADER"
    If Asc(PathText, 1) >= 48 AndAlso Asc(PathText, 1) <= 57 Then PathText = "FB_" + PathText
    ' FBC accepts at most 128 identifier characters. Keep a full SHA-256 suffix
    ' rather than truncating distinct long physical paths to the same name.
    If Len(PathText) > 128 Then PathText = Left(PathText, 63) + "_" + UCase(SourceRevisionDigest(IdentityText))
    Return PathText
End Function

' -------------------------------------------------------------------------
' Presentation-only physical gaps
' -------------------------------------------------------------------------

Private Function HeaderGuardScalar(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As UInteger
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "header guard source scalar unavailable"
        Return 0
    End If
    KeywordContinuationAdvance RawText, Cursor, WorkLeft, FailureText
    Return CodePoint
End Function

' Only gaps around compiler-proved directives are read here. A quote or other
' language token stops the scan; there is no source parser or condition solver.
' REM counts as trivia only at an actual compiler COM marker. This preserves
' #undef REM and avoids treating a keyword-shaped macro invocation as a comment.
Private Function HeaderGuardTrivia(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal SourceRow As LongInt, ByVal FirstByte As LongInt, ByVal LastByte As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal FirstCode As LongInt Ptr = 0) As Integer
    Dim As KeywordContinuationCursor Cursor
    KeywordContinuationEncoding FileRow, Cursor
    If FirstByte = 0 Then FirstByte = Cursor.Offset
    Cursor.Offset = FirstByte: Cursor.Limit = LastByte: Cursor.LineNumber = 1
    If FirstByte < 0 OrElse LastByte < FirstByte OrElse LastByte > Len(RawText) Then
        FailureText = "header guard trivia range unavailable": Return 0
    End If
    Dim As Integer Depth, LineComment
    Do While Cursor.Offset < Cursor.Limit AndAlso Len(FailureText) = 0
        Dim As LongInt BeforeByte = Cursor.Offset
        Dim As UInteger CodePoint = HeaderGuardScalar(RawText, Cursor, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If LineComment Then
            If CodePoint = 10 OrElse CodePoint = 13 Then LineComment = 0
            Continue Do
        End If
        Dim As KeywordContinuationCursor Lookahead = Cursor
        Dim As UInteger NextPoint
        If Cursor.Offset < Cursor.Limit Then NextPoint = HeaderGuardScalar(RawText, Lookahead, WorkLeft, FailureText)
        If CodePoint = 47 AndAlso NextPoint = 39 Then
            If Depth >= MAX_STACK_DEPTH Then FailureText = "header guard comment nesting limit exceeded": Return 0
            Depth += 1: Cursor = Lookahead
        ElseIf Depth > 0 AndAlso CodePoint = 39 AndAlso NextPoint = 47 Then
            Depth -= 1: Cursor = Lookahead
        ElseIf Depth > 0 Then
            Continue Do
        ElseIf CodePoint = 39 Then
            ' Legacy comment metacommands are not harmless outer trivia.
            ' Refuse rather than silently moving their scope inside a guard.
            If NextPoint = 36 Then FailureText = "header guard boundary contains a comment metacommand": Return 0
            LineComment = -1
        ElseIf CodePoint = 32 OrElse CodePoint = 9 OrElse CodePoint = 10 OrElse CodePoint = 13 Then
            Continue Do
        Else
            Dim As Integer IsNativeComment
            Dim As LongInt CommentRow = Schema27First("COM")
            Do While CommentRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt LocationRow = Schema27Find("LOC", "comment", Schema27Value(CommentRow, 1), "marker")
                If Schema27Value(LocationRow, 11) = "mapped" AndAlso _
                   Schema27Number(LocationRow, 4) = Schema27Number(SourceRow, 1) AndAlso _
                   Schema27Number(LocationRow, 9) = BeforeByte Then IsNativeComment = -1: Exit Do
                CommentRow = Schema27Rows(CommentRow).NextTag
            Loop
            If IsNativeComment Then
                LineComment = -1
            Else
                If FirstCode <> 0 Then *FirstCode = BeforeByte
                Return 0
            End If
        End If
    Loop
    If Depth > 0 Then FailureText = "header guard gap cuts a block comment": Return 0
    Return Len(FailureText) = 0 AndAlso WorkLeft >= 0
End Function

Private Function HeaderGuardGapCode(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal SourceRow As LongInt, ByVal FirstByte As LongInt, ByVal LastByte As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String ResultText
    Do While FirstByte < LastByte AndAlso Len(FailureText) = 0
        Dim As LongInt FirstCode = -1
        If HeaderGuardTrivia(RawText, FileRow, SourceRow, FirstByte, LastByte, WorkLeft, FailureText, @FirstCode) Then Exit Do
        If Len(FailureText) OrElse FirstCode < 0 Then Exit Do
        Dim As KeywordContinuationCursor Cursor
        KeywordContinuationEncoding FileRow, Cursor
        Cursor.Offset = FirstCode: Cursor.Limit = LastByte: Cursor.LineNumber = 1
        Dim As UInteger CodePoint = HeaderGuardScalar(RawText, Cursor, WorkLeft, FailureText)
        If CodePoint > 127 OrElse Len(ResultText) >= 16 Then Return "!other-code!"
        ResultText += Chr(CodePoint): FirstByte = Cursor.Offset
    Loop
    Return UCase(ResultText)
End Function

Private Function HeaderGuardLocation(ByVal LocationRow As LongInt, ByVal SourceRow As LongInt) As Integer
    Return LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" AndAlso _
        Schema27Number(LocationRow, 4) = Schema27Number(SourceRow, 1)
End Function

Private Function HeaderGuardDefinitionName(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal LocationRow As LongInt, ByRef NativeName As String, ByRef WrittenName As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As KeywordContinuationCursor Cursor
    KeywordContinuationEncoding FileRow, Cursor
    Cursor.Offset = Schema27Number(LocationRow, 9): Cursor.Limit = Schema27Number(LocationRow, 10)
    Cursor.LineNumber = Schema27Number(LocationRow, 5): Cursor.ColumnNumber = Schema27Number(LocationRow, 6)
    If Len(NativeName) < 1 OrElse Len(NativeName) > 128 OrElse Cursor.Offset < 0 OrElse _
       Cursor.Limit > Len(RawText) Then FailureText = "native header guard name bound unavailable": Return 0
    ' ML owns the definition, but its end may include parameters and the entire
    ' replacement body. Read only the compiler-selected name at its start.
    ' Do not parse or compare a replacement value as though it were the name.
    For Position As Integer = 1 To Len(NativeName)
        If Cursor.Offset >= Cursor.Limit Then FailureText = "native header guard name is truncated": Return 0
        Dim As UInteger CodePoint = HeaderGuardScalar(RawText, Cursor, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If CodePoint > 127 Then FailureText = "native header guard name is not an ASCII identifier": Return 0
        WrittenName += Chr(CodePoint)
    Next Position
    If UCase(WrittenName) <> UCase(NativeName) Then FailureText = "native header guard name disagrees with source": Return 0
    Return -1
End Function

Private Function HeaderGuardComment(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal EndLocation As LongInt, ByRef HasComment As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As KeywordContinuationCursor Cursor
    KeywordContinuationEncoding FileRow, Cursor
    Cursor.Offset = Schema27Number(EndLocation, 10): Cursor.Limit = Len(RawText): Cursor.LineNumber = 1
    Dim As String TailText
    Do While Cursor.Offset < Cursor.Limit AndAlso Len(FailureText) = 0
        Dim As UInteger CodePoint = HeaderGuardScalar(RawText, Cursor, WorkLeft, FailureText)
        If CodePoint = 10 OrElse CodePoint = 13 Then
            If Left(LTrim(TailText, Any Chr(9, 32)), 2) = "/'" Then TailText += Chr(10)
            Exit Do
        End If
        If CodePoint > 127 Then TailText += "?" Else TailText += Chr(CodePoint)
    Loop
    TailText = Trim(TailText, Any Chr(9, 32))
    If Left(TailText, 1) = "'" Then HasComment = -1: Return Trim(Mid(TailText, 2), Any Chr(9, 32))
    If UCase(Left(TailText, 3)) = "REM" Then HasComment = -1: Return Trim(Mid(TailText, 4), Any Chr(9, 32))
    If Left(TailText, 2) = "/'" Then
        HasComment = -1
        ' Read the actual closing block comment, not a later footer comment.
        ' Its gap was already proved balanced. Keep nested markers as content;
        ' a comment containing more than the guard name should be reviewed.
        Dim As Integer Position = 3, Depth = 1
        Do While Depth > 0 AndAlso Len(FailureText) = 0
            Do While Position < Len(TailText) AndAlso Depth > 0
                Select Case Mid(TailText, Position, 2)
                Case "/'": Depth += 1: Position += 2
                Case "'/"
                    Depth -= 1
                    If Depth = 0 Then Return Trim(Mid(TailText, 3, Position - 3), Any Chr(9, 10, 13, 32))
                    Position += 2
                Case Else: Position += 1
                End Select
            Loop
            If Cursor.Offset >= Cursor.Limit Then Exit Do
            Dim As UInteger CodePoint = HeaderGuardScalar(RawText, Cursor, WorkLeft, FailureText)
            If CodePoint > 127 Then TailText += "?" Else TailText += Chr(CodePoint)
        Loop
        FailureText = "header guard closing comment unavailable"
    End If
    Return ""
End Function

' -------------------------------------------------------------------------
' Accepted per-file guard ownership and publication
' -------------------------------------------------------------------------

Sub RunHeaderGuardPolicyChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-INC-020", "header-guard-policy") = 0 Then Exit Sub
    Dim As String FailureText
    Dim As LongInt WorkLeft = HEADER_GUARD_WORK_LIMIT
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse HeaderGuardEventClosure(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: complete counted header guard inputs unavailable for " + RootPath: Exit Sub
    End If
    Dim As SourceHeaderPolicy Policies()
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-header-policy-inputs"), 3) <> "available" Then _
            FailureText = "native once policies unavailable"
    Next ModuleOrdinal
    If IndexSourceHeaderPolicies(Policies()) = 0 Then FailureText = "native once policy closure unavailable"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As HeaderGuardFile Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Long FileSlots(Any)
    ReDim FileSlots(0 To Schema27RowCount)
    For Slot As Integer = 1 To FileCount
        Files(Slot).FileRow = VerifiedFiles(Slot): FileSlots(VerifiedFiles(Slot)) = Slot
        Dim As String FilePath = Schema27Value(VerifiedFiles(Slot), 2)
        Files(Slot).IsHeader = ProjectIndexPathIsSystemInclude(FilePath) = 0 AndAlso Len(HeaderGuardScopedPath(FilePath)) > 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("SRC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(RowIndex, 3)))
        If Slot > 0 Then
            If Files(Slot).SourceRow = 0 Then Files(Slot).SourceRow = RowIndex
            If Policies(RowIndex).OnceFlag Then Files(Slot).OnceFlag = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PPB")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(SourceRow, 3)))
        If Slot > 0 AndAlso Files(Slot).IsHeader Then
            With Files(Slot)
                If .BranchRow > 0 AndAlso Schema27Value(RowIndex, 3) = Schema27Value(.BranchRow, 1) AndAlso RowIndex <> .BranchRow Then .HasAlternative = -1
                Dim As LongInt ParentRow = Schema27Find("PPB", Schema27Value(RowIndex, 2))
                If .BranchRow = 0 AndAlso Schema27Value(RowIndex, 7) = "ifndef" AndAlso _
                   (ParentRow = 0 OrElse Schema27Value(ParentRow, 4) <> Schema27Value(RowIndex, 4)) Then
                    .BranchRow = RowIndex: .SourceRow = SourceRow
                    .EndRow = Schema27Find("PPE", Schema27Value(RowIndex, 1))
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PPT")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 3))
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(SourceRow, 3)))
        If Slot > 0 AndAlso Files(Slot).BranchRow > 0 Then
            If Schema27Value(RowIndex, 2) = Schema27Value(Files(Slot).BranchRow, 1) Then
                If Files(Slot).ProbeRow Then FailureText = "ambiguous native header guard test": Exit Do
                Files(Slot).ProbeRow = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ML")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
        Dim As Integer Slot = FileSlots(Schema27Find("FILE", Schema27Value(SourceRow, 3)))
        If Slot > 0 AndAlso SourceRow = Files(Slot).SourceRow AndAlso Files(Slot).ProbeRow > 0 Then
            With Files(Slot)
                If UCase(Schema27Value(RowIndex, 6)) = UCase(Schema27Value(.ProbeRow, 5)) Then
                    If Schema27Value(RowIndex, 3) = "define" AndAlso .DefinitionRow = 0 Then .DefinitionRow = RowIndex
                    If Schema27Value(RowIndex, 3) = "undef" Then .HasUndef = -1
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer PendingCount
    For Slot As Integer = 1 To FileCount
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        With Files(Slot)
            If .IsHeader = 0 Then Continue For
            Dim As String FilePath = Schema27Value(.FileRow, 2), PreferredName = HeaderGuardPreferredName(FilePath)
            Dim As String MessageText, CurrentName, CommentText
            Dim As Integer ReportLine = 1, ReportColumn = 1, HasComment
            If .BranchRow = 0 Then
                If .OnceFlag Then Continue For
                ' LLVM checks recognized guards in any file, but recommends
                ' adding missing guards only for configured header suffixes.
                If HeaderPathHasExtension(FilePath, Options.HeaderGuardExtensions) = 0 Then Continue For
                MessageText = "Header is missing an LLVM-style whole-file guard; use #Ifndef/#Define " + PreferredName + " or #Pragma Once."
            Else
                Dim As LongInt BeginLocation = Schema27Find("LOC", "conditional", Schema27Value(.BranchRow, 1), "directive")
                Dim As LongInt ProbeLocation = Schema27Find("LOC", "defined-probe", Schema27Value(.ProbeRow, 1), "range")
                Dim As LongInt EndLocation = Schema27Find("LOC", "conditional-end", Schema27Value(.BranchRow, 1), "directive")
                If .ProbeRow = 0 OrElse .EndRow = 0 OrElse HeaderGuardLocation(BeginLocation, .SourceRow) = 0 OrElse _
                   HeaderGuardLocation(ProbeLocation, .SourceRow) = 0 OrElse _
                   Schema27Value(EndLocation, 11) <> "mapped" Then
                    FailureText = "native header guard ownership/physical locations unavailable": Exit For
                End If
                ' A previously defined guard suppresses this physical body.
                ' As elsewhere in semantic lint, inactive definitions are not
                ' invented from source text. The selected compilation is quiet.
                If Schema27Value(.ProbeRow, 6) = "1" Then Continue For
                If LiteralSourceDecode(SourceBytes(Slot), .FileRow, ProbeLocation, CurrentName, WorkLeft, FailureText) = 0 Then Exit For
                If UCase(CurrentName) <> UCase(Schema27Value(.ProbeRow, 5)) Then FailureText = "native guard name disagrees with its physical input": Exit For
                ReportLine = Schema27Number(ProbeLocation, 5): ReportColumn = Schema27Number(ProbeLocation, 6) + 1
                Dim As Integer WholeGuard = .DefinitionRow > .BranchRow AndAlso .DefinitionRow < .EndRow AndAlso _
                    .HasAlternative = 0 AndAlso .HasUndef = 0 AndAlso _
                    Schema27Number(EndLocation, 4) = Schema27Number(.SourceRow, 1)
                If WholeGuard Then WholeGuard = (HeaderGuardGapCode(SourceBytes(Slot), .FileRow, .SourceRow, _
                    0, Schema27Number(BeginLocation, 9), WorkLeft, FailureText) = "#")
                If WholeGuard Then WholeGuard = HeaderGuardTrivia(SourceBytes(Slot), .FileRow, .SourceRow, _
                    Schema27Number(EndLocation, 10), Len(SourceBytes(Slot)), WorkLeft, FailureText)
                Dim As LongInt DefinitionLocation = Schema27Find("LOC", "macro-lifetime", Schema27Value(.DefinitionRow, 1), "range")
                Dim As String DefinitionName
                If WholeGuard Then
                    If HeaderGuardLocation(DefinitionLocation, .SourceRow) = 0 Then FailureText = "native guard definition location unavailable": Exit For
                    Dim As String NativeName = Schema27Value(.DefinitionRow, 6)
                    If HeaderGuardDefinitionName(SourceBytes(Slot), .FileRow, DefinitionLocation, NativeName, DefinitionName, WorkLeft, FailureText) = 0 Then Exit For
                    WholeGuard = (HeaderGuardGapCode(SourceBytes(Slot), .FileRow, .SourceRow, _
                        Schema27Number(ProbeLocation, 10), Schema27Number(DefinitionLocation, 9), WorkLeft, FailureText) = "#DEFINE")
                    Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(.DefinitionRow, 2))
                    ' DEFINED tests macro identity, not replacement contents or
                    ' arity. Function-like markers protect the file too. In
                    ' particular NEEDPARENS is also set on object-like defines.
                    If DefinitionRow = 0 Then FailureText = "native guard macro definition unavailable": Exit For
                End If
                If Len(FailureText) Then Exit For
                If WholeGuard = 0 Then
                    ' Once protection is an accepted alternative to an outer
                    ' macro guard. It may come from the caller or the header.
                    ' Still check a genuine whole-file guard's existing name;
                    ' otherwise common #Include Once calls hide every typo.
                    If .OnceFlag Then Continue For
                    MessageText = "Header does not follow a persistent whole-file #Ifndef/#Define layout. Review outside code/directives, alternatives or a missing/conditional definition using " + PreferredName + "."
                Else
                    CommentText = HeaderGuardComment(SourceBytes(Slot), .FileRow, EndLocation, HasComment, WorkLeft, FailureText)
                    If DefinitionName <> CurrentName OrElse (CurrentName <> PreferredName AndAlso (CurrentName <> PreferredName + "_" OrElse _
                       (HasComment AndAlso CommentText <> CurrentName))) Then
                        MessageText = "Header guard test/definition spellings '" + CurrentName + "'/'" + DefinitionName + _
                            "' do not follow LLVM path style; preferred name is " + PreferredName + "."
                    ElseIf HasComment AndAlso CommentText <> CurrentName Then
                        MessageText = "Existing #Endif guard comment does not name " + CurrentName + "."
                        ReportLine = Schema27Number(EndLocation, 5): ReportColumn = Schema27Number(EndLocation, 6) + 1
                    End If
                End If
            End If
            If Len(MessageText) Then
                Pending(PendingCount).Path = FilePath: Pending(PendingCount).LineNumber = ReportLine
                Pending(PendingCount).ColumnNumber = ReportColumn
                Pending(PendingCount).NameText = MessageText + " Optional naming policy; no automatic macro rename or insertion."
                PendingCount += 1
            End If
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "header guard work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-INC-020"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: header guard publication budget exceeded": Exit Sub
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "header-guard-policy"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_header_guard_policy.bi
