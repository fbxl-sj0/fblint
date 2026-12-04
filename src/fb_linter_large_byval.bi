' Project: fb-linter large ByVal parameter policy
' File: fb_linter_large_byval.bi
' Purpose: Review immutable, compiler-trivial aggregate inputs above a byte limit.
' Responsibilities: Source passing modes, target layout, ABI policy and sites.
' This file intentionally does NOT promise a faster ABI or rewrite signatures.
#Ifndef FB_LINTER_LARGE_BYVAL_BI
#Define FB_LINTER_LARGE_BYVAL_BI
#Include Once "fb_linter_large_byval_inputs.bi"
#Include Once "fb_linter_semantic_abi_policy.bi"

Sub RunLargeByvalChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-037"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: large ByVal policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 7) = {"formal-passing-modes", "assignment-storage-trees", "procedure-abi-policy-inputs", _
        "source-assignment-inputs", "selected-call-argument-inputs", "lowered-ast", "direct-source-writes", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: complete large ByVal inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = LARGE_BYVAL_WORK_LIMIT, Bound = UBound(ContractSymbols)
    Dim As String FailureText
    Dim As ParameterApiIndex Context
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 OrElse _
       UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount, HeaderSlots()
    ReDim HeaderSlots(0 To Bound)
    If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
        RecordAnalysisFailure "fb-linter: large ByVal definition coverage is incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PolicyCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Policies(Slot).Header
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1))
            If ProcedureId < 1 OrElse HeaderSlots(ProcedureId) > 0 Then
                FailureText = "large ByVal definition identity is inconsistent": Exit For
            End If
            HeaderSlots(ProcedureId) = Slot
        End With
    Next Slot
    Dim As Long Variables()
    Dim As LongInt Sizes()
    Dim As UByte Blocked()
    ReDim Variables(0 To Bound): ReDim Sizes(0 To Bound): ReDim Blocked(0 To Bound)
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot < 1 OrElse ProcedureId < 1 Then Continue For
        With ContractSymbols(ProcedureId)
            If .OriginText <> "source" OrElse .BodyStartLine < 1 OrElse .BodyHasOpaqueCode OrElse _
               Schema20Choice(.ProcedureKind, "|sub|function|") = 0 OrElse _
               (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) OrElse _
               (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) OrElse .OverrideId > 0 OrElse .VirtualSlot > 0 Then Continue For
            ' UDT PRIVATE visibility does not establish module-local linkage.
            If Options.AvoidBreakingExportedApi AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) = 0 Then Continue For
        End With
        Dim As LongInt HeaderSlot = HeaderSlots(ProcedureId)
        If HeaderSlot < 1 Then FailureText = "large ByVal definition is unavailable": Exit For
        With Policies(HeaderSlot)
            If .Header.HasAlias OrElse .Header.HasLibrary OrElse .HasWrittenConvention Then Continue For
        End With
        Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId
        If (Dtype And &H1FF) <> 20 OrElse ContractParameters(Slot - 1).DescriptorRank <> 0 Then Continue For
        Dim As String ModeText = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ParameterId)), "formal-accepted-mode"), 4)
        If Len(ModeText) = 0 Then FailureText = "large ByVal original passing mode is unavailable": Exit For
        If ModeText <> "1" Then Continue For
        Dim As LongInt TypeId = EnumCanonicalSymbolId(ContractSymbols(ParameterId).SubTypeId)
        If TypeId < 1 Then FailureText = "large ByVal aggregate type is unavailable": Exit For
        If LargeByvalTrivial(TypeId) = 0 Then Continue For
        Dim As LongInt SizeBytes = ContractSymbols(TypeId).ElementBytes
        If SizeBytes <= 0 OrElse Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "layout-finalized"), 4) <> "1" Then
            FailureText = "large ByVal target layout is unavailable": Exit For
        End If
        If SizeBytes <= Options.PassByValueSizeLimit Then Continue For
        If ContractSymbols(ParameterId).ElementBytes <> SizeBytes Then
            FailureText = "large ByVal formal size disagrees with target layout": Exit For
        End If
        Dim As LongInt VariableId = EnumCanonicalSymbolId(ContractParameters(Slot - 1).VariableId)
        If VariableId < 1 OrElse Variables(VariableId) > 0 Then FailureText = "large ByVal body storage is unavailable": Exit For
        With ContractSymbols(VariableId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse EnumCanonicalSymbolId(.OwnerId) <> EnumCanonicalSymbolId(ProcedureId) OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) = 0 OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) <> 0 OrElse _
               .DataTypeId <> Dtype OrElse EnumCanonicalSymbolId(.SubTypeId) <> TypeId OrElse .ElementBytes <> SizeBytes Then
                FailureText = "large ByVal trivial layout disagrees with native body storage": Exit For
            End If
        End With
        Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(VariableId)), "direct-source-write"), 4)
        If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then FailureText = "large ByVal direct-write observation is unavailable": Exit For
        Variables(VariableId) = CLng(ParameterId): Sizes(ParameterId) = SizeBytes
        If WriteFlag = "1" Then Blocked(ParameterId) = 1
    Next ParameterId
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount
    If Len(FailureText) = 0 AndAlso IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then _
        FailureText = "large ByVal original assignment storage is incomplete"
    For Slot As LongInt = 1 To StoreCount
        Dim As LongInt VariableId = LargeByvalDestination(Stores(Slot), Nodes(), WorkLeft)
        If VariableId > 0 AndAlso Variables(VariableId) > 0 Then Blocked(Variables(VariableId)) = 1
    Next Slot
    ' Detached expression snapshots have no NP membership. Actual standalone
    ' calls and stores can exist only in pre-load, whose PH preferred flag is
    ' zero. Every phase owned by this source body contributes actual uses.
    Dim As UByte BodyNodes()
    ReDim BodyNodes(0 To UBound(ContractNodes))
    Dim As LongInt PhaseLink = Schema27First("NP")
    Do While PhaseLink > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt NodeId = Schema27Number(PhaseLink, 1)
        Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(PhaseLink, 2))
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
            Dim As LongInt VariableId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If VariableId > 0 AndAlso Variables(VariableId) > 0 Then
                If EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2)) <> Context.Owners(Variables(VariableId)) Then
                    FailureText = "large ByVal native phase has inconsistent ownership": Exit Do
                End If
                BodyNodes(NodeId) = 1
            End If
        End If
        PhaseLink = Schema27Rows(PhaseLink).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse BodyNodes(NodeId) = 0 Then Continue For
            Dim As LongInt VariableId = EnumCanonicalSymbolId(.SymbolId)
            If VariableId < 1 OrElse Variables(VariableId) = 0 Then Continue For
            If LargeByvalRead(NodeId, Context, WorkLeft) = 0 Then Blocked(Variables(VariableId)) = 1
        End With
    Next NodeId
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Sizes(ParameterId) = 0 OrElse Blocked(ParameterId) Then Continue For
        If Count >= LARGE_BYVAL_SITE_LIMIT Then FailureText = "large ByVal finding limit exceeded": Exit For
        If Count > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "declaration", Schema27Value(Context.Declarations(ParameterId), 1), "range")
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", LTrim(Str(ParameterId)), "formal-name")
        If Origin.MacroOriginRow Then Origin.LocationRow = 0
        If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
        Messages(Count) = "ByVal parameter " + ParameterApiName(ParameterId, ContractParameters(Context.Slots(ParameterId) - 1).Ordinal) + _
            " has a compiler-trivial aggregate of " + LTrim(Str(Sizes(ParameterId))) + " bytes (limit: " + _
            LTrim(Str(Options.PassByValueSizeLimit)) + "). Consider ByRef As Const after measuring copy cost. " + _
            "Preserve aliasing, argument effects and interface contracts; no automatic passing-mode change."
        Count += 1
    Next ParameterId
    If WorkLeft < 0 Then FailureText = "large ByVal analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: large ByVal publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_large_byval.bi
