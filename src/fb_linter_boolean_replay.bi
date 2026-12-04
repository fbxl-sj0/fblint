' Project: fb-linter
' File: fb_linter_boolean_replay.bi
' Purpose: Recover macro expressions through the same compiler's expanded input.
' Responsibilities: Statement alignment, exact typed AST proof and owned queries.
' This file intentionally does NOT expand macros or reconstruct their types.
'
' Some accepted macro-only tests have no E record because their source range
' collapses inside the expansion. A compiler-preprocessed copy supplies normal
' operand records. It is usable only if the parsed statements and complete
' pre-load AST match the original model. Reporting keeps the original sites.
' New producers certify statements whose pre-folding inputs were all exported.
' Both readers verify those counts; only that proof permits original-only work.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_REPLAY_BI
#Define FB_LINTER_BOOLEAN_REPLAY_BI

Const BOOLEAN_REPLAY_NODE_LIMIT As LongInt = 1000000
Const BOOLEAN_REPLAY_TEXT_LIMIT As LongInt = 16 * 1024 * 1024
' Frame payloads repeat typed property names for every retained AST node.
' Bound them by the complete model ceiling, separately from expanded text.
Const BOOLEAN_REPLAY_PAYLOAD_LIMIT As LongInt = SCHEMA27_BYTE_LIMIT

Declare Function FixWriteVerifiedTemporaryFile(ByRef TempPath As String, ByRef RepairedText As String) As Integer

Type BooleanReplayStatement
    RowIndex As LongInt
    TokenId As LongInt
    KindText As String
    SitePath As String
    SiteLine As Integer
    SiteColumn As Integer
    ConditionalPath As String
    ConditionalLine As Integer
    ConditionalColumn As Integer
    MetricPath As String
    MetricLine As Integer
    MetricColumn As Integer
    NeedsMetric As Integer
    NeedsEager As Integer
    ' Original-only macro analysis keeps the same source statement anchors
    ' as the expanded pass. Operand completeness does not change presentation.
    OriginalReplaySites As Integer
End Type

Type BooleanReplayNode
    StatementSlot As LongInt
    ParentSlot As LongInt
    Payload As String
End Type

Type CompilerBooleanFinding
    RuleId As String
    CategoryText As String
    SitePath As String
    SiteLine As Integer
    SiteColumn As Integer
    MessageText As String
End Type


' One compiler-proved expansion result belongs to the retained context model.
' The context owner verifies the model and every physical source hash before
' each analysis. Store findings, never borrowed row indexes or model pointers.
' This single-threaded cache is bounded by the existing finding count limit.
Dim Shared ContextBooleanReplayFindings() As CompilerBooleanFinding
Dim Shared As LongInt ContextBooleanReplayCount
Dim Shared As String ContextBooleanReplayKey, ContextBooleanReplayRoot

Declare Function AppendCompilerBooleanFinding(Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByRef RuleId As String, ByRef CategoryText As String, ByRef SitePath As String, ByVal SiteLine As Integer, _
    ByVal SiteColumn As Integer, ByRef MessageText As String, ByRef FailureText As String) As Integer

Declare Function PrepareConditionalReplayOwners(Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByRef FailureText As String) As Integer
Declare Function ComparisonOriginalReplaySlots(Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByRef FailureText As String) As Integer
Declare Function AssertionAncestor(ByVal InvocationId As String, ByRef WorkLeft As LongInt) As String

Declare Function CollectCompilerBooleanFindings(ByRef RootPath As String, _
    SourceStatements() As BooleanReplayStatement, ActualStatements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal CheckMetric As Integer, ByVal CheckEager As Integer, ByVal IsReplay As Integer, _
    ByRef FailureText As String) As Integer

' -------------------------------------------------------------------------
' Exact statement and typed-node alignment, excluding source coordinates
' -------------------------------------------------------------------------

#Include Once "fb_linter_boolean_replay_enums.bi"

Function BooleanReplaySymbol(ByVal IdentityText As String, EnumOrdinals() As Long) As String
    Dim As LongInt TypeRow = Schema27Find("T", IdentityText)
    If TypeRow = 0 Then Return ""
    Dim As String NameText, OwnerText
    If Schema27Value(TypeRow, 18) = "source" Then
        NameText = Schema27Value(TypeRow, 2)
        OwnerText = Schema27Value(Schema27Find("T", Schema27Value(TypeRow, 8)), 2)
        Dim As LongInt OwnerRow = Schema27Find("T", Schema27Value(TypeRow, 8))
        If Schema27Value(OwnerRow, 3) = "enum" AndAlso Schema27Value(OwnerRow, 18) = "compiler" Then
            ' Source enum members keep their names and values, but their
            ' anonymous owner's generated name shares the temporary counter.
            OwnerText = BooleanReplayBindingType(OwnerRow, EnumOrdinals())
        End If
    End If
    ' T fields 18 and 13 contain origin and element bytes. Source bindings
    ' retain their names; enum-count or absent fields cannot identify storage.
    ' Compiler temporaries and literal storage have unstable generated names.
    ' Their graph identity is preserved by the parent/statement ordinals and
    ' exact type/payload comparisons, not by a generated-name spelling guess.
    Dim As String Result = Schema27Key("binding", Schema27Value(TypeRow, 3), NameText, OwnerText)
    Result += Schema27Key("binding-type", BooleanReplayBindingType(TypeRow, EnumOrdinals()), _
        Schema27Value(TypeRow, 10), Schema27Value(TypeRow, 13))
    Dim As LongInt ConstantRow = Schema27Find("C", "symbol", IdentityText)
    If ConstantRow > 0 Then Result += Schema27Key("binding-value", _
        Schema27Value(ConstantRow, 3), Schema27Value(ConstantRow, 4))
    Return Result
End Function

Function BooleanReplayPayload(ByVal RowIndex As LongInt, EnumOrdinals() As Long) As String
    Dim As String IdentityText = Schema27Value(RowIndex, 1)
    Dim As LongInt TypeRow = Schema27Find("NT", "node", IdentityText, "value")
    Dim As LongInt ConstantRow = Schema27Find("C", "node", IdentityText)
    Dim As String TypePayload = Schema27Value(RowIndex, 8)
    If TypeRow > 0 Then
        ' DTYPE ordinals and subtype symbol IDs can both shift in a replay parse.
        ' Keep the named T record when present; use the raw ID only as a fallback.
        Dim As String SubtypeIdentity = Schema27Value(TypeRow, 5)
        Dim As String CanonicalSubtype = BooleanReplaySymbol(SubtypeIdentity, EnumOrdinals())
        If Len(CanonicalSubtype) = 0 Then CanonicalSubtype = SubtypeIdentity
        TypePayload = Schema27Key("native-type", Schema27Value(TypeRow, 4), _
            CanonicalSubtype, Schema27Value(TypeRow, 6)) + _
            Schema27Key("native-type-details", Schema27Value(TypeRow, 7), _
            Schema27Value(TypeRow, 8), Schema27Value(TypeRow, 9)) + _
            Schema27Key("native-type-modifier", Schema27Value(TypeRow, 10))
    End If
    Dim As String Result = Schema27Key("node", Schema27Value(RowIndex, 3), _
        Schema27Value(RowIndex, 4), Schema27Value(RowIndex, 5))
    Result += Schema27Key("operator", Schema27Value(RowIndex, 6), Schema27Value(RowIndex, 7))
    Result += Schema27Key("type", TypePayload)
    Result += BooleanReplaySymbol(Schema27Value(RowIndex, 9), EnumOrdinals())
    Result += BooleanReplaySymbol(Schema27Value(RowIndex, 10), EnumOrdinals())
    If ConstantRow > 0 Then Result += Schema27Key("value", _
        Schema27Value(ConstantRow, 3), Schema27Value(ConstantRow, 4))
    Dim As String PropertyNames(0 To 16) = {"kind", "operator-options", "byte-offset", "index-scale", _
        "passing-mode", "call-kind", "conversion", "initialization", "result-edge", "default-argument", _
        "vector-width", "argument-count", "bytes", "float-narrowing", "const-conversion", _
        "left-pointer-arithmetic", "right-pointer-arithmetic"}
    For I As Integer = 0 To UBound(PropertyNames)
        Result += Schema27Key("property", PropertyNames(I), Schema27Property(IdentityText, PropertyNames(I)))
    Next I
    Return Result
End Function

' Typed node payloads are needed only for an actual expanded-model comparison.
' Preserve the prepared statement ordinals while capturing that proof lazily.
Function IndexBooleanReplayNodes(Nodes() As BooleanReplayNode, ByRef NodeCount As LongInt, _
    ByRef FailureText As String) As Integer
    FailureText = "compiler Boolean replay frame is incomplete"
    If Schema27Count("N") > BOOLEAN_REPLAY_NODE_LIMIT Then
        FailureText = "compiler Boolean replay frame budget exceeded": Return 0
    End If
    ReDim Nodes(0 To Schema27Count("N"))
    NodeCount = 0
    Dim As LongInt RowIndex
    Dim As Long EnumOrdinals()
    If BooleanReplayEnumOrdinals(EnumOrdinals()) = 0 Then Return 0
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt PhaseRow, OwnerRow, StatementRow, ParentRow, TextCount
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", Schema27Value(RowIndex, 1)), 2))
        If Schema27Value(PhaseRow, 3) = "pre-load" Then
            NodeCount += 1
            Schema27Rows(RowIndex).WorkOrdinal = NodeCount
            OwnerRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If StatementRow > 0 Then Nodes(NodeCount).StatementSlot = Schema27Rows(StatementRow).WorkOrdinal
            If Schema27Value(RowIndex, 3) <> "root" Then
                ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2))
                If ParentRow = 0 OrElse Schema27Rows(ParentRow).WorkOrdinal = 0 Then Return 0
                Nodes(NodeCount).ParentSlot = Schema27Rows(ParentRow).WorkOrdinal
            End If
            Nodes(NodeCount).Payload = BooleanReplayPayload(RowIndex, EnumOrdinals())
            TextCount += Len(Nodes(NodeCount).Payload)
            If TextCount > BOOLEAN_REPLAY_PAYLOAD_LIMIT Then
                FailureText = "compiler Boolean replay payload budget exceeded"
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    FailureText = ""
    Return -1
End Function

Function IndexBooleanReplayFrame(Statements() As BooleanReplayStatement, _
    ByRef StatementCount As LongInt, Nodes() As BooleanReplayNode, ByRef NodeCount As LongInt, _
    ByRef FailureText As String, ByVal CaptureNodes As Integer = -1) As Integer
    FailureText = "compiler Boolean replay frame is incomplete"
    If Schema27Count("ST") > BOOLEAN_MODEL_STATEMENT_LIMIT OrElse _
       Schema27Count("N") > BOOLEAN_REPLAY_NODE_LIMIT Then
        FailureText = "compiler Boolean replay frame budget exceeded"
        Return 0
    End If
    ReDim Statements(0 To Schema27Count("ST"))
    ReDim Nodes(0 To 0)
    StatementCount = 0: NodeCount = 0
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt EndingRow
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If Schema27Value(EndingRow, 3) = "parsed" Then
            StatementCount += 1
            Statements(StatementCount).RowIndex = RowIndex
            Statements(StatementCount).TokenId = Schema27Number(RowIndex, 9)
            Statements(StatementCount).KindText = Schema27Value(EndingRow, 2)
            Schema27Rows(RowIndex).WorkOrdinal = StatementCount
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CaptureNodes <> 0 Then Return IndexBooleanReplayNodes(Nodes(), NodeCount, FailureText)
    FailureText = ""
    Return -1
End Function

Function BooleanReplayFramesMatch(Original() As BooleanReplayStatement, _
    ByVal OriginalCount As LongInt, OriginalNodes() As BooleanReplayNode, ByVal OriginalNodeCount As LongInt, _
    Expanded() As BooleanReplayStatement, ByVal ExpandedCount As LongInt, _
    ExpandedNodes() As BooleanReplayNode, ByVal ExpandedNodeCount As LongInt) As Integer
    If OriginalCount <> ExpandedCount OrElse OriginalNodeCount <> ExpandedNodeCount Then
        TraceLog "Boolean replay counts differ: statements=" + Str(OriginalCount) + "/" + Str(ExpandedCount) + _
            ", nodes=" + Str(OriginalNodeCount) + "/" + Str(ExpandedNodeCount)
        If TraceEnabled() Then
            Dim As LongInt OriginalSlot = 1, ExpandedSlot = 1, LoggedStatements
            Do While OriginalSlot <= OriginalCount AndAlso ExpandedSlot <= ExpandedCount
                If Original(OriginalSlot).TokenId = Expanded(ExpandedSlot).TokenId AndAlso _
                   Original(OriginalSlot).KindText = Expanded(ExpandedSlot).KindText Then
                    OriginalSlot += 1: ExpandedSlot += 1
                Else
                    Dim As LongInt MatchSlot = ExpandedSlot + 1
                    Do While MatchSlot <= ExpandedCount
                        If Original(OriginalSlot).TokenId = Expanded(MatchSlot).TokenId AndAlso _
                           Original(OriginalSlot).KindText = Expanded(MatchSlot).KindText Then Exit Do
                        MatchSlot += 1
                    Loop
                    If MatchSlot <= ExpandedCount Then
                        Do While ExpandedSlot < MatchSlot AndAlso LoggedStatements < 64
                            Dim As String StatementId = Schema27Value(Expanded(ExpandedSlot).RowIndex, 1)
                            Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementId, "start")
                            TraceLog "Boolean replay query-only statement: statement=" + StatementId + _
                                ", token=" + Str(Expanded(ExpandedSlot).TokenId) + _
                                ", kind=" + Expanded(ExpandedSlot).KindText + _
                                ", module=" + Str(Schema27Rows(Expanded(ExpandedSlot).RowIndex).ModuleOrdinal) + _
                                ", macro=" + Schema27Value(MacroRow, 3)
                            ExpandedSlot += 1: LoggedStatements += 1
                        Loop
                        ExpandedSlot = MatchSlot
                    Else
                        TraceLog "Boolean replay original-only statement: row=" + Str(Original(OriginalSlot).RowIndex) + _
                            ", token=" + Str(Original(OriginalSlot).TokenId) + ", kind=" + Original(OriginalSlot).KindText
                        OriginalSlot += 1
                    End If
                End If
            Loop
            Do While ExpandedSlot <= ExpandedCount AndAlso LoggedStatements < 64
                Dim As String TrailingStatementId = Schema27Value(Expanded(ExpandedSlot).RowIndex, 1)
                Dim As LongInt TrailingMacroRow = Schema27Find("MR", "statement", TrailingStatementId, "start")
                TraceLog "Boolean replay query-only statement: statement=" + TrailingStatementId + _
                    ", token=" + Str(Expanded(ExpandedSlot).TokenId) + _
                    ", kind=" + Expanded(ExpandedSlot).KindText + _
                    ", module=" + Str(Schema27Rows(Expanded(ExpandedSlot).RowIndex).ModuleOrdinal) + _
                    ", macro=" + Schema27Value(TrailingMacroRow, 3)
                ExpandedSlot += 1: LoggedStatements += 1
            Loop
            Do While OriginalSlot <= OriginalCount
                TraceLog "Boolean replay original-only statement: row=" + Str(Original(OriginalSlot).RowIndex) + _
                    ", token=" + Str(Original(OriginalSlot).TokenId) + ", kind=" + Original(OriginalSlot).KindText
                OriginalSlot += 1
            Loop
        End If
        Return 0
    End If
    For Slot As LongInt = 1 To OriginalCount
        If Original(Slot).TokenId <> Expanded(Slot).TokenId OrElse _
           Original(Slot).KindText <> Expanded(Slot).KindText Then
            TraceLog "Boolean replay statement mismatch: slot=" + Str(Slot) + _
                ", original-row=" + Str(Original(Slot).RowIndex) + ", expanded-row=" + Str(Expanded(Slot).RowIndex)
            Return 0
        End If
    Next Slot
    For Slot As LongInt = 1 To OriginalNodeCount
        If OriginalNodes(Slot).StatementSlot <> ExpandedNodes(Slot).StatementSlot OrElse _
           OriginalNodes(Slot).ParentSlot <> ExpandedNodes(Slot).ParentSlot OrElse _
           OriginalNodes(Slot).Payload <> ExpandedNodes(Slot).Payload Then
            TraceLog "Boolean replay node mismatch: slot=" + Str(Slot) + _
                ", statements=" + Str(OriginalNodes(Slot).StatementSlot) + "/" + Str(ExpandedNodes(Slot).StatementSlot) + _
                ", parents=" + Str(OriginalNodes(Slot).ParentSlot) + "/" + Str(ExpandedNodes(Slot).ParentSlot) + _
                ", original-type-prefix=" + Left(OriginalNodes(Slot).Payload, 256) + _
                ", expanded-type-prefix=" + Left(ExpandedNodes(Slot).Payload, 256)
            Return 0
        End If
    Next Slot
    Return -1
End Function

Const BOOLEAN_REPLAY_ASSERTION_NESTING_LIMIT As Integer = 512

Function BooleanReplayAssertionOnlySite(ByRef Statement As BooleanReplayStatement, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Len(Statement.SitePath) = 0 OrElse Statement.SiteLine < 2 Then Return 0
    Dim As LongInt FileRow = Schema27First("FILE")
    Do While FileRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion source lookup budget exceeded": Return 0
        If ComparablePath(Schema27Value(FileRow, 2)) = ComparablePath(Statement.SitePath) Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If FileRow = 0 Then Return 0
    Dim As LongInt FileBytes = Schema27Number(FileRow, 3)
    If FileBytes < 0 OrElse FileBytes > BOOLEAN_REPLAY_TEXT_LIMIT Then Return 0
    Dim As String SourceText, FilePath = Schema27Value(FileRow, 2)
    Dim As Integer FileNumber = FreeFile, ReadStatus, StableSize
    If Open(FilePath For Binary Access Read As #FileNumber) <> 0 Then
        FailureText = "assertion query source revision is unavailable": Return 0
    End If
    Dim As LongInt ActualBytes = LOF(FileNumber)
    If ActualBytes <> FileBytes OrElse ActualBytes < 0 OrElse _
       ActualBytes > BOOLEAN_REPLAY_TEXT_LIMIT Then
        Close #FileNumber
        FailureText = "assertion query source revision has an invalid size": Return 0
    End If
    If ActualBytes > 0 Then
        SourceText = Space(CInt(ActualBytes))
        ReadStatus = Get(FileNumber, 1, SourceText)
    End If
    StableSize = (LOF(FileNumber) = ActualBytes)
    Close #FileNumber
    If ReadStatus <> 0 OrElse StableSize = 0 OrElse _
       SourceRevisionDigest(SourceText) <> Schema27Value(FileRow, 4) Then
        FailureText = "assertion query source revision changed": Return 0
    End If
    WorkLeft -= Len(SourceText)
    If WorkLeft < 0 Then FailureText = "assertion source scan budget exceeded": Return 0

    Dim As Integer ConditionalStack(0 To BOOLEAN_REPLAY_ASSERTION_NESTING_LIMIT - 1)
    Dim As Integer ConditionalDepth, AssertionDepth, CurrentLine = 1
    Dim As LongInt LineStart = 1
    Do While CurrentLine < Statement.SiteLine
        Dim As LongInt LineEnd = InStr(CInt(LineStart), SourceText, Chr(10))
        If LineEnd = 0 Then Return 0
        Dim As String Directive = Mid(SourceText, CInt(LineStart), CInt(LineEnd - LineStart))
        If Right(Directive, 1) = Chr(13) Then Directive = Left(Directive, Len(Directive) - 1)
        Directive = UCase(Trim(Directive))
        Dim As String NormalizedDirective
        For CharacterIndex As Integer = 1 To Len(Directive)
            Dim As String CharacterText = Mid(Directive, CharacterIndex, 1)
            If CharacterText <> " " AndAlso CharacterText <> Chr(9) Then _
                NormalizedDirective += CharacterText
        Next CharacterIndex
        Directive = NormalizedDirective
        If Left(Directive, 3) = "#IF" Then
            If ConditionalDepth >= BOOLEAN_REPLAY_ASSERTION_NESTING_LIMIT Then
                FailureText = "assertion source conditional depth exceeded": Return 0
            End If
            Dim As Integer AssertionGate = (Directive = "#IF(__FB_ERR__AND&H20)")
            ConditionalStack(ConditionalDepth) = AssertionGate
            ConditionalDepth += 1
            If AssertionGate Then AssertionDepth += 1
        ElseIf Left(Directive, 5) = "#ELSE" Then
            If ConditionalDepth = 0 Then Return 0
            If ConditionalStack(ConditionalDepth - 1) Then AssertionDepth -= 1
            ConditionalStack(ConditionalDepth - 1) = 0
        ElseIf Left(Directive, 6) = "#ENDIF" Then
            If ConditionalDepth = 0 Then Return 0
            ConditionalDepth -= 1
            If ConditionalStack(ConditionalDepth) Then AssertionDepth -= 1
        End If
        CurrentLine += 1
        LineStart = LineEnd + 1
    Loop
    Return (AssertionDepth > 0)
End Function

Function BooleanReplayStatementsSame(ByRef LeftStatement As BooleanReplayStatement, _
    ByRef RightStatement As BooleanReplayStatement) As Integer
    If LeftStatement.TokenId <> RightStatement.TokenId OrElse _
       LeftStatement.KindText <> RightStatement.KindText Then Return 0
    If Len(LeftStatement.SitePath) = 0 AndAlso Len(RightStatement.SitePath) = 0 Then Return -1
    If Len(LeftStatement.SitePath) = 0 OrElse Len(RightStatement.SitePath) = 0 Then Return 0
    Return (ComparablePath(LeftStatement.SitePath) = ComparablePath(RightStatement.SitePath) AndAlso _
        LeftStatement.SiteLine = RightStatement.SiteLine AndAlso _
        LeftStatement.SiteColumn = RightStatement.SiteColumn)
End Function

' Enabling -eassert may expose compiler support code behind __FB_ERR__ gates.
' Exclude only statements physically inside that exact source guard; the
' remaining statement and typed-node frames must still match exactly.
Function BooleanAssertionQueryFramesMatch(Original() As BooleanReplayStatement, _
    ByVal OriginalCount As LongInt, OriginalNodes() As BooleanReplayNode, ByVal OriginalNodeCount As LongInt, _
    Expanded() As BooleanReplayStatement, ByVal ExpandedCount As LongInt, _
    ExpandedNodes() As BooleanReplayNode, ByVal ExpandedNodeCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' The caller seeds this with its fallback reason before the proof.
    FailureText = ""
    If BooleanReplayFramesMatch(Original(), OriginalCount, OriginalNodes(), OriginalNodeCount, _
        Expanded(), ExpandedCount, ExpandedNodes(), ExpandedNodeCount) Then Return -1

    Dim As LongInt OriginalStatementMap(), ExpandedStatementMap()
    Dim As LongInt OriginalNodeMap(), ExpandedNodeMap()
    Dim As BooleanReplayStatement ComparableOriginalStatements(), ComparableExpandedStatements()
    Dim As BooleanReplayNode ComparableOriginalNodes(), ComparableExpandedNodes()
    ReDim OriginalStatementMap(0 To OriginalCount): ReDim ExpandedStatementMap(0 To ExpandedCount)
    Dim As LongInt OriginalSlot = 1, ExpandedSlot = 1, ComparableStatementCount
    Do While OriginalSlot <= OriginalCount AndAlso ExpandedSlot <= ExpandedCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion frame comparison budget exceeded": Return 0
        If BooleanReplayStatementsSame(Original(OriginalSlot), Expanded(ExpandedSlot)) Then
            ComparableStatementCount += 1
            OriginalStatementMap(OriginalSlot) = ComparableStatementCount
            ExpandedStatementMap(ExpandedSlot) = ComparableStatementCount
            OriginalSlot += 1: ExpandedSlot += 1
        Else
            Dim As Integer OriginalAssertionOnly = BooleanReplayAssertionOnlySite( _
                Original(OriginalSlot), WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            Dim As Integer ExpandedAssertionOnly = BooleanReplayAssertionOnlySite( _
                Expanded(ExpandedSlot), WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            If OriginalAssertionOnly Then
                OriginalSlot += 1
            ElseIf ExpandedAssertionOnly Then
                ExpandedSlot += 1
            Else
                FailureText = "compiler assertion query changed the non-assertion program": Return 0
            End If
        End If
    Loop
    Do While OriginalSlot <= OriginalCount
        Dim As Integer AssertionOnly = BooleanReplayAssertionOnlySite(Original(OriginalSlot), WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If AssertionOnly = 0 Then FailureText = "compiler assertion query changed the non-assertion program": Return 0
        OriginalSlot += 1
    Loop
    Do While ExpandedSlot <= ExpandedCount
        Dim As Integer AssertionOnly = BooleanReplayAssertionOnlySite(Expanded(ExpandedSlot), WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If AssertionOnly = 0 Then FailureText = "compiler assertion query changed the non-assertion program": Return 0
        ExpandedSlot += 1
    Loop
    ReDim ComparableOriginalStatements(0 To ComparableStatementCount)
    ReDim ComparableExpandedStatements(0 To ComparableStatementCount)
    For OriginalSlot = 1 To OriginalCount
        If OriginalStatementMap(OriginalSlot) > 0 Then _
            ComparableOriginalStatements(OriginalStatementMap(OriginalSlot)) = Original(OriginalSlot)
    Next OriginalSlot
    For ExpandedSlot = 1 To ExpandedCount
        If ExpandedStatementMap(ExpandedSlot) > 0 Then _
            ComparableExpandedStatements(ExpandedStatementMap(ExpandedSlot)) = Expanded(ExpandedSlot)
    Next ExpandedSlot

    ReDim OriginalNodeMap(0 To OriginalNodeCount): ReDim ExpandedNodeMap(0 To ExpandedNodeCount)
    ReDim ComparableOriginalNodes(0 To OriginalNodeCount): ReDim ComparableExpandedNodes(0 To ExpandedNodeCount)
    Dim As LongInt ComparableOriginalNodeCount, ComparableExpandedNodeCount
    For OriginalSlot = 1 To OriginalNodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion node comparison budget exceeded": Return 0
        Dim As LongInt StatementSlot = OriginalNodes(OriginalSlot).StatementSlot
        Dim As LongInt ParentSlot = OriginalNodes(OriginalSlot).ParentSlot
        If StatementSlot < 0 OrElse StatementSlot > OriginalCount OrElse _
           ParentSlot < 0 OrElse ParentSlot > OriginalNodeCount Then
            FailureText = "assertion original node index is invalid": Return 0
        End If
        If StatementSlot > 0 AndAlso OriginalStatementMap(StatementSlot) = 0 Then Continue For
        If ParentSlot > 0 AndAlso OriginalNodeMap(ParentSlot) = 0 Then Continue For
        ComparableOriginalNodeCount += 1
        OriginalNodeMap(OriginalSlot) = ComparableOriginalNodeCount
        ComparableOriginalNodes(ComparableOriginalNodeCount) = OriginalNodes(OriginalSlot)
        ComparableOriginalNodes(ComparableOriginalNodeCount).StatementSlot = OriginalStatementMap(StatementSlot)
        ComparableOriginalNodes(ComparableOriginalNodeCount).ParentSlot = OriginalNodeMap(ParentSlot)
    Next OriginalSlot
    For ExpandedSlot = 1 To ExpandedNodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion node comparison budget exceeded": Return 0
        Dim As LongInt StatementSlot = ExpandedNodes(ExpandedSlot).StatementSlot
        Dim As LongInt ParentSlot = ExpandedNodes(ExpandedSlot).ParentSlot
        If StatementSlot < 0 OrElse StatementSlot > ExpandedCount OrElse _
           ParentSlot < 0 OrElse ParentSlot > ExpandedNodeCount Then
            FailureText = "assertion query node index is invalid": Return 0
        End If
        If StatementSlot > 0 AndAlso ExpandedStatementMap(StatementSlot) = 0 Then Continue For
        If ParentSlot > 0 AndAlso ExpandedNodeMap(ParentSlot) = 0 Then Continue For
        ComparableExpandedNodeCount += 1
        ExpandedNodeMap(ExpandedSlot) = ComparableExpandedNodeCount
        ComparableExpandedNodes(ComparableExpandedNodeCount) = ExpandedNodes(ExpandedSlot)
        ComparableExpandedNodes(ComparableExpandedNodeCount).StatementSlot = ExpandedStatementMap(StatementSlot)
        ComparableExpandedNodes(ComparableExpandedNodeCount).ParentSlot = ExpandedNodeMap(ParentSlot)
    Next ExpandedSlot
    ReDim Preserve ComparableOriginalNodes(0 To ComparableOriginalNodeCount)
    ReDim Preserve ComparableExpandedNodes(0 To ComparableExpandedNodeCount)
    If BooleanReplayFramesMatch(ComparableOriginalStatements(), ComparableStatementCount, _
        ComparableOriginalNodes(), ComparableOriginalNodeCount, ComparableExpandedStatements(), _
        ComparableStatementCount, ComparableExpandedNodes(), ComparableExpandedNodeCount) = 0 Then
        FailureText = "compiler assertion query changed the non-assertion program": Return 0
    End If
    FailureText = ""
    Return -1
End Function

' -------------------------------------------------------------------------
' Query policy and owned compiler outputs
' -------------------------------------------------------------------------

Function BooleanReplayEncodingMode(ByRef RequiresUtf8Bom As Integer) As Integer
    Dim As LongInt SourceRow = Schema27First("SRC")
    Dim As LongInt FileRow

    RequiresUtf8Bom = 0
    Do While SourceRow > 0
        If Schema27Value(SourceRow, 5) = "module" Then Exit Do
        SourceRow = Schema27Rows(SourceRow).NextTag
    Loop
    If SourceRow = 0 Then Return 0
    FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If FileRow = 0 Then Return 0
    RequiresUtf8Bom = (Schema27Value(FileRow, 5) <> "unmarked-bytes")
    Return -1
End Function

Function PreserveBooleanReplayEncodingFile(ByRef ExpandedPath As String, _
    ByVal RequiresUtf8Bom As Integer) As Integer

    If RequiresUtf8Bom = 0 Then Return -1
    ' FBC writes -pp output as unmarked bytes even for a Unicode input.
    ' The BOM selects wide literal parsing, including for ASCII literals.
    ' Preserve that mode before proving the complete typed AST. If -pp
    ' loses non-ASCII units or flattens incompatible include encodings,
    ' the proof rejects the result rather than accepting changed semantics.
    Dim As String RawText
    Dim As Integer FileNumber = FreeFile
    If Open(ExpandedPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    Dim As LongInt ByteCount = LOF(FileNumber)
    If ByteCount < 0 OrElse ByteCount > BOOLEAN_REPLAY_TEXT_LIMIT Then Close #FileNumber: Return 0
    RawText = Space(CInt(ByteCount))
    Dim As Integer ReadStatus
    If ByteCount > 0 Then ReadStatus = Get(FileNumber, 1, RawText)
    Close #FileNumber
    If ReadStatus <> 0 Then Return 0
    RawText = Chr(UTF8_BOM_FIRST_BYTE, UTF8_BOM_SECOND_BYTE, UTF8_BOM_THIRD_BYTE) + RawText
    Return FixWriteVerifiedTemporaryFile(ExpandedPath, RawText)
End Function

Function PreserveBooleanReplayEncoding(ByRef ExpandedPath As String) As Integer
    Dim As Integer RequiresUtf8Bom
    If BooleanReplayEncodingMode(RequiresUtf8Bom) = 0 Then Return 0
    Return PreserveBooleanReplayEncodingFile(ExpandedPath, RequiresUtf8Bom)
End Function

Function PrepareBooleanReplayStatements(ByRef RootPath As String, Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByVal CheckMetric As Integer, ByVal CheckEager As Integer, _
    ByRef NeedsReplay As Integer, ByRef FailureText As String) As Integer
    Dim As LongInt IfToken, ElseIfToken, ExpressionRow, RowIndex, StatementRow, Slot
    If BooleanConditionKeywordIds(IfToken, ElseIfToken) = 0 Then
        FailureText = "compiler condition keyword identities are incomplete"
        Return 0
    End If
    NeedsReplay = 0
    For Slot = 1 To StatementCount
        With Statements(Slot)
            EmptyBodyReportSite RootPath, .RowIndex, .SitePath, .SiteLine, .SiteColumn
            .ConditionalPath = .SitePath: .ConditionalLine = .SiteLine: .ConditionalColumn = .SiteColumn
            ConditionalMappedSite RootPath, "statement", .RowIndex, .ConditionalPath, .ConditionalLine, .ConditionalColumn
            ExpressionRow = Schema27Rows(.RowIndex).WorkValue
            If ExpressionRow > 0 Then
                BooleanExpressionSite RootPath, ExpressionRow, 0, .MetricPath, .MetricLine, .MetricColumn
            Else
                .MetricPath = .SitePath: .MetricLine = .SiteLine: .MetricColumn = .SiteColumn
            End If
            If (CheckMetric <> 0 OrElse CompilerBooleanConstantTestsEnabled() <> 0) AndAlso .KindText = "compound" AndAlso _
               (.TokenId = IfToken OrElse .TokenId = ElseIfToken) Then
                If ExpressionRow = 0 OrElse (CheckMetric <> 0 AndAlso Schema27Rows(ExpressionRow).WorkCount < 1) Then
                    .NeedsMetric = -1: NeedsReplay = -1
                End If
            End If
        End With
    Next Slot
    If CheckEager = 0 AndAlso CompilerBooleanComparisonsEnabled() = 0 AndAlso _
       CompilerComparisonPoliciesEnabled() = 0 AndAlso CompilerBooleanAlgebraEnabled() = 0 AndAlso _
       CompilerConditionalExpressionsEnabled() = 0 AndAlso CompilerConditionalReplayEnabled() = 0 Then Return -1
    ' Record order already has validated LIFO statement boundaries. A macro
    ' observed inside a statement can need operand recovery even when the
    ' enclosing function call or NOT expression itself has a complete E fact.
    Dim As String ActiveStatement, TagText, ExpansionText
    For RowIndex = 1 To Schema27RowCount
        TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "ST": ActiveStatement = Schema27Value(RowIndex, 1)
        Case "STE"
            ActiveStatement = Schema27Value(Schema27Find("ST", Schema27Value(RowIndex, 1)), 2)
        Case "ME"
            If Schema27Value(RowIndex, 2) <> "expanded" OrElse Len(ActiveStatement) = 0 Then Continue For
            StatementRow = Schema27Find("ST", ActiveStatement)
            ExpansionText = UCase(Schema27Value(RowIndex, 5))
            ' This is a query filter, not diagnostic evidence. Nested macro
            ' results are observed independently; false matches only cost a query.
            If CompilerConditionalExpressionsEnabled() = 0 AndAlso CompilerConditionalReplayEnabled() = 0 AndAlso _
               Schema27Value(RowIndex, 3) = "bytes" AndAlso _
               InStr(ExpansionText, "AND") = 0 AndAlso InStr(ExpansionText, "OR") = 0 AndAlso _
               InStr(ExpansionText, "=") = 0 AndAlso InStr(ExpansionText, "<") = 0 AndAlso _
               InStr(ExpansionText, ">") = 0 AndAlso InStr(ExpansionText, "NOT") = 0 AndAlso _
               InStr(ExpansionText, "EQV") = 0 AndAlso InStr(ExpansionText, "IMP") = 0 AndAlso _
               InStr(ExpansionText, "IIF") = 0 Then Continue For
            If StatementRow > 0 Then
                Slot = Schema27Rows(StatementRow).WorkOrdinal
                If Slot > 0 Then
                    Statements(Slot).OriginalReplaySites = -1
                    If Schema27ParsedExpressionInputs(StatementRow) Then Continue For
                    Statements(Slot).NeedsEager = -1: NeedsReplay = -1
                End If
            End If
        Case "MR"
            If Schema27Value(RowIndex, 1) <> "statement" Then Continue For
            StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If StatementRow > 0 Then
                Slot = Schema27Rows(StatementRow).WorkOrdinal
                If Slot > 0 Then
                    Statements(Slot).OriginalReplaySites = -1
                    If Schema27ParsedExpressionInputs(StatementRow) Then Continue For
                    Statements(Slot).NeedsEager = -1: NeedsReplay = -1
                End If
            End If
        End Select
    Next RowIndex
    If CompilerConditionalReplayEnabled() <> 0 Then
        If PrepareConditionalReplayOwners(Statements(), StatementCount, FailureText) = 0 Then Return 0
    End If
    ' A comparison-only query need not regenerate an assertion's diagnostic
    ' strings when every native relation already has complete parser inputs.
    ' Other Boolean families retain their own recovery requirements.
    If CheckMetric = 0 AndAlso CheckEager = 0 AndAlso CompilerBooleanConstantTestsEnabled() = 0 AndAlso _
       CompilerBooleanComparisonsEnabled() = 0 AndAlso CompilerBooleanAlgebraEnabled() = 0 AndAlso _
       CompilerConditionalExpressionsEnabled() = 0 AndAlso CompilerConditionalReplayEnabled() = 0 AndAlso _
       CompilerConditionalBranchesEnabled() = 0 AndAlso CompilerComparisonPoliciesEnabled() <> 0 Then
        If ComparisonOriginalReplaySlots(Statements(), StatementCount, FailureText) = 0 Then Return 0
        NeedsReplay = 0
        For Slot = 1 To StatementCount
            If Statements(Slot).NeedsEager OrElse Statements(Slot).NeedsMetric Then NeedsReplay = -1
        Next Slot
    End If
    Return -1
End Function

#Include Once "fb_linter_boolean_worker.bi"

Function CollectExpandedBooleanFindings(ByRef RootPath As String, _
    Statements() As BooleanReplayStatement, ByVal StatementCount As LongInt, _
    Nodes() As BooleanReplayNode, ByVal NodeCount As LongInt, _
    Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal CheckMetric As Integer, ByVal CheckEager As Integer, ByRef FailureText As String) As Integer
    Dim As String CompilerPath = FblintFindSemanticCompiler(RootPath)
    Dim As String CompilationRoot = RootPath
    ' Included implementations need the same declarations and definitions as
    ' the initial export. Expand the real compilation unit before replaying it.
    If Len(Options.SemanticRoot) > 0 Then CompilationRoot = Options.SemanticRoot
    Dim As String CacheKey
    If Len(Options.SemanticRoot) > 0 AndAlso Len(ContextModelDigest) > 0 Then
        CacheKey = ContextModelDigest + ":" + LTrim(Str(CheckMetric)) + ":" + LTrim(Str(CheckEager))
        If ContextBooleanReplayKey = CacheKey Then
            For CachedSlot As LongInt = 1 To ContextBooleanReplayCount
                With ContextBooleanReplayFindings(CachedSlot)
                    Dim As String SitePath = .SitePath
                    ' A zero-line fallback follows the source being analyzed;
                    ' proven physical include locations keep their own paths.
                    If .SiteLine = 0 AndAlso SitePath = ContextBooleanReplayRoot Then SitePath = RootPath
                    If AppendCompilerBooleanFinding(Findings(), FindingCount, .RuleId, .CategoryText, _
                        SitePath, .SiteLine, .SiteColumn, .MessageText, FailureText) = 0 Then Return 0
                End With
            Next CachedSlot
            TraceLog "compiler Boolean expansion reused"
            FailureText = ""
            Return -1
        End If
    End If
    ContextBooleanReplayKey = ""
    ContextBooleanReplayCount = 0
    Erase ContextBooleanReplayFindings
    Dim As LongInt FirstReplayFinding = FindingCount
    Dim As String BasePath, ModelPath, OutputPath, ExpandedPath
    Dim As String CompilerOutput, TargetOverride, QueryKey
    Dim As Long ExitCode
    Dim As Integer Valid, AsyncClaimed, QuerySucceeded
    Dim As Schema27IndexSnapshot Saved
    Dim As String LatestTypes()
    Dim As String CompilerDetail
    Dim As LongInt CanonicalIds(), ExpandedCount, ExpandedNodeCount
    Dim As Integer PreprocessingLaunched, ReplayLaunched
    Dim As BooleanReplayStatement Expanded()
    Dim As BooleanReplayNode ExpandedNodes()
    FailureText = "compiler Boolean expansion query failed"
    QueryKey = BooleanReplayQueryKey(RootPath, CheckMetric, CheckEager)
    AsyncClaimed = FblintClaimCompilerBooleanReplay(RootPath, QueryKey, _
        BasePath, ModelPath, OutputPath, ExpandedPath, CompilerOutput, _
        ExitCode, QuerySucceeded, FailureText)
    If AsyncClaimed = 0 Then
        If Len(CompilerPath) = 0 Then
            FailureText = "compiler Boolean expansion query has no compiler path"
            Return 0
        End If
        If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then
            FailureText = "compiler Boolean query could not reserve temporary paths"
            Return 0
        End If
        ExpandedPath = BasePath + ".bas"
    End If
    Do
        If AsyncClaimed = 0 Then
            PreprocessingLaunched = FblintLaunchPreprocessingCompiler(CompilerPath, _
                CompilationRoot, ModelPath, ExpandedPath, CompilerOutput, ExitCode)
            If PreprocessingLaunched = 0 Then
                FailureText = "compiler Boolean preprocessing query could not launch"
                Exit Do
            End If
            If ExitCode <> 0 Then
                FailureText = "compiler Boolean preprocessing query failed with exit " + _
                    LTrim(Str(ExitCode))
                CompilerDetail = FblintBooleanCompilerOutputDetail(CompilerOutput)
                If Len(CompilerDetail) > 0 Then FailureText += ": " + CompilerDetail
                Exit Do
            End If
            If PreserveBooleanReplayEncoding(ExpandedPath) = 0 Then
                FailureText = "compiler Boolean preprocessing output encoding is invalid"
                Exit Do
            End If
            ReplayLaunched = FblintLaunchReplayCompiler(CompilerPath, CompilationRoot, _
                ExpandedPath, ModelPath, OutputPath, CompilerOutput, ExitCode)
            If ReplayLaunched = 0 Then
                FailureText = "compiler Boolean replay query could not launch"
                Exit Do
            End If
            If ExitCode <> 0 Then
                FailureText = "compiler Boolean expansion query failed with " + _
                    "exit " + LTrim(Str(ExitCode))
                Dim As String Detail = _
                    FblintBooleanCompilerOutputDetail(CompilerOutput)
                If Len(Detail) > 0 Then FailureText += ": " + Detail
                Exit Do
            End If
        ElseIf QuerySucceeded = 0 Then
            Exit Do
        End If
        If Schema27SuspendIndex(Saved) = 0 Then Exit Do
        FailureText = "compiler Boolean expansion model is invalid"
        If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then Exit Do
        ' A well-formed model for some other input is not this query's result.
        ' Keep transport/producer identity separate from AST equivalence.
        If Schema27Count("M") <> 1 OrElse _
           Schema27Value(Schema27First("FBCSEM"), 2) <> FblintSemanticCompilerVersion OrElse _
           ComparablePath(Schema27Value(Schema27First("M"), 1)) <> ComparablePath(ExpandedPath) Then Exit Do
        If IndexBooleanReplayFrame(Expanded(), ExpandedCount, ExpandedNodes(), ExpandedNodeCount, FailureText) = 0 Then Exit Do
        FailureText = "compiler Boolean expansion changed the parsed program"
        If BooleanReplayFramesMatch(Statements(), StatementCount, Nodes(), NodeCount, _
            Expanded(), ExpandedCount, ExpandedNodes(), ExpandedNodeCount) = 0 Then Exit Do
        If IndexCompilerBooleanExpressions(FailureText) = 0 Then Exit Do
        If CollectCompilerBooleanFindings(RootPath, Statements(), Expanded(), StatementCount, _
            Findings(), FindingCount, CheckMetric, CheckEager, -1, FailureText) = 0 Then Exit Do
        Valid = -1
        Exit Do
    Loop
    ' Restore on every outcome, including validation and proof failures.
    Schema27ResumeIndex Saved
    FblintDeleteSemanticTemps BasePath, ModelPath, ExpandedPath, OutputPath
    If Valid <> 0 Then
        If Len(CacheKey) > 0 Then
            ContextBooleanReplayCount = FindingCount - FirstReplayFinding
            ReDim ContextBooleanReplayFindings(0 To ContextBooleanReplayCount)
            For CachedSlot As LongInt = 1 To ContextBooleanReplayCount
                ContextBooleanReplayFindings(CachedSlot) = Findings(FirstReplayFinding + CachedSlot)
            Next CachedSlot
            ContextBooleanReplayRoot = RootPath
            ContextBooleanReplayKey = CacheKey
        End If
        FailureText = ""
    End If
    Return Valid
End Function

#EndIf
' end of fb_linter_boolean_replay.bi
