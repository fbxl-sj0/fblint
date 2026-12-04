' Project: fb-linter reallocation review
' File: fb_linter_realloc_overwrite_inputs.bi
' Purpose: Recognize exact imported realloc calls and retained pointer copies.
' Responsibilities: Native ABI contracts, pointer-value identity and CFG copy closure.
' This file intentionally does NOT infer heap ownership or change allocation behavior.
#Ifndef FB_LINTER_REALLOC_OVERWRITE_INPUTS_BI
#Define FB_LINTER_REALLOC_OVERWRITE_INPUTS_BI
#Include Once "fb_linter_control_flow.bi"

Type ReallocCopyPhase
    RowIndex As LongInt
    FirstBlock As LongInt
    LastBlock As LongInt
End Type

Type ReallocCopyContext
    Blocks(Any) As CompilerControlBlock
    Phases(Any) As ReallocCopyPhase
    CopyHeads(Any) As Long
    NextCopies(Any) As Long
    Escaped(Any) As UByte
    UnknownPhases(Any) As UByte
    BlockCount As LongInt
End Type

' libc identity requires a body-free C declaration with the actual target
' size_t and void-pointer ABI. A FreeBASIC wrapper with the same name is not
' evidence about allocation failure or zero-size semantics.
Private Function ReallocExternalCall(ByVal CallId As LongInt, ByRef FailureText As String) As Integer
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    With ContractNodes(CallId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "direct" Then Return 0
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(.SymbolId)
        If ProcedureId < 1 Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "source" OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               .AliasText <> "realloc" OrElse Len(.BodySourcePath) Then Return 0
            If .ProcedurePrototypeRowId = 0 Then FailureText = "realloc prototype receipt is unavailable": Return 0
            If _
               .ProcedureKind <> "function" OrElse .CallingConvention <> "cdecl" OrElse .ReturnByRef OrElse _
               .ExplicitCount <> 2 OrElse (.DataTypeId And &H1FF) <> &H20 OrElse .SubTypeId <> 0 Then Return 0
        End With
        Dim As String IdentityText = LTrim(Str(ProcedureId))
        Dim As LongInt LinkageRow = Schema27Find("K", "symbol", IdentityText, "procedure-linkage")
        If LinkageRow = 0 Then FailureText = "realloc linkage receipt is unavailable": Return 0
        If Schema27Value(LinkageRow, 4) <> "c" Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("S", IdentityText)).ModuleOrdinal
        Dim As LongInt PointerBytes = Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6)
        If PointerBytes <> 4 AndAlso PointerBytes <> 8 Then Return 0
        Dim As LongInt ReturnRow = Schema27Find("NT", "symbol", IdentityText, "value")
        If ReturnRow = 0 Then FailureText = "realloc return type receipt is unavailable": Return 0
        If Schema27Value(ReturnRow, 4) <> "any" OrElse Schema27Number(ReturnRow, 6) <> 1 OrElse _
           Schema27Number(ReturnRow, 9) <> PointerBytes Then Return 0
        For Ordinal As Integer = 0 To 1
            Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
            If ParameterIndex < 0 Then FailureText = "realloc formal receipt is unavailable": Return 0
            With ContractParameters(ParameterIndex)
                If .ModeText <> "byval" OrElse .OptionalFlag Then Return 0
                Dim As LongInt SymbolId = .SymbolId
                Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
                If TypeRow = 0 Then FailureText = "realloc formal type receipt is unavailable": Return 0
                If Schema27Number(TypeRow, 9) <> PointerBytes Then Return 0
                With ContractSymbols(SymbolId)
                    If .SubTypeId <> 0 OrElse .ElementBytes <> PointerBytes Then Return 0
                    If Ordinal = 0 Then
                        If (.DataTypeId And &H1FF) <> &H20 Then Return 0
                    Else
                        If (.DataTypeId And &H1E0) <> 0 Then Return 0
                        Dim As String Primitive = Schema27PrimitiveName(.DataTypeId, ModuleOrdinal)
                        If Schema20Choice(Primitive, "|ubyte|ushort|uinteger|ulong|ulongint|") = 0 Then Return 0
                    End If
                End With
            End With
        Next Ordinal
    End With
    Return -1
End Function

Private Function ReallocCopyVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If (.DataTypeId And &H1E0) = 0 Then Return 0
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                NodeId = .LeftId
            Else
                If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
                Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
                If SymbolId < 1 OrElse (ContractSymbols(SymbolId).Attributes And CONTRACT_SYMBOL_ATTRIB_REF) Then Return 0
                Return SymbolId
            End If
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ReallocCopyPhaseSlot(ByVal PhaseRow As LongInt, ByRef Context As ReallocCopyContext) As LongInt
    Dim As LongInt FirstSlot = 1, LastSlot = UBound(Context.Phases)
    Do While FirstSlot <= LastSlot
        Dim As LongInt Middle = FirstSlot + (LastSlot - FirstSlot) \ 2
        If Context.Phases(Middle).RowIndex = PhaseRow Then Return Middle
        If Context.Phases(Middle).RowIndex < PhaseRow Then FirstSlot = Middle + 1 Else LastSlot = Middle - 1
    Loop
    Return 0
End Function

Private Function ReallocCopyInit(ByRef Context As ReallocCopyContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, FlowWork, FailureText) = 0 Then Return 0
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    ReDim Context.Escaped(0 To UBound(ContractSymbols))
    ReDim Context.CopyHeads(0 To UBound(ContractSymbols))
    ReDim Context.NextCopies(0 To UBound(ContractNodes))
    ReDim Context.UnknownPhases(0 To Schema27RowCount)
    ReDim Context.Phases(0 To Schema27Count("PH"))
    Dim As LongInt PhaseRow = Schema27First("PH"), PhaseOrdinal
    Do While PhaseRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        PhaseOrdinal += 1: Context.Phases(PhaseOrdinal).RowIndex = PhaseRow
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Context.Blocks(Slot)
            If .HasOpaqueFlow OrElse .HasEmbeddedAssembly Then Context.UnknownPhases(.PhaseRow) = 1
            Dim As LongInt PhaseSlot = ReallocCopyPhaseSlot(.PhaseRow, Context)
            If PhaseSlot = 0 Then FailureText = "reallocation copy phase is unavailable": Return 0
            If Context.Phases(PhaseSlot).FirstBlock = 0 Then Context.Phases(PhaseSlot).FirstBlock = Slot
            Context.Phases(PhaseSlot).LastBlock = Slot
        End With
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                Dim As LongInt SourceId = ReallocCopyVariable(.RightId, WorkLeft)
                Dim As LongInt Destination = ReallocCopyVariable(.LeftId, WorkLeft)
                If SourceId > 0 AndAlso Destination > 0 AndAlso SourceId <> Destination Then
                    Context.NextCopies(NodeId) = Context.CopyHeads(SourceId)
                    Context.CopyHeads(SourceId) = CLng(NodeId)
                End If
            End If
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse .ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET Then
                Dim As LongInt SymbolId = ReallocCopyVariable(.LeftId, WorkLeft)
                If SymbolId > 0 Then
                    Dim As LongInt ChildId = NodeId, ParentId = .ParentId
                    Do While ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                        ChildId = ParentId: ParentId = ContractNodes(ParentId).ParentId
                    Loop
                    ' Default scalar initialization exposes its destination to
                    ' the compiler's native memory operation, not to user code.
                    If ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
                       ContractNodes(ParentId).LeftId = ChildId Then Continue For
                    Context.Escaped(SymbolId) = 1
                End If
            End If
        End With
    Next NodeId
    Return -1
End Function

' One pair has two possible states: unequal/unknown (1), or equal (2).
' Joins union the alternatives. Only exactly 2 at the selected call proves
' that this backup retains the old pointer on every represented incoming path.
Private Function ReallocCopyTransfer(ByVal NodeId As LongInt, ByVal TargetId As LongInt, _
    ByVal BackupId As LongInt, ByVal CallId As LongInt, ByVal State As UByte, ByRef Observed As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 1
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return State
    With ContractNodes(NodeId)
        State = ReallocCopyTransfer(.LeftId, TargetId, BackupId, CallId, State, Observed, WorkLeft, Depth + 1)
        State = ReallocCopyTransfer(.RightId, TargetId, BackupId, CallId, State, Observed, WorkLeft, Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            If NodeId = CallId Then
                Observed Or= State
            Else
                ' Calls can invalidate a nonlocal target through other aliases.
                ' Local slots with no exposed address survive unrelated calls.
                If ContractSymbols(TargetId).StorageText <> "local" Then State = 1
                Dim As LongInt ArgumentId = .RightId
                Do While ArgumentId > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 1
                    Dim As LongInt SymbolId = ReallocCopyVariable(ContractNodes(ArgumentId).LeftId, WorkLeft)
                    If SymbolId = TargetId OrElse SymbolId = BackupId Then State = 1
                    ArgumentId = ContractNodes(ArgumentId).RightId
                Loop
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt AddressId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If AddressId > 0 AndAlso (ContractNodes(AddressId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
               ContractNodes(AddressId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET) Then
                Dim As LongInt Destination = ReallocCopyVariable(ContractNodes(AddressId).LeftId, WorkLeft)
                If Destination = TargetId OrElse Destination = BackupId Then State = 1
            End If
        ElseIf .ClassId = 34 Then
            ' AST_NODECLASS_SCOPEEND ends the backup declaration's lifetime.
            ' Its old stack bytes do not make the pointer available afterward.
            If .SymbolId = ContractSymbols(BackupId).OwnerId Then State = 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt Destination = ReallocCopyVariable(.LeftId, WorkLeft)
            If Destination = TargetId OrElse Destination = BackupId Then
                Dim As LongInt SourceId = ReallocCopyVariable(.RightId, WorkLeft)
                If SourceId <> Destination Then
                    If SourceId = IIf(Destination = TargetId, BackupId, TargetId) Then State = 2 Else State = 1
                End If
            End If
        End If
    End With
    Return State
End Function

Private Function ReallocCopyPair(ByVal TargetId As LongInt, ByVal BackupId As LongInt, ByVal CallId As LongInt, _
    ByVal PhaseRow As LongInt, ByRef Context As ReallocCopyContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))
    If EntryRow = 0 OrElse Context.UnknownPhases(PhaseRow) Then Return 0
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 Then Return 0
    Dim As LongInt PhaseSlot = ReallocCopyPhaseSlot(PhaseRow, Context)
    If PhaseSlot = 0 Then Return 0
    Dim As UByte Incoming(), Observed
    ReDim Incoming(0 To Context.BlockCount)
    Incoming(EntrySlot) = 1
    Dim As Integer Changed = -1
    Do While Changed AndAlso WorkLeft >= 0
        Changed = 0
        For Slot As LongInt = Context.Phases(PhaseSlot).FirstBlock To Context.Phases(PhaseSlot).LastBlock
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Context.Blocks(Slot).PhaseRow <> PhaseRow OrElse Incoming(Slot) = 0 Then Continue For
            Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte State = ReallocCopyTransfer(RootId, TargetId, BackupId, CallId, Incoming(Slot), Observed, WorkLeft)
            Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
            Do While EdgeRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As String KindText = Schema27Value(EdgeRow, 4)
                If Schema20Choice(KindText, "|label|conditional-label|fallthrough|case-label|default-label|") Then
                    Dim As LongInt Destination = Schema27Rows(EdgeRow).WorkValue
                    If Destination > 0 AndAlso Destination <= Context.BlockCount Then
                        Dim As UByte Joined = Incoming(Destination) Or State
                        If Joined <> Incoming(Destination) Then Incoming(Destination) = Joined: Changed = -1
                    End If
                ElseIf KindText <> "procedure-exit" Then
                    Return 0
                End If
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        Next Slot
    Loop
    Return Observed = 2 AndAlso WorkLeft >= 0
End Function

Private Function ReallocCopyRetained(ByVal TargetNode As LongInt, ByVal CallId As LongInt, _
    ByVal PhaseRow As LongInt, ByRef Context As ReallocCopyContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt TargetId = ReallocCopyVariable(TargetNode, WorkLeft)
    If TargetId < 1 OrElse Context.Escaped(TargetId) Then Return 0
    Dim As UByte Tried()
    ReDim Tried(0 To UBound(ContractSymbols))
    Dim As LongInt NodeId = Context.CopyHeads(TargetId)
    Do While NodeId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt CopyNode = NodeId
        NodeId = Context.NextCopies(NodeId)
        With ContractNodes(CopyNode)
            If MemorySemanticPhase(CopyNode) <> PhaseRow Then Continue Do
            Dim As LongInt BackupId = ReallocCopyVariable(.LeftId, WorkLeft)
            If BackupId < 1 OrElse BackupId = TargetId OrElse Tried(BackupId) Then Continue Do
            Tried(BackupId) = 1
            If Context.Escaped(BackupId) OrElse ContractSymbols(BackupId).StorageText <> "local" OrElse _
               ContractSymbols(BackupId).OriginText <> "source" Then Continue Do
            If ReallocCopyPair(TargetId, BackupId, CallId, PhaseRow, Context, WorkLeft) Then Return -1
        End With
    Loop
    Return 0
End Function
#EndIf
' end of fb_linter_realloc_overwrite_inputs.bi
