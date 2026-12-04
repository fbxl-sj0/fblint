' Project: fb-linter constructor default-member-initialization checks
' File: fb_linter_default_member_initialization.bi
' Purpose: Find scalar fields assigned one common constant by every constructor.
' Responsibilities: Validate direct receiver stores, compare compiler values and
' prove that the store precedes observations on every normal constructor path.
' This file intentionally does NOT rewrite declarations, infer through aliases,
' accept lifecycle fields or move effectful constructor expressions.
'
' FreeBASIC initializes an in-declaration field before the constructor body.
' Moving a body assignment is therefore safe advice only when the compiler's
' evaluation graph proves that no call or field observation can occur first.
#Ifndef FB_LINTER_DEFAULT_MEMBER_INITIALIZATION_BI
#Define FB_LINTER_DEFAULT_MEMBER_INITIALIZATION_BI

#Include Once "fb_linter_object_initialization_rules.bi"
#Include Once "fb_linter_semantic_assignment_storage.bi"

Const DEFAULT_MEMBER_INITIALIZATION_RULE_ID As String = "FBL-CTOR-004"
Const DEFAULT_MEMBER_INITIALIZATION_RULE_CATEGORY As String = "ctor"
Const DEFAULT_MEMBER_INITIALIZATION_FINDING_LIMIT As LongInt = 4096

Const DEFAULT_MEMBER_INITIALIZATION_UNSET As UByte = &H01
Const DEFAULT_MEMBER_INITIALIZATION_SET As UByte = &H02
Const DEFAULT_MEMBER_INITIALIZATION_REJECTED As UByte = &H04

' -------------------------------------------------------------------------
' Candidate fields and complete constructor sets
' -------------------------------------------------------------------------

Private Sub DefaultMemberInitializationClearType(ByVal TypeId As LongInt, _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt)

    If TypeId < 1 OrElse TypeId > UBound(Context.CandidateTypes) Then Exit Sub
    Context.CandidateTypes(TypeId) = 0
    Context.TypeCandidateCounts(TypeId) = 0
    Dim As String TypeText = LTrim(Str(TypeId))
    For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", _
            TypeText, "declared-field:" + LTrim(Str(Ordinal))), 4)
        If FieldId > 0 AndAlso FieldId <= UBound(Context.CandidateFields) Then _
            Context.CandidateFields(FieldId) = 0
    Next Ordinal
End Sub

Private Function DefaultMemberInitializationField(ByVal FieldId As LongInt) As Integer
    If ObjectInitializationScalarField(FieldId) = 0 Then Return 0
    With ContractSymbols(FieldId)
        If .InitializerNodeId <> 0 OrElse _
           (.StatusFlags And OBJECT_INITIALIZATION_STATUS_DONTINIT) <> 0 OrElse _
           .FirstDeclaration = 0 OrElse .ArrayIsRuntime Then Return 0
    End With
    Dim As LongInt BitWidthRow = Schema27Find("K", "symbol", LTrim(Str(FieldId)), "bit-width")
    Return (BitWidthRow > 0 AndAlso Schema27Value(BitWidthRow, 4) = "0")
End Function

Private Function DefaultMemberInitializationIndexTypes( _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    For TypeId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type indexing budget exceeded": Return 0
        With ContractSymbols(TypeId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" OrElse .IsUnion OrElse .BaseTypeId <> 0 OrElse _
               .VirtualTableElements <> 0 OrElse .VirtualTableId <> 0 OrElse _
               .CopyConstructorId <> 0 OrElse .ConstCopyConstructorId <> 0 OrElse _
               .HasDeclaredFieldCount = 0 OrElse .DeclaredFieldCount < 1 OrElse _
               ObjectInitializationLayoutFinal(TypeId) = 0 Then Continue For
        End With

        Dim As LongInt CandidateCount
        Dim As Integer HasExplicitInitializer
        Dim As String TypeText = LTrim(Str(TypeId))
        For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "field indexing budget exceeded": Return 0
            Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", _
                TypeText, "declared-field:" + LTrim(Str(Ordinal))), 4)
            If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) OrElse _
               ContractSymbols(FieldId).OwnerId <> TypeId Then
                FailureText = "aggregate field list is inconsistent"
                Return 0
            End If
            ' A sibling initializer runs before the constructor body. Moving a
            ' later body store across it could change what initializer code
            ' observes, even though the candidate value itself is constant.
            If ContractSymbols(FieldId).InitializerNodeId <> 0 Then _
                HasExplicitInitializer = -1
            If DefaultMemberInitializationField(FieldId) Then
                CandidateCount += 1
                If CandidateCount > OBJECT_INITIALIZATION_FIELD_LIMIT Then
                    FailureText = "aggregate has too many candidate fields"
                    Return 0
                End If
                Context.CandidateFields(FieldId) = 1
            End If
        Next Ordinal
        If CandidateCount > 0 AndAlso HasExplicitInitializer = 0 Then
            Context.CandidateTypes(TypeId) = 1
            Context.TypeCandidateCounts(TypeId) = CByte(CandidateCount)
        ElseIf CandidateCount > 0 Then
            For ClearOrdinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "field clearing budget exceeded": Return 0
                Dim As LongInt ClearFieldId = Schema27Number(Schema27Find("K", "symbol", _
                    TypeText, "declared-field:" + LTrim(Str(ClearOrdinal))), 4)
                If ClearFieldId > 0 AndAlso _
                   ClearFieldId <= UBound(Context.CandidateFields) Then _
                    Context.CandidateFields(ClearFieldId) = 0
            Next ClearOrdinal
        End If
    Next TypeId
    Return -1
End Function

Private Function DefaultMemberInitializationValidateConstructors( _
    ByRef Context As ObjectInitializationContext, ConstructorHeads() As LongInt, _
    NextConstructors() As LongInt, ConstructorCounts() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim ConstructorHeads(0 To UBound(ContractSymbols))
    ReDim NextConstructors(0 To UBound(ContractSymbols))
    ReDim ConstructorCounts(0 To UBound(ContractSymbols))
    Dim As UByte InvalidTypes(0 To UBound(ContractSymbols))

    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor-set budget exceeded": Return 0
        With ContractSymbols(ProcedureId)
            Dim As LongInt TypeId = .OwnerId
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               .OriginText <> "source" OrElse .ProcedureKind <> "constructor" OrElse _
               TypeId < 1 OrElse TypeId > UBound(Context.CandidateTypes) OrElse _
               Context.CandidateTypes(TypeId) = 0 Then Continue For
            If .BodyStartLine < 1 OrElse Context.EligibleProcedures(ProcedureId) = 0 Then
                InvalidTypes(TypeId) = 1
            Else
                NextConstructors(ProcedureId) = ConstructorHeads(TypeId)
                ConstructorHeads(TypeId) = ProcedureId
                ConstructorCounts(TypeId) += 1
            End If
        End With
    Next ProcedureId

    For TypeId As LongInt = 1 To UBound(Context.CandidateTypes)
        If Context.CandidateTypes(TypeId) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor validation budget exceeded": Return 0
        If InvalidTypes(TypeId) OrElse ConstructorCounts(TypeId) = 0 Then
            DefaultMemberInitializationClearType TypeId, Context, WorkLeft
            If WorkLeft < 0 Then FailureText = "field clearing budget exceeded": Return 0
        End If
    Next TypeId
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) AndAlso _
           Context.CandidateTypes(ContractSymbols(ProcedureId).OwnerId) = 0 Then _
            Context.EligibleProcedures(ProcedureId) = 0
    Next ProcedureId
    Return -1
End Function

' -------------------------------------------------------------------------
' Original direct stores and compiler-valued constants
' -------------------------------------------------------------------------

Private Function DefaultMemberInitializationPayload(ByRef Store As AssignmentStorage, _
    ByVal NodeId As LongInt, Nodes() As Long, ByRef WorkLeft As LongInt) As String

    WorkLeft -= 1
    If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > Store.NodeCount Then Return ""
    Dim As LongInt RowIndex = Nodes(Store.NodeBase + NodeId)
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then WorkLeft = -1: Return ""
    Dim As String Payload = Schema27Value(RowIndex, 4)
    WorkLeft -= Len(Payload)
    Return Payload
End Function

Private Function DefaultMemberInitializationPureConstant( _
    ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, Nodes() As Long, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As String Payload = DefaultMemberInitializationPayload(Store, NodeId, _
        Nodes(), WorkLeft)
    If WorkLeft < 0 OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13))
    Dim As LongInt RightId = ValLng(FblintTsvField(Payload, 14))
    Select Case ValLng(FblintTsvField(Payload, 0))
    Case FBLINT_SEMANTIC_NODE_CLASS_CONST
        Return FblintTsvField(Payload, 11) <> "none"
    Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_UOP
        Return DefaultMemberInitializationPureConstant(Store, LeftId, Nodes(), _
            WorkLeft, Depth + 1)
    Case FBLINT_SEMANTIC_NODE_CLASS_BOP
        If DefaultMemberInitializationPureConstant(Store, LeftId, Nodes(), _
           WorkLeft, Depth + 1) = 0 Then Return 0
        Return DefaultMemberInitializationPureConstant(Store, RightId, Nodes(), _
            WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

Private Function DefaultMemberInitializationReceiverNode( _
    ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, _
    ByVal ReceiverId As LongInt, Nodes() As Long, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer

    If Depth > 8 Then Return 0
    Dim As String Payload = DefaultMemberInitializationPayload(Store, NodeId, _
        Nodes(), WorkLeft)
    If WorkLeft < 0 OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Return (EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3))) = ReceiverId AndAlso _
            ValLng(FblintTsvField(Payload, 13)) = 0 AndAlso _
            ValLng(FblintTsvField(Payload, 14)) = 0)
    End If
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
        Return DefaultMemberInitializationReceiverNode(Store, _
            ValLng(FblintTsvField(Payload, 13)), ReceiverId, Nodes(), WorkLeft, Depth + 1)
    End If
    Return 0
End Function

Private Function DefaultMemberInitializationDestination( _
    ByRef Store As AssignmentStorage, ByVal ProcedureId As LongInt, _
    ByRef Context As ObjectInitializationContext, Nodes() As Long, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As String Assignment = Schema27Value(Store.Input.PropertyRow, 4)
    If FblintTsvField(Assignment, 2) <> "copy" OrElse _
       FblintTsvField(Assignment, 3) <> "assign" OrElse _
       FblintTsvField(Assignment, 4) <> "builtin" OrElse _
       FblintTsvField(Assignment, 5) <> "0" Then Return 0

    Dim As String Payload = DefaultMemberInitializationPayload(Store, _
        Store.LeftRoot, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> 19 OrElse _
       FblintTsvField(Payload, 15) <> "complete" OrElse _
       ValLng(FblintTsvField(Payload, 14)) <> 0 Then Return 0
    Dim As LongInt FieldId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
    If FieldId < 1 OrElse FieldId > UBound(Context.CandidateFields) OrElse _
       Context.CandidateFields(FieldId) = 0 OrElse _
       ContractSymbols(FieldId).OwnerId <> ContractSymbols(ProcedureId).OwnerId OrElse _
       ValLng(FblintTsvField(Payload, 1)) <> ContractSymbols(FieldId).DataTypeId OrElse _
       ValLng(FblintTsvField(Payload, 2)) <> ContractSymbols(FieldId).SubTypeId Then Return 0

    Payload = DefaultMemberInitializationPayload(Store, _
        ValLng(FblintTsvField(Payload, 13)), Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse _
       ValLng(FblintTsvField(Payload, 14)) <> 0 OrElse _
       FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Payload = DefaultMemberInitializationPayload(Store, _
        ValLng(FblintTsvField(Payload, 13)), Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       FblintTsvField(Payload, 4) <> "add" OrElse _
       FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt ReceiverNode = ValLng(FblintTsvField(Payload, 13))
    Dim As LongInt OffsetNode = ValLng(FblintTsvField(Payload, 14))
    If DefaultMemberInitializationReceiverNode(Store, ReceiverNode, _
       ContractSymbols(ProcedureId).ReceiverVariableId, Nodes(), WorkLeft) = 0 Then Return 0
    Payload = DefaultMemberInitializationPayload(Store, OffsetNode, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       FblintTsvField(Payload, 15) <> "complete" OrElse _
       Schema20Choice(FblintTsvField(Payload, 11), "|signed|unsigned|") = 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(FieldId)))
    If TypeRow = 0 OrElse ValLng(FblintTsvField(Payload, 12)) <> _
       Schema27Number(TypeRow, 14) Then Return 0
    Return FieldId
End Function

Private Function DefaultMemberInitializationConstant( _
    ByRef Store As AssignmentStorage, ByVal FieldId As LongInt, _
    Nodes() As Long, ByRef KindText As String, ByRef ValueText As String, _
    ByRef WorkLeft As LongInt) As Integer

    KindText = "": ValueText = ""
    If Store.Input.MacroOriginRow <> 0 OrElse Store.Input.LocationRow = 0 OrElse _
       DefaultMemberInitializationPureConstant(Store, Store.RightRoot, _
           Nodes(), WorkLeft) = 0 Then Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(Store.Input.RightRow, 1), Fact) = 0 OrElse _
       Fact.ValueRow = 0 OrElse _
       Schema20Choice(Fact.ValueKind, "|signed|unsigned|float64-bits|") = 0 Then Return 0

    Dim As LongInt FieldDtype = ContractSymbols(FieldId).DataTypeId
    Dim As Integer FieldPointer = ((FieldDtype And &H1E0) <> 0 OrElse _
        (FieldDtype And 31) = 24)
    If FieldPointer Then
        If Fact.ValueKind = "float64-bits" OrElse Fact.ValueText <> "0" Then Return 0
        KindText = "null-pointer": ValueText = "0"
        Return -1
    End If
    If Fact.Dtype <> FieldDtype OrElse _
       Fact.SubtypeId <> ContractSymbols(FieldId).SubTypeId OrElse _
       Fact.HasStorageBytes = 0 OrElse _
       Fact.StorageBytes <> ContractSymbols(FieldId).ElementBytes Then Return 0
    KindText = Fact.ValueKind: ValueText = Fact.ValueText
    Return -1
End Function

' -------------------------------------------------------------------------
' Observation-aware constructor flow
' -------------------------------------------------------------------------

Private Function DefaultMemberInitializationRejectUnset(ByVal State As UByte) As UByte
    If State And DEFAULT_MEMBER_INITIALIZATION_UNSET Then
        State And= Not DEFAULT_MEMBER_INITIALIZATION_UNSET
        State Or= DEFAULT_MEMBER_INITIALIZATION_REJECTED
    End If
    Return State
End Function

Private Function DefaultMemberInitializationApplyNode(ByVal NodeId As LongInt, _
    ByVal FieldId As LongInt, ByVal ProcedureId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt) As UByte

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    Dim As UByte State = Incoming
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
        State = DefaultMemberInitializationRejectUnset(State)

    ' A whole-object receiver use can publish or inspect the field. Direct
    ' member addressing is handled by its compiler binding below; everything
    ' else must occur after the candidate store on every reaching path.
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       ContractNodes(NodeId).SymbolId = _
       ContractSymbols(ProcedureId).ReceiverVariableId Then
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        Dim As Integer MemberUse, Depth
        Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes)
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
                WorkLeft = -1: Return 0
            If ContractNodes(ParentId).ClassId = 19 Then MemberUse = -1: Exit Do
            ParentId = ContractNodes(ParentId).ParentId
        Loop
        If MemberUse = 0 Then State = DefaultMemberInitializationRejectUnset(State)
    End If

    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId = 0 Then Return State
    If BindingId < 1 OrElse BindingId > UBound(Context.BindingSymbols) Then _
        WorkLeft = -1: Return 0
    If Context.BindingSymbols(BindingId) <> FieldId Then Return State
    Dim As Integer ReceiverState = ObjectInitializationMemberOnReceiver( _
        NodeId, ProcedureId, WorkLeft)
    If ReceiverState = 0 Then WorkLeft = -1: Return 0
    If ReceiverState = 2 Then Return State

    Select Case Context.BindingRoles(BindingId)
    Case OBJECT_INITIALIZATION_ACCESS_WRITE
        Dim As UByte Result = State And DEFAULT_MEMBER_INITIALIZATION_REJECTED
        If State And DEFAULT_MEMBER_INITIALIZATION_UNSET Then _
            Result Or= DEFAULT_MEMBER_INITIALIZATION_SET
        If State And DEFAULT_MEMBER_INITIALIZATION_SET Then _
            Result Or= DEFAULT_MEMBER_INITIALIZATION_REJECTED
        Return Result
    Case OBJECT_INITIALIZATION_ACCESS_READ, OBJECT_INITIALIZATION_ACCESS_READ_WRITE, _
         OBJECT_INITIALIZATION_ACCESS_ADDRESS, OBJECT_INITIALIZATION_ACCESS_BYREF
        Return DefaultMemberInitializationRejectUnset(State)
    End Select
    WorkLeft = -1
    Return 0
End Function

Private Function DefaultMemberInitializationEvaluate(ByVal NodeId As LongInt, _
    ByVal FieldId As LongInt, ByVal ProcedureId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As ObjectInitializationContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UByte

    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0

    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse ConditionId > UBound(ContractNodes) OrElse _
           TrueId < 1 OrElse TrueId > UBound(ContractNodes) OrElse _
           FalseId < 1 OrElse FalseId > UBound(ContractNodes) Then _
            WorkLeft = -1: Return 0
        State = DefaultMemberInitializationEvaluate(ConditionId, FieldId, _
            ProcedureId, State, Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = DefaultMemberInitializationEvaluate(TrueId, _
            FieldId, ProcedureId, TrueInput, Context, LeftTrue, LeftFalse, _
            WorkLeft, Depth + 1)
        Dim As UByte FalseOutput = DefaultMemberInitializationEvaluate(FalseId, _
            FieldId, ProcedureId, FalseInput, Context, RightTrue, RightFalse, _
            WorkLeft, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = DefaultMemberInitializationEvaluate(ChildId, FieldId, _
            ProcedureId, State, Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = DefaultMemberInitializationApplyNode(NodeId, FieldId, ProcedureId, _
        State, Context, WorkLeft)
    TrueStates = State: FalseStates = State
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.IIfConditions(NodeId) = 0 Then
        TrueStates = 0: FalseStates = 0
        Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

Private Function DefaultMemberInitializationAnalyzeFlow(ByVal FieldId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As ObjectInitializationContext, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then Return 0
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = DEFAULT_MEMBER_INITIALIZATION_UNSET
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Dim As UByte ExitStates
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = DefaultMemberInitializationEvaluate(NodeId, _
            FieldId, ProcedureId, Context.Incoming(Slot), Context, _
            TrueStates, FalseStates, WorkLeft)
        ObjectInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, ExitStates, WorkLeft
    Loop
    Return (WorkLeft >= 0 AndAlso ExitStates = DEFAULT_MEMBER_INITIALIZATION_SET)
End Function

' -------------------------------------------------------------------------
' Complete model index and atomic reporting
' -------------------------------------------------------------------------

Private Function DefaultMemberInitializationIndex( _
    ByRef Context As ObjectInitializationContext, ByRef RootPath As String, _
    ConstructorHeads() As LongInt, NextConstructors() As LongInt, _
    ConstructorCounts() As LongInt, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt BlockCount, FlowWork, BindingCount
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization " + _
            FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization reachability is incomplete for " + RootPath
        Return 0
    End If
    BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        RecordAnalysisFailure "fb-linter: default-member-initialization binding count is invalid for " + RootPath
        Return 0
    End If

    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    ReDim Context.BindingRows(0 To BindingCount)
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingProcedures(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.BindingMapped(0 To BindingCount)
    ReDim Context.CandidateFields(0 To UBound(ContractSymbols))
    ReDim Context.CandidateTypes(0 To UBound(ContractSymbols))
    ReDim Context.EligibleProcedures(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeProcedures(0 To UBound(ContractSymbols))
    ReDim Context.ProcedurePhases(0 To UBound(ContractSymbols))
    ReDim Context.ProcedureDefinitionRows(0 To UBound(ContractSymbols))
    ReDim Context.TypeHasInitializedField(0 To UBound(ContractSymbols))
    ReDim Context.TypeCandidateCounts(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    ReDim Context.PendingProcedures(0 To 0)
    ReDim Context.PendingMessages(0 To 0)
    Dim As LongInt ParentHeads(), NextParents()
    ReDim ParentHeads(0 To UBound(ContractNodes))
    ReDim NextParents(0 To Schema27RowCount)

    If DefaultMemberInitializationIndexTypes(Context, WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexProcedures(Context, WorkLeft, FailureText) = 0 OrElse _
       DefaultMemberInitializationValidateConstructors(Context, ConstructorHeads(), _
           NextConstructors(), ConstructorCounts(), WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexEvaluation(Context, ParentHeads(), NextParents(), WorkLeft) = 0 OrElse _
       ObjectInitializationIndexBindings(Context, ParentHeads(), NextParents(), _
           BindingCount, WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexBlocks(Context, BlockCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: default-member-initialization " + _
            FailureText + " for " + RootPath
        Return 0
    End If
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) = 0 Then Continue For
        If Context.UnsafeProcedures(ProcedureId) OrElse _
           Context.UnknownPhases(Context.ProcedurePhases(ProcedureId)) OrElse _
           Context.UnsafePhases(Context.ProcedurePhases(ProcedureId)) Then _
            Context.UnsafeProcedures(ProcedureId) = 1
    Next ProcedureId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization receiver validation budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Private Function DefaultMemberInitializationFieldSite(ByVal FieldId As LongInt, _
    ByRef Site As FormalSpanFinding) As Integer

    Dim As LongInt DeclarationSlot = ContractSymbols(FieldId).FirstDeclaration
    If DeclarationSlot < 1 OrElse DeclarationSlot > ContractDeclarationCount Then Return 0
    Dim As LongInt DeclarationIndex = DeclarationSlot - 1
    With ContractDeclarations(DeclarationIndex)
        If .SymbolId <> FieldId OrElse .LineNumber < 1 OrElse .StartColumn < 0 OrElse _
           Len(.SourcePath) = 0 Then Return 0
        Site.Path = .SourcePath
        Site.LineNumber = CInt(.LineNumber)
        Site.ColumnNumber = CInt(.StartColumn + 1)
    End With
    Return -1
End Function

Sub RunDefaultMemberInitializationChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(DEFAULT_MEMBER_INITIALIZATION_RULE_ID, _
           DEFAULT_MEMBER_INITIALIZATION_RULE_CATEGORY) = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub

    TraceLog "default-member-initialization rule started for " + RootPath
    Dim As ObjectInitializationContext Context
    Dim As LongInt ConstructorHeads(), NextConstructors(), ConstructorCounts(), WorkLeft
    If DefaultMemberInitializationIndex(Context, RootPath, ConstructorHeads(), _
       NextConstructors(), ConstructorCounts(), WorkLeft) = 0 Then Exit Sub

    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization " + _
            AssignmentStorageFailureDetail + " is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As LongInt StoreFields(0 To StoreCount), StoreProcedures(0 To StoreCount)
    Dim As LongInt StoreHeads(0 To UBound(ContractSymbols)), NextStores(0 To StoreCount)
    Dim As String StoreKinds(0 To StoreCount), StoreValues(0 To StoreCount)
    For StoreSlot As LongInt = 1 To StoreCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt ProcedureId = Schema27Number(Stores(StoreSlot).Input.StatementRow, 4)
        If ProcedureId < 1 OrElse ProcedureId > UBound(Context.EligibleProcedures) OrElse _
           Context.EligibleProcedures(ProcedureId) = 0 Then Continue For
        Dim As LongInt FieldId = DefaultMemberInitializationDestination( _
            Stores(StoreSlot), ProcedureId, Context, Nodes(), WorkLeft)
        If FieldId = 0 Then Continue For
        Dim As String KindText, ValueText
        If DefaultMemberInitializationConstant(Stores(StoreSlot), FieldId, _
           Nodes(), KindText, ValueText, WorkLeft) = 0 Then Continue For
        StoreFields(StoreSlot) = FieldId: StoreProcedures(StoreSlot) = ProcedureId
        StoreKinds(StoreSlot) = KindText: StoreValues(StoreSlot) = ValueText
        NextStores(StoreSlot) = StoreHeads(ProcedureId)
        StoreHeads(ProcedureId) = StoreSlot
    Next StoreSlot
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization store indexing budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As LongInt BindingHeads(0 To UBound(ContractSymbols))
    Dim As LongInt NextBindings(0 To UBound(Context.BindingRows))
    Dim As LongInt BindingNodes(0 To UBound(Context.BindingRows))
    Dim As LongInt BindingId
    For BindingId = 1 To UBound(Context.BindingRows)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt ProcedureId = Context.BindingProcedures(BindingId)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(BindingHeads) Then
            NextBindings(BindingId) = BindingHeads(ProcedureId)
            BindingHeads(ProcedureId) = BindingId
        End If
    Next BindingId
    For NodeId As LongInt = 1 To UBound(Context.NodeBindings)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt BindingId = Context.NodeBindings(NodeId)
        If BindingId > 0 Then
            If BindingNodes(BindingId) = 0 Then _
                BindingNodes(BindingId) = NodeId _
            Else _
                BindingNodes(BindingId) = -1
        End If
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization binding indexing budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As FormalSpanFinding Pending(0 To DEFAULT_MEMBER_INITIALIZATION_FINDING_LIMIT - 1)
    Dim As LongInt PendingCount
    For TypeId As LongInt = 1 To UBound(Context.CandidateTypes)
        If Context.CandidateTypes(TypeId) = 0 Then Continue For
        Dim As Integer ConstructorsSafe = -1
        Dim As LongInt ProcedureId = ConstructorHeads(TypeId), SeenConstructors
        Do While ProcedureId > 0
            WorkLeft -= 1: SeenConstructors += 1
            If WorkLeft < 0 OrElse Context.UnsafeProcedures(ProcedureId) Then _
                ConstructorsSafe = 0: Exit Do
            ProcedureId = NextConstructors(ProcedureId)
        Loop
        If WorkLeft < 0 Then Exit For
        If ConstructorsSafe = 0 OrElse SeenConstructors <> ConstructorCounts(TypeId) Then Continue For

        Dim As String TypeText = LTrim(Str(TypeId))
        For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", _
                TypeText, "declared-field:" + LTrim(Str(Ordinal))), 4)
            If FieldId < 1 OrElse FieldId > UBound(Context.CandidateFields) OrElse _
               Context.CandidateFields(FieldId) = 0 Then Continue For

            Dim As Integer Accepted = -1, FirstValue = -1
            Dim As String CommonKind, CommonValue
            ProcedureId = ConstructorHeads(TypeId)
            Do While ProcedureId > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Accepted = 0: Exit Do
                Dim As LongInt MatchingStore, Matches, StoreSlot = StoreHeads(ProcedureId)
                Do While StoreSlot > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Do
                    If StoreFields(StoreSlot) = FieldId Then _
                        MatchingStore = StoreSlot: Matches += 1
                    StoreSlot = NextStores(StoreSlot)
                Loop
                If WorkLeft < 0 OrElse Matches <> 1 Then Accepted = 0: Exit Do

                Dim As LongInt WriteBinding, Writes
                Dim As Integer AccessesComplete = -1
                BindingId = BindingHeads(ProcedureId)
                Do While BindingId > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Do
                    If Context.BindingSymbols(BindingId) = FieldId Then
                        If BindingNodes(BindingId) < 1 Then _
                            AccessesComplete = 0: Exit Do
                        Dim As Integer ReceiverState = ObjectInitializationMemberOnReceiver( _
                            BindingNodes(BindingId), ProcedureId, WorkLeft)
                        If ReceiverState = 0 Then WorkLeft = -1: Exit Do
                        If ReceiverState = 1 Then
                            If Context.BindingRoles(BindingId) = _
                               OBJECT_INITIALIZATION_ACCESS_WRITE Then
                                Writes += 1: WriteBinding = BindingId
                            End If
                        End If
                    End If
                    BindingId = NextBindings(BindingId)
                Loop
                If WorkLeft < 0 OrElse AccessesComplete = 0 OrElse _
                   Writes <> 1 OrElse WriteBinding = 0 Then _
                    Accepted = 0: Exit Do
                Dim As LongInt WriteStatement = Schema27Number(Schema27Find("OWN", _
                    "binding", LTrim(Str(WriteBinding))), 3)
                If WriteStatement <> Schema27Number( _
                   Stores(MatchingStore).Input.StatementRow, 1) Then Accepted = 0: Exit Do

                Dim As Integer ExplicitReceiver
                BindingId = BindingHeads(ProcedureId)
                Do While BindingId > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Do
                    If Context.BindingSymbols(BindingId) = _
                       ContractSymbols(ProcedureId).ReceiverVariableId AndAlso _
                       Schema27Number(Schema27Find("OWN", "binding", _
                           LTrim(Str(BindingId))), 3) = WriteStatement AndAlso _
                       Schema27Value(Context.BindingRows(BindingId), 2) = "reference" Then _
                        ExplicitReceiver = -1
                    BindingId = NextBindings(BindingId)
                Loop
                If WorkLeft < 0 OrElse ExplicitReceiver = 0 OrElse _
                   DefaultMemberInitializationAnalyzeFlow(FieldId, ProcedureId, _
                       Context, WorkLeft) = 0 Then Accepted = 0: Exit Do

                If FirstValue Then
                    CommonKind = StoreKinds(MatchingStore)
                    CommonValue = StoreValues(MatchingStore)
                    FirstValue = 0
                ElseIf CommonKind <> StoreKinds(MatchingStore) OrElse _
                       CommonValue <> StoreValues(MatchingStore) Then
                    Accepted = 0: Exit Do
                End If
                ProcedureId = NextConstructors(ProcedureId)
            Loop
            If WorkLeft < 0 Then Exit For
            If Accepted AndAlso PendingCount < DEFAULT_MEMBER_INITIALIZATION_FINDING_LIMIT Then
                If DefaultMemberInitializationFieldSite(FieldId, Pending(PendingCount)) Then _
                    PendingCount += 1
            ElseIf Accepted Then
                WorkLeft = -1: Exit For
            End If
        Next Ordinal
        If WorkLeft < 0 Then Exit For
    Next TypeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization analysis budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As String MessageText = "field is assigned the same compiler-valued constant in every constructor before any observation; consider a default member initializer. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For PendingIndex As LongInt = 0 To PendingCount - 1
        With Pending(PendingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               DEFAULT_MEMBER_INITIALIZATION_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next PendingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: default-member-initialization publication limit exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For PendingIndex As LongInt = 0 To PendingCount - 1
        With Pending(PendingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                DEFAULT_MEMBER_INITIALIZATION_RULE_ID, MessageText, _
                DEFAULT_MEMBER_INITIALIZATION_RULE_CATEGORY
        End With
    Next PendingIndex
End Sub

#EndIf
' end of fb_linter_default_member_initialization.bi
