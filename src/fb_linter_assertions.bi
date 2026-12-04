' Project: fb-linter builtin assertion policies
' File: fb_linter_assertions.bi
' Purpose: Review actual assertion macros and compiler-confirmed conditions.
' Responsibilities: Macro identity, query equivalence and independent diagnostics.
' This file intentionally does NOT evaluate source expressions or rewrite tests.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ASSERTIONS_BI
#Define FB_LINTER_ASSERTIONS_BI
#Include Once "fb_linter_composite_assertions.bi"

' Scratch is owned by one synchronous root analysis. The secondary model is
' suspended/restored independently of the retained primary contract tables.
Const ASSERTION_WORK_LIMIT As LongInt = 268435456
Const ASSERTION_USE_LIMIT As LongInt = 100000
Const ASSERTION_BINDING_SITE_LIMIT As LongInt = 4096
Const ASSERTION_ARGUMENT_LIMIT As Integer = 65536

Type CompilerAssertionUse
    IdentityText As String
    MacroName As String
    ArgumentText As String
    UnitKind As String
    Site As FormalSpanFinding
    HasBody As Integer
    IsString As Integer
    IsConstant As Integer
    AlwaysFails As Integer
    HasCondition As Integer
    HasCompositeCondition As Integer
    HasSideEffects As Integer
    HasBoundaryInput As Integer
End Type

' The optional query result is caller-owned and staged until the original
' model is restored. No row indexes or secondary-model pointers escape.
Type CompilerAssertionComparisonQuery
    Findings(Any) As CompilerBooleanFinding
    FindingCount As LongInt
End Type

Type CompilerAssertionCachedUse
    IdentityText As String
    IsConstant As Integer
    AlwaysFails As Integer
    HasCondition As Integer
    HasCompositeCondition As Integer
    HasSideEffects As Integer
    HasBoundaryInput As Integer
End Type

' One verified assertion query belongs to the currently retained source model.
' Store bounded derived facts only; never retain rows from a suspended index.
Dim Shared As LongInt AssertionQueryCacheNonce, AssertionQueryCacheUseCount
Dim Shared As LongInt AssertionQueryCacheFindingCount
Dim Shared As Integer AssertionQueryCacheComparisonReady
Dim Shared As String AssertionQueryCacheRoot, AssertionQueryCachePolicy
Dim Shared AssertionQueryCacheUses() As CompilerAssertionCachedUse
Dim Shared AssertionQueryCacheFindings() As CompilerBooleanFinding

' -------------------------------------------------------------------------
' Compiler-owned identities, arguments and physical reporting sites
' -------------------------------------------------------------------------

Function AssertionBuiltin(ByVal InvocationRow As LongInt) As Integer
    Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(InvocationRow, 3))
    Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(DefinitionRow, 2))
    Dim As String DialectText = Schema27Value(Schema27Find("Q", _
        LTrim(Str(Schema27Rows(InvocationRow).ModuleOrdinal))), 4)
    Dim As String NameText = UCase(Schema27Value(DefinitionRow, 5))
    If Schema27Value(SymbolRow, 3) <> "define" OrElse Schema27Value(SymbolRow, 18) <> "compiler" OrElse _
       Schema27Number(DefinitionRow, 7) <> 1 OrElse Schema27Value(DefinitionRow, 6) <> "tokens" Then Return 0
    If DialectText = "qb" Then Return (NameText = "__ASSERT" OrElse NameText = "__ASSERTWARN")
    Return (NameText = "ASSERT" OrElse NameText = "ASSERTWARN")
End Function

Function AssertionAncestor(ByVal InvocationId As String, ByRef WorkLeft As LongInt) As String
    Dim As LongInt Visits, InvocationRow
    Do While InvocationId <> "0" AndAlso Len(InvocationId)
        WorkLeft -= 1: Visits += 1
        InvocationRow = Schema27Find("MI", InvocationId)
        If WorkLeft < 0 OrElse Visits > Schema27Count("MI") OrElse InvocationRow = 0 Then
            WorkLeft = -1: Return ""
        End If
        If AssertionBuiltin(InvocationRow) Then Return InvocationId
        InvocationId = Schema27Value(InvocationRow, 2)
    Loop
    Return ""
End Function

Function AssertionText(ByVal ArgumentRow As LongInt, ByRef TextValue As String) As Integer
    TextValue = Schema27Value(ArgumentRow, 4)
    If Schema27Value(ArgumentRow, 3) = "bytes" Then Return (Len(TextValue) <= ASSERTION_ARGUMENT_LIMIT)
    If Len(TextValue) Mod 8 <> 0 OrElse Len(TextValue) \ 8 > ASSERTION_ARGUMENT_LIMIT Then Return 0
    Dim As String WideText = TextValue
    TextValue = Space((Len(WideText) \ 8) * 4)
    Dim As Integer WrittenBytes
    For Position As Integer = 1 To Len(WideText) Step 8
        Dim As UInteger CodePoint
        For DigitIndex As Integer = 0 To 7
            Dim As Integer DigitValue = FblintSemanticHexNibble(Mid(WideText, Position + DigitIndex, 1))
            If DigitValue < 0 OrElse DigitValue > 15 Then Return 0
            CodePoint = (CodePoint Shl 4) Or CUInt(DigitValue)
        Next DigitIndex
        Dim As Integer WrittenLength = SourceUnicodeWriteScalar(TextValue, WrittenBytes, CodePoint)
        If WrittenLength = 0 Then Return 0
        WrittenBytes += WrittenLength
    Next Position
    TextValue = Left(TextValue, WrittenBytes)
    Return -1
End Function

Function AssertionStringArgument(ByRef TextValue As String) As Integer
    ' Only the complete literal form is classified here. Constant string
    ' comparisons remain valid numeric conditions and need typed E evidence.
    Dim As RecurringToken Tokens()
    ReDim Tokens(0 To INITIAL_PARSER_TOKEN_CAPACITY - 1)
    Dim As Integer TokenCount, FirstToken, LastToken
    RecurringTokenize TextValue, Tokens(), TokenCount
    LastToken = TokenCount - 1
    Do While FirstToken <= LastToken AndAlso Tokens(FirstToken).Text = "("
        If RecurringParenEnd(Tokens(), FirstToken, LastToken) <> LastToken Then Exit Do
        FirstToken += 1: LastToken -= 1
    Loop
    If FirstToken > LastToken Then Return 0
    For Index As Integer = FirstToken To LastToken
        Dim As String TokenText = Tokens(Index).Text
        If Left(TokenText, 1) = "!" OrElse Left(TokenText, 1) = "$" Then TokenText = Mid(TokenText, 2)
        If Len(TokenText) < 2 OrElse Left(TokenText, 1) <> Chr(34) OrElse Right(TokenText, 1) <> Chr(34) Then Return 0
    Next Index
    Return -1
End Function

Function CollectAssertionUses(Uses() As CompilerAssertionUse, ByRef UseCount As LongInt, _
    ByVal CaptureSites As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Count("MI") > ASSERTION_USE_LIMIT Then FailureText = "assertion macro budget exceeded": Return 0
    ReDim Uses(0 To Schema27Count("MI"))
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    Dim As FormalSpanFinding Sites(0 To 0)
    If CaptureSites <> 0 Then
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("MI")
    UseCount = 0
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion use budget exceeded": Return 0
        If Schema27Value(RowIndex, 7) = "normal" AndAlso AssertionBuiltin(RowIndex) Then
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt ResultRow = Schema27Find("ME", IdentityText)
            If Schema27Value(ResultRow, 2) = "expanded" Then
                Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 3))
                Dim As LongInt ArgumentRow = Schema27Find("MA", IdentityText, "0")
                If ArgumentRow = 0 Then FailureText = "assertion argument receipt is missing": Return 0
                With Uses(UseCount)
                    .IdentityText = IdentityText
                    .MacroName = UCase(Schema27Value(DefinitionRow, 5))
                    .ArgumentText = Schema27Value(ArgumentRow, 4)
                    .UnitKind = Schema27Value(ArgumentRow, 3)
                    .HasBody = (Schema27Number(ResultRow, 4) > 0)
                    Dim As String TextValue
                    If AssertionText(ArgumentRow, TextValue) = 0 Then FailureText = "assertion argument text exceeds its bound": Return 0
                    WorkLeft -= Len(TextValue)
                    .IsString = AssertionStringArgument(TextValue)
                    If CaptureSites <> 0 Then
                        Dim As LongInt LocationRow
                        If DeniedApiMacroSite(ValLng(IdentityText), LocationRow, Sites(0).NameText, WorkLeft, FailureText) = 0 OrElse _
                           DeniedNameAtLocation(LocationRow, 0, Sites(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
                        .Site = Sites(0)
                    End If
                End With
                UseCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Typed conditions and original operand const-evaluability
' -------------------------------------------------------------------------

' Formal modes are indexed once per accepted model, including a secondary
' assertion query. Dense row keys avoid a full parameter scan for every call.
Private Function AssertionFormalModes(Modes() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Modes(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion formal budget exceeded": Return 0
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 2))
        If SymbolRow = 0 Then FailureText = "assertion formal identity is unavailable": Return 0
        Dim As UByte ModeValue
        Select Case Schema27Value(RowIndex, 4)
        Case "byval": ModeValue = 1
        Case "byref": ModeValue = 2
        Case "bydesc": ModeValue = 3
        Case "vararg": ModeValue = 4
        Case Else: FailureText = "assertion formal mode is unavailable": Return 0
        End Select
        If Modes(SymbolRow) <> 0 AndAlso Modes(SymbolRow) <> ModeValue Then
            FailureText = "assertion formal mode is inconsistent": Return 0
        End If
        Modes(SymbolRow) = ModeValue
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function AssertionMutableArgument(ByVal ArgumentRow As LongInt, Modes() As UByte, _
    ByRef MutableInput As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    MutableInput = 0
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "assertion mutable-input budget exceeded": Return 0
    Dim As String SymbolText = Schema27Value(ArgumentRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    If SymbolRow = 0 OrElse SymbolRow > UBound(Modes) OrElse Modes(SymbolRow) = 0 Then
        FailureText = "assertion selected formal is unavailable": Return 0
    End If
    ' Untyped varargs have no declared mutable formal. This narrower policy
    ' makes no purity claim about them; the default clone-safety check remains.
    If Modes(SymbolRow) = 4 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", SymbolText, "value")
    Dim As String Qualifiers = Schema27Value(TypeRow, 8)
    Dim As LongInt PointerDepth = Schema27Number(TypeRow, 6)
    If TypeRow = 0 OrElse Len(Qualifiers) <> PointerDepth + 1 Then
        FailureText = "assertion formal qualifiers are unavailable": Return 0
    End If
    ' NT qualifiers are textual: position one protects the value itself;
    ' subsequent positions follow one pointer dereference apiece. A Const
    ' pointer value can still expose mutable data, and a non-Const ByRef
    ' pointer can still be rebound even when its pointee is Const.
    If Modes(SymbolRow) = 2 OrElse Modes(SymbolRow) = 3 Then
        If Left(Qualifiers, 1) = "0" Then MutableInput = -1
    End If
    For Position As Integer = 2 To Len(Qualifiers)
        If Mid(Qualifiers, Position, 1) = "0" Then MutableInput = -1
    Next Position
    Return -1
End Function

Private Function AssertionArgumentPolicies(ByVal ExpressionRow As LongInt, ByVal Stamp As LongInt, _
    ByRef Snapshot As SemanticCallIndex, Seen() As LongInt, Queue() As LongInt, _
    FormalModes() As UByte, ByVal ReviewMutableInputs As Integer, _
    ByRef HasSideEffects As Integer, ByRef HasBoundaryInput As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    HasSideEffects = 0: HasBoundaryInput = 0
    Dim As String ExpressionText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt RowIndex = Schema27First("H"), Count, Position
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
            Schema27Value(RowIndex, 4) = ExpressionText AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt Slot = Snapshot.RowToNode(NodeRow)
            If Slot > 0 AndAlso Seen(Slot) <> Stamp Then Seen(Slot) = Stamp: Count += 1: Queue(Count) = Slot
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A folded constant can have no emitted tree at all. The accepted value
    ' receipt establishes that no call evaluation survives in the condition.
    If Count = 0 Then
        If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
            Schema27Find("C", "expression", ExpressionText) > 0 Then Return -1
        FailureText = "assertion argument has no selected compiler tree": Return 0
    End If
    Position = 1
    Do While Position <= Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Queue(Position), NodeRow = Snapshot.Nodes(Slot).RowIndex
        Dim As LongInt ClassId = Schema27Number(NodeRow, 4)
        If ReviewMutableInputs AndAlso ClassId = 22 Then
            Dim As Integer MutableInput
            If AssertionMutableArgument(NodeRow, FormalModes(), MutableInput, WorkLeft, FailureText) = 0 Then Return 0
            If MutableInput Then HasSideEffects = -1
        End If
        If ClassId = 9 OrElse ClassId = 17 OrElse ClassId = 18 OrElse ClassId = 19 Then
            Dim As String SymbolText = Schema27Value(NodeRow, 9)
            Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
            If ClassId = 9 Then
                ' astHasSideFx() uses this same native symb.bi flag. It does
                ' not infer purity from the source body of a user routine.
                Const COMPILER_CALL_CAN_BE_CLONED As LongInt = &H80000
                If ReviewMutableInputs = 0 Then
                    If TypeRow = 0 OrElse (Schema27Number(TypeRow, 12) And COMPILER_CALL_CAN_BE_CLONED) = 0 Then HasSideEffects = -1
                End If
                If Schema27Value(TypeRow, 18) = "runtime" Then
                    Select Case Schema27Value(TypeRow, 15)
                    Case "malloc", "calloc", "realloc", "fb_MutexCreate", "fb_FileOpen", "fb_FileOpenTcp", "fb_FileOpenTcpServer"
                        HasBoundaryInput = -1
                    End Select
                End If
            End If
            Dim As String NameText = UCase(Schema27Value(TypeRow, 2))
            WorkLeft -= Len(NameText): If WorkLeft < 0 Then Return 0
            ' These are the original rule's explicit naming conventions.
            ' Only a selected binding opts in; strings and macro names do not.
            ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: these are analyzer vocabulary labels, not user data
            If InStr(NameText, "USERPATH") OrElse InStr(NameText, "PASSWORD") OrElse InStr(NameText, "TOKEN") OrElse _
                InStr(NameText, "MUTEX") OrElse InStr(NameText, "SOCKET") Then HasBoundaryInput = -1
        End If
        For Edge As Integer = 0 To 1
            Dim As LongInt ChildSlot = IIf(Edge = 0, Snapshot.Nodes(Slot).LeftSlot, Snapshot.Nodes(Slot).RightSlot)
            If ChildSlot > 0 AndAlso Seen(ChildSlot) <> Stamp Then
                If Count >= Snapshot.NodeCount Then FailureText = "assertion tree traversal exceeded its node inventory": Return 0
                Seen(ChildSlot) = Stamp: Count += 1: Queue(Count) = ChildSlot
            End If
        Next Edge
        Position += 1
    Loop
    Return -1
End Function

Function CollectAssertionConditions(Uses() As CompilerAssertionUse, ByVal UseCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer CheckArgumentPolicies = RuleIsEnabled("FBL-TEST-001", "test") OrElse RuleIsEnabled("FBL-TEST-002", "test")
    Dim As Integer CheckComposite = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-TEST-009", "test")
    Dim As Integer ReviewMutableInputs = Options.AssertionMutableInputsOnly AndAlso RuleIsEnabled("FBL-TEST-001", "test")
    If CheckComposite Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String Features(0 To 2) = {"typed-source-expressions", "parsed-expression-origins", "parser-expression-observations"}
            For FeatureSlot As Integer = 0 To UBound(Features)
                If ExpressionReceiptCapability(ModuleOrdinal, Features(FeatureSlot)) = 0 Then
                    FailureText = "composite assertions require " + Features(FeatureSlot): Return 0
                End If
            Next FeatureSlot
        Next ModuleOrdinal
    End If
    Dim As UByte FormalModes()
    ReDim FormalModes(0 To 0)
    If ReviewMutableInputs Then
        If AssertionFormalModes(FormalModes(), WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As SemanticCallIndex Snapshot
    Dim As LongInt Seen(), Queue()
    If CheckArgumentPolicies Then
        If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then Return 0
        ReDim Seen(0 To Snapshot.NodeCount), Queue(0 To Snapshot.NodeCount)
    End If
    Dim As LongInt Heads(0 To SCHEMA27_HASH_SIZE - 1), NextUse(), ArgumentStamp
    ReDim NextUse(0 To UseCount)
    For Slot As LongInt = 0 To UseCount - 1
        Dim As Integer Bucket = Schema27Bucket(Uses(Slot).IdentityText)
        NextUse(Slot) = Heads(Bucket): Heads(Bucket) = Slot + 1
    Next Slot
    ' The validated expression graph orders every child before its parent.
    ' A folded outer result is not enough to move false ANDALSO runtimeValue
    ' into #assert: all original evaluated operands must also be constant.
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion expression budget exceeded": Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        Dim As LongInt ConstantRow = Schema27Find("C", "expression", IdentityText)
        Schema27Rows(RowIndex).WorkOrdinal = 0
        If ConstantRow > 0 Then
            If Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST Then
                Schema27Rows(RowIndex).WorkOrdinal = -1
            ElseIf Schema20Choice(Schema27Value(ConstantRow, 3), "|bytes|wide-units|") Then
                Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 13))
                If Schema27Value(SymbolRow, 18) = "compiler" Then Schema27Rows(RowIndex).WorkOrdinal = -1
            End If
        End If
        If OperandRow > 0 Then
            For ChildField As Integer = 4 To 5
                If Schema27Value(OperandRow, ChildField) <> "0" Then
                    Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, ChildField))
                    If ChildRow = 0 OrElse Schema27Rows(ChildRow).WorkOrdinal = 0 Then Schema27Rows(RowIndex).WorkOrdinal = 0
                End If
            Next ChildField
        End If
        If OperandRow > 0 AndAlso Schema27Value(OperandRow, 2) = "binary" AndAlso _
           Schema27Value(OperandRow, 3) = "equal" Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", IdentityText)
            Dim As String StatementText = Schema27Value(OwnerRow, 3)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementText, "start")
            Dim As String InvocationId = Schema27Value(MacroRow, 3)
            Dim As LongInt InvocationRow = Schema27Find("MI", InvocationId)
            ' The macro's generated IF owns its outer comparison with zero.
            ' The argument's own comparisons and calls are not that IF test.
            Dim As LongInt GroupRow = Schema27Find("EX", Schema27Value(OperandRow, 4))
            Dim As LongInt RightValue = Schema27Find("C", "expression", Schema27Value(OperandRow, 5))
            If StatementRow > 0 AndAlso Schema27Number(StatementRow, 9) = 266 AndAlso _
               InvocationRow > 0 AndAlso AssertionBuiltin(InvocationRow) AndAlso _
               Schema27Value(GroupRow, 2) = "group" AndAlso Schema27Value(GroupRow, 3) = "parentheses" AndAlso _
               Schema27Value(RightValue, 4) = "0" Then
                Dim As LongInt ArgumentRow = Schema27Find("E", Schema27Value(GroupRow, 4))
                Dim As LongInt MatchingUse = Heads(Schema27Bucket(InvocationId))
                Do While MatchingUse > 0
                    Dim As LongInt Slot = MatchingUse - 1
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "assertion identity budget exceeded": Return 0
                    If Uses(Slot).IdentityText = InvocationId Then
                        ' Inner argument equality expressions can have the
                        ' same shape. The last generated comparison is outer.
                        Uses(Slot).HasCondition = -1
                        If CheckComposite Then
                            Uses(Slot).HasCompositeCondition = 0
                            If Schema27Number(InvocationRow, 2) = 0 AndAlso _
                               (Uses(Slot).MacroName = "ASSERT" OrElse Uses(Slot).MacroName = "__ASSERT") Then
                                Uses(Slot).HasCompositeCondition = CompositeAssertionCondition(ArgumentRow, WorkLeft, FailureText)
                                If Len(FailureText) Then Return 0
                            End If
                        End If
                        Uses(Slot).IsConstant = (ArgumentRow > 0 AndAlso Schema27Rows(ArgumentRow).WorkOrdinal <> 0)
                        Uses(Slot).AlwaysFails = (Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
                            Schema20Choice(Schema27Value(ConstantRow, 3), "|signed|unsigned|") AndAlso _
                            Schema27Value(ConstantRow, 4) <> "0")
                        If CheckArgumentPolicies Then
                            ArgumentStamp += 1
                            If AssertionArgumentPolicies(ArgumentRow, ArgumentStamp, Snapshot, Seen(), Queue(), _
                                FormalModes(), ReviewMutableInputs, Uses(Slot).HasSideEffects, _
                                Uses(Slot).HasBoundaryInput, WorkLeft, FailureText) = 0 Then Return 0
                        End If
                        Exit Do
                    End If
                    MatchingUse = NextUse(Slot)
                Loop
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To UseCount - 1
        If Uses(Slot).HasBody AndAlso Uses(Slot).HasCondition = 0 Then
            FailureText = "enabled assertion has no original condition receipt": Return 0
        End If
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' One bounded secondary query, with exact non-assertion AST equivalence
' -------------------------------------------------------------------------

Function AssertionSourceBindings(ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    BindingPayloads() As String, BindingIdentities() As String, ByRef BindingCount As LongInt) As String
    ' CONST declarations do not need runtime AST nodes. Include their values
    ' in the equivalence proof so a changed #if branch cannot silently select
    ' a different constant with the same name and statement keyword.
    FailureText = ""
    Dim As String Result
    Dim As Long EnumOrdinals()
    Dim As LongInt TotalBytes
    ReDim BindingPayloads(0 To Schema27Count("T"))
    ReDim BindingIdentities(0 To Schema27Count("T"))
    BindingCount = 0
    If BooleanReplayEnumOrdinals(EnumOrdinals()) = 0 Then
        FailureText = "assertion enum binding proof is incomplete": Return ""
    End If
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt LatestRow = Schema27Find("T", IdentityText)
        If LatestRow = RowIndex AndAlso Schema27Value(RowIndex, 18) = "source" Then
            Dim As String Payload = BooleanReplaySymbol(IdentityText, EnumOrdinals())
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", IdentityText, "value")
            ' Native subtype IDs belong to one export. Enabling assertions
            ' can insert symbols before a later enum or UDT without changing
            ' that type. Compare its validated binding payload instead, as
            ' the AST replay already does for selected symbols.
            Dim As String SubtypeBinding = BooleanReplaySymbol(Schema27Value(TypeRow, 5), EnumOrdinals())
            Payload += Schema27Key("source-type", Schema27Value(TypeRow, 4), _
                SubtypeBinding, Schema27Value(TypeRow, 6) + ":" + Schema27Value(TypeRow, 9))
            WorkLeft -= Len(Payload) + 1
            If WorkLeft < 0 OrElse Len(Payload) > BOOLEAN_REPLAY_TEXT_LIMIT - TotalBytes Then
                FailureText = "assertion binding proof exceeds its bound": Return ""
            End If
            BindingPayloads(BindingCount) = Payload
            BindingIdentities(BindingCount) = IdentityText
            BindingCount += 1
            TotalBytes += Len(Payload)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Enabling assertions can change symbol discovery order without changing
    ' the source program. Sort complete binding receipts, keeping duplicates,
    ' so the comparison still detects missing or altered declarations.
    Dim As LongInt Gap = BindingCount \ 2
    Do While Gap > 0
        For Slot As LongInt = Gap To BindingCount - 1
            Dim As String Current = BindingPayloads(Slot)
            Dim As String CurrentIdentity = BindingIdentities(Slot)
            Dim As LongInt Position = Slot
            Do While Position >= Gap
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return ""
                If BindingPayloads(Position - Gap) <= Current Then Exit Do
                BindingPayloads(Position) = BindingPayloads(Position - Gap)
                BindingIdentities(Position) = BindingIdentities(Position - Gap)
                Position -= Gap
            Loop
            BindingPayloads(Position) = Current
            BindingIdentities(Position) = CurrentIdentity
        Next Slot
        Gap \= 2
    Loop
    For Slot As LongInt = 0 To BindingCount - 1
        Result += BindingPayloads(Slot)
    Next Slot
    Return Result
End Function

' A query-only symbol may come from compiler support code guarded for
' assertions. Require physical declaration sites inside that exact guard.
Private Function AssertionQueryOnlyOwnerProcedure(ByVal ProcedureIdentity As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ProcedureRow = Schema27Find("T", ProcedureIdentity)
    If ProcedureRow = 0 Then
        TraceLog "assertion query owner symbol missing: " + ProcedureIdentity
        Return 0
    End If
    If Schema27Value(ProcedureRow, 3) <> "procedure" OrElse _
       Schema27Value(ProcedureRow, 18) <> "source" Then
        TraceLog "assertion query owner symbol rejected: id=" + ProcedureIdentity + _
            " kind=" + Schema27Value(ProcedureRow, 3) + " origin=" + Schema27Value(ProcedureRow, 18)
        Return 0
    End If

    Dim As LongInt DeclarationRow = Schema27First("DCL")
    Dim As Integer FoundDefinition = 0, FoundDeclaration = 0
    Do While DeclarationRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return 0
        If Schema27Value(DeclarationRow, 2) = ProcedureIdentity Then
            FoundDeclaration = -1
            If Schema27Value(DeclarationRow, 5) <> "1" Then
                TraceLog "assertion query owner declaration is not physical: id=" + ProcedureIdentity + _
                    " kind=" + Schema27Value(DeclarationRow, 3) + " physical=" + Schema27Value(DeclarationRow, 5)
                Return 0
            End If
            Dim As BooleanReplayStatement Site
            Site.SitePath = Schema27Value(DeclarationRow, 6)
            Site.SiteLine = Schema27Number(DeclarationRow, 7)
            If BooleanReplayAssertionOnlySite(Site, WorkLeft, FailureText) = 0 OrElse _
               Len(FailureText) Then
                TraceLog "assertion query owner declaration rejected: id=" + ProcedureIdentity + _
                    " kind=" + Schema27Value(DeclarationRow, 3) + " path=" + Site.SitePath + _
                    " line=" + Str(Site.SiteLine) + " failure=" + FailureText
                Return 0
            End If
            If Schema27Value(DeclarationRow, 3) = "procedure-definition" Then FoundDefinition = -1
        End If
        DeclarationRow = Schema27Rows(DeclarationRow).NextTag
    Loop
    If FoundDefinition AndAlso FoundDeclaration Then Return -1
    TraceLog "assertion query owner lacks guarded definition: id=" + ProcedureIdentity + _
        " found-definition=" + Str(FoundDefinition) + " found-declaration=" + Str(FoundDeclaration)
    Return 0
End Function

' Query-only generated locals can lack declaration receipts. Accept them only
' when all physical binding sites and their source procedure are assertion-only.
Private Function AssertionQueryOnlyBinding(ByVal IdentityText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    FailureText = ""
    TraceLog "assertion query binding candidate: " + IdentityText
    Dim As LongInt DeclarationRow = Schema27First("DCL")
    Dim As Integer FoundDeclaration = 0, HasDcl = 0
    Do While DeclarationRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return 0
        If Schema27Value(DeclarationRow, 2) = IdentityText Then
            HasDcl = -1
            If Schema27Value(DeclarationRow, 5) <> "1" Then
                TraceLog "assertion query binding declaration is not physical: " + IdentityText
                Return 0
            End If
            Dim As BooleanReplayStatement Site
            Site.SitePath = Schema27Value(DeclarationRow, 6)
            Site.SiteLine = Schema27Number(DeclarationRow, 7)
            If BooleanReplayAssertionOnlySite(Site, WorkLeft, FailureText) = 0 OrElse _
               Len(FailureText) Then
                TraceLog "assertion query binding declaration rejected: id=" + IdentityText + _
                    " path=" + Site.SitePath + " line=" + Str(Site.SiteLine) + " failure=" + FailureText
                Return 0
            End If
            FoundDeclaration = -1
        End If
        DeclarationRow = Schema27Rows(DeclarationRow).NextTag
    Loop
    If HasDcl Then
        TraceLog "assertion query binding accepted by DCL: " + IdentityText
        Return FoundDeclaration
    End If

    ' B rows use an insertion ordinal as their index key. Match the symbol ID
    ' in the row itself while charging every scanned row to the work budget.
    Dim As LongInt BindingRow = Schema27First("B")
    Dim As LongInt BindingRows = 0
    Dim As Integer FoundReference = 0
    Do While BindingRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion binding site scan exceeds its bound": Return 0
        If Schema27Value(BindingRow, 1) = IdentityText Then
            BindingRows += 1
            If BindingRows > ASSERTION_BINDING_SITE_LIMIT Then
                FailureText = "assertion binding site fallback exceeds its bound": Return 0
            End If
            Select Case Schema27Value(BindingRow, 2)
            Case "declaration"
                FoundDeclaration = -1
            Case "reference"
                FoundReference = -1
            Case Else
                TraceLog "assertion query binding kind rejected: id=" + IdentityText + _
                    " kind=" + Schema27Value(BindingRow, 2)
                Return 0
            End Select
            If Schema27Value(BindingRow, 3) <> "1" Then
                TraceLog "assertion query binding site is not physical: id=" + IdentityText + _
                    " kind=" + Schema27Value(BindingRow, 2) + " physical=" + Schema27Value(BindingRow, 3)
                Return 0
            End If
            Dim As BooleanReplayStatement Site
            Site.SitePath = Schema27Value(BindingRow, 4)
            Site.SiteLine = Schema27Number(BindingRow, 5)
            If BooleanReplayAssertionOnlySite(Site, WorkLeft, FailureText) = 0 OrElse _
               Len(FailureText) Then
                TraceLog "assertion query binding site rejected: id=" + IdentityText + _
                    " kind=" + Schema27Value(BindingRow, 2) + " path=" + Site.SitePath + _
                    " line=" + Str(Site.SiteLine) + " failure=" + FailureText
                Return 0
            End If
        End If
        BindingRow = Schema27Rows(BindingRow).NextTag
    Loop
    If BindingRows = 0 Then
        TraceLog "assertion query binding has no B sites: " + IdentityText
        Return 0
    End If
    If FoundDeclaration Then
        TraceLog "assertion query binding accepted by B declaration: " + IdentityText
        Return -1
    End If
    If FoundReference = 0 Then
        TraceLog "assertion query binding has no references: " + IdentityText
        Return 0
    End If

    Dim As LongInt SymbolRow = Schema27Find("T", IdentityText)
    If SymbolRow = 0 Then
        TraceLog "assertion query binding symbol missing: " + IdentityText
        Return 0
    End If
    Dim As String OwnerIdentity = Schema27Value(SymbolRow, 8)
    TraceLog "assertion query binding owner: id=" + IdentityText + _
        " kind=" + Schema27Value(SymbolRow, 3) + " origin=" + Schema27Value(SymbolRow, 18) + _
        " owner=" + OwnerIdentity + " rows=" + Str(BindingRows)
    If Schema27Value(SymbolRow, 3) <> "variable" OrElse _
       Schema27Value(SymbolRow, 18) <> "source" OrElse Len(OwnerIdentity) = 0 OrElse _
       OwnerIdentity = IdentityText Then Return 0
    If AssertionQueryOnlyOwnerProcedure(OwnerIdentity, WorkLeft, FailureText) Then
        If Len(FailureText) Then Return 0
        TraceLog "assertion query local binding follows guarded procedure: " + IdentityText
        Return -1
    End If
    TraceLog "assertion query binding owner proof failed: id=" + IdentityText + _
        " owner=" + OwnerIdentity + " failure=" + FailureText
    Return 0
End Function
' The query may add source bindings only when every unmatched binding is
' physically declared under the exact assertion-only source guard.
Private Function AssertionSourceBindingsMatch(OriginalPayloads() As String, _
    OriginalIdentities() As String, ByVal OriginalCount As LongInt, _
    QueryPayloads() As String, QueryIdentities() As String, ByVal QueryCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    FailureText = "compiler assertion query changed source bindings"
    Dim As LongInt OriginalSlot, QuerySlot
    Do While OriginalSlot < OriginalCount OrElse QuerySlot < QueryCount
        Dim As String OriginalPayload, QueryPayload
        If OriginalSlot < OriginalCount Then OriginalPayload = OriginalPayloads(OriginalSlot)
        If QuerySlot < QueryCount Then QueryPayload = QueryPayloads(QuerySlot)
        If OriginalSlot < OriginalCount AndAlso QuerySlot < QueryCount AndAlso _
           OriginalPayload = QueryPayload Then
            Dim As LongInt OriginalEnd = OriginalSlot + 1, QueryEnd = QuerySlot + 1
            Do While OriginalEnd < OriginalCount AndAlso OriginalPayloads(OriginalEnd) = OriginalPayload
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return 0
                OriginalEnd += 1
            Loop
            Do While QueryEnd < QueryCount AndAlso QueryPayloads(QueryEnd) = QueryPayload
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return 0
                QueryEnd += 1
            Loop
            Dim As LongInt OriginalSize = OriginalEnd - OriginalSlot
            Dim As LongInt QuerySize = QueryEnd - QuerySlot
            If QuerySize < OriginalSize Then
                FailureText = "compiler assertion query removed a source binding: " + _
                    Left(OriginalIdentities(OriginalSlot), 512): Return 0
            End If
            Dim As LongInt ExtraCount = QuerySize - OriginalSize
            If ExtraCount > 0 Then
                Dim As LongInt GuardedCount
                For Slot As LongInt = QuerySlot To QueryEnd - 1
                    If AssertionQueryOnlyBinding(QueryIdentities(Slot), WorkLeft, FailureText) Then
                        GuardedCount += 1
                    ElseIf Len(FailureText) Then
                        Return 0
                    End If
                Next Slot
                If GuardedCount < ExtraCount Then
                    FailureText = "compiler assertion query added a source binding outside the exact assertion guard"
                    Return 0
                End If
            End If
            OriginalSlot = OriginalEnd
            QuerySlot = QueryEnd
        ElseIf QuerySlot < QueryCount AndAlso _
            (OriginalSlot >= OriginalCount OrElse QueryPayload < OriginalPayload) Then
            Dim As LongInt QueryEnd = QuerySlot + 1
            Do While QueryEnd < QueryCount AndAlso QueryPayloads(QueryEnd) = QueryPayload
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "assertion binding proof exceeds its bound": Return 0
                QueryEnd += 1
            Loop
            For Slot As LongInt = QuerySlot To QueryEnd - 1
                If AssertionQueryOnlyBinding(QueryIdentities(Slot), WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) = 0 Then _
                        FailureText = "compiler assertion query added a source binding outside the exact assertion guard"
                    Return 0
                End If
            Next Slot
            QuerySlot = QueryEnd
        Else
            FailureText = "compiler assertion query removed or changed a source binding: " + _
                Left(OriginalIdentities(OriginalSlot), 512)
            Return 0
        End If
    Loop
    Return -1
End Function

Function AssertionReplayFrame(Statements() As BooleanReplayStatement, ByRef StatementCount As LongInt, _
    Nodes() As BooleanReplayNode, ByRef NodeCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If IndexBooleanReplayFrame(Statements(), StatementCount, Nodes(), NodeCount, FailureText) = 0 Then Return 0
    Dim As String FrameRootPath = Schema27Value(Schema27First("M"), 1)
    For Slot As LongInt = 1 To StatementCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion replay site budget exceeded": Return 0
        EmptyBodyReportSite FrameRootPath, Statements(Slot).RowIndex, _
            Statements(Slot).SitePath, Statements(Slot).SiteLine, Statements(Slot).SiteColumn
    Next Slot
    Dim As LongInt StatementMap(), NodeMap(), WrittenStatements, WrittenNodes
    ReDim StatementMap(0 To StatementCount): ReDim NodeMap(0 To NodeCount)
    For Slot As LongInt = 1 To StatementCount
        Dim As LongInt MacroRow = Schema27Find("MR", "statement", _
            Schema27Value(Statements(Slot).RowIndex, 1), "start")
        If Len(AssertionAncestor(Schema27Value(MacroRow, 3), WorkLeft)) Then Continue For
        WrittenStatements += 1: StatementMap(Slot) = WrittenStatements
        Statements(WrittenStatements) = Statements(Slot)
    Next Slot
    For Slot As LongInt = 1 To NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion replay budget exceeded": Return 0
        Dim As LongInt StatementSlot = Nodes(Slot).StatementSlot
        If StatementSlot > 0 AndAlso StatementMap(StatementSlot) = 0 Then Continue For
        Dim As LongInt ParentSlot = Nodes(Slot).ParentSlot
        If ParentSlot > 0 AndAlso NodeMap(ParentSlot) = 0 Then
            ' Default arguments keep their declaration's source owner after
            ' cloning into a call. The validated native parent tree places
            ' those nodes inside the assertion, so remove the whole subtree.
            ' The remaining program and source bindings must still match.
            Continue For
        End If
        WrittenNodes += 1: NodeMap(Slot) = WrittenNodes
        Nodes(WrittenNodes) = Nodes(Slot)
        Nodes(WrittenNodes).StatementSlot = StatementMap(StatementSlot)
        Nodes(WrittenNodes).ParentSlot = NodeMap(ParentSlot)
    Next Slot
    StatementCount = WrittenStatements: NodeCount = WrittenNodes
    Return -1
End Function

' The compiler may assign new model IDs when assertions become active.
' Source identity and written arguments must instead identify each original
' use exactly once. Extra query uses are checked by the replay proof later.
Function MatchAssertionQueryUses(Uses() As CompilerAssertionUse, ByVal UseCount As LongInt, _
    QueryUses() As CompilerAssertionUse, ByVal QueryUseCount As LongInt, _
    MatchedSlots() As LongInt, ByRef WorkLeft As LongInt) As Integer
    If UseCount < 0 OrElse QueryUseCount < UseCount Then Return 0
    If UseCount = 0 Then Return -1
    Dim As Integer MatchedQuery()
    ReDim MatchedSlots(0 To UseCount - 1)
    ' Preserve the existing ordered comparison for repeated expansions at
    ' the same written site. Only a changed use set needs unique matching.
    If QueryUseCount = UseCount Then
        Dim As Integer OrderedMatch = -1
        For Slot As LongInt = 0 To UseCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If QueryUses(Slot).MacroName <> Uses(Slot).MacroName OrElse _
               QueryUses(Slot).ArgumentText <> Uses(Slot).ArgumentText OrElse QueryUses(Slot).UnitKind <> Uses(Slot).UnitKind OrElse _
               ComparablePath(QueryUses(Slot).Site.Path) <> ComparablePath(Uses(Slot).Site.Path) OrElse _
               QueryUses(Slot).Site.LineNumber <> Uses(Slot).Site.LineNumber OrElse _
               QueryUses(Slot).Site.ColumnNumber <> Uses(Slot).Site.ColumnNumber Then OrderedMatch = 0: Exit For
            MatchedSlots(Slot) = Slot
        Next Slot
        If OrderedMatch <> 0 Then Return -1
    End If
    ReDim MatchedQuery(0 To QueryUseCount - 1)
    For Slot As LongInt = 0 To UseCount - 1
        Dim As LongInt MatchCount = 0, MatchSlot = -1
        For QuerySlot As LongInt = 0 To QueryUseCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If QueryUses(QuerySlot).MacroName <> Uses(Slot).MacroName OrElse _
               QueryUses(QuerySlot).ArgumentText <> Uses(Slot).ArgumentText OrElse QueryUses(QuerySlot).UnitKind <> Uses(Slot).UnitKind OrElse _
               ComparablePath(QueryUses(QuerySlot).Site.Path) <> ComparablePath(Uses(Slot).Site.Path) OrElse _
               QueryUses(QuerySlot).Site.LineNumber <> Uses(Slot).Site.LineNumber OrElse _
               QueryUses(QuerySlot).Site.ColumnNumber <> Uses(Slot).Site.ColumnNumber Then Continue For
            MatchCount += 1: MatchSlot = QuerySlot
        Next QuerySlot
        If MatchCount <> 1 OrElse MatchedQuery(MatchSlot) <> 0 Then Return 0
        MatchedSlots(Slot) = MatchSlot: MatchedQuery(MatchSlot) = -1
    Next Slot
    Return -1
End Function

' The query changes which stores are observed. Its exact AST comparison must
' use procedure inputs captured before backend liveness rewrites, rather than
' accepting the optimized frame or discarding declaration initializers.
Private Function AssertionOriginalProcedureInputs(ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion procedure input budget exceeded": Return 0
        If ExpressionReceiptCapability(ModuleOrdinal, "pre-backend-procedure-inputs") = 0 Then
            FailureText = "assertion query requires pre-backend-procedure-inputs": Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Private Function AssertionQueryCachePolicyKey() As String
    Dim As String Result = LTrim(Str(Options.AssertionMutableInputsOnly))
    If SelectedRuleCount > 0 Then Result += ":selected" Else Result += ":all"
    If RuleIsEnabled("FBL-TEST-001", "test") Then Result += ":test001" Else Result += ":no-test001"
    If RuleIsEnabled("FBL-TEST-002", "test") Then Result += ":test002" Else Result += ":no-test002"
    If RuleIsEnabled("FBL-TEST-009", "test") Then Result += ":test009" Else Result += ":no-test009"
    Return Result
End Function

Private Function AssertionQueryCacheApply(ByRef RootPath As String, Uses() As CompilerAssertionUse, _
    ByVal UseCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Comparisons As CompilerAssertionComparisonQuery Ptr) As Integer
    FailureText = ""
    If Schema27IndexNonce <= 0 OrElse AssertionQueryCacheNonce <> Schema27IndexNonce OrElse _
       AssertionQueryCacheUseCount <> UseCount OrElse _
       AssertionQueryCacheRoot <> ComparablePath(RootPath) OrElse _
       AssertionQueryCachePolicy <> AssertionQueryCachePolicyKey() Then Return 0
    If Comparisons <> 0 AndAlso AssertionQueryCacheComparisonReady = 0 Then Return 0
    For Slot As LongInt = 0 To UseCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assertion query cache verification budget exceeded": Return 0
        If Uses(Slot).IdentityText <> AssertionQueryCacheUses(Slot).IdentityText Then Return 0
    Next Slot
    For Slot As LongInt = 0 To UseCount - 1
        Uses(Slot).IsConstant = AssertionQueryCacheUses(Slot).IsConstant
        Uses(Slot).AlwaysFails = AssertionQueryCacheUses(Slot).AlwaysFails
        Uses(Slot).HasCondition = AssertionQueryCacheUses(Slot).HasCondition
        Uses(Slot).HasCompositeCondition = AssertionQueryCacheUses(Slot).HasCompositeCondition
        Uses(Slot).HasSideEffects = AssertionQueryCacheUses(Slot).HasSideEffects
        Uses(Slot).HasBoundaryInput = AssertionQueryCacheUses(Slot).HasBoundaryInput
    Next Slot
    If Comparisons <> 0 Then
        Comparisons->FindingCount = AssertionQueryCacheFindingCount
        Dim As LongInt FindingCapacity = 31
        If AssertionQueryCacheFindingCount > FindingCapacity Then _
            FindingCapacity = AssertionQueryCacheFindingCount
        ReDim Comparisons->Findings(0 To FindingCapacity)
        For Slot As LongInt = 1 To AssertionQueryCacheFindingCount
            Comparisons->Findings(Slot) = AssertionQueryCacheFindings(Slot)
        Next Slot
    End If
    TraceLog "assertion query cache hit: root=" + RootPath + " uses=" + Str(UseCount)
    Return -1
End Function

Private Sub AssertionQueryCacheStore(ByRef RootPath As String, Uses() As CompilerAssertionUse, _
    ByVal UseCount As LongInt, ByVal Comparisons As CompilerAssertionComparisonQuery Ptr)
    If Schema27IndexLoaded = 0 OrElse Schema27FactsComplete = 0 OrElse _
       Schema27IndexNonce <= 0 OrElse UseCount < 0 OrElse UseCount > ASSERTION_USE_LIMIT Then Exit Sub
    AssertionQueryCacheNonce = Schema27IndexNonce
    AssertionQueryCacheRoot = ComparablePath(RootPath)
    AssertionQueryCachePolicy = AssertionQueryCachePolicyKey()
    AssertionQueryCacheUseCount = UseCount
    If UseCount > 0 Then
        ReDim AssertionQueryCacheUses(0 To UseCount - 1)
        For Slot As LongInt = 0 To UseCount - 1
            AssertionQueryCacheUses(Slot).IdentityText = Uses(Slot).IdentityText
            AssertionQueryCacheUses(Slot).IsConstant = Uses(Slot).IsConstant
            AssertionQueryCacheUses(Slot).AlwaysFails = Uses(Slot).AlwaysFails
            AssertionQueryCacheUses(Slot).HasCondition = Uses(Slot).HasCondition
            AssertionQueryCacheUses(Slot).HasCompositeCondition = Uses(Slot).HasCompositeCondition
            AssertionQueryCacheUses(Slot).HasSideEffects = Uses(Slot).HasSideEffects
            AssertionQueryCacheUses(Slot).HasBoundaryInput = Uses(Slot).HasBoundaryInput
        Next Slot
    Else
        Erase AssertionQueryCacheUses
    End If
    AssertionQueryCacheComparisonReady = 0
    AssertionQueryCacheFindingCount = 0
    Erase AssertionQueryCacheFindings
    If Comparisons <> 0 AndAlso Comparisons->FindingCount >= 0 AndAlso _
       Comparisons->FindingCount <= ASSERTION_USE_LIMIT Then
        AssertionQueryCacheFindingCount = Comparisons->FindingCount
        ReDim AssertionQueryCacheFindings(0 To AssertionQueryCacheFindingCount)
        For Slot As LongInt = 1 To AssertionQueryCacheFindingCount
            AssertionQueryCacheFindings(Slot) = Comparisons->Findings(Slot)
        Next Slot
        AssertionQueryCacheComparisonReady = -1
    End If
    TraceLog "assertion query cache stored: root=" + RootPath + " uses=" + Str(UseCount)
End Sub
Function QueryAssertionConditions(ByRef RootPath As String, Uses() As CompilerAssertionUse, _
    ByVal UseCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Comparisons As CompilerAssertionComparisonQuery Ptr = 0) As Integer
    If AssertionOriginalProcedureInputs(WorkLeft, FailureText) = 0 Then Return 0
    If AssertionQueryCacheApply(RootPath, Uses(), UseCount, WorkLeft, FailureText, Comparisons) Then Return -1
    If Len(FailureText) Then Return 0
    Dim As BooleanReplayStatement OriginalStatements(), QueryStatements()
    Dim As BooleanReplayNode OriginalNodes(), QueryNodes()
    Dim As LongInt OriginalCount, OriginalNodeCount, QueryCount, QueryNodeCount
    Dim As CompilerAssertionUse QueryUses()
    Dim As LongInt QueryUseCount
    Dim As LongInt MatchedSlots()
    ' Suspension replaces model-owned context strings as well as row tables.
    ' Keep owned primary identities and compile settings for the entire query.
    Dim As String PrimaryRoot = RootPath
    Dim As String PrimaryProducer = Schema27Value(Schema27First("FBCSEM"), 2)
    Dim As String PrimaryBackend = Schema27Value(Schema27First("Q"), 5)
    If AssertionReplayFrame(OriginalStatements(), OriginalCount, OriginalNodes(), OriginalNodeCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String OriginalBindingPayloads(), OriginalBindingIdentities()
    Dim As LongInt OriginalBindingCount
    Dim As String OriginalBindings = AssertionSourceBindings(WorkLeft, FailureText, _
        OriginalBindingPayloads(), OriginalBindingIdentities(), OriginalBindingCount)
    If Len(FailureText) Then Return 0
    Dim As String PrimaryConfiguration
    For FieldIndex As Integer = 2 To 9
        PrimaryConfiguration += Schema27Key("option", Str(FieldIndex), Schema27Value(Schema27First("Q"), FieldIndex))
    Next FieldIndex
    Dim As String CompilerPath = FblintFindSemanticCompiler(RootPath)
    Dim As String BasePath, ModelPath, OutputPath, CompilerOutput, TargetOverride, ExpressionPath
    If Len(Options.CompilerTarget) = 0 Then TargetOverride = Schema27Value(Schema27First("Q"), 2)
    Dim As Long ExitCode
    Dim As Integer Valid
    Dim As Schema27IndexSnapshot Saved
    Dim As String LatestTypes()
    Dim As LongInt CanonicalIds()
    FailureText = "compiler assertion query failed; the disabled argument may not compile with -eassert"
    If Len(CompilerPath) = 0 OrElse FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then Return 0
    Do
        If FblintLaunchCompiler(CompilerPath, PrimaryRoot, ModelPath, OutputPath, CompilerOutput, ExitCode, _
            0, TargetOverride, 0, "", "", FBLINT_CAPTURE_USE_CURRENT, _
            FBLINT_CAPTURE_USE_CURRENT, FBLINT_CAPTURE_USE_CURRENT, -1, PrimaryBackend) = 0 OrElse ExitCode <> 0 Then Exit Do
        If Schema27SuspendIndex(Saved) = 0 Then Exit Do
        FailureText = "compiler assertion query model is invalid"
        If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
            If Len(Schema27Failure) Then FailureText += ": " + Schema27Failure
            Exit Do
        End If
        If Schema27Count("M") <> 1 Then FailureText = "compiler assertion query has multiple modules": Exit Do
        If AssertionOriginalProcedureInputs(WorkLeft, FailureText) = 0 Then Exit Do
        If Schema27Value(Schema27First("FBCSEM"), 2) <> PrimaryProducer Then _
            FailureText = "compiler assertion query producer differs from the primary model": Exit Do
        If ComparablePath(Schema27Value(Schema27First("M"), 1)) <> ComparablePath(PrimaryRoot) Then _
            FailureText = "compiler assertion query source differs from the primary model": Exit Do
        Dim As String QueryConfiguration
        For FieldIndex As Integer = 2 To 9
            QueryConfiguration += Schema27Key("option", Str(FieldIndex), Schema27Value(Schema27First("Q"), FieldIndex))
        Next FieldIndex
        If QueryConfiguration <> PrimaryConfiguration Then Exit Do
        If CollectAssertionUses(QueryUses(), QueryUseCount, -1, WorkLeft, FailureText) = 0 Then Exit Do
        FailureText = "compiler assertion query changed selected macro uses"
        If MatchAssertionQueryUses(Uses(), UseCount, QueryUses(), QueryUseCount, MatchedSlots(), WorkLeft) = 0 Then Exit Do
        If CollectAssertionConditions(QueryUses(), QueryUseCount, WorkLeft, FailureText) = 0 OrElse _
           AssertionReplayFrame(QueryStatements(), QueryCount, QueryNodes(), QueryNodeCount, WorkLeft, FailureText) = 0 Then Exit Do
        FailureText = "compiler assertion query changed the non-assertion program"
        If BooleanAssertionQueryFramesMatch(OriginalStatements(), OriginalCount, OriginalNodes(), OriginalNodeCount, _
            QueryStatements(), QueryCount, QueryNodes(), QueryNodeCount, WorkLeft, FailureText) = 0 Then Exit Do
        Dim As String QueryBindingPayloads(), QueryBindingIdentities()
        Dim As LongInt QueryBindingCount
        Dim As String QueryBindings = AssertionSourceBindings(WorkLeft, FailureText, _
            QueryBindingPayloads(), QueryBindingIdentities(), QueryBindingCount)
        If Len(FailureText) Then Exit Do
        If QueryBindings <> OriginalBindings AndAlso _
           AssertionSourceBindingsMatch(OriginalBindingPayloads(), OriginalBindingIdentities(), OriginalBindingCount, _
            QueryBindingPayloads(), QueryBindingIdentities(), QueryBindingCount, WorkLeft, FailureText) = 0 Then Exit Do
        For Slot As LongInt = 0 To UseCount - 1
            Dim As LongInt QuerySlot = MatchedSlots(Slot)
            If QueryUses(QuerySlot).HasCondition = 0 Then
                FailureText = "compiler assertion query has no original condition receipt": Exit Do
            End If
            Uses(Slot).IsConstant = QueryUses(QuerySlot).IsConstant
            Uses(Slot).AlwaysFails = QueryUses(QuerySlot).AlwaysFails
            Uses(Slot).HasCondition = -1
            Uses(Slot).HasSideEffects = QueryUses(QuerySlot).HasSideEffects
            Uses(Slot).HasBoundaryInput = QueryUses(QuerySlot).HasBoundaryInput
            Uses(Slot).HasCompositeCondition = QueryUses(QuerySlot).HasCompositeCondition
        Next Slot
        If Comparisons <> 0 Then
            ' Unlike preprocessing replay, this query parses the original
            ' source with assertions enabled. Macro uses, source bindings,
            ' target configuration and the complete non-assertion program
            ' have already matched. Read actual parser comparisons only in
            ' assertions which were disabled in the original compilation.
            If IndexCompilerBooleanExpressions(FailureText) = 0 OrElse _
               IndexBooleanReplayFrame(QueryStatements(), QueryCount, QueryNodes(), QueryNodeCount, FailureText, 0) = 0 Then Exit Do
            Dim As LongInt InvocationRow = Schema27First("MI")
            Do While InvocationRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                Schema27Rows(InvocationRow).WorkValue = 0
                InvocationRow = Schema27Rows(InvocationRow).NextTag
            Loop
            For Slot As LongInt = 0 To UseCount - 1
                InvocationRow = Schema27Find("MI", QueryUses(MatchedSlots(Slot)).IdentityText)
                If Uses(Slot).HasBody = 0 AndAlso Uses(Slot).IsString = 0 Then Schema27Rows(InvocationRow).WorkValue = -1
            Next Slot
            For Slot As LongInt = 1 To QueryCount
                WorkLeft -= 1
                QueryStatements(Slot).NeedsEager = -1
                Dim As LongInt MacroRow = Schema27Find("MR", "statement", _
                    Schema27Value(QueryStatements(Slot).RowIndex, 1), "start")
                Dim As String AssertionId = AssertionAncestor(Schema27Value(MacroRow, 3), WorkLeft)
                InvocationRow = Schema27Find("MI", AssertionId)
                If InvocationRow > 0 AndAlso Schema27Rows(InvocationRow).WorkValue <> 0 Then _
                    QueryStatements(Slot).NeedsEager = 0
            Next Slot
            If WorkLeft < 0 Then FailureText = "assertion comparison query exceeds work budget": Exit Do
            Comparisons->FindingCount = 0
            ReDim Comparisons->Findings(0 To 31)
            If CollectCompilerComparisonPolicies(PrimaryRoot, QueryStatements(), QueryCount, Comparisons->Findings(), _
                Comparisons->FindingCount, 0, FailureText) = 0 Then Exit Do
        End If
        Valid = -1: Exit Do
    Loop
    Schema27ResumeIndex Saved
    If Valid <> 0 Then
        AssertionQueryCacheStore(RootPath, Uses(), UseCount, Comparisons)
        FailureText = ""
    End If
    FblintDeleteSemanticTemps BasePath, ModelPath, ExpressionPath, OutputPath
    Return Valid
End Function

' Disabled assertions have macro and argument receipts but no runtime input
' expressions. Reuse the existing narrowly verified compiler query, rather
' than teaching the linter a second expression parser for those arguments.
Function CollectCompilerDisabledAssertionComparisons(ByRef RootPath As String, _
    Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, ByRef FailureText As String) As Integer
    If RuleIsEnabled("FBL-BOOL-014", "bool") = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Return -1
    Dim As CompilerAssertionUse Uses()
    Dim As LongInt UseCount, WorkLeft = ASSERTION_WORK_LIMIT
    If CollectAssertionUses(Uses(), UseCount, -1, WorkLeft, FailureText) = 0 Then Return 0
    Dim As Integer NeedsQuery
    For Slot As LongInt = 0 To UseCount - 1
        If Uses(Slot).HasBody = 0 AndAlso Uses(Slot).IsString = 0 Then NeedsQuery = -1
    Next Slot
    If NeedsQuery = 0 Then Return -1
    Dim As CompilerAssertionComparisonQuery Comparisons
    If QueryAssertionConditions(RootPath, Uses(), UseCount, WorkLeft, FailureText, @Comparisons) = 0 Then Return 0
    For Slot As LongInt = 1 To Comparisons.FindingCount
        With Comparisons.Findings(Slot)
            If .RuleId <> "FBL-BOOL-014" Then Continue For
            If AppendCompilerBooleanFinding(Findings(), FindingCount, .RuleId, .CategoryText, .SitePath, _
                .SiteLine, .SiteColumn, .MessageText, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Independent policy publication
' -------------------------------------------------------------------------

Sub RunCompilerAssertionChecks(ByRef RootPath As String)
    If SemanticAssertionRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: assertion policies require complete compiler identities for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "macro-expansions"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "parsed-macro-expressions"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: assertion macro receipts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = ASSERTION_WORK_LIMIT, UseCount
    Dim As String FailureText
    Dim As CompilerAssertionUse Uses()
    If CollectAssertionUses(Uses(), UseCount, -1, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If UseCount = 0 Then Exit Sub
    Dim As Integer CheckConstant = RuleIsEnabled("FBL-TEST-006", "test")
    Dim As Integer CheckFailure = RuleIsEnabled("FBL-TEST-007", "test")
    Dim As Integer CheckString = RuleIsEnabled("FBL-TEST-008", "test")
    Dim As Integer CheckRemovable = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-023", "sec"))
    Dim As Integer CheckSideEffects = RuleIsEnabled("FBL-TEST-001", "test")
    Dim As Integer CheckBoundary = RuleIsEnabled("FBL-TEST-002", "test")
    Dim As Integer CheckComposite = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-TEST-009", "test")
    Dim As Integer NeedsQuery, NumericUseCount
    For Slot As LongInt = 0 To UseCount - 1
        If Uses(Slot).IsString = 0 Then
            NumericUseCount += 1
            If Uses(Slot).HasBody = 0 Then NeedsQuery = -1
        End If
    Next Slot
    If (CheckConstant Or CheckFailure Or CheckSideEffects Or CheckBoundary Or CheckComposite) AndAlso NumericUseCount > 0 Then
        If CollectAssertionConditions(Uses(), UseCount, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
        If NeedsQuery Then
            If QueryAssertionConditions(RootPath, Uses(), UseCount, WorkLeft, FailureText) = 0 Then
                RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
            End If
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As LongInt = 0 To UseCount - 1
        With Uses(Slot)
            Dim As String CategoryText = "test", MessageText, RuleText
            If CheckComposite AndAlso .HasCompositeCondition Then
                RuleText = "FBL-TEST-009"
                MessageText = "Builtin Assert combines independent scalar Boolean clauses; separate assertions can identify the failing clause. " + _
                    "Preserve clause order and enabled-assertion settings. No automatic rewrite."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckSideEffects AndAlso .HasSideEffects Then
                RuleText = "FBL-TEST-001"
                If Options.AssertionMutableInputsOnly Then
                    MessageText = "Builtin assertion calls a selected mutable reference, array or pointer formal; disabled assertions omit that evaluation."
                Else
                    MessageText = "Builtin assertion evaluates a call the compiler cannot safely duplicate; disabled assertions omit that evaluation."
                End If
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckBoundary AndAlso .HasBoundaryInput Then
                RuleText = "FBL-TEST-002"
                MessageText = "Builtin assertion checks a selected resource or input-policy binding; preserve required validation outside removable assertions."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckConstant AndAlso .IsConstant Then
                RuleText = "FBL-TEST-006"
                MessageText = "Compiler confirms a constant builtin assertion condition. Use #assert for a compile-time invariant, " + _
                    "or an explicit error path for deliberate failure. No automatic rewrite."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckFailure AndAlso .AlwaysFails Then
                RuleText = "FBL-TEST-007"
                MessageText = "Builtin assertion always fails when assertions are enabled; use an explicit error or test-failure path " + _
                    "when deliberate failure is intended. No automatic rewrite."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckString AndAlso .IsString Then
                RuleText = "FBL-TEST-008"
                MessageText = "String-literal assertion condition is invalid when assertions are enabled. " + _
                    "FreeBASIC does not use Python string truthiness. No automatic rewrite."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
            If CheckRemovable Then
                RuleText = "FBL-SEC-023": CategoryText = "sec"
                MessageText = "Builtin " + .MacroName + " is omitted without -eassert; do not rely on it alone for " + _
                    "input validation or security contracts. No automatic rewrite."
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleText, MessageText, CategoryText
            End If
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_assertions.bi
