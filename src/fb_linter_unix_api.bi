''
'' Project: fb-linter Unix allocation portability rule
'' File: fb_linter_unix_api.bi
'' Purpose: Find allocator calls whose selected byte count is proven zero.
'' Responsibilities: Exact allocator identity, original arguments and value flow.
'' This file intentionally does NOT infer calls from spelling, treat native
'' ReAllocate(pointer, 0) as an error, or rewrite allocation expressions.
''

#Ifndef FB_LINTER_UNIX_API_BI
#Define FB_LINTER_UNIX_API_BI

#Include Once "fb_linter_integral_value_flow.bi"

Const UNIX_API_RULE_ID As String = "FBL-API-041"
Const UNIX_API_CATEGORY As String = "api"

Const UNIX_API_WORK_LIMIT As LongInt = 32 * SCHEMA27_ROW_LIMIT
Const UNIX_API_FINDING_LIMIT As LongInt = 4096

Type UnixApiFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    DisplayName As String
End Type

Type UnixApiCallKind
    SizeOrdinal1 As Integer
    SizeOrdinal2 As Integer
    ArgumentCount As Integer
    DisplayName As String
End Type

Type UnixApiPathCandidate
    Site As UnixApiFinding
    FirstExpression As LongInt
    SecondExpression As LongInt
End Type

'' -------------------------------------------------------------------------
'' Exact compiler-selected allocation contracts
'' -------------------------------------------------------------------------

Private Function UnixApiUnsignedSize(ByVal SymbolId As LongInt, _
    ByVal PointerBytes As LongInt) As Integer

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 OrElse _
           .ElementBytes <> PointerBytes Then Return 0
        Select Case .DataTypeId And 31
        Case 3, 6, 9, 12
            Return -1
        End Select
    End With
    Return 0
End Function

Private Function UnixApiAnyPointer(ByVal SymbolId As LongInt, _
    ByVal PointerBytes As LongInt) As Integer

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return ((.DataTypeId And &H1E0) = &H20 AndAlso _
            (.DataTypeId And 31) = 0 AndAlso .SubTypeId = 0 AndAlso _
            .ElementBytes = PointerBytes)
    End With
End Function

Private Function UnixApiFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As Integer, ByRef SymbolId As LongInt, _
    ByRef OptionalFlag As Integer, ByRef ModeText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If SemanticValueSpendWork(WorkLeft, _
       "Unix API signature budget exceeded", FailureText) = 0 Then Return 0
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
    If ParameterIndex < 0 OrElse ParameterIndex > UBound(ContractParameters) Then
        FailureText = "Unix API formal parameter is missing"
        Return 0
    End If
    With ContractParameters(ParameterIndex)
        If .Ordinal <> Ordinal OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then
            FailureText = "Unix API formal parameter contract is inconsistent"
            Return 0
        End If
        SymbolId = .SymbolId
        OptionalFlag = .OptionalFlag
        ModeText = .ModeText
        If .DescriptorRank <> 0 Then ModeText = "descriptor"
    End With
    Return -1
End Function

Private Function UnixApiSignature(ByVal ProcedureId As LongInt, _
    ByVal PointerBytes As LongInt, ByVal PointerFirst As Integer, _
    ByVal ArgumentCount As Integer, ByVal OptionalOrdinal As Integer, _
    ByRef FailureText As String, _
    ByRef WorkLeft As LongInt) As Integer

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then _
        FailureText = "Unix API procedure identity is invalid": Return 0
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    If ReturnType = 0 Then _
        FailureText = "Unix API return type receipt is missing": Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .ProcedureKind <> "function" OrElse .CallingConvention <> "cdecl" OrElse _
           .ReturnByRef OrElse .ExplicitCount <> ArgumentCount OrElse _
           (.DataTypeId And &H1E0) <> &H20 OrElse _
           (.DataTypeId And 31) <> 0 OrElse .SubTypeId <> 0 OrElse _
           Schema27Value(ReturnType, 4) <> "any" OrElse _
           Schema27Number(ReturnType, 5) <> 0 OrElse _
           Schema27Number(ReturnType, 6) <> 1 OrElse _
           Schema27Number(ReturnType, 9) <> PointerBytes Then
            Return -1
        End If
    End With
    For Ordinal As Integer = 0 To ArgumentCount - 1
        Dim As LongInt FormalId
        Dim As Integer OptionalFlag
        Dim As String ModeText
        If UnixApiFormal(ProcedureId, Ordinal, FormalId, _
           OptionalFlag, ModeText, _
           WorkLeft, FailureText) = 0 Then Return 0
        If ModeText <> "byval" OrElse _
           (OptionalFlag AndAlso Ordinal <> OptionalOrdinal) Then Return -1
        If Ordinal = 0 AndAlso PointerFirst Then
            If UnixApiAnyPointer(FormalId, PointerBytes) = 0 Then Return -1
        ElseIf UnixApiUnsignedSize(FormalId, PointerBytes) = 0 Then
            Return -1
        End If
    Next Ordinal
    Return 1
End Function

'' A source declaration is accepted only when it selects the external C
'' object itself. A same-spelled FreeBASIC body is project code, not libc.
Private Function UnixApiCall(ByVal ProcedureId As LongInt, _
    ByVal PointerBytes As LongInt, ByRef Kind As UnixApiCallKind, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As UnixApiCallKind EmptyKind
    Kind = EmptyKind
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return -1
    Dim As String AliasText, NameText, OriginText
    With ContractSymbols(ProcedureId)
        AliasText = LCase(.AliasText)
        NameText = UCase(.NameText)
        OriginText = .OriginText
        If OriginText = "runtime" Then
            If NameText = "ALLOCATE" AndAlso AliasText = "malloc" Then
                Kind.ArgumentCount = 1: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = -1: Kind.DisplayName = "Allocate"
            ElseIf NameText = "CALLOCATE" AndAlso AliasText = "calloc" Then
                Kind.ArgumentCount = 2: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = 1: Kind.DisplayName = "CAllocate"
            Else
                Return -1
            End If
        ElseIf OriginText = "source" Then
            If .ProcedurePrototypeRowId < 1 OrElse Len(.BodySourcePath) > 0 OrElse _
               Schema27Value(Schema27Find("K", "symbol", _
                   LTrim(Str(ProcedureId)), "procedure-linkage"), 4) <> "c" Then Return -1
            Select Case AliasText
            Case "malloc"
                Kind.ArgumentCount = 1: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = -1: Kind.DisplayName = "malloc"
            Case "calloc"
                Kind.ArgumentCount = 2: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = 1: Kind.DisplayName = "calloc"
            Case "realloc", "reallocf"
                Kind.ArgumentCount = 2: Kind.SizeOrdinal1 = 1
                Kind.SizeOrdinal2 = -1: Kind.DisplayName = AliasText
            Case "alloca", "__builtin_alloca", "valloc"
                Kind.ArgumentCount = 1: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = -1: Kind.DisplayName = AliasText
            Case "__builtin_alloca_with_align"
                Kind.ArgumentCount = 2: Kind.SizeOrdinal1 = 0
                Kind.SizeOrdinal2 = -1: Kind.DisplayName = AliasText
            Case Else
                Return -1
            End Select
        Else
            Return -1
        End If
    End With
    Dim As Integer PointerFirst = _
        (OriginText = "source" AndAlso (AliasText = "realloc" OrElse AliasText = "reallocf"))
    Dim As Integer OptionalOrdinal = -1
    If OriginText = "runtime" AndAlso AliasText = "calloc" Then _
        OptionalOrdinal = 1
    Dim As Integer SignatureState = UnixApiSignature(ProcedureId, _
        PointerBytes, PointerFirst, Kind.ArgumentCount, OptionalOrdinal, _
        FailureText, WorkLeft)
    If SignatureState = 0 Then Return 0
    If SignatureState < 0 Then Kind = EmptyKind: Return -1
    Return 1
End Function

'' -------------------------------------------------------------------------
'' Original argument and path-state selection
'' -------------------------------------------------------------------------

Private Function UnixApiArgumentsValid(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal ProcedureId As LongInt, _
    ByVal ExpectedCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt CallNodeId = Schema27Number(CallRow, 1)
    Dim As LongInt CountRow = Schema27Find("K", "node", _
        LTrim(Str(CallNodeId)), "argument-count")
    If CountRow = 0 OrElse Schema27Number(CountRow, 4) <> ExpectedCount Then
        FailureText = "Unix API argument count is inconsistent"
        Return 0
    End If
    Dim Seen(0 To 1) As UByte
    Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
    Dim As Integer Count
    Do While ArgumentSlot > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API argument validation budget exceeded", FailureText) = 0 Then Return 0
        If ArgumentSlot > Calls.NodeCount OrElse Count >= ExpectedCount Then _
            FailureText = "Unix API argument chain is invalid": Return 0
        Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
        If Schema27Number(ArgumentRow, 4) <> 22 OrElse _
           Calls.Nodes(ArgumentSlot).LeftSlot = 0 OrElse _
           Schema27Property(Schema27Value(ArgumentRow, 1), _
               "passing-mode") <> "default" Then
            FailureText = "Unix API argument receipt is inconsistent"
            Return 0
        End If
        Dim As String DefaultText = Schema27Property( _
            Schema27Value(ArgumentRow, 1), "default-argument")
        If DefaultText <> "0" AndAlso DefaultText <> "1" Then _
            FailureText = "Unix API argument default origin is missing": Return 0
        Dim As Integer MatchedOrdinal = -1
        For Ordinal As Integer = 0 To ExpectedCount - 1
            Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
            If ParameterIndex < 0 Then _
                FailureText = "Unix API argument formal is missing": Return 0
            If ContractParameters(ParameterIndex).SymbolId = _
               Schema27Number(ArgumentRow, 9) Then MatchedOrdinal = Ordinal: Exit For
        Next Ordinal
        If MatchedOrdinal < 0 OrElse Seen(MatchedOrdinal) Then _
            FailureText = "Unix API argument binding is inconsistent": Return 0
        Seen(MatchedOrdinal) = 1
        Count += 1
        ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
    Loop
    If Count <> ExpectedCount Then _
        FailureText = "Unix API argument chain is truncated": Return 0
    Return -1
End Function

Private Function UnixApiArgument(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal ProcedureId As LongInt, _
    ByVal Ordinal As Integer, ByRef ValueSlot As LongInt, _
    ByRef ExpressionId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ValueSlot = 0: ExpressionId = 0
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
    If ParameterIndex < 0 Then FailureText = "Unix API argument formal is missing": Return 0
    Dim As LongInt FormalId = ContractParameters(ParameterIndex).SymbolId
    Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
    Dim As Integer DefaultArgument
    Do While ArgumentSlot > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API argument budget exceeded", FailureText) = 0 Then Return 0
        If ArgumentSlot > Calls.NodeCount Then _
            FailureText = "Unix API argument chain is invalid": Return 0
        Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
        If Schema27Number(ArgumentRow, 4) <> 22 OrElse _
           Calls.Nodes(ArgumentSlot).LeftSlot = 0 Then
            FailureText = "Unix API argument receipt is inconsistent"
            Return 0
        End If
        If Schema27Number(ArgumentRow, 9) = FormalId Then
            If ValueSlot <> 0 Then
                FailureText = "Unix API original size argument is ambiguous"
                Return 0
            End If
            ValueSlot = Calls.Nodes(ArgumentSlot).LeftSlot
            DefaultArgument = (Schema27Property(Schema27Value(ArgumentRow, 1), _
                "default-argument") <> "0")
        End If
        ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
    Loop
    If ValueSlot = 0 Then FailureText = "Unix API original size argument is missing": Return 0
    If DefaultArgument Then ValueSlot = 0: ExpressionId = -1: Return -1
    Dim As LongInt CallNodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
    Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression( _
        CallNodeId, Ordinal, WorkLeft)
    If ExpressionRow = 0 Then _
        FailureText = "Unix API source size expression is missing": Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionIsInteger(Fact) = 0 Then
        FailureText = "Unix API source size expression is inconsistent"
        Return 0
    End If
    ExpressionId = Fact.Identity
    Return -1
End Function

Private Function UnixApiExactZero(ByRef Calls As SemanticCallIndex, _
    ByRef Flow As IntegralValueFlow, ByVal CallSlot As LongInt, _
    ByVal ValueSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As SemanticKnownBits Value
    If IntegralFlowCallArgument(Calls, Flow, CallSlot, ValueSlot, _
       Value, WorkLeft, FailureText) = 0 Then Return 0
    If Value.Bits <> 8 AndAlso Value.Bits <> 16 AndAlso _
       Value.Bits <> 32 AndAlso Value.Bits <> 64 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Value.Bits)
    Return IIf(Value.OneBits = 0 AndAlso Value.ZeroBits = Mask, 1, -1)
End Function

Private Function UnixApiReachable(ByRef Flow As IntegralValueFlow, _
    ByVal RootIdentity As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If SemanticFlowGraphLive(Flow.Graph) = 0 Then _
        FailureText = "Unix API flow snapshot is stale": Return 0
    For Slot As LongInt = 1 To Flow.Graph.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API reachability budget exceeded", FailureText) = 0 Then Return 0
        If Flow.Graph.Nodes(Slot).RootIdentity = RootIdentity Then _
            Return IIf(Flow.Graph.Nodes(Slot).Reachable, 1, -1)
    Next Slot
    FailureText = "Unix API call root is absent from control flow"
    Return 0
End Function

Private Function UnixApiCallSite(ByVal CallNodeId As LongInt, _
    CallExpressions() As LongInt, ByRef Site As UnixApiFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If CallNodeId < 1 OrElse CallNodeId > UBound(CallExpressions) OrElse _
       CallExpressions(CallNodeId) < 1 Then _
        FailureText = "Unix API call source expression is missing": Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(CallExpressions(CallNodeId), Fact) = 0 Then _
        FailureText = "Unix API call source expression is inconsistent": Return 0
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
       Origin.Generated OrElse Len(Origin.Path) = 0 OrElse _
       Origin.LineNumber < 1 OrElse Origin.ColumnNumber < 1 Then
        FailureText = "Unix API call source location is unavailable"
        Return 0
    End If
    Site.Path = Origin.Path
    Site.LineNumber = Origin.LineNumber
    Site.ColumnNumber = Origin.ColumnNumber
    Return -1
End Function

Private Function UnixApiIndexCallExpressions(CallExpressions() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim CallExpressions(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API source-expression budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(CallExpressions) AndAlso _
               ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                If ExpressionId < 1 OrElse _
                   (CallExpressions(NodeId) <> 0 AndAlso _
                    CallExpressions(NodeId) <> ExpressionId) Then
                    FailureText = "Unix API call source expression is ambiguous"
                    Return 0
                End If
                CallExpressions(NodeId) = ExpressionId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

'' The general known-bits provider proves stored and computed zero values. The
'' analyzer's remaining useful predicate is a direct local scalar constrained
'' to zero by a dominating branch. Reuse the linter's mature divide-by-zero
'' state machine for that narrow fact instead of maintaining a second CFG.
Private Function UnixApiRememberPathZero(ByRef Context As DivideZeroContext, _
    CandidateSymbols() As UByte, ByVal ValueNodeId As LongInt, _
    ByVal ExpressionId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt SymbolId = DivideZeroValueVariable(ValueNodeId, WorkLeft)
    If WorkLeft < 0 Then FailureText = "Unix API path-value budget exceeded": Return 0
    If SymbolId = 0 Then Return -1
    Dim As LongInt PhaseRow = MemorySemanticPhase(ValueNodeId)
    Dim As LongInt ModuleOrdinal
    If PhaseRow > 0 Then ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
    If DivideZeroIntegerSymbol(SymbolId, ModuleOrdinal) = 0 Then Return -1
    If ExpressionId < 1 OrElse ExpressionId > UBound(Context.Findings) OrElse _
       ValueNodeId < 1 OrElse ValueNodeId > UBound(Context.DivisorSymbols) Then
        FailureText = "Unix API path-value identity is invalid"
        Return 0
    End If
    If Context.DivisorSymbols(ValueNodeId) <> 0 AndAlso _
       Context.DivisorSymbols(ValueNodeId) <> SymbolId Then Return -1
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    If ExpressionRow = 0 Then _
        FailureText = "Unix API path expression is missing": Return 0
    Context.DivisorSymbols(ValueNodeId) = SymbolId
    Context.ExpressionRows(ValueNodeId) = ExpressionRow
    Context.CandidateSymbols(SymbolId) = 1
    CandidateSymbols(SymbolId) = 1
    If Context.SymbolPhases(SymbolId) = 0 Then
        Context.SymbolPhases(SymbolId) = PhaseRow
    ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
        Context.EscapedSymbols(SymbolId) = 1
    End If
    Return 1
End Function

Private Function UnixApiFindingAfter(ByRef LeftFinding As UnixApiFinding, _
    ByRef RightFinding As UnixApiFinding) As Integer

    Dim As String LeftPath = LCase(LeftFinding.Path)
    Dim As String RightPath = LCase(RightFinding.Path)
    If LeftPath <> RightPath Then Return (LeftPath > RightPath)
    If LeftFinding.LineNumber <> RightFinding.LineNumber Then _
        Return (LeftFinding.LineNumber > RightFinding.LineNumber)
    If LeftFinding.ColumnNumber <> RightFinding.ColumnNumber Then _
        Return (LeftFinding.ColumnNumber > RightFinding.ColumnNumber)
    Return (LeftFinding.DisplayName > RightFinding.DisplayName)
End Function

Private Function UnixApiSortFindings(Pending() As UnixApiFinding, _
    ByVal PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt Gap = PendingCount \ 2
    Do While Gap > 0
        For FindingIndex As LongInt = Gap To PendingCount - 1
            Dim As UnixApiFinding Saved = Pending(FindingIndex)
            Dim As LongInt Position = FindingIndex
            Do While Position >= Gap
                If SemanticValueSpendWork(WorkLeft, _
                   "Unix API ordering budget exceeded", FailureText) = 0 Then Return 0
                If UnixApiFindingAfter(Pending(Position - Gap), Saved) = 0 Then Exit Do
                Pending(Position) = Pending(Position - Gap)
                Position -= Gap
            Loop
            Pending(Position) = Saved
        Next FindingIndex
        Gap \= 2
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic model transaction and suppression-aware publication
'' -------------------------------------------------------------------------

Sub RunUnixApiChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(UNIX_API_RULE_ID, UNIX_API_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        RecordAnalysisFailure "fb-linter: Unix API native facts are unavailable for " + _
            RootPath: Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim Required(0 To 4) As String = {"lowered-ast", _
            "selected-call-argument-inputs", "parsed-expression-origins", _
            "procedure-linkage", "bound-expression-symbols"}
        For Requirement As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Requirement)) = 0 Then
                RecordAnalysisFailure "fb-linter: Unix API analysis requires " + _
                    Required(Requirement) + " for " + RootPath
                Exit Sub
            End If
        Next Requirement
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = UNIX_API_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex FlowIndex
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(FlowIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim CallExpressions() As LongInt
    If UnixApiIndexCallExpressions(CallExpressions(), _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As DivideZeroContext ZeroContext
    Dim As LongInt ZeroWorkLeft, MaxExpressionId
    If DivideZeroIndex(ZeroContext, RootPath, ZeroWorkLeft, _
       MaxExpressionId) = 0 Then Exit Sub
    Dim UnixCandidateSymbols() As UByte
    ReDim UnixCandidateSymbols(0 To UBound(ContractSymbols))
    Dim As UnixApiPathCandidate PathCandidates()
    ReDim PathCandidates(0 To 31)
    Dim As LongInt PathCandidateCount

    Dim As UnixApiFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, CurrentPhase
    Dim As IntegralValueFlow Flow
    For CallSlot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt CallNodeId = Schema27Number(CallRow, 1)
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        Dim As LongInt TargetRow = Schema27Find("Q", _
            LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal)))
        Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
        If PointerBytes <> 4 AndAlso PointerBytes <> 8 Then _
            FailureText = "Unix API target pointer width is invalid": Exit For
        Dim As UnixApiCallKind Kind
        Dim As Integer Selected = UnixApiCall(ProcedureId, PointerBytes, _
            Kind, WorkLeft, FailureText)
        If Selected = 0 Then Exit For
        If Selected < 0 Then Continue For
        If Calls.Nodes(CallSlot).SourceAmbiguous Then _
            FailureText = "Unix API selected call source is ambiguous": Exit For
        If UnixApiArgumentsValid(Calls, CallSlot, ProcedureId, _
           Kind.ArgumentCount, WorkLeft, FailureText) = 0 Then Exit For

        Dim As LongInt PhaseRow = Schema27Find("NP", Schema27Value(CallRow, 1))
        Dim As LongInt PhaseId = Schema27Number(PhaseRow, 2)
        If PhaseRow = 0 OrElse PhaseId < 1 Then _
            FailureText = "Unix API call phase is missing": Exit For
        If PhaseId <> CurrentPhase Then
            If IntegralFlowBuild(Calls, FlowIndex, PhaseId, Flow, _
               WorkLeft, FailureText) = 0 Then Exit For
            CurrentPhase = PhaseId
        End If
        If Flow.Graph.HasUnknown Then Continue For
        Dim As Integer Reachable = UnixApiReachable(Flow, _
            ContractNodes(CallNodeId).RootId, WorkLeft, FailureText)
        If Len(FailureText) OrElse Reachable = 0 Then Exit For
        If Reachable < 0 Then Continue For

        Dim As Integer HasZero
        Dim PathExpressions(0 To 1) As LongInt
        Dim SizeOrdinals(0 To 1) As Integer = { _
            Kind.SizeOrdinal1, Kind.SizeOrdinal2}
        For SizeIndex As Integer = 0 To 1
            If SizeOrdinals(SizeIndex) < 0 Then Continue For
            Dim As LongInt ValueSlot, ExpressionId
            If UnixApiArgument(Calls, CallSlot, ProcedureId, _
               SizeOrdinals(SizeIndex), ValueSlot, ExpressionId, _
               WorkLeft, FailureText) = 0 Then Exit For
            If ValueSlot = 0 Then Continue For
            Dim As Integer IsZero = UnixApiExactZero(Calls, Flow, _
                CallSlot, ValueSlot, WorkLeft, FailureText)
            If IsZero = 0 Then Exit For
            If IsZero > 0 Then HasZero = -1: Exit For
            Dim As LongInt ValueNodeId = Schema27Number( _
                Calls.Nodes(ValueSlot).RowIndex, 1)
            Dim As Integer Remembered = UnixApiRememberPathZero( _
                ZeroContext, UnixCandidateSymbols(), ValueNodeId, _
                ExpressionId, ZeroWorkLeft, FailureText)
            If Remembered = 0 Then Exit For
            If Remembered > 0 Then PathExpressions(SizeIndex) = ExpressionId
        Next SizeIndex
        If Len(FailureText) Then Exit For
        If HasZero = 0 Then
            If PathExpressions(0) = 0 AndAlso PathExpressions(1) = 0 Then Continue For
            If PathCandidateCount >= UNIX_API_FINDING_LIMIT Then _
                FailureText = "Unix API path finding limit exceeded": Exit For
            If PathCandidateCount > UBound(PathCandidates) Then _
                ReDim Preserve PathCandidates(0 To _
                    (UBound(PathCandidates) + 1) * 2 - 1)
            If UnixApiCallSite(CallNodeId, CallExpressions(), _
               PathCandidates(PathCandidateCount).Site, _
               WorkLeft, FailureText) = 0 Then Exit For
            With PathCandidates(PathCandidateCount)
                .Site.DisplayName = Kind.DisplayName
                .FirstExpression = PathExpressions(0)
                .SecondExpression = PathExpressions(1)
            End With
            PathCandidateCount += 1
            Continue For
        End If
        If PendingCount >= UNIX_API_FINDING_LIMIT Then _
            FailureText = "Unix API finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        If UnixApiCallSite(CallNodeId, CallExpressions(), _
           Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).DisplayName = Kind.DisplayName
        PendingCount += 1
    Next CallSlot
    If Len(FailureText) = 0 Then
        DivideZeroIndexEscapes ZeroContext, ZeroWorkLeft
        For SymbolId As LongInt = 1 To UBound(UnixCandidateSymbols)
            If ZeroWorkLeft < 0 Then Exit For
            If UnixCandidateSymbols(SymbolId) AndAlso _
               ZeroContext.EscapedSymbols(SymbolId) = 0 Then _
                DivideZeroAnalyzeSymbol SymbolId, ZeroContext, ZeroWorkLeft
        Next SymbolId
        If ZeroWorkLeft < 0 Then FailureText = "Unix API path analysis budget exceeded"
    End If
    If Len(FailureText) = 0 Then
        For CandidateIndex As LongInt = 0 To PathCandidateCount - 1
            With PathCandidates(CandidateIndex)
                Dim As Integer PathZero
                If .FirstExpression > 0 Then _
                    PathZero = ZeroContext.Findings(.FirstExpression)
                If .SecondExpression > 0 Then _
                    PathZero Or= ZeroContext.Findings(.SecondExpression)
                If PathZero = 0 Then Continue For
                If PendingCount >= UNIX_API_FINDING_LIMIT Then _
                    FailureText = "Unix API finding limit exceeded": Exit For
                If PendingCount > UBound(Pending) Then _
                    ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount) = .Site
                PendingCount += 1
            End With
        Next CandidateIndex
    End If
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "Unix API analysis budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If UnixApiSortFindings(Pending(), PendingCount, _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            Dim As String MessageText = "Call to compiler-selected '" + _
                .DisplayName + "' has a proven allocation size of zero bytes; " + _
                "zero-size allocation results are not portable. " + _
                "Request a positive size; no automatic rewrite."
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               UNIX_API_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Unix API publication budget exceeded for " + _
            RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            Dim As String MessageText = "Call to compiler-selected '" + _
                .DisplayName + "' has a proven allocation size of zero bytes; " + _
                "zero-size allocation results are not portable. " + _
                "Request a positive size; no automatic rewrite."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                UNIX_API_RULE_ID, MessageText, UNIX_API_CATEGORY, SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
'' end of fb_linter_unix_api.bi
