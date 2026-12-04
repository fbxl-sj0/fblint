' Project: fb-linter output parameter policy
' File: fb_linter_procedure_function.bi
' Purpose: Review source Subs that return one value through a writable ByRef.
' Responsibilities: Accepted formals, direct writes, selected calls and sites.
' This file intentionally does NOT prove purity or change procedure interfaces.
#Ifndef FB_LINTER_PROCEDURE_FUNCTION_BI
#Define FB_LINTER_PROCEDURE_FUNCTION_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_abi_policy.bi"

Const PROCEDURE_FUNCTION_WORK_LIMIT As LongInt = 64000000
Const PROCEDURE_FUNCTION_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const PROCEDURE_FUNCTION_SITE_LIMIT As LongInt = 100000
' FBC AST_NODECLASS_ARG, retained independently of the argument's value type.
Const PROCEDURE_FUNCTION_ARGUMENT_CLASS As LongInt = 22

Private Function ProcedureFunctionEligible(ByVal ProcedureId As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .ProcedureKind <> "sub" OrElse .BodyStartLine < 1 OrElse .BodyHasOpaqueCode Then Return 0
        If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) OrElse _
           (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) OrElse _
           .OverrideId > 0 OrElse .VirtualSlot > 0 Then Return 0
    End With
    Return -1
End Function

Private Function ProcedureFunctionSimpleInput(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = Fact, Previous
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "output parameter source input budget exceeded": Return 0
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Current.OperatorRow > 0 OrElse Current.Dtype <> Fact.Dtype OrElse Current.SubtypeId <> Fact.SubtypeId OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-address-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand") > 0 Then Return 0
        ' An explicit *CPtr(...,@output) can lower to the same native address
        ' as an ordinary argument. Its earlier parsed operation still matters:
        ' provenance is retained separately from native storage equivalence.
        If Schema27Alias(Schema27Key("expression-predecessor", IdentityText)) = 0 Then Return -1
        If SemanticExpressionPredecessor(Current, Previous) = 0 OrElse Previous.Identity >= Current.Identity Then
            FailureText = "output parameter source predecessor is inconsistent": Return 0
        End If
        Current = Previous
    Next Depth
    FailureText = "output parameter source predecessor depth exceeded": Return 0
End Function

Sub RunProcedureFunctionChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-039"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: output parameter policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 11) = {"formal-passing-modes", "direct-source-writes", "lowered-ast", _
        "selected-call-argument-inputs", "bound-expression-symbols", "procedure-abi-policy-inputs", "macro-reference-origins", _
        "typed-source-expressions", "parsed-expression-origins", "parsed-pointer-addresses", "parsed-pointer-dereferences", "explicit-cast-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: output parameter inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = PROCEDURE_FUNCTION_WORK_LIMIT
    If CLngInt(Schema27RowCount) * 128 + Bound * 512 > PROCEDURE_FUNCTION_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: output parameter scratch memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As ParameterApiIndex Context
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 OrElse UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Variables(), Outputs(), HeaderSlots()
    Dim As UByte DirectWrites(), Written(), Blocked()
    ReDim Variables(0 To Bound): ReDim Outputs(0 To Bound): ReDim HeaderSlots(0 To Bound)
    ReDim DirectWrites(0 To Bound): ReDim Written(0 To Bound): ReDim Blocked(0 To Bound)
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount
    If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
        RecordAnalysisFailure "fb-linter: output parameter header coverage is incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PolicyCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(Policies(Slot).Header.SymbolRow, 1))
        If ProcedureId < 1 Then FailureText = "output parameter header identity is invalid": Exit For
        With Policies(Slot)
            ' A prototype can carry the foreign interface contract even when
            ' the corresponding body repeats none of its written keywords.
            If .Header.HasAlias OrElse .Header.HasLibrary OrElse .HasWrittenConvention Then Blocked(ProcedureId) = 1
            If .Header.RoleText = "definition" Then
                If HeaderSlots(ProcedureId) > 0 Then FailureText = "output parameter definition is repeated": Exit For
                HeaderSlots(ProcedureId) = CLng(Slot)
            End If
        End With
    Next Slot
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot < 1 OrElse ProcedureId < 1 Then Continue For
        Dim As LongInt VariableId = EnumCanonicalSymbolId(ContractParameters(Slot - 1).VariableId)
        If VariableId = 0 Then
            If ContractSymbols(ProcedureId).BodyStartLine > 0 AndAlso ContractParameters(Slot - 1).ModeText <> "vararg" Then
                FailureText = "output parameter definition lacks its body storage": Exit For
            End If
            Continue For
        End If
        With ContractSymbols(VariableId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse EnumCanonicalSymbolId(.OwnerId) <> ProcedureId OrElse _
               Variables(VariableId) > 0 OrElse .DataTypeId <> ContractSymbols(ParameterId).DataTypeId OrElse _
               EnumCanonicalSymbolId(.SubTypeId) <> EnumCanonicalSymbolId(ContractSymbols(ParameterId).SubTypeId) Then
                FailureText = "output parameter body storage disagrees with its formal": Exit For
            End If
            Select Case ContractParameters(Slot - 1).ModeText
            Case "byref"
                If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 Then
                    FailureText = "output parameter ByRef body mode disagrees": Exit For
                End If
            Case "byval"
                If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) = 0 Then
                    FailureText = "output parameter ByVal body mode disagrees": Exit For
                End If
            End Select
        End With
        Variables(VariableId) = CLng(ParameterId)
        Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(VariableId)), "direct-source-write"), 4)
        If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then FailureText = "output parameter direct-write receipt is missing": Exit For
        If WriteFlag = "1" Then DirectWrites(ParameterId) = 1: Written(ParameterId) = 1
        If ContractParameters(Slot - 1).ModeText <> "byref" OrElse _
           (ContractSymbols(ParameterId).DataTypeId And &H200) Then Continue For
        ' Const ByRef inputs and implicit THIS have no mutable output role.
        ' Descriptor parameters retain their independent array contract.
        If Outputs(ProcedureId) = 0 Then
            Outputs(ProcedureId) = CLng(ParameterId)
        Else
            Outputs(ProcedureId) = -1
        End If
    Next ParameterId
    ' A taken procedure address is a fixed callback contract, including an
    ' address folded out of the executable AST. Original OFFSET expressions
    ' retain the selected procedure identity without source-name matching.
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 8) = 23 Then
            Dim As LongInt TargetId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 13))
            If TargetId > 0 AndAlso ContractSymbols(TargetId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Blocked(TargetId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As SemanticCallIndex Calls
    If Len(FailureText) = 0 AndAlso SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte ActiveNodes()
    ReDim ActiveNodes(0 To UBound(ContractNodes))
    RowIndex = Schema27First("NP")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
            Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
            If ContractNodes(NodeId).OwnerId <> EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2)) Then
                FailureText = "output parameter native phase ownership disagrees": Exit Do
            End If
            ActiveNodes(NodeId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt NodeRow = Calls.Nodes(CallSlot).RowIndex, NodeId = Schema27Number(NodeRow, 1)
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ContractNodes(NodeId).OwnerId)
        If ProcedureId < 1 OrElse Outputs(ProcedureId) < 1 Then Continue For
        If ActiveNodes(NodeId) = 0 Then
            If Len(Schema27Value(NodeRow, 12)) Then FailureText = "output parameter call phase is missing": Exit For
            Continue For
        End If
        If ContractNodes(NodeId).CallKind <> "direct" OrElse Calls.Nodes(CallSlot).LeftSlot > 0 Then Continue For
        Dim As LongInt TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
        Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
        Do While ArgumentSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
            If Schema27Number(ArgumentRow, 4) <> PROCEDURE_FUNCTION_ARGUMENT_CLASS Then
                FailureText = "output parameter argument chain is inconsistent": Exit Do
            End If
            Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(ArgumentRow, 9))
            Dim As LongInt ParameterSlot = Context.Slots(ParameterId)
            If ParameterSlot > 0 AndAlso Context.Owners(ParameterId) = TargetId AndAlso DirectWrites(ParameterId) Then
                If ContractParameters(ParameterSlot - 1).ModeText = "byref" Then
                    Dim As SemanticExpressionFact Fact
                    If SemanticCallArgumentInput(Schema27Number(ArgumentRow, 1), Fact) = 0 Then
                        ' Omitted optional arguments and generated calls have
                        ' no immediate written reference to this output slot.
                        ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot: Continue Do
                    End If
                    ' FreeBASIC retains Sub-call parentheses as a grouping
                    ' expression. They preserve storage, unlike an explicit
                    ' ByVal override. Keep conversions and dereferences intact.
                    Dim As Integer GroupDepth
                    Do While Fact.OperatorRow > 0 AndAlso Schema27Value(Fact.OperatorRow, 2) = "group"
                        WorkLeft -= 1: GroupDepth += 1
                        If WorkLeft < 0 OrElse GroupDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
                            FailureText = "output parameter grouping depth exceeded": Exit Do
                        End If
                        Dim As LongInt InputId = Schema27Number(Fact.OperatorRow, 4)
                        If SemanticExpressionRead(InputId, Fact) = 0 Then FailureText = "output parameter grouping input is missing": Exit Do
                    Loop
                    If Len(FailureText) Then Exit Do
                    Dim As LongInt VariableId = EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", _
                        LTrim(Str(Fact.Identity)), "bound-value-symbol"), 4))
                    If VariableId < 1 Then VariableId = EnumCanonicalSymbolId(Fact.SymbolId)
                    If VariableId > 0 AndAlso Variables(VariableId) = Outputs(ProcedureId) AndAlso Fact.OperatorRow = 0 AndAlso _
                       Fact.Dtype = ContractSymbols(VariableId).DataTypeId AndAlso _
                       EnumCanonicalSymbolId(Fact.SubtypeId) = EnumCanonicalSymbolId(ContractSymbols(VariableId).SubTypeId) AndAlso _
                       (Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF) AndAlso _
                       ProcedureFunctionSimpleInput(Fact, WorkLeft, FailureText) Then
                        Dim As LongInt ValueSlot = Calls.Nodes(ArgumentSlot).LeftSlot
                        If ValueSlot > 0 Then
                            Dim As LongInt ValueRow = Calls.Nodes(ValueSlot).RowIndex
                            ' A ByRef body variable is already an address.
                            ' Explicit ByVal overrides, pointer dereferences,
                            ' fields and conversion temporaries cannot satisfy
                            ' this exact native address/storage identity.
                            If Schema27Number(ValueRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                               EnumCanonicalSymbolId(Schema27Number(ValueRow, 9)) = VariableId Then Written(Outputs(ProcedureId)) = 1
                        End If
                    End If
                End If
            End If
            ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
        Loop
    Next CallSlot
    If WorkLeft < 0 Then FailureText = "output parameter analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ParameterId = Outputs(ProcedureId)
        If ParameterId < 1 OrElse Written(ParameterId) = 0 OrElse Blocked(ProcedureId) OrElse ProcedureFunctionEligible(ProcedureId) = 0 Then Continue For
        Dim As LongInt Slot = Context.Slots(ParameterId), Dtype = ContractSymbols(ParameterId).DataTypeId
        ' Bare Any, ZString and WString do not have an ordinary sized return
        ' value. A pointer to one of them has its own returnable pointer type.
        If ContractParameters(Slot - 1).DescriptorRank <> 0 OrElse (Dtype And &H1FF) = 0 OrElse _
           (Dtype And &H1FF) = 4 OrElse (Dtype And &H1FF) = 7 Then Continue For
        If HeaderSlots(ProcedureId) < 1 Then FailureText = "output parameter definition site is missing": Exit For
        If Count >= PROCEDURE_FUNCTION_SITE_LIMIT Then FailureText = "output parameter finding limit exceeded": Exit For
        If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        If SingleUseDefinitionSite(Policies(HeaderSlots(ProcedureId)).Header, ProcedureId, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
        Count += 1
    Next ProcedureId
    If WorkLeft < 0 Then FailureText = "output parameter publication budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Sub writes one writable ByRef output directly or through one known callee. Consider returning a value from a Function. " + _
        "Review input/output use, side effects, callers and ABI contracts before changing the interface; no automatic conversion."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: output parameter publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_procedure_function.bi
