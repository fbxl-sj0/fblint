' Project: fb-linter inherited method policy
' File: fb_linter_parent_delegation_inputs.bi
' Purpose: Prove unchanged method contracts and exact parameter forwarding.
' Responsibilities: Canonical ancestry, modes, defaults, receivers and results.
' This file intentionally does NOT parse BASE expressions or remove methods.
#Ifndef FB_LINTER_PARENT_DELEGATION_INPUTS_BI
#Define FB_LINTER_PARENT_DELEGATION_INPUTS_BI
#Include Once "fb_linter_semantic_abi_policy.bi"

Const PARENT_DELEGATION_WORK_LIMIT As LongInt = 64000000
Const PARENT_DELEGATION_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const PARENT_DELEGATION_SITE_LIMIT As LongInt = 100000

Private Function ParentDelegationSelections(BodyRows() As Long, LookupTypes() As Long, _
    Targets() As Long, Counts() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim LookupTypes(0 To UBound(ContractSymbols)): ReDim Targets(0 To UBound(ContractSymbols))
    ReDim Counts(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("K"), NextStatement = Schema27First("ST"), CurrentStatement
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parent delegation member lookup budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer Binding = Left(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX)) = NONFIELD_SELECTION_BINDING_PREFIX
        Dim As Integer Reference = Left(KeyText, Len(NONFIELD_SELECTION_REFERENCE_PREFIX)) = NONFIELD_SELECTION_REFERENCE_PREFIX
        If Binding OrElse Reference Then
            Dim As LongInt TargetId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2)), StatementRow
            If TargetId > 0 AndAlso ContractSymbols(TargetId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               (ContractSymbols(TargetId).ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) Then
                If Binding Then
                    Dim As String Ordinal = Mid(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX) + 1)
                    StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", Ordinal), 3))
                Else
                    ' MR occurrences use the parser's observed statement event
                    ' interval. Physical lines cannot own a nested macro call.
                    Do While NextStatement > 0 AndAlso NextStatement < RowIndex
                        WorkLeft -= 1
                        If WorkLeft < 0 Then FailureText = "parent delegation macro statement budget exceeded": Return 0
                        CurrentStatement = NextStatement: NextStatement = Schema27Rows(NextStatement).NextTag
                    Loop
                    StatementRow = CurrentStatement
                    Do While StatementRow > 0
                        WorkLeft -= 1
                        If WorkLeft < 0 Then FailureText = "parent delegation macro closure budget exceeded": Return 0
                        Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
                        If EndRow = 0 Then FailureText = "parent delegation macro statement closure is unavailable": Return 0
                        If EndRow > RowIndex Then Exit Do
                        StatementRow = Schema27Find("ST", Schema27Value(StatementRow, 2))
                    Loop
                End If
                Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
                If ProcedureId > 0 AndAlso BodyRows(ProcedureId) = StatementRow Then
                    If Counts(ProcedureId) < 2 Then Counts(ProcedureId) += 1
                    Dim As String Payload = Schema27Value(RowIndex, 4)
                    If Schema20Choice(FblintTsvField(Payload, 0), "|expression|type|") Then
                        LookupTypes(ProcedureId) = CLng(EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 1))))
                    End If
                    Targets(ProcedureId) = CLng(TargetId)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ParentDelegationMethod(ByVal ProcedureId As LongInt, ByVal CheckBody As Integer = -1) As Integer
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           Schema20Choice(.ProcedureKind, "|sub|function|") = 0 OrElse _
           (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
           (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) OrElse _
           (CheckBody AndAlso .BodyHasOpaqueCode) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT) Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        Return ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT
    End With
End Function

Private Function ParentDelegationAncestor(ByVal TypeId As LongInt, ByVal AncestorId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OriginalId = TypeId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parent delegation ancestry budget exceeded": Return 0
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then
            FailureText = "parent delegation ancestry identity is invalid": Return 0
        End If
        If ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           Schema27Find("U", LTrim(Str(TypeId))) = 0 OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "layout-finalized"), 4) <> "1" Then
            FailureText = "parent delegation ancestry is incomplete": Return 0
        End If
        TypeId = ContractSymbols(TypeId).BaseTypeId
        If TypeId = 0 Then Return 0
        If TypeId = AncestorId Then Return -1
        If TypeId = OriginalId Then FailureText = "parent delegation ancestry is cyclic": Return 0
    Next Depth
    FailureText = "parent delegation ancestry depth exceeded": Return 0
End Function

Private Function ParentDelegationDefaultAtom(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As String
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return .ConstantKey
            ' Native default initializers own a TYPEINI/TYPEINI_ASSIGN shell.
            ' Follow only one unconditional value; a call or calculation is
            ' not a constant merely because its source text looks familiar.
            If (.ClassId <> 36 AndAlso .ClassId <> 38 AndAlso .ClassId <> 5) OrElse .RightId > 0 Then Return ""
            NodeId = .LeftId
        End With
    Next Depth
    WorkLeft = -1: Return ""
End Function

Private Function ParentDelegationDefaults(ByVal LeftId As LongInt, ByVal RightId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticFormalDefault LeftInput, RightInput
    If SemanticFormalDefaultInput(LeftId, LeftInput) = 0 OrElse _
       SemanticFormalDefaultInput(RightId, RightInput) = 0 OrElse _
       ContractSymbols(LeftId).DefaultNodeId = 0 OrElse ContractSymbols(RightId).DefaultNodeId = 0 Then
        FailureText = "parent delegation default input is unavailable": Return 0
    End If
    Dim As String LeftAtom = ParentDelegationDefaultAtom(ContractSymbols(LeftId).DefaultNodeId, WorkLeft)
    Dim As String RightAtom = ParentDelegationDefaultAtom(ContractSymbols(RightId).DefaultNodeId, WorkLeft)
    If Len(LeftAtom) AndAlso Len(RightAtom) Then Return LeftAtom = RightAtom
    If Len(LeftInput.Value.ValueKind) AndAlso Len(RightInput.Value.ValueKind) Then
        Return SemanticExpressionSameType(LeftInput.Value, RightInput.Value) AndAlso _
            LeftInput.Value.ValueKind = RightInput.Value.ValueKind AndAlso LeftInput.Value.ValueText = RightInput.Value.ValueText
    End If
    ' A ByRef default can name static storage instead of a value constant.
    ' Equal canonical storage and an unchanged original type retain its alias.
    Dim As LongInt LeftBound = Schema27Number(Schema27Find("K", "expression", _
        LTrim(Str(LeftInput.Value.Identity)), "bound-value-symbol"), 4)
    Dim As LongInt RightBound = Schema27Number(Schema27Find("K", "expression", _
        LTrim(Str(RightInput.Value.Identity)), "bound-value-symbol"), 4)
    Return LeftBound > 0 AndAlso EnumCanonicalSymbolId(LeftBound) = EnumCanonicalSymbolId(RightBound) AndAlso _
        LeftInput.Value.OperatorRow = 0 AndAlso RightInput.Value.OperatorRow = 0 AndAlso _
        SemanticExpressionSameType(LeftInput.Value, RightInput.Value)
End Function

Private Function ParentDelegationSignature(ByVal ProcedureId As LongInt, ByVal TargetId As LongInt, _
    ByRef Context As ParameterApiIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If ParentDelegationMethod(TargetId, 0) = 0 Then Return 0
    Dim As SemanticContractSymbol Source = ContractSymbols(ProcedureId), Target = ContractSymbols(TargetId)
    ' An accepted override inherits virtual dispatch without repeating the
    ' written VIRTUAL bit. Its selected parent and slot retain that contract.
    Dim As LongInt SourceAttributes = Source.ProcedureAttributes, TargetAttributes = Target.ProcedureAttributes
    If Source.OverrideId > 0 Then SourceAttributes Or= FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL
    If Target.OverrideId > 0 Then TargetAttributes Or= FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL
    If Source.NameText <> Target.NameText OrElse Source.ProcedureKind <> Target.ProcedureKind OrElse _
       Source.DataTypeId <> Target.DataTypeId OrElse Source.SubTypeId <> Target.SubTypeId OrElse _
       Source.ReturnByRef <> Target.ReturnByRef OrElse Source.VisibilityText <> Target.VisibilityText OrElse _
       Source.CallingConvention <> Target.CallingConvention OrElse Source.ExplicitCount <> Target.ExplicitCount OrElse _
       SourceAttributes <> TargetAttributes Then Return 0
    If Source.OverrideId > 0 AndAlso Source.OverrideId <> TargetId Then Return 0
    If (SourceAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL) AndAlso Source.VirtualSlot <> Target.VirtualSlot Then Return 0
    If ParentDelegationAncestor(Source.OwnerId, Target.OwnerId, WorkLeft, FailureText) = 0 Then Return 0
    If Source.ReceiverParameterId = 0 OrElse Target.ReceiverParameterId = 0 OrElse Source.ReceiverVariableId = 0 Then
        FailureText = "parent delegation receiver contract is unavailable": Return 0
    End If
    ' The logical receiver is a UDT (dtype 20) passed by reference. Its
    ' declared formal and body variable must belong to the same method.
    Dim As LongInt ReceiverIds(0 To 1) = {Source.ReceiverParameterId, Target.ReceiverParameterId}
    Dim As LongInt ReceiverOwners(0 To 1) = {ProcedureId, TargetId}
    Dim As LongInt ReceiverTypes(0 To 1) = {Source.OwnerId, Target.OwnerId}
    For Slot As Integer = 0 To 1
        With ContractSymbols(ReceiverIds(Slot))
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse .OwnerId <> ReceiverOwners(Slot) OrElse _
               (.DataTypeId And &H1FF) <> 20 OrElse .SubTypeId <> ReceiverTypes(Slot) OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM) = 0 Then
                FailureText = "parent delegation receiver formal identity disagrees": Return 0
            End If
        End With
    Next Slot
    With ContractSymbols(Source.ReceiverVariableId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OwnerId <> ProcedureId OrElse _
           .SubTypeId <> Source.OwnerId OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 Then
            FailureText = "parent delegation receiver body storage disagrees": Return 0
        End If
    End With
    If (ContractSymbols(Source.ReceiverParameterId).DataTypeId And Not &H1FF) <> _
       (ContractSymbols(Target.ReceiverParameterId).DataTypeId And Not &H1FF) Then Return 0
    Dim As LongInt LeftSlot, RightSlot
    If Source.ExplicitCount > 0 Then
        LeftSlot = Context.Slots(EnumCanonicalSymbolId(Schema27Number(Schema27Find("G", LTrim(Str(ProcedureId)), "0"), 2)))
        RightSlot = Context.Slots(EnumCanonicalSymbolId(Schema27Number(Schema27Find("G", LTrim(Str(TargetId)), "0"), 2)))
        If LeftSlot = 0 OrElse RightSlot = 0 Then
            FailureText = "parent delegation first formal is unavailable": Return 0
        End If
    End If
    Do While LeftSlot > 0 AndAlso RightSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parent delegation signature budget exceeded": Return 0
        Dim As SemanticContractParameter LeftParam = ContractParameters(LeftSlot - 1)
        Dim As SemanticContractParameter RightParam = ContractParameters(RightSlot - 1)
        If LeftParam.Ordinal <> RightParam.Ordinal OrElse LeftParam.ModeText <> RightParam.ModeText OrElse _
           LeftParam.ModeText = "vararg" OrElse LeftParam.OptionalFlag <> RightParam.OptionalFlag OrElse _
           LeftParam.DescriptorRank <> RightParam.DescriptorRank Then Return 0
        With ContractSymbols(LeftParam.SymbolId)
            If .DataTypeId <> ContractSymbols(RightParam.SymbolId).DataTypeId OrElse _
               .SubTypeId <> ContractSymbols(RightParam.SymbolId).SubTypeId Then Return 0
        End With
        If LeftParam.OptionalFlag Then
            If ParentDelegationDefaults(LeftParam.SymbolId, RightParam.SymbolId, WorkLeft, FailureText) = 0 Then Return 0
        End If
        LeftSlot = Context.Following(LeftSlot): RightSlot = Context.Following(RightSlot)
    Loop
    Return LeftSlot = 0 AndAlso RightSlot = 0
End Function

Private Function ParentDelegationArguments(ByVal ProcedureId As LongInt, ByVal CallSlot As LongInt, _
    ByRef Calls As SemanticCallIndex, ByRef Context As ParameterApiIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ReceiverSlot, ReceiverId = ContractSymbols(ProcedureId).ReceiverVariableId
    If SemanticCallSelectedArgument(Calls, CallSlot, -1, ReceiverSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt OperandSlot = Calls.Nodes(ReceiverSlot).LeftSlot
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parent delegation receiver budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(OperandSlot).RowIndex, 1)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                If .SymbolId <> ReceiverId OrElse .ByteOffset <> 0 Then Return 0
                Exit For
            End If
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV OrElse Calls.Nodes(OperandSlot).RightSlot > 0 Then Return 0
            OperandSlot = Calls.Nodes(OperandSlot).LeftSlot
            If OperandSlot = 0 Then Return 0
        End With
        If Depth = MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Next Depth
    Dim As LongInt ParameterSlot
    If ContractSymbols(ProcedureId).ExplicitCount > 0 Then
        ParameterSlot = Context.Slots(EnumCanonicalSymbolId(Schema27Number(Schema27Find("G", LTrim(Str(ProcedureId)), "0"), 2)))
        If ParameterSlot = 0 Then FailureText = "parent delegation forwarding formals are unavailable": Return 0
    End If
    Do While ParameterSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parent delegation forwarding budget exceeded": Return 0
        With ContractParameters(ParameterSlot - 1)
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact Fact, Original
            If .VariableId < 1 OrElse .VariableId > UBound(ContractSymbols) Then
                FailureText = "parent delegation formal body storage is unavailable": Return 0
            End If
            With ContractSymbols(.VariableId)
                If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OwnerId <> ProcedureId OrElse _
                   (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) = 0 Then
                    FailureText = "parent delegation formal body storage owner disagrees": Return 0
                End If
            End With
            If SemanticCallArgument(Calls, CallSlot, CInt(.Ordinal), ArgumentSlot, Fact, WorkLeft, FailureText) = 0 Then Return 0
            If SemanticExpressionUngroup(Fact, Original, WorkLeft) = 0 Then
                FailureText = "parent delegation original argument grouping is unavailable": Return 0
            End If
            If Original.OperatorRow > 0 Then Return 0
            Dim As LongInt BoundId = Schema27Number(Schema27Find("K", "expression", _
                LTrim(Str(Original.Identity)), "bound-value-symbol"), 4)
            If BoundId < 1 Then BoundId = Original.SymbolId
            If TraceEnabled() Then TraceLog "parent delegation argument owner=" + LTrim(Str(ProcedureId)) + _
                " mode=" + .ModeText + " bound=" + LTrim(Str(BoundId)) + " body=" + LTrim(Str(.VariableId)) + _
                " dtype=" + LTrim(Str(Original.Dtype)) + "/" + LTrim(Str(ContractSymbols(.VariableId).DataTypeId)) + _
                " class=" + LTrim(Str(Original.ClassId))
            If EnumCanonicalSymbolId(BoundId) <> .VariableId OrElse _
               Original.Dtype <> ContractSymbols(.VariableId).DataTypeId OrElse _
               Original.SubtypeId <> ContractSymbols(.VariableId).SubTypeId Then Return 0
            If .ModeText = "bydesc" Then
                If Original.ClassId <> 25 AndAlso Original.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
            ElseIf Original.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   Original.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                Return 0
            End If
            ParameterSlot = Context.Following(ParameterSlot)
        End With
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_parent_delegation_inputs.bi
