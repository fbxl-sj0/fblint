' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_native_access.bi
' Purpose: Project native value dependencies, locations and effects in a phase.
' Responsibilities: Guard scopes, storage views, call stages and bounded walks.
' This file intentionally does NOT prove physical read timing, aliases or initialization.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NATIVE_ACCESS_BI
#Define FB_LINTER_SEMANTIC_NATIVE_ACCESS_BI
#Include Once "fb_linter_semantic_native_actions.bi"

Const SEMANTIC_ACCESS_EVENT_LIMIT As LongInt = 524288
Const SEMANTIC_ACCESS_SCOPE_LIMIT As LongInt = 524288
Const SEMANTIC_ACCESS_VALUE As Integer = 1
Const SEMANTIC_ACCESS_LOCATION As Integer = 2
Const SEMANTIC_ACCESS_UNKNOWN As Integer = 3
Const SEMANTIC_ACCESS_VALUE_USE As Integer = 1
Const SEMANTIC_ACCESS_LOCATE As Integer = 2
Const SEMANTIC_ACCESS_WRITE As Integer = 3
Const SEMANTIC_ACCESS_ADDRESS As Integer = 4
Const SEMANTIC_ACCESS_EXPOSE As Integer = 5
Const SEMANTIC_ACCESS_EFFECT As Integer = 6
Const SEMANTIC_ACCESS_DECLARE As Integer = 7
Const SEMANTIC_ACCESS_LIFETIME As Integer = 8
Const SEMANTIC_ACCESS_TOUCH As Integer = 9
Const SEMANTIC_ACCESS_COPYBACK As Integer = 10

Type SemanticAccessRegion
    Known As Integer
    SymbolIdentity As LongInt
    NodeIdentity As LongInt
    ByteOffset As LongInt
    StorageBytes As LongInt
    Dtype As LongInt
    SubtypeIdentity As LongInt
    StorageKind As String
    OriginKind As String
End Type

Type SemanticAccessScope
    ParentScope As LongInt
    ParentIdentity As LongInt
    ChildIdentity As LongInt
    Ordinal As LongInt
    GuardText As String
    Alternative As Integer
    OrderTied As Integer
End Type

Type SemanticAccessEvent
    NodeIdentity As LongInt
    NativeSymbolIdentity As LongInt
    RelatedSymbolIdentity As LongInt
    RootIdentity As LongInt
    BlockIdentity As LongInt
    ScopeSlot As LongInt
    Kind As Integer
    Effects As Integer
    WholeView As Integer
    Initialization As Integer
    ReadTimingKnown As Integer
    Region As SemanticAccessRegion
End Type

Type SemanticAccessRoot
    NodeIdentity As LongInt
    BlockIdentity As LongInt
    FirstEvent As LongInt
    EventCount As LongInt
End Type

Type SemanticNativeAccess
    Epoch As ULongInt
    Ready As Integer
    ModelRows As LongInt
    NativeNodeCount As LongInt
    PhaseIdentity As LongInt
    Emitted As Integer
    RootCount As LongInt
    EventCount As LongInt
    ScopeCount As LongInt
    Roots(Any) As SemanticAccessRoot
    Events(Any) As SemanticAccessEvent
    Scopes(Any) As SemanticAccessScope
End Type

Type SemanticAccessFrame
    NodeSlot As LongInt
    NextAction As LongInt
    ScopeSlot As LongInt
    Mode As Integer
    Entered As Integer
    OwnCallDone As Integer
    OwnDeclarationDone As Integer
End Type

' -------------------------------------------------------------------------
' Ownership and exact primitive regions
' -------------------------------------------------------------------------

Sub SemanticNativeAccessReset(ByRef Projection As SemanticNativeAccess)
    Projection.Ready = 0: Projection.Epoch = 0: Projection.ModelRows = 0
    Projection.NativeNodeCount = 0: Projection.PhaseIdentity = 0: Projection.Emitted = 0
    Projection.RootCount = 0: Projection.EventCount = 0: Projection.ScopeCount = 0
    Erase Projection.Roots: Erase Projection.Events: Erase Projection.Scopes
End Sub

Function SemanticNativeAccessLive(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess) As Integer
    Return (SemanticNativeActionsLive(Snapshot) <> 0 AndAlso Projection.Ready <> 0 AndAlso _
        Projection.Epoch = Snapshot.Epoch AndAlso Projection.ModelRows = Snapshot.ModelRows AndAlso _
        Projection.NativeNodeCount = Snapshot.NodeCount AndAlso Projection.PhaseIdentity > 0 AndAlso _
        Projection.RootCount >= 0 AndAlso Projection.RootCount <= SEMANTIC_FLOW_BLOCK_LIMIT AndAlso _
        Projection.EventCount >= 0 AndAlso Projection.EventCount <= SEMANTIC_ACCESS_EVENT_LIMIT AndAlso _
        Projection.ScopeCount >= 0 AndAlso Projection.ScopeCount <= SEMANTIC_ACCESS_SCOPE_LIMIT AndAlso _
        LBound(Projection.Roots) = 0 AndAlso UBound(Projection.Roots) = Projection.RootCount AndAlso _
        LBound(Projection.Events) = 0 AndAlso UBound(Projection.Events) >= Projection.EventCount AndAlso _
        LBound(Projection.Scopes) = 0 AndAlso UBound(Projection.Scopes) >= Projection.ScopeCount)
End Function

Function SemanticNativeAccessRegionAt(ByRef Snapshot As SemanticNativeActionIndex, _
    ByVal Slot As LongInt, ByRef Region As SemanticAccessRegion) As Integer
    Dim As SemanticAccessRegion EmptyRegion
    Region = EmptyRegion
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return 0
    Region.NodeIdentity = Snapshot.Nodes(Slot).Identity
    If Snapshot.Nodes(Slot).KindText <> "variable" Then Return -1
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex, OffsetValue
    Dim As String NodeId = LTrim(Str(Region.NodeIdentity)), SymbolId = Schema27Value(RowIndex, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolId), TypeRow = Schema27Find("NT", "node", NodeId, "value")
    If SymbolRow = 0 OrElse TypeRow = 0 OrElse _
       FblintParseSemanticSignedInteger(Schema27Property(NodeId, "byte-offset"), OffsetValue) = 0 Then Return 0
    ' A primitive VAR can describe one array element or a nonzero-offset view.
    ' Length is not a whole-object bound, and identity is not nonalias evidence.
    ' In particular, a ByRef parameter's implicit pointer slot has a different
    ' native type from its source variable. Do not equate it with the referent.
    If Schema27Value(SymbolRow, 3) <> "variable" OrElse _
       Schema20Choice(Schema27Value(SymbolRow, 4), "|numeric|pointer|") = 0 OrElse _
       Schema27Number(SymbolRow, 6) <> Schema27Number(RowIndex, 8) OrElse _
       Schema27Number(SymbolRow, 7) <> Schema27Number(TypeRow, 5) Then Return -1
    Dim As LongInt ByteCount = Schema27Number(TypeRow, 9)
    If ByteCount < 1 OrElse ByteCount <> Schema27Number(SymbolRow, 13) Then Return -1
    Region.Known = -1: Region.SymbolIdentity = Schema27Number(SymbolRow, 1)
    Region.ByteOffset = OffsetValue: Region.StorageBytes = ByteCount
    Region.Dtype = Schema27Number(RowIndex, 8): Region.SubtypeIdentity = Schema27Number(TypeRow, 5)
    Region.StorageKind = Schema27Value(SymbolRow, 17): Region.OriginKind = Schema27Value(SymbolRow, 18)
    Return -1
End Function

Function SemanticNativeAccessEventAt(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByVal Slot As LongInt, ByRef EventValue As SemanticAccessEvent) As Integer
    Dim As SemanticAccessEvent EmptyEvent
    EventValue = EmptyEvent
    If SemanticNativeAccessLive(Snapshot, Projection) = 0 OrElse Slot < 1 OrElse Slot > Projection.EventCount Then Return 0
    EventValue = Projection.Events(Slot)
    Return -1
End Function

Function SemanticNativeAccessScopeAt(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByVal Slot As LongInt, ByRef ScopeValue As SemanticAccessScope) As Integer
    Dim As SemanticAccessScope EmptyScope
    ScopeValue = EmptyScope
    If SemanticNativeAccessLive(Snapshot, Projection) = 0 OrElse Slot < 1 OrElse Slot > Projection.ScopeCount Then Return 0
    ScopeValue = Projection.Scopes(Slot)
    Return -1
End Function

Function SemanticNativeAccessScopeHasGuard(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByVal ScopeSlot As LongInt, ByVal OwnerIdentity As LongInt, _
    ByVal GuardText As String, ByRef WorkLeft As LongInt) As Integer
    ' This is membership, not proof that the guard is true on a program path.
    ' Like flow queries, return 1 / 0 / -1 for present / absent / unknown.
    If SemanticNativeAccessLive(Snapshot, Projection) = 0 OrElse WorkLeft < 0 OrElse OwnerIdentity < 1 OrElse _
       ScopeSlot < 0 OrElse ScopeSlot > Projection.ScopeCount OrElse _
       Schema20Choice(GuardText, "|always|argument|profile-begin|call-target|profile-end|copyback|condition|true|false|result|") = 0 Then Return -1
    Do While ScopeSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return -1
        With Projection.Scopes(ScopeSlot)
            If .ParentScope < 0 OrElse .ParentScope >= ScopeSlot Then Return -1
            If .ParentIdentity = OwnerIdentity AndAlso .GuardText = GuardText Then Return 1
            ScopeSlot = .ParentScope
        End With
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded appenders and native operand roles
' -------------------------------------------------------------------------

Private Function SemanticAccessAppend(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByRef Frame As SemanticAccessFrame, ByVal RootSlot As LongInt, _
    ByVal Kind As Integer, ByVal Effects As Integer, ByVal ViewSlot As LongInt, ByVal WholeView As Integer, _
    ByVal Initialization As Integer, ByRef WorkLeft As LongInt) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse Projection.EventCount >= SEMANTIC_ACCESS_EVENT_LIMIT Then Return 0
    Dim As SemanticAccessRegion Region
    Dim As LongInt RelatedRow
    If ViewSlot > 0 AndAlso SemanticNativeAccessRegionAt(Snapshot, ViewSlot, Region) = 0 Then Return 0
    If Kind = SEMANTIC_ACCESS_COPYBACK Then
        RelatedRow = Schema27Alias(Schema27Key("copyback-temporary", LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity))))
        If RelatedRow = 0 Then Return 0
    End If
    If Region.Known = 0 AndAlso (Kind = SEMANTIC_ACCESS_VALUE_USE OrElse Kind = SEMANTIC_ACCESS_WRITE OrElse _
       Kind = SEMANTIC_ACCESS_TOUCH) Then Effects Or= SEMANTIC_NATIVE_MEMORY_BARRIER
    If Projection.EventCount = UBound(Projection.Events) Then
        Dim As LongInt Capacity = UBound(Projection.Events) * 2
        If Capacity < 32 Then Capacity = 32
        If Capacity > SEMANTIC_ACCESS_EVENT_LIMIT Then Capacity = SEMANTIC_ACCESS_EVENT_LIMIT
        ReDim Preserve Projection.Events(0 To Capacity)
    End If
    Projection.EventCount += 1
    With Projection.Events(Projection.EventCount)
        .NodeIdentity = Snapshot.Nodes(Frame.NodeSlot).Identity
        .NativeSymbolIdentity = Schema27Number(Snapshot.Nodes(Frame.NodeSlot).RowIndex, 9)
        If RelatedRow > 0 Then .RelatedSymbolIdentity = Schema27Number(RelatedRow, 4)
        .RootIdentity = Projection.Roots(RootSlot).NodeIdentity: .BlockIdentity = Projection.Roots(RootSlot).BlockIdentity
        .ScopeSlot = Frame.ScopeSlot: .Kind = Kind: .Effects = Effects: .Region = Region
        .WholeView = (WholeView <> 0 AndAlso Region.Known <> 0): .Initialization = Initialization
        ' astLoad(VAR) can return a memory vreg instead of loading bytes. In
        ' the C backend, exprSTORE also caches pure expressions and arguments
        ' until their consumer emits a statement. A value dependency at this
        ' tree position is therefore not an ordered physical read receipt.
        ' Clients must prove the consuming interval before initialization or
        ' reaching-definition diagnostics; EV order alone does not prove it.
        .ReadTimingKnown = 0
    End With
    Return -1
End Function

Private Function SemanticAccessAppendScope(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByVal ParentScope As LongInt, ByVal ActionSlot As LongInt, _
    ByRef ScopeSlot As LongInt, ByRef WorkLeft As LongInt) As Integer
    ScopeSlot = 0
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse Projection.ScopeCount >= SEMANTIC_ACCESS_SCOPE_LIMIT Then Return 0
    If Projection.ScopeCount = UBound(Projection.Scopes) Then
        Dim As LongInt Capacity = UBound(Projection.Scopes) * 2
        If Capacity < 32 Then Capacity = 32
        If Capacity > SEMANTIC_ACCESS_SCOPE_LIMIT Then Capacity = SEMANTIC_ACCESS_SCOPE_LIMIT
        ReDim Preserve Projection.Scopes(0 To Capacity)
    End If
    Projection.ScopeCount += 1: ScopeSlot = Projection.ScopeCount
    With Projection.Scopes(ScopeSlot)
        .ParentScope = ParentScope
        .ParentIdentity = Snapshot.Nodes(Snapshot.Actions(ActionSlot).ParentSlot).Identity
        .ChildIdentity = Snapshot.Nodes(Snapshot.Actions(ActionSlot).ChildSlot).Identity
        .Ordinal = Snapshot.Actions(ActionSlot).Ordinal: .GuardText = Snapshot.Actions(ActionSlot).GuardText
        .Alternative = (.GuardText = "true" OrElse .GuardText = "false")
        ' A tie marks a parent's ordinal group, not every one of its stages.
        If Snapshot.Nodes(Snapshot.Actions(ActionSlot).ParentSlot).HasOrderTies Then
            ' Only IIF alternatives and call auxiliaries can tie after closure
            ' validation. Their guard identifies the group without a rescan.
            .OrderTied = (.Alternative <> 0 OrElse (.GuardText = "copyback" AndAlso _
                Schema27Number(Schema27Find("K", "node", LTrim(Str(.ParentIdentity)), "copyback-count"), 4) > 1))
        End If
    End With
    Return -1
End Function

Private Function SemanticAccessShape(ByRef Snapshot As SemanticNativeActionIndex, ByVal Slot As LongInt) As Integer
    Dim As String NodeId = LTrim(Str(Snapshot.Nodes(Slot).Identity)), ValueText
    With Snapshot.Nodes(Slot)
        Select Case .KindText
        Case "address-of", "field", "conversion", "load", "argument"
            If .LeftSlot = 0 Then Return 0
        Case "index"
            If .RightSlot = 0 OrElse Snapshot.Nodes(.RightSlot).KindText <> "variable" Then Return 0
        Case "sequence"
            ValueText = Schema27Property(NodeId, "result-edge")
            If Schema20Choice(ValueText, "|none|left|right|") = 0 OrElse _
               (ValueText = "left" AndAlso .LeftSlot = 0) OrElse (ValueText = "right" AndAlso .RightSlot = 0) Then Return 0
        Case "memory"
            ValueText = Schema27Property(NodeId, "memory-operation")
            If Schema20Choice(ValueText, "|fill|move|swap|stack-clear|unknown|") = 0 Then Return 0
            If Schema20Choice(ValueText, "|fill|move|swap|") AndAlso (.LeftSlot = 0 OrElse .RightSlot = 0) Then Return 0
        End Select
    End With
    Return -1
End Function

Private Function SemanticAccessChildMode(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Frame As SemanticAccessFrame, ByVal ActionSlot As LongInt) As Integer
    If Frame.Mode = SEMANTIC_ACCESS_UNKNOWN Then Return SEMANTIC_ACCESS_UNKNOWN
    Dim As String KindText = Snapshot.Nodes(Frame.NodeSlot).KindText
    Dim As LongInt ChildSlot = Snapshot.Actions(ActionSlot).ChildSlot
    If KindText = "call" AndAlso Snapshot.Actions(ActionSlot).GuardText = "copyback" Then Return SEMANTIC_ACCESS_LOCATION
    Select Case KindText
    Case "assignment", "address-of", "field"
        If ChildSlot = Snapshot.Nodes(Frame.NodeSlot).LeftSlot Then Return SEMANTIC_ACCESS_LOCATION
    Case "index"
        ' IDX.l is the byte-index expression; IDX.r is the base VAR. Loading
        ' the base metadata does not read an array element's stored value.
        If ChildSlot = Snapshot.Nodes(Frame.NodeSlot).RightSlot Then Return SEMANTIC_ACCESS_LOCATION
    Case "conversion"
        If Frame.Mode = SEMANTIC_ACCESS_LOCATION AndAlso _
           Schema27Property(LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity)), "conversion") = "0" Then Return Frame.Mode
    Case "sequence"
        Dim As String EdgeText = Schema27Property(LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity)), "result-edge")
        If (EdgeText = "left" AndAlso ChildSlot = Snapshot.Nodes(Frame.NodeSlot).LeftSlot) OrElse _
           (EdgeText = "right" AndAlso ChildSlot = Snapshot.Nodes(Frame.NodeSlot).RightSlot) Then Return Frame.Mode
    Case "conditional"
        If Snapshot.Actions(ActionSlot).GuardText = "result" Then Return Frame.Mode
    Case "stack"
        If Schema27Property(LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity)), "stack-operation") = "pop" Then Return SEMANTIC_ACCESS_LOCATION
        If Schema20Choice(Schema27Property(LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity)), "stack-operation"), _
            "|push|push-aggregate|align|") = 0 Then Return SEMANTIC_ACCESS_UNKNOWN
    Case "memory"
        If Schema27Property(LTrim(Str(Snapshot.Nodes(Frame.NodeSlot).Identity)), "memory-operation") = "unknown" Then Return SEMANTIC_ACCESS_UNKNOWN
    Case "nop", "load", "binary-operator", "unary-operator", "dereference", "branch", "jump-table", _
         "call", "argument", "declaration", "comparison", "bounds-check", "pointer-check"
        ' These children compute values. Calls own their ARG chain; an ARG
        ' has only its left expression in the checked evaluation list.
    Case Else
        Return SEMANTIC_ACCESS_UNKNOWN
    End Select
    Return SEMANTIC_ACCESS_VALUE
End Function

Private Function SemanticAccessOwn(ByRef Snapshot As SemanticNativeActionIndex, _
    ByRef Projection As SemanticNativeAccess, ByRef Frame As SemanticAccessFrame, ByVal RootSlot As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Slot = Frame.NodeSlot, ViewSlot, TypeRow
    Dim As String NodeId = LTrim(Str(Snapshot.Nodes(Slot).Identity)), KindText = Snapshot.Nodes(Slot).KindText
    Dim As Integer Kind, Effects, WholeView, Initialization
    Select Case KindText
    Case "variable", "field", "index", "dereference", "unicode-index"
        ViewSlot = Slot
        Select Case Frame.Mode
        Case SEMANTIC_ACCESS_VALUE: Kind = SEMANTIC_ACCESS_VALUE_USE
        Case SEMANTIC_ACCESS_LOCATION: Kind = SEMANTIC_ACCESS_LOCATE
        Case Else: Kind = SEMANTIC_ACCESS_TOUCH
        End Select
        If KindText <> "variable" OrElse Frame.Mode = SEMANTIC_ACCESS_UNKNOWN Then Effects = SEMANTIC_NATIVE_MEMORY_BARRIER
    Case "assignment"
        Kind = SEMANTIC_ACCESS_WRITE: ViewSlot = Snapshot.Nodes(Slot).LeftSlot
        WholeView = -1: Initialization = (Schema27Property(NodeId, "initialization") = "1")
    Case "address-of"
        Kind = SEMANTIC_ACCESS_ADDRESS: ViewSlot = Snapshot.Nodes(Slot).LeftSlot
    Case "offset"
        ' A lowered static address has no value read. Its referent type and
        ' object extent are not guessed from the pointer's own native width.
        Kind = SEMANTIC_ACCESS_ADDRESS
    Case "argument"
        ViewSlot = Snapshot.Nodes(Slot).LeftSlot
        TypeRow = Schema27Find("NT", "node", LTrim(Str(Snapshot.Nodes(ViewSlot).Identity)), "value")
        If TypeRow = 0 Then Return 0
        If Schema27Number(TypeRow, 6) > 0 OrElse _
           Schema20Choice(Schema27Property(NodeId, "passing-mode"), "|byref|bydesc|") Then
            Kind = SEMANTIC_ACCESS_EXPOSE
            ' Exposure is a possible handoff, not proof of callee retention.
            ' Passing a pointer VALUE does not expose the pointer variable's
            ' own storage. Only an explicit native ADDROF identifies a view.
            If Snapshot.Nodes(ViewSlot).KindText = "address-of" Then
                ViewSlot = Snapshot.Nodes(ViewSlot).LeftSlot
            Else
                ViewSlot = 0
            End If
        End If
    Case "memory"
        Dim As SemanticNativeStore Store
        If SemanticNativeStoreAt(Snapshot, Slot, Store) = 0 Then Return 0
        If Schema27Property(NodeId, "memory-operation") = "fill" Then
            Kind = SEMANTIC_ACCESS_WRITE
            ViewSlot = Snapshot.Nodes(Slot).LeftSlot
            If Snapshot.Nodes(ViewSlot).KindText = "address-of" Then ViewSlot = Snapshot.Nodes(ViewSlot).LeftSlot Else ViewSlot = 0
            WholeView = Store.WholeView
        End If
        ' Non-fill byte operations and partial fills are opaque memory effects,
        ' not invented primitive stores or implicit reads of their addresses.
        If Store.WholeView = 0 Then Effects = SEMANTIC_NATIVE_MEMORY_BARRIER
    Case "declaration"
        Return Frame.OwnDeclarationDone
    Case "scope-begin", "scope-end"
        Kind = SEMANTIC_ACCESS_LIFETIME
    Case "bounds-check", "pointer-check"
        Effects = SEMANTIC_NATIVE_CONTROL_BARRIER
    Case "constant", "sequence", "nop", "load", "label", "debug", "data", "conversion", _
         "binary-operator", "unary-operator", "comparison"
        If Frame.Mode = SEMANTIC_ACCESS_LOCATION AndAlso KindText <> "sequence" AndAlso _
           (KindText <> "conversion" OrElse Schema27Property(NodeId, "conversion") <> "0") Then
            Effects = SEMANTIC_NATIVE_OTHER_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER
        End If
    Case "call"
        Return Frame.OwnCallDone
    Case Else
        Effects = SemanticNativeEffectBarrier(Snapshot, Slot)
        If Effects = 0 Then Effects = SEMANTIC_NATIVE_OTHER_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER
    End Select
    If Frame.Mode = SEMANTIC_ACCESS_UNKNOWN Then
        If Kind > 0 Then Kind = SEMANTIC_ACCESS_TOUCH: WholeView = 0: Initialization = 0
        Effects Or= SEMANTIC_NATIVE_OTHER_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER
    End If
    If Kind > 0 Then
        If SemanticAccessAppend(Snapshot, Projection, Frame, RootSlot, Kind, Effects, ViewSlot, WholeView, Initialization, WorkLeft) = 0 Then Return 0
    ElseIf Effects <> 0 Then
        If SemanticAccessAppend(Snapshot, Projection, Frame, RootSlot, SEMANTIC_ACCESS_EFFECT, Effects, 0, 0, 0, WorkLeft) = 0 Then Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Phase projection in observed block and guarded child-action order
' -------------------------------------------------------------------------

Function SemanticNativeAccessBuild(ByRef Snapshot As SemanticNativeActionIndex, ByVal PhaseIdentity As LongInt, _
    ByRef Projection As SemanticNativeAccess, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SemanticNativeAccessReset Projection
    FailureText = "native access requires a live phase, valid operand roles and bounded evaluation closure"
    If SemanticNativeActionsLive(Snapshot) = 0 OrElse WorkLeft < 1 OrElse PhaseIdentity < 1 Then Return 0
    Dim As LongInt PhaseRow = Schema27Find("PH", LTrim(Str(PhaseIdentity)))
    If PhaseRow = 0 Then Return 0
    Dim As LongInt RowIndex = Schema27First("CB"), RootSlot, Slot, Depth, ActionSlot, ScopeSlot, NextDepth
    Dim As LongInt FirstEvent, RootNodeSlot, Choices, Arms
    Dim As SemanticAccessFrame Stack(), EmptyFrame
    Dim As UByte Visited()
    Dim As Integer ChildMode
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeAccessFailed
        If Schema27Number(RowIndex, 2) = PhaseIdentity Then Projection.RootCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Projection.RootCount > SEMANTIC_FLOW_BLOCK_LIMIT Then GoTo NativeAccessFailed
    ReDim Projection.Roots(0 To Projection.RootCount): ReDim Projection.Events(0 To 32): ReDim Projection.Scopes(0 To 32)
    ReDim Stack(0 To Snapshot.NodeCount): ReDim Visited(0 To Snapshot.NodeCount)
    RowIndex = Schema27First("CB")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeAccessFailed
        If Schema27Number(RowIndex, 2) = PhaseIdentity Then
            RootSlot = Schema27Number(RowIndex, 3) + 1
            If RootSlot < 1 OrElse RootSlot > Projection.RootCount OrElse Projection.Roots(RootSlot).NodeIdentity Then GoTo NativeAccessFailed
            Projection.Roots(RootSlot).BlockIdentity = Schema27Number(RowIndex, 1)
            Projection.Roots(RootSlot).NodeIdentity = Schema27Number(Schema27Find("CN", Schema27Value(RowIndex, 1)), 2)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For RootSlot = 1 To Projection.RootCount
        RootNodeSlot = SemanticNativeNodeSlot(Snapshot, Projection.Roots(RootSlot).NodeIdentity)
        If RootNodeSlot = 0 Then GoTo NativeAccessFailed
        FirstEvent = Projection.EventCount + 1
        Depth = 1: Stack(Depth) = EmptyFrame: Stack(Depth).NodeSlot = RootNodeSlot: Stack(Depth).Mode = SEMANTIC_ACCESS_VALUE
        Do While Depth > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeAccessFailed
            With Stack(Depth)
                Slot = .NodeSlot
                If .Entered = 0 Then
                    If Slot < 1 OrElse Slot > Snapshot.NodeCount OrElse Visited(Slot) <> 0 OrElse _
                       Snapshot.Nodes(Slot).PhaseRow <> PhaseRow OrElse SemanticAccessShape(Snapshot, Slot) = 0 Then GoTo NativeAccessFailed
                    Visited(Slot) = 1: .Entered = -1: .NextAction = Snapshot.Nodes(Slot).FirstAction
                    If Snapshot.Nodes(Slot).KindText = "declaration" Then
                        ' astLoadDECL establishes storage before evaluating its
                        ' clear/initializer child. A postorder declaration
                        ' marker would make clients erase those fresh stores.
                        Dim As Integer DeclarationKind = SEMANTIC_ACCESS_DECLARE, DeclarationEffects
                        If .Mode = SEMANTIC_ACCESS_UNKNOWN Then
                            DeclarationKind = SEMANTIC_ACCESS_TOUCH
                            DeclarationEffects = SEMANTIC_NATIVE_OTHER_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER
                        End If
                        If SemanticAccessAppend(Snapshot, Projection, Stack(Depth), RootSlot, DeclarationKind, _
                            DeclarationEffects, 0, 0, 0, WorkLeft) = 0 Then GoTo NativeAccessFailed
                        .OwnDeclarationDone = -1
                    End If
                    If Snapshot.Nodes(Slot).KindText = "conditional" Then
                        Choices = Snapshot.Nodes(Slot).RightSlot: Arms = Snapshot.Nodes(Choices).RightSlot
                        If Visited(Choices) OrElse Visited(Arms) Then GoTo NativeAccessFailed
                        ' Structural LINK wrappers are not evaluations of both
                        ' alternatives. The checked IIF actions bypass them.
                        Visited(Choices) = 2: Visited(Arms) = 2
                    End If
                End If
                ActionSlot = .NextAction
                If Snapshot.Nodes(Slot).KindText = "call" AndAlso .OwnCallDone = 0 Then
                    If ActionSlot = 0 OrElse Schema20Choice(Snapshot.Actions(ActionSlot).GuardText, "|profile-end|copyback|") Then
                        If SemanticAccessAppend(Snapshot, Projection, Stack(Depth), RootSlot, SEMANTIC_ACCESS_EFFECT, _
                            SEMANTIC_NATIVE_CALL_BARRIER, 0, 0, 0, WorkLeft) = 0 Then GoTo NativeAccessFailed
                        .OwnCallDone = -1
                    End If
                End If
                If ActionSlot > 0 Then
                    .NextAction = Snapshot.Actions(ActionSlot).NextAction
                    ChildMode = SemanticAccessChildMode(Snapshot, Stack(Depth), ActionSlot)
                    If SemanticAccessAppendScope(Snapshot, Projection, .ScopeSlot, ActionSlot, ScopeSlot, WorkLeft) = 0 Then GoTo NativeAccessFailed
                    NextDepth = Depth + 1
                    If NextDepth > Snapshot.NodeCount Then GoTo NativeAccessFailed
                    Stack(NextDepth) = EmptyFrame: Stack(NextDepth).NodeSlot = Snapshot.Actions(ActionSlot).ChildSlot
                    Stack(NextDepth).ScopeSlot = ScopeSlot: Stack(NextDepth).Mode = ChildMode
                    Depth = NextDepth
                Else
                    If SemanticAccessOwn(Snapshot, Projection, Stack(Depth), RootSlot, WorkLeft) = 0 Then GoTo NativeAccessFailed
                    If .ScopeSlot > 0 AndAlso Projection.Scopes(.ScopeSlot).GuardText = "copyback" Then
                        ' This tree computes the copyback destination. Its
                        ' source temporary is an H relation, not an evaluated
                        ' child VAR. The hidden string assignment can convert,
                        ' allocate and call RTL code; no primitive full store
                        ' or initializer is inferred from it.
                        If SemanticAccessAppend(Snapshot, Projection, Stack(Depth), RootSlot, SEMANTIC_ACCESS_COPYBACK, _
                            SEMANTIC_NATIVE_CALL_BARRIER Or SEMANTIC_NATIVE_MEMORY_BARRIER, Slot, 0, 0, WorkLeft) = 0 Then GoTo NativeAccessFailed
                    End If
                    Depth -= 1
                End If
            End With
        Loop
        Projection.Roots(RootSlot).EventCount = Projection.EventCount - FirstEvent + 1
        If Projection.Roots(RootSlot).EventCount > 0 Then Projection.Roots(RootSlot).FirstEvent = FirstEvent
    Next RootSlot
    For Slot = 1 To Snapshot.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo NativeAccessFailed
        If Snapshot.Nodes(Slot).PhaseRow = PhaseRow AndAlso Visited(Slot) = 0 Then GoTo NativeAccessFailed
    Next Slot
    Projection.Epoch = Snapshot.Epoch: Projection.ModelRows = Snapshot.ModelRows: Projection.NativeNodeCount = Snapshot.NodeCount
    Projection.PhaseIdentity = PhaseIdentity: Projection.Emitted = (Schema27Number(PhaseRow, 4) = 1)
    Projection.Ready = -1: FailureText = ""
    Return -1
NativeAccessFailed:
    If WorkLeft < 0 Then FailureText = "native access work budget exceeded"
    SemanticNativeAccessReset Projection
    Return 0
End Function

#EndIf
' end of fb_linter_semantic_native_access.bi
