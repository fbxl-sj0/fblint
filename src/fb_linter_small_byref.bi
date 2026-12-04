' Project: fb-linter small immutable reference policy
' File: fb_linter_small_byref.bi
' Purpose: Review target-sized Const references without escaping input storage.
' Responsibilities: Copy layout, source modes, reference flow and physical sites.
' This file intentionally does NOT rewrite an ABI or infer ownership from names.
#Ifndef FB_LINTER_SMALL_BYREF_BI
#Define FB_LINTER_SMALL_BYREF_BI
#Include Once "fb_linter_small_byref_graph.bi"
#Include Once "fb_linter_semantic_abi_policy.bi"

Sub RunSmallByrefChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-038"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: small-reference policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 8) = {"formal-passing-modes", "procedure-abi-policy-inputs", "source-assignment-inputs", _
        "selected-call-argument-inputs", "lowered-ast", "direct-source-writes", "macro-reference-origins", _
        "pointer-access-origins", "bound-expression-symbols"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: complete small-reference inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SMALL_REF_WORK_LIMIT, Bound = UBound(ContractSymbols), NodeBound = UBound(ContractNodes)
    ' Reserve source/publication space as well as symbol, node and queue indexes.
    If (Bound + 1) * 112 + (NodeBound + 1) * 24 + (Schema27RowCount + 1) * 4 + 67108864 > 268435456 Then
        RecordAnalysisFailure "fb-linter: small-reference storage budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As ParameterApiIndex Context
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 OrElse _
       UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount, Headers(), Owners(), BodyOwners(), PointerBytes()
    Dim As UByte Modes(), RawPointers()
    ReDim Headers(0 To Bound): ReDim Owners(0 To Bound): ReDim Modes(0 To Bound): ReDim RawPointers(0 To Bound)
    ReDim BodyOwners(0 To NodeBound): ReDim PointerBytes(0 To Schema27Count("M"))
    If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
        RecordAnalysisFailure "fb-linter: small-reference definition coverage is incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PolicyCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Policies(Slot).Header
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1))
            If ProcedureId < 1 OrElse Headers(ProcedureId) > 0 Then FailureText = "small-reference definition identity is inconsistent": Exit For
            Headers(ProcedureId) = Slot
        End With
    Next Slot
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractParameters(Slot)
            Dim As LongInt FormalId = EnumCanonicalSymbolId(.SymbolId)
            If .ModeText = "byval" Then Modes(FormalId) = 1
            If .ModeText = "byref" Then Modes(FormalId) = 2
        End With
    Next Slot
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(SymbolId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               ((.ReturnByRef <> 0) <> ((.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_RETURNBYREF) <> 0)) Then
                FailureText = "small-reference result mode disagrees with procedure attributes": Exit For
            End If
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso .ReceiverParameterId > 0 Then Modes(.ReceiverParameterId) = 2
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Continue For
            Owners(SymbolId) = SmallRefOwner(SymbolId, WorkLeft)
            If Owners(SymbolId) < 1 OrElse .OriginText <> "source" OrElse (.DataTypeId And &H1E0) = 0 Then Continue For
            If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF)) = 0 Then RawPointers(Owners(SymbolId)) = 1
        End With
    Next SymbolId
    Dim As LongInt RowIndex = Schema27First("Q")
    Do While RowIndex > 0
        PointerBytes(Schema27Rows(RowIndex).ModuleOrdinal) = Schema27Number(RowIndex, 6)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Original expressions distinguish raw pointers from the address-shaped
    ' native implementation of a ByRef variable. Unrelated raw pointers also
    ' suppress the rule, as in the upstream function-wide exclusion.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String Identity = Schema27Value(RowIndex, 1)
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Identity), 3))
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
        If ProcedureId > 0 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", Identity, "bound-value-symbol"), 4))
            Dim As LongInt OperationRow = Schema27Find("EX", Identity)
            If Schema27Find("K", "expression", Identity, "pointer-address-kind") Then RawPointers(ProcedureId) = 1
            If SymbolId > 0 AndAlso (Schema27Number(RowIndex, 12) And &H1E0) AndAlso _
               (ContractSymbols(SymbolId).DataTypeId And &H1E0) Then RawPointers(ProcedureId) = 1
            If Schema27Value(OperationRow, 2) = "cast" AndAlso (Schema27Number(RowIndex, 12) And &H1E0) Then RawPointers(ProcedureId) = 1
            If Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso (Schema27Number(RowIndex, 12) And &H1E0) Then
                Dim As LongInt CalleeId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 13))
                If CalleeId > 0 AndAlso ContractSymbols(CalleeId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                    If ContractSymbols(CalleeId).ReturnByRef = 0 OrElse (ContractSymbols(CalleeId).DataTypeId And &H1E0) Then RawPointers(ProcedureId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "memory-new-kind" Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            If SymbolId > 0 AndAlso Owners(SymbolId) > 0 Then RawPointers(Owners(SymbolId)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long Candidates()
    Dim As LongInt Sizes(), Limits()
    ReDim Candidates(0 To Bound): ReDim Sizes(0 To Bound): ReDim Limits(0 To Bound)
    Dim As SmallRefGraph Graph
    Graph.SymbolBound = Bound
    ReDim Graph.Heads(0 To Bound + NodeBound): ReDim Graph.UnsafeUses(0 To Bound + NodeBound): ReDim Graph.Edges(0 To 128)
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot < 1 OrElse ProcedureId < 1 Then Continue For
        With ContractSymbols(ProcedureId)
            If .OriginText <> "source" OrElse .BodyStartLine < 1 OrElse .BodyHasOpaqueCode OrElse RawPointers(ProcedureId) OrElse _
               Schema20Choice(.ProcedureKind, "|sub|function|") = 0 OrElse _
               (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) OrElse _
               (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) OrElse _
               .OverrideId > 0 OrElse .VirtualSlot > 0 Then Continue For
            If Options.AvoidBreakingExportedApi AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) = 0 Then Continue For
        End With
        Dim As LongInt HeaderSlot = Headers(ProcedureId)
        If HeaderSlot < 1 Then FailureText = "small-reference definition is unavailable": Exit For
        With Policies(HeaderSlot)
            If .Header.HasAlias OrElse .Header.HasLibrary OrElse .HasWrittenConvention Then Continue For
        End With
        If (ContractSymbols(ParameterId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) = 0 OrElse _
           ContractParameters(Slot - 1).DescriptorRank <> 0 Then Continue For
        Dim As String ModeText = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ParameterId)), "formal-accepted-mode"), 4)
        If Len(ModeText) = 0 Then FailureText = "small-reference source passing mode is unavailable": Exit For
        If ModeText <> "2" Then Continue For
        Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("S", LTrim(Str(ParameterId)))).ModuleOrdinal
        Dim As LongInt SizeBytes = SmallRefBytes(ParameterId, ModuleOrdinal, PointerBytes(ModuleOrdinal))
        If SizeBytes < 0 OrElse PointerBytes(ModuleOrdinal) < 1 Then FailureText = "small-reference target layout is unavailable": Exit For
        Dim As LongInt Limit = Options.TrivialCopySizeLimit
        If Limit < 0 Then Limit = PointerBytes(ModuleOrdinal)
        If SizeBytes < 1 OrElse SizeBytes > Limit Then Continue For
        Dim As LongInt VariableId = EnumCanonicalSymbolId(ContractParameters(Slot - 1).VariableId)
        If VariableId < 1 OrElse Candidates(VariableId) > 0 Then FailureText = "small-reference body storage is unavailable": Exit For
        With ContractSymbols(VariableId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse Owners(VariableId) <> ProcedureId OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 OrElse _
               .DataTypeId <> ContractSymbols(ParameterId).DataTypeId OrElse .SubTypeId <> ContractSymbols(ParameterId).SubTypeId OrElse _
               .ElementBytes <> SizeBytes Then
                FailureText = "small-reference body storage disagrees with its formal": Exit For
            End If
        End With
        Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(VariableId)), "direct-source-write"), 4)
        If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then FailureText = "small-reference write observation is unavailable": Exit For
        Candidates(VariableId) = CLng(ParameterId): Sizes(ParameterId) = SizeBytes: Limits(ParameterId) = Limit
        If WriteFlag = "1" Then Graph.UnsafeUses(VariableId) = 1
    Next ParameterId
    RowIndex = Schema27First("NP")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1), PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
        Dim As LongInt OwnerId = EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2))
        If NodeId < 1 OrElse NodeId > NodeBound OrElse OwnerId < 1 OrElse _
           (BodyOwners(NodeId) > 0 AndAlso BodyOwners(NodeId) <> OwnerId) Then FailureText = "small-reference phase ownership is inconsistent": Exit Do
        BodyOwners(NodeId) = OwnerId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ResultSymbols(), CallCallees()
    ReDim ResultSymbols(0 To Bound): ReDim CallCallees(0 To NodeBound)
    For NodeId As LongInt = 1 To NodeBound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If BodyOwners(NodeId) = 0 Then Continue For
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso .LeftId > 0 Then
                Dim As LongInt AliasId = EnumCanonicalSymbolId(ContractNodes(.LeftId).SymbolId)
                If AliasId > 0 AndAlso ContractNodes(.LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   (ContractSymbols(AliasId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) Then _
                    SmallRefDependency AliasId, SmallRefAddress(.RightId, Graph, WorkLeft), Graph, WorkLeft
                If AliasId > 0 AndAlso (ContractSymbols(AliasId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) AndAlso _
                   ContractSymbols(BodyOwners(NodeId)).ReturnByRef Then
                    ResultSymbols(BodyOwners(NodeId)) = AliasId
                    SmallRefDependency AliasId, SmallRefAddress(.RightId, Graph, WorkLeft), Graph, WorkLeft
                End If
            ElseIf .ClassId = SMALL_REF_ARGUMENT Then
                Dim As LongInt FormalId = EnumCanonicalSymbolId(.SymbolId)
                If FormalId < 1 OrElse Modes(FormalId) <> 2 Then Continue For
                Dim As LongInt CalleeId = EnumCanonicalSymbolId(ContractSymbols(FormalId).OwnerId)
                If CalleeId < 1 OrElse ContractSymbols(CalleeId).ReturnByRef = 0 Then Continue For
                Dim As LongInt CallId = SmallRefCall(NodeId, WorkLeft)
                If CallId < 1 Then FailureText = "small-reference selected call is unavailable": Exit For
                CallCallees(CallId) = CalleeId
                SmallRefDependency Bound + CallId, SmallRefAddress(.LeftId, Graph, WorkLeft), Graph, WorkLeft
                If SmallRefRead(CallId, Modes(), WorkLeft) = 0 Then Graph.UnsafeUses(Bound + CallId) = 1
            End If
        End With
    Next NodeId
    For NodeId As LongInt = 1 To NodeBound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If BodyOwners(NodeId) = 0 Then Continue For
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
            If SymbolId < 1 OrElse (ContractSymbols(SymbolId).Attributes And _
                (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF)) = 0 Then Continue For
            ' A direct assignment to a REF slot introduces its binding. Later
            ' referent writes have a DEREF and must still be checked.
            Dim As LongInt ParentId = .ParentId
            If ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               ContractNodes(ParentId).LeftId = NodeId AndAlso (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) Then Continue For
            If SmallRefRead(NodeId, Modes(), WorkLeft) = 0 Then Graph.UnsafeUses(SymbolId) = 1
        End With
    Next NodeId
    ' Start with known, nonopaque bodies and remove independence when an
    ' actual return can borrow an input. This fixed point handles call cycles
    ' without confusing a readonly value used as a global array index with
    ' the storage of the returned array element.
    Dim As UByte Independent()
    Dim As Long Seen()
    ReDim Independent(0 To Bound): ReDim Seen(0 To Bound + NodeBound)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If ResultSymbols(ProcedureId) > 0 AndAlso RawPointers(ProcedureId) = 0 AndAlso _
           ContractSymbols(ProcedureId).BodyHasOpaqueCode = 0 AndAlso ContractSymbols(ProcedureId).BodyStartLine > 0 Then Independent(ProcedureId) = 1
    Next ProcedureId
    Dim As Integer Changed
    Dim As Long Stamp
    Do
        Changed = 0
        For ProcedureId As LongInt = 1 To Bound
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If Independent(ProcedureId) = 0 Then Continue For
            Stamp += 1
            If SmallRefDependsOnInput(ResultSymbols(ProcedureId), ProcedureId, Owners(), CallCallees(), _
                Independent(), Seen(), Stamp, Graph, WorkLeft) Then Independent(ProcedureId) = 0: Changed = -1
        Next ProcedureId
    Loop While Changed AndAlso WorkLeft >= 0
    For NodeId As LongInt = 1 To NodeBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If CallCallees(NodeId) > 0 AndAlso Independent(CallCallees(NodeId)) Then Graph.Heads(Bound + NodeId) = 0
    Next NodeId
    SmallRefPropagate Graph, WorkLeft
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For VariableId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ParameterId = Candidates(VariableId)
        If ParameterId < 1 OrElse Graph.UnsafeUses(VariableId) Then Continue For
        If Count >= SMALL_REF_SITE_LIMIT Then FailureText = "small-reference finding limit exceeded": Exit For
        If Count > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "declaration", Schema27Value(Context.Declarations(ParameterId), 1), "range")
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", LTrim(Str(ParameterId)), "formal-name")
        If Origin.MacroOriginRow Then Origin.LocationRow = 0
        If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
        Messages(Count) = "Const ByRef parameter " + ParameterApiName(ParameterId, ContractParameters(Context.Slots(ParameterId) - 1).Ordinal) + _
            " refers to a compiler-trivial " + LTrim(Str(Sizes(ParameterId))) + "-byte value (limit: " + LTrim(Str(Limits(ParameterId))) + _
            "). Consider ByVal after measuring target call cost. Preserve aliasing, lifetimes and interface contracts; no automatic passing-mode change."
        Count += 1
    Next VariableId
    If WorkLeft < 0 Then FailureText = "small-reference analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: small-reference publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_small_byref.bi
