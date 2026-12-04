' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_native_actions.bi
' Purpose: Expose checked native evaluation actions and exact value-view stores.
' Responsibilities: Owned AST links, guarded order, storage and effect barriers.
' This file intentionally does NOT infer alias targets, purity or source absence.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NATIVE_ACTIONS_BI
#Define FB_LINTER_SEMANTIC_NATIVE_ACTIONS_BI
#Include Once "fb_linter_semantic_flow_graph.bi"

' This is an execution-receipt index, not a second BASIC parser. EV ordinals
' come from the compiler's AST load contracts. True/false arms are alternative
' paths; equal ordinals are a group without an established internal order.
' Neither kind may be flattened into a list of unconditional evaluations.
' Snapshots are read-only and synchronous, owned by one accepted model epoch.
' Keep the per-node projection bounded independently of total model rows.
Const SEMANTIC_NATIVE_NODE_LIMIT As LongInt = 1048576
Const SEMANTIC_NATIVE_ACTION_LIMIT As LongInt = 524288
Const SEMANTIC_NATIVE_CALL_BARRIER As Integer = 1
Const SEMANTIC_NATIVE_MEMORY_BARRIER As Integer = 2
Const SEMANTIC_NATIVE_ASSEMBLY_BARRIER As Integer = 4
Const SEMANTIC_NATIVE_CONTROL_BARRIER As Integer = 8
Const SEMANTIC_NATIVE_OTHER_BARRIER As Integer = 16

Type SemanticNativeNode
    RowIndex As LongInt
    Identity As LongInt
    PhaseRow As LongInt
    ParentSlot As LongInt
    LeftSlot As LongInt
    RightSlot As LongInt
    FirstAuxiliary As LongInt
    NextAuxiliary As LongInt
    FirstAction As LongInt
    LastAction As LongInt
    ActionCount As LongInt
    HasOrderTies As Integer
    KindText As String
End Type

Type SemanticNativeAction
    ParentSlot As LongInt
    ChildSlot As LongInt
    Ordinal As LongInt
    NextAction As LongInt
    GuardText As String
End Type

Type SemanticNativeActionIndex
    Epoch As ULongInt
    Ready As Integer
    ModelRows As LongInt
    NodeCount As LongInt
    ActionCount As LongInt
    RowToNode(Any) As LongInt
    Nodes(Any) As SemanticNativeNode
    Actions(Any) As SemanticNativeAction
End Type

Type SemanticNativeStorage
    Known As Integer
    SymbolIdentity As LongInt
    NodeIdentity As LongInt
    StorageBytes As LongInt
    Dtype As LongInt
    SubtypeIdentity As LongInt
    StorageKind As String
    OriginKind As String
End Type

Type SemanticNativeStore
    Storage As SemanticNativeStorage
    WholeView As Integer
    Initialization As Integer
    IsMemoryFill As Integer
    FillByte As Integer
End Type

' -------------------------------------------------------------------------
' Snapshot ownership and native evaluation closure
' -------------------------------------------------------------------------

Sub SemanticNativeActionsReset(ByRef Snapshot As SemanticNativeActionIndex)
    Snapshot.Ready = 0: Snapshot.Epoch = 0: Snapshot.ModelRows = 0
    Snapshot.NodeCount = 0: Snapshot.ActionCount = 0
    Erase Snapshot.RowToNode: Erase Snapshot.Nodes: Erase Snapshot.Actions
End Sub

Function SemanticNativeActionsLive(ByRef Snapshot As SemanticNativeActionIndex) As Integer
    Return (Schema27FactsComplete <> 0 AndAlso Schema27Epoch <> 0 AndAlso Snapshot.Ready <> 0 AndAlso _
        Snapshot.Epoch = Schema27Epoch AndAlso Snapshot.ModelRows = Schema27RowCount AndAlso _
        Snapshot.NodeCount >= 0 AndAlso Snapshot.NodeCount <= SEMANTIC_NATIVE_NODE_LIMIT AndAlso _
        Snapshot.ActionCount >= 0 AndAlso Snapshot.ActionCount <= SEMANTIC_NATIVE_ACTION_LIMIT AndAlso _
        LBound(Snapshot.RowToNode) = 0 AndAlso UBound(Snapshot.RowToNode) = Snapshot.ModelRows AndAlso _
        LBound(Snapshot.Nodes) = 0 AndAlso UBound(Snapshot.Nodes) = Snapshot.NodeCount AndAlso _
        LBound(Snapshot.Actions) = 0 AndAlso UBound(Snapshot.Actions) = Snapshot.ActionCount)
End Function

Function SemanticNativeNodeSlot(ByRef Snapshot As SemanticNativeActionIndex, ByVal Identity As LongInt) As LongInt
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse Identity < 1 Then Return 0
    Return Snapshot.RowToNode(Schema27Find("N", LTrim(Str(Identity))))
End Function

Private Function SemanticNativeExpectedAction(ByRef Snapshot As SemanticNativeActionIndex, _
    ByVal ParentSlot As LongInt, ByVal ChildSlot As LongInt, ByVal Ordinal As LongInt, _
    ByVal GuardText As String, ByRef ExpectedCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    If ChildSlot = 0 Then Return -1
    If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
    Dim As String ParentId = LTrim(Str(Snapshot.Nodes(ParentSlot).Identity))
    Dim As String ChildId = LTrim(Str(Snapshot.Nodes(ChildSlot).Identity))
    Dim As LongInt RowIndex = Schema27Find("EV", ParentId, ChildId)
    If RowIndex = 0 OrElse Snapshot.Nodes(ChildSlot).Identity <= Snapshot.Nodes(ParentSlot).Identity OrElse _
       Schema27Number(RowIndex, 3) <> Ordinal OrElse Schema27Value(RowIndex, 4) <> GuardText Then Return 0
    ExpectedCount += 1
    Return -1
End Function

Private Function SemanticNativeValidateActions(ByRef Snapshot As SemanticNativeActionIndex, _
    ByVal Slot As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ExpectedCount, Ordinal, ChildSlot, AuxiliarySlot
    With Snapshot.Nodes(Slot)
        ' Static/default initializer trees have storage metadata but were not
        ' loaded in this phase. Missing EV there is not proof of execution.
        If .PhaseRow = 0 Then Return (.ActionCount = 0)
        Select Case .KindText
        Case "assignment"
            If .LeftSlot = 0 OrElse .RightSlot = 0 Then Return 0
            If SemanticNativeExpectedAction(Snapshot, Slot, .RightSlot, 0, "always", ExpectedCount, WorkLeft) = 0 OrElse _
               SemanticNativeExpectedAction(Snapshot, Slot, .LeftSlot, 1, "always", ExpectedCount, WorkLeft) = 0 Then Return 0
        Case "argument"
            If SemanticNativeExpectedAction(Snapshot, Slot, .LeftSlot, 0, "always", ExpectedCount, WorkLeft) = 0 Then Return 0
        Case "call"
            ChildSlot = .RightSlot
            Do While ChildSlot > 0
                If Snapshot.Nodes(ChildSlot).KindText <> "argument" OrElse _
                   SemanticNativeExpectedAction(Snapshot, Slot, ChildSlot, Ordinal, "argument", ExpectedCount, WorkLeft) = 0 Then Return 0
                ChildSlot = Snapshot.Nodes(ChildSlot).RightSlot
                Ordinal += 1
            Loop
            If SemanticNativeExpectedAction(Snapshot, Slot, .LeftSlot, Ordinal + 1, "call-target", ExpectedCount, WorkLeft) = 0 Then Return 0
            AuxiliarySlot = .FirstAuxiliary
            Do While AuxiliarySlot > 0
                Dim As String EdgeText = Schema27Value(Snapshot.Nodes(AuxiliarySlot).RowIndex, 3), GuardText
                Dim As LongInt StageOrdinal
                Select Case EdgeText
                Case "profile-begin": GuardText = EdgeText: StageOrdinal = Ordinal
                Case "profile-end": GuardText = EdgeText: StageOrdinal = Ordinal + 2
                Case "copyback": GuardText = EdgeText: StageOrdinal = Ordinal + 3
                Case Else: Return 0
                End Select
                If SemanticNativeExpectedAction(Snapshot, Slot, AuxiliarySlot, StageOrdinal, GuardText, ExpectedCount, WorkLeft) = 0 Then Return 0
                AuxiliarySlot = Snapshot.Nodes(AuxiliarySlot).NextAuxiliary
            Loop
        Case "conditional"
            ' IIF's two LINK wrappers group the condition and arms. Loading
            ' those wrappers unconditionally would execute both alternatives.
            Dim As LongInt Choices = .RightSlot, Arms
            If Choices > 0 Then Arms = Snapshot.Nodes(Choices).RightSlot
            If Choices = 0 OrElse Arms = 0 OrElse Snapshot.Nodes(Choices).KindText <> "sequence" OrElse _
               Snapshot.Nodes(Arms).KindText <> "sequence" Then Return 0
            If .LeftSlot = 0 OrElse Snapshot.Nodes(Choices).LeftSlot = 0 OrElse _
               Snapshot.Nodes(Arms).LeftSlot = 0 OrElse Snapshot.Nodes(Arms).RightSlot = 0 Then Return 0
            If SemanticNativeExpectedAction(Snapshot, Slot, Snapshot.Nodes(Choices).LeftSlot, 0, "condition", ExpectedCount, WorkLeft) = 0 OrElse _
               SemanticNativeExpectedAction(Snapshot, Slot, Snapshot.Nodes(Arms).LeftSlot, 1, "true", ExpectedCount, WorkLeft) = 0 OrElse _
               SemanticNativeExpectedAction(Snapshot, Slot, Snapshot.Nodes(Arms).RightSlot, 1, "false", ExpectedCount, WorkLeft) = 0 OrElse _
               SemanticNativeExpectedAction(Snapshot, Slot, .LeftSlot, 2, "result", ExpectedCount, WorkLeft) = 0 Then Return 0
        Case Else
            If SemanticNativeExpectedAction(Snapshot, Slot, .LeftSlot, 0, "always", ExpectedCount, WorkLeft) = 0 OrElse _
               SemanticNativeExpectedAction(Snapshot, Slot, .RightSlot, 1, "always", ExpectedCount, WorkLeft) = 0 Then Return 0
        End Select
        Return (.ActionCount = ExpectedCount)
    End With
End Function

Function SemanticNativeActionsBuild(ByRef Snapshot As SemanticNativeActionIndex, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    SemanticNativeActionsReset Snapshot
    FailureText = "native actions require a live bounded model and complete evaluation receipts"
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse WorkLeft < 1 OrElse _
       Schema27RowCount > SEMANTIC_FLOW_ROW_LIMIT OrElse Schema27Count("N") > SEMANTIC_NATIVE_NODE_LIMIT OrElse _
       Schema27Count("EV") > SEMANTIC_NATIVE_ACTION_LIMIT Then Return 0
    Snapshot.ModelRows = Schema27RowCount: Snapshot.Epoch = Schema27Epoch
    Snapshot.NodeCount = Schema27Count("N"): Snapshot.ActionCount = Schema27Count("EV")
    ReDim Snapshot.RowToNode(0 To Snapshot.ModelRows)
    ReDim Snapshot.Nodes(0 To Snapshot.NodeCount)
    ReDim Snapshot.Actions(0 To Snapshot.ActionCount)
    Dim As LongInt RowIndex = Schema27First("N"), Slot
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeActionsFailed
        Slot += 1: Snapshot.RowToNode(RowIndex) = Slot
        With Snapshot.Nodes(Slot)
            .RowIndex = RowIndex: .Identity = Schema27Number(RowIndex, 1)
            .KindText = Schema27Property(Schema27Value(RowIndex, 1), "kind")
            .PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", Schema27Value(RowIndex, 1)), 2))
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To Snapshot.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeActionsFailed
        With Snapshot.Nodes(Slot)
            Dim As String EdgeText = Schema27Value(.RowIndex, 3)
            If EdgeText = "root" Then Continue For
            .ParentSlot = Snapshot.RowToNode(Schema27Find("N", Schema27Value(.RowIndex, 2)))
            If .ParentSlot = 0 Then GoTo NativeActionsFailed
            Select Case EdgeText
            Case "left"
                If Snapshot.Nodes(.ParentSlot).LeftSlot Then GoTo NativeActionsFailed
                Snapshot.Nodes(.ParentSlot).LeftSlot = Slot
            Case "right"
                If Snapshot.Nodes(.ParentSlot).RightSlot Then GoTo NativeActionsFailed
                Snapshot.Nodes(.ParentSlot).RightSlot = Slot
            Case "profile-begin", "profile-end", "copyback"
                .NextAuxiliary = Snapshot.Nodes(.ParentSlot).FirstAuxiliary
                Snapshot.Nodes(.ParentSlot).FirstAuxiliary = Slot
            Case Else: GoTo NativeActionsFailed
            End Select
        End With
    Next Slot
    RowIndex = Schema27First("EV"): Slot = 0
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeActionsFailed
        Slot += 1
        With Snapshot.Actions(Slot)
            .ParentSlot = Snapshot.RowToNode(Schema27Find("N", Schema27Value(RowIndex, 1)))
            .ChildSlot = Snapshot.RowToNode(Schema27Find("N", Schema27Value(RowIndex, 2)))
            .Ordinal = Schema27Number(RowIndex, 3): .GuardText = Schema27Value(RowIndex, 4)
            If .ParentSlot = 0 OrElse .ChildSlot = 0 Then GoTo NativeActionsFailed
            ' Producer ordinals normally arrive in order. Append in constant
            ' time, including large argument lists; only late auxiliary stages
            ' need bounded insertion. Equal ordinals remain an unordered group.
            Dim As LongInt Current = Snapshot.Nodes(.ParentSlot).FirstAction, Previous
            Dim As LongInt TailSlot = Snapshot.Nodes(.ParentSlot).LastAction
            If TailSlot > 0 AndAlso Snapshot.Actions(TailSlot).Ordinal <= .Ordinal Then
                If Snapshot.Actions(TailSlot).Ordinal = .Ordinal Then Snapshot.Nodes(.ParentSlot).HasOrderTies = -1
                Previous = TailSlot: Current = 0
            Else
                Do While Current > 0
                    If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeActionsFailed
                    If Snapshot.Actions(Current).Ordinal > .Ordinal Then Exit Do
                    If Snapshot.Actions(Current).Ordinal = .Ordinal Then Snapshot.Nodes(.ParentSlot).HasOrderTies = -1
                    Previous = Current: Current = Snapshot.Actions(Current).NextAction
                Loop
            End If
            .NextAction = Current
            If Previous = 0 Then Snapshot.Nodes(.ParentSlot).FirstAction = Slot Else Snapshot.Actions(Previous).NextAction = Slot
            If Current = 0 Then Snapshot.Nodes(.ParentSlot).LastAction = Slot
            Snapshot.Nodes(.ParentSlot).ActionCount += 1
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To Snapshot.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse SemanticNativeValidateActions(Snapshot, Slot, WorkLeft) = 0 Then GoTo NativeActionsFailed
    Next Slot
    Snapshot.Ready = -1: FailureText = ""
    Return -1
NativeActionsFailed:
    If WorkLeft < 0 Then FailureText = "native action work budget exceeded"
    SemanticNativeActionsReset Snapshot
    Return 0
End Function

' -------------------------------------------------------------------------
' Spatial storage receipts and conservative effect boundaries
' -------------------------------------------------------------------------

Function SemanticNativeStorageAt(ByRef Snapshot As SemanticNativeActionIndex, ByVal Slot As LongInt, _
    ByRef Storage As SemanticNativeStorage) As Integer
    Dim As SemanticNativeStorage EmptyStorage
    Storage = EmptyStorage
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return 0
    If Snapshot.Nodes(Slot).KindText <> "variable" Then Return -1
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As String NodeId = LTrim(Str(Snapshot.Nodes(Slot).Identity)), SymbolId = Schema27Value(RowIndex, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolId), TypeRow = Schema27Find("NT", "node", NodeId, "value")
    ' This identifies an exact offset-zero primitive value view. A symbol's
    ' length can be its array ELEMENT size, not its whole-object size. It does
    ' not classify that symbol as scalar or unescaped. Clients must establish
    ' those separate propositions before using symbol-wide initialization.
    ' Field views and implicit ByRef pointer storage can have a different type.
    If SymbolRow = 0 OrElse TypeRow = 0 Then Return 0
    If Schema27Value(SymbolRow, 3) <> "variable" OrElse _
       Schema27Number(SymbolRow, 6) <> Schema27Number(RowIndex, 8) OrElse _
       Schema27Number(SymbolRow, 7) <> Schema27Number(TypeRow, 5) OrElse _
       Schema27Property(NodeId, "byte-offset") <> "0" OrElse _
       Schema20Choice(Schema27Value(SymbolRow, 4), "|numeric|pointer|") = 0 Then Return -1
    Dim As LongInt ByteCount = Schema27Number(TypeRow, 9)
    If ByteCount < 1 OrElse ByteCount <> Schema27Number(SymbolRow, 13) Then Return -1
    Storage.Known = -1: Storage.SymbolIdentity = Schema27Number(SymbolRow, 1)
    Storage.NodeIdentity = Snapshot.Nodes(Slot).Identity: Storage.StorageBytes = ByteCount
    Storage.Dtype = Schema27Number(RowIndex, 8): Storage.SubtypeIdentity = Schema27Number(TypeRow, 5)
    Storage.StorageKind = Schema27Value(SymbolRow, 17): Storage.OriginKind = Schema27Value(SymbolRow, 18)
    Return -1
End Function

Function SemanticNativeStoreAt(ByRef Snapshot As SemanticNativeActionIndex, ByVal Slot As LongInt, _
    ByRef Store As SemanticNativeStore) As Integer
    Dim As SemanticNativeStore EmptyStore
    Store = EmptyStore
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return 0
    Dim As LongInt TargetSlot = Snapshot.Nodes(Slot).LeftSlot, CountValue
    Dim As String NodeId = LTrim(Str(Snapshot.Nodes(Slot).Identity))
    Select Case Snapshot.Nodes(Slot).KindText
    Case "assignment"
        Store.Initialization = (Schema27Property(NodeId, "initialization") = "1")
    Case "memory"
        If Schema27Property(NodeId, "memory-operation") <> "fill" OrElse TargetSlot = 0 OrElse _
           Snapshot.Nodes(TargetSlot).KindText <> "address-of" Then Return -1
        TargetSlot = Snapshot.Nodes(TargetSlot).LeftSlot
        Dim As LongInt CountSlot = Snapshot.Nodes(Slot).RightSlot
        If CountSlot = 0 OrElse Snapshot.Nodes(CountSlot).KindText <> "constant" Then Return -1
        Dim As LongInt ValueRow = Schema27Find("C", "node", LTrim(Str(Snapshot.Nodes(CountSlot).Identity)))
        Dim As String ValueKind = Schema27Value(ValueRow, 3), ValueText = Schema27Value(ValueRow, 4)
        If Schema20Choice(ValueKind, "|signed|unsigned|") = 0 OrElse _
           FblintParseSemanticSignedInteger(ValueText, CountValue) = 0 OrElse CountValue < 1 Then Return -1
        Dim As String FillText = Schema27Property(NodeId, "fill-byte")
        Dim As LongInt FillValue
        If FblintParseSemanticSignedInteger(FillText, FillValue) = 0 OrElse FillValue < 0 OrElse FillValue > 255 Then Return 0
        Store.IsMemoryFill = -1: Store.FillByte = CInt(FillValue)
    Case Else: Return -1
    End Select
    If TargetSlot = 0 OrElse SemanticNativeStorageAt(Snapshot, TargetSlot, Store.Storage) = 0 Then Return 0
    If Store.Storage.Known = 0 Then Return -1
    If Store.IsMemoryFill AndAlso CountValue <> Store.Storage.StorageBytes Then Return -1
    Store.WholeView = -1
    Return -1
End Function

Function SemanticNativeEffectBarrier(ByRef Snapshot As SemanticNativeActionIndex, ByVal Slot As LongInt) As Integer
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return SEMANTIC_NATIVE_OTHER_BARRIER
    Select Case Snapshot.Nodes(Slot).KindText
    Case "call": Return SEMANTIC_NATIVE_CALL_BARRIER
    Case "assembly": Return SEMANTIC_NATIVE_ASSEMBLY_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER Or SEMANTIC_NATIVE_CONTROL_BARRIER
    Case "conditional", "branch", "jump-table", "loop": Return SEMANTIC_NATIVE_CONTROL_BARRIER
    Case "field", "index", "dereference", "unicode-index": Return SEMANTIC_NATIVE_MEMORY_BARRIER
    Case "memory", "assignment"
        Dim As SemanticNativeStore Store
        If SemanticNativeStoreAt(Snapshot, Slot, Store) = 0 OrElse Store.WholeView = 0 Then Return SEMANTIC_NATIVE_MEMORY_BARRIER
    Case "runtime-macro", "construction", "stack", "initializer", "initializer-assignment", _
         "initializer-construction", "initializer-construction-list", "scope-exit", "literal-text"
        Return SEMANTIC_NATIVE_OTHER_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER
    End Select
    ' Zero describes only this node's own action. It says nothing about its
    ' descendants, escaped storage, a callee, or the enclosing source program.
    Return 0
End Function

#EndIf
' end of fb_linter_semantic_native_actions.bi
