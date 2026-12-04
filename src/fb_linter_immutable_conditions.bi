' Project: fb-linter loop condition stability
' File: fb_linter_immutable_conditions.bi
' Purpose: Report accepted loop conditions whose local inputs do not change.
' Responsibilities: Original condition dependencies and selected storage effects.
' This file intentionally does NOT assert nontermination or reject explicit exits.
#Ifndef FB_LINTER_IMMUTABLE_CONDITIONS_BI
#Define FB_LINTER_IMMUTABLE_CONDITIONS_BI

' The infinite-loop engine owns the common loop/block index and storage-effect
' walker. Its default policy still excludes exit paths. This advisory asks the
' same walker only whether the condition's inputs are stable, even with exits.

Private Function ImmutableReadOnlyAddress(ByVal AddressId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ArgumentId = ContractNodes(AddressId).ParentId
    For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
        If ContractNodes(ArgumentId).ClassId <> 5 Then Exit For ' Selected conversion.
        ArgumentId = ContractNodes(ArgumentId).ParentId
    Next Depth
    If ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
        If ContractNodes(CallId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Exit For
        CallId = ContractNodes(CallId).ParentId
    Next Depth
    If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ParameterId).OwnerId <> ProcedureId Then Return 0
    ' The lowered ARG passes a pointer by value even for source ByRef Const.
    ' The selected formal's G contract owns the language-level passing mode.
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As Integer ByReference
    For Visited As Integer = 0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ParameterIndex < 0 OrElse ParameterIndex >= ContractParameterCount Then Exit For
        If ContractParameters(ParameterIndex).SymbolId = ParameterId Then
            ByReference = (ContractParameters(ParameterIndex).ModeText = "byref")
            Exit For
        End If
        ParameterIndex = ContractParameters(ParameterIndex).NextParameter - 1
    Next Visited
    If ByReference = 0 Then Return 0
    Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId
    Dim As LongInt ConstBit = FBLINT_SEMANTIC_DATATYPE_CONST Shl ((Dtype And &H1E0) Shr 5)
    Return ((Dtype And ConstBit) <> 0)
End Function

Private Function ImmutableReadOnlyBinding(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    Aliases() As LongInt, Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Found
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If OwnerRow <> StatementRow Then Continue For
        Dim As LongInt RootId = ContractStorageRoot(ContractNodes(NodeId).LeftId, Paths(), WorkLeft)
        If ContractResolveSymbol(RootId, Aliases(), WorkLeft) <> SymbolId Then Continue For
        If ImmutableReadOnlyAddress(NodeId, WorkLeft) = 0 Then Return 0
        Found = -1
    Next NodeId
    Return Found
End Function

Private Function ImmutableDescriptorAddress(ByVal AddressId As LongInt, ByVal SymbolId As LongInt, _
    DescriptorOwners() As LongInt, Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt AssignmentId = ContractNodes(AddressId).ParentId
    If AssignmentId < 1 OrElse ContractNodes(AssignmentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
       ContractNodes(AssignmentId).RightId <> AddressId OrElse ContractNodes(AssignmentId).InitializationFlag = 0 Then Return 0
    Dim As LongInt DestinationId = ContractStorageRoot(ContractNodes(AssignmentId).LeftId, Paths(), WorkLeft)
    If DestinationId < 1 OrElse DestinationId > UBound(DescriptorOwners) Then Return 0
    ' FBC owns the descriptor and explicitly links it to this array. Storing
    ' the data address there is bookkeeping, not a publication to user storage.
    Return (DescriptorOwners(DestinationId) = SymbolId AndAlso _
        ContractSymbols(DestinationId).OriginText = "compiler")
End Function

Private Function ImmutableConditionSymbol(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, Aliases() As LongInt, Symbols() As LongInt, _
    ByRef SymbolCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    SymbolId = ContractResolveSymbol(SymbolId, Aliases(), WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        ' FBC's LITERAL attribute identifies immutable compiler-owned string
        ' storage. Its generated symbol is not a mutable global dependency.
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso (.Attributes And &H400) <> 0 AndAlso _
           .OriginText = "compiler" AndAlso .ArrayRank = 0 AndAlso .SubTypeId = 0 AndAlso _
           ((.DataTypeId And &H1FF) = 4 OrElse (.DataTypeId And &H1FF) = 7) Then Return -1
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.Attributes And Rejected) <> 0 OrElse .ArrayIsRuntime OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
            WorkLeft -= 1
            If WorkLeft < 0 OrElse OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Exit For
            If ContractSymbols(OwnerId).ClassId <> 15 Then Return 0 ' Compiler scope symbol.
            OwnerId = ContractSymbols(OwnerId).OwnerId
        Next Depth
        If OwnerId <> ProcedureId OrElse ContractSymbols(OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    For Slot As LongInt = 1 To SymbolCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Symbols(Slot) = SymbolId Then Return -1
    Next Slot
    If SymbolCount >= UBound(Symbols) Then WorkLeft = -1: Return 0
    SymbolCount += 1: Symbols(SymbolCount) = SymbolId
    Return -1
End Function

' Native member/index trees retain the receiver and index storage even where
' a completed E record names only the selected field or array. Whole-container
' dependencies deliberately invalidate on any write to that container.
Private Function ImmutableConditionNative(ByVal NodeId As LongInt, ByVal ProcedureId As LongInt, _
    Aliases() As LongInt, Symbols() As LongInt, ByRef SymbolCount As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth >= INFINITE_LOOP_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Return ImmutableConditionSymbol(.SymbolId, ProcedureId, Aliases(), Symbols(), SymbolCount, WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Return -1
        Case 5, 19 ' Selected conversion or record member, without indirection.
            Return ImmutableConditionNative(.LeftId, ProcedureId, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1)
        Case 18, FBLINT_SEMANTIC_NODE_CLASS_BOP ' Fixed array index or builtin operation.
            If ImmutableConditionNative(.LeftId, ProcedureId, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1) = 0 Then Return 0
            Return ImmutableConditionNative(.RightId, ProcedureId, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1)
        Case 4 ' Builtin unary operation.
            Return ImmutableConditionNative(.LeftId, ProcedureId, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1)
        End Select
    End With
    ' A pointer's own value can be stable; the memory it points at is not a
    ' local dependency merely because that pointer is locally stored.
    Return 0
End Function

Private Function ImmutableConditionExpression(ByVal ExpressionRow As LongInt, _
    ByVal ProcedureId As LongInt, Aliases() As LongInt, Symbols() As LongInt, _
    ByRef SymbolCount As LongInt, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ExpressionNodes() As LongInt, Unevaluated() As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth >= INFINITE_LOOP_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) Then Return 0
    If Unevaluated(ExpressionId) Then Return -1
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    ExpressionId = Schema27Number(ExpressionRow, 1)
    If Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "size-query-kind") > 0 Then Return -1
    Dim As LongInt IifRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    If IifRow > 0 Then
        Dim As String Inputs = Schema27Value(IifRow, 4)
        For Ordinal As Integer = 0 To 2
            If ImmutableConditionExpression(Schema27Find("E", FblintTsvField(Inputs, Ordinal)), ProcedureId, _
                Aliases(), Symbols(), SymbolCount, OriginHeads(), NextOrigins(), ExpressionNodes(), _
                Unevaluated(), WorkLeft, Depth + 1) = 0 Then Return 0
        Next Ordinal
        Return -1
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow > 0 Then
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        Select Case Schema27Value(OperandRow, 2)
        Case "group", "cast", "unary", "binary"
            If Schema27Value(OperandRow, 2) = "unary" AndAlso _
               Schema20Choice(Schema27Value(OperandRow, 3), "|dereference|address-of|") Then Return 0
            If ImmutableConditionExpression(LeftRow, ProcedureId, Aliases(), Symbols(), SymbolCount, _
                OriginHeads(), NextOrigins(), ExpressionNodes(), Unevaluated(), WorkLeft, Depth + 1) = 0 Then Return 0
            If Schema27Value(OperandRow, 2) <> "binary" Then Return -1
            Return ImmutableConditionExpression(RightRow, ProcedureId, Aliases(), Symbols(), SymbolCount, _
                OriginHeads(), NextOrigins(), ExpressionNodes(), Unevaluated(), WorkLeft, Depth + 1)
        End Select
    End If
    Select Case Schema27Number(ExpressionRow, 8)
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        Return ImmutableConditionSymbol(Schema27Number(ExpressionRow, 13), ProcedureId, _
            Aliases(), Symbols(), SymbolCount, WorkLeft)
    Case FBLINT_SEMANTIC_NODE_CLASS_CONST
        Return -1
    Case 18, 19
        Return ImmutableConditionNative(ExpressionNodes(ExpressionId), ProcedureId, _
            Aliases(), Symbols(), SymbolCount, WorkLeft)
    End Select
    Return 0
End Function

Private Function ImmutableConditionLocation(ByVal StatementRow As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", _
        Schema27Value(StatementRow, 1), "start"), 3))
    For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If MacroRow = 0 Then Exit For
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Next Depth
    If MacroRow > 0 Then WorkLeft = -1: Return 0
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Return LocationRow
End Function

Sub RunImmutableLoopConditionChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-LOOP-017", "loop") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "loop-condition-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "direct-source-writes"), 3) <> "available" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("CAP", ModuleText, "source-access-roles"), 3), "|partial|available|") = 0 OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "statement-control-operations"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: immutable loop inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateLoopConditionCoverage() = 0 Then _
        RecordAnalysisFailure "fb-linter: immutable loop input coverage is incomplete for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = INFINITE_LOOP_WORK_LIMIT, MaxExpressionId
    Dim As LongInt Aliases(), OriginHeads(), NextOrigins(), ExpressionNodes(), OpeningBlocks(), ClosingBlocks()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim ExpressionNodes(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        ElseIf Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Aliases(Schema27Number(RowIndex, 4)) = Schema27Number(RowIndex, 2)
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
               Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4), NodeId = Schema27Number(RowIndex, 2)
            If ExpressionNodes(ExpressionId) = 0 Then
                ExpressionNodes(ExpressionId) = NodeId
            ElseIf ExpressionNodes(ExpressionId) <> NodeId Then
                ExpressionNodes(ExpressionId) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 OrElse InfiniteLoopIndexBlocks(OpeningBlocks(), ClosingBlocks(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: immutable loop index is incomplete for " + RootPath: Exit Sub
    Dim As InfiniteLoopCandidate Candidates()
    Dim As InfiniteLoopVariable Variables()
    Dim As LongInt FirstForSymbol(), CandidateByBlock(), Symbols()
    ReDim Candidates(0 To Schema27Count("ST")): ReDim Variables(0 To Schema27Count("E"))
    ReDim Symbols(0 To Schema27Count("E")): ReDim FirstForSymbol(0 To UBound(ContractSymbols))
    ReDim CandidateByBlock(0 To Schema27RowCount)
    Dim As LongInt CandidateCount, VariableCount
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" AndAlso Schema27Value(RowIndex, 4) <> "0" Then
            Dim As String StatementText = Mid(Schema27Value(RowIndex, 3), 27)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As String KindText = Schema27Value(Schema27Find("K", "symbol", _
                Schema27Value(RowIndex, 2), "loop-condition-kind:" + StatementText), 4)
            Dim As LongInt BlockRow = OpeningBlocks(StatementRow)
            If KindText = "loop-while" OrElse KindText = "loop-until" Then BlockRow = ClosingBlocks(StatementRow)
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4)), SymbolCount
            If BlockRow = 0 Then WorkLeft = -1: Exit Do
            ' Clippy leaves pure constant conditions to separate diagnostics.
            If NumericSemanticValue(ExpressionRow) = 0 AndAlso ImmutableConditionExpression(ExpressionRow, _
                Schema27Number(StatementRow, 4), Aliases(), Symbols(), SymbolCount, OriginHeads(), NextOrigins(), _
                ExpressionNodes(), Unevaluated(), WorkLeft) AndAlso SymbolCount > 0 Then
                If CandidateCount >= UBound(Candidates) OrElse CandidateByBlock(BlockRow) <> 0 Then WorkLeft = -1: Exit Do
                CandidateCount += 1
                Candidates(CandidateCount).ConditionRow = StatementRow
                Candidates(CandidateCount).HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
                Candidates(CandidateCount).BlockRow = BlockRow
                CandidateByBlock(BlockRow) = CandidateCount
                For Slot As LongInt = 1 To SymbolCount
                    If VariableCount >= UBound(Variables) Then WorkLeft = -1: Exit For
                    VariableCount += 1
                    Variables(VariableCount).SymbolId = Symbols(Slot)
                    Variables(VariableCount).CandidateSlot = CandidateCount
                    Variables(VariableCount).NextForSymbol = FirstForSymbol(Symbols(Slot))
                    FirstForSymbol(Symbols(Slot)) = VariableCount
                Next Slot
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As UByte Escapes()
    Dim As String FailureText
    If WorkLeft < 0 OrElse InfiniteLoopIndexEffects(Aliases(), FirstForSymbol(), Variables(), Candidates(), _
        CandidateCount, CandidateByBlock(), Escapes(), WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: immutable loop effect proof is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt Locations()
    ReDim Locations(0 To CandidateCount)
    For Slot As LongInt = 1 To CandidateCount
        If Candidates(Slot).Unsafe Then Continue For
        Locations(Slot) = ImmutableConditionLocation(Candidates(Slot).ConditionRow, WorkLeft)
        If Locations(Slot) = 0 OrElse WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: immutable loop physical site is unavailable for " + RootPath: Exit Sub
    Next Slot
    For Slot As LongInt = 1 To CandidateCount
        Dim As LongInt LocationRow = Locations(Slot)
        If LocationRow = 0 Then Continue For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As String SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        ConstantReportAt SitePath, CInt(Schema27Number(LocationRow, 5)), CInt(Schema27Number(LocationRow, 6) + 1), _
            "FBL-LOOP-017", "loop condition inputs are not changed in the accepted body; an explicit exit can still end this loop.", "loop"
    Next Slot
End Sub

#EndIf
' end of fb_linter_immutable_conditions.bi
