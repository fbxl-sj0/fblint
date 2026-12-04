' Project: fb-linter
' File: fb_linter_lifecycle_rules.bi
' Purpose: Analyze compiler-selected calls on an active lifecycle object.
' Responsibilities: Active slots, argument identity, bounded contexts and reports.
' This file intentionally does NOT resolve calls by names, infer arbitrary
' mutable pointer assignments, or rewrite lifecycle order.
'
' FBC installs the constructor type's vptr before its user body and resets it
' at each destructor entry. Unimplemented abstract slots contain null. Helpers
' keep the caller's active type, even when their declared This is a base.
' Reachable compiler roots and stable argument values constrain the may-call
' graph. Initializer-phase timing and mutable pointer flow remain separate.
' All contexts, indexes, path caches and suppression state belong to one root.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_LIFECYCLE_RULES_BI
#Define FB_LINTER_LIFECYCLE_RULES_BI

' Independent limits bound repeated context/signature work on generated input.
' The prime bucket count keeps at most 4096 contexts near a one-half load.
Const LIFECYCLE_MAX_WORK As LongInt = 1000000
Const LIFECYCLE_MAX_CONTEXTS As Integer = 4096
Const LIFECYCLE_HASH_SIZE As Integer = 8191

#Include "fb_linter_lifecycle_flow.bi"

Type LifecycleContext
    ProcedureId As LongInt
    ObjectRoots As String
    ScalarValues As String
    KeyText As String
    NextEntry As LongInt
End Type

' -------------------------------------------------------------------------
' Exact addresses and canonical active slots
' -------------------------------------------------------------------------

Function LifecycleZeroOffset(ByVal NodeId As LongInt, OffsetStates() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

    Dim As LongInt ChildId, SymbolId, InitializerId, OffsetId
    Dim As Integer Result
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CONTRACT_MAX_PATH_DEPTH Then
        WorkLeft = -1
        Return 0
    End If
    Select Case OffsetStates(NodeId)
    Case 1
        WorkLeft = -1
        Return 0
    Case 2
        Return -1
    Case 3
        Return 0
    End Select
    OffsetStates(NodeId) = 1
    With ContractNodes(NodeId)
        If .ByteOffset <> 0 Then
            OffsetStates(NodeId) = 3
            Return 0
        End If
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            SymbolId = .SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                Result = -1
                If (ContractSymbols(SymbolId).Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 Then
                    InitializerId = ContractSymbols(SymbolId).InitializerAssignmentId
                    If InitializerId > 0 AndAlso InitializerId <= UBound(ContractNodes) Then
                        ChildId = ContractNodes(InitializerId).RightId
                    Else
                        Result = 0
                    End If
                End If
            End If
        Case 5, 6, 19, 20
            ChildId = .LeftId
        Case 3, 18
            ' A neighbouring element is not the active object. Keep only
            ' compiler-folded zero offsets, not a guessed pointer alias.
            OffsetId = .RightId
            If OffsetId > 0 AndAlso OffsetId <= UBound(ContractNodes) Then
                If ContractNodes(OffsetId).ConstantKey = "signed:0" OrElse _
                   ContractNodes(OffsetId).ConstantKey = "unsigned:0" Then ChildId = .LeftId
            End If
        Case 15
            If .ResultEdge = "left" Then ChildId = .LeftId
            If .ResultEdge = "right" Then ChildId = .RightId
        End Select
    End With
    If ChildId > 0 Then Result = LifecycleZeroOffset(ChildId, OffsetStates(), WorkLeft, Depth + 1)
    OffsetStates(NodeId) = IIf(Result, 2, 3)
    Return Result
End Function

Function LifecycleOwnsObject(ByVal NodeId As LongInt, ByRef ObjectRoots As String, _
    Paths() As ContractStoragePath, OffsetStates() As UByte, Changed() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

    Dim As LongInt RootId = ContractStorageRoot(NodeId, Paths(), WorkLeft)
    Dim As LongInt InitializerId
    If Depth > CONTRACT_MAX_PATH_DEPTH Then
        WorkLeft = -1
        Return 0
    End If
    If RootId < 1 Then Return 0
    ' An address of pointer storage is not the object's address. A ByRef
    ' pointer argument is unwrapped deliberately at the parameter boundary.
    If (ContractNodes(NodeId).DataTypeId And &H1E0) > &H20 Then Return 0
    If Changed(RootId) Then Return 0
    If Paths(NodeId).NonBaseFieldCount > 0 Then Return 0
    If InStr(ObjectRoots, "|" + LTrim(Str(RootId)) + "|") = 0 Then
        ' A stable local pointer initialized from this address is an alias.
        ' Later writes and ByRef escapes were indexed before this query.
        With ContractSymbols(RootId)
            If .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.DataTypeId And &H1E0) = 0 Then Return 0
            InitializerId = .InitializerAssignmentId
        End With
        If InitializerId < 1 OrElse InitializerId > UBound(ContractNodes) Then Return 0
        If LifecycleZeroOffset(NodeId, OffsetStates(), WorkLeft) = 0 Then Return 0
        Return LifecycleOwnsObject(ContractNodes(InitializerId).RightId, ObjectRoots, _
            Paths(), OffsetStates(), Changed(), WorkLeft, Depth + 1)
    End If
    Return LifecycleZeroOffset(NodeId, OffsetStates(), WorkLeft)
End Function

Function LifecycleActiveTarget(ByVal ActiveTypeId As LongInt, ByVal StaticId As LongInt, _
    FirstMembers() As LongInt, NextMembers() As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt SlotNumber = ContractSymbols(StaticId).VirtualSlot
    Dim As LongInt MemberId, Visits
    If SlotNumber < 2 Then Return 0
    Do While ActiveTypeId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse _
           ActiveTypeId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        MemberId = FirstMembers(ActiveTypeId)
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If ContractSymbols(MemberId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               ContractSymbols(MemberId).VirtualSlot = SlotNumber Then Return MemberId
            MemberId = NextMembers(MemberId)
        Loop
        ActiveTypeId = ContractSymbols(ActiveTypeId).BaseTypeId
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded contexts preserve aliases across selected member and free calls
' -------------------------------------------------------------------------

Sub LifecycleAddRoot(ByRef ObjectRoots As String, ByVal VariableId As LongInt)
    Dim As String RootText
    If VariableId < 1 OrElse VariableId > UBound(ContractSymbols) Then Exit Sub
    RootText = "|" + LTrim(Str(VariableId)) + "|"
    If InStr(ObjectRoots, RootText) Then Exit Sub
    If Len(ObjectRoots) = 0 Then
        ObjectRoots = RootText
    Else
        ObjectRoots += Mid(RootText, 2)
    End If
End Sub

Sub LifecycleAddContext(ByVal ProcedureId As LongInt, ByRef ObjectRoots As String, ByRef Values As String, _
    Contexts() As LifecycleContext, Heads() As LongInt, ByRef ContextCount As LongInt, _
    ByRef WorkLeft As LongInt)

    Dim As String KeyText = LTrim(Str(ProcedureId)) + ":" + ObjectRoots + ":" + Values
    Dim As Integer Bucket
    Dim As LongInt EntryIndex
    For Position As Integer = 1 To Len(KeyText)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Bucket = (CLngInt(Bucket) * 33 + Asc(KeyText, Position)) Mod LIFECYCLE_HASH_SIZE
    Next Position
    EntryIndex = Heads(Bucket) - 1
    Do While EntryIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EntryIndex >= ContextCount Then
            WorkLeft = -1
            Exit Sub
        End If
        If Contexts(EntryIndex).KeyText = KeyText Then Exit Sub
        EntryIndex = Contexts(EntryIndex).NextEntry - 1
    Loop
    If ContextCount >= LIFECYCLE_MAX_CONTEXTS Then
        WorkLeft = -1
        Exit Sub
    End If
    If ContextCount > UBound(Contexts) Then ReDim Preserve Contexts(0 To _
        (UBound(Contexts) * 2) + 1) As LifecycleContext
    With Contexts(ContextCount)
        .ProcedureId = ProcedureId
        .ObjectRoots = ObjectRoots
        .ScalarValues = Values
        .KeyText = KeyText
        .NextEntry = Heads(Bucket)
    End With
    Heads(Bucket) = ContextCount + 1
    ContextCount += 1
End Sub

Function LifecycleCallRoots(ByVal CallId As LongInt, ByVal CalleeId As LongInt, _
    ByVal ReceiverId As LongInt, ByRef CallerRoots As String, Paths() As ContractStoragePath, _
    OffsetStates() As UByte, Changed() As UByte, ByRef WorkLeft As LongInt) As String

    Dim As String Result
    Dim As LongInt SourceSlot, ActualSlot, ArgumentId, ActualOrdinal, CallTypeId, ParameterId
    If LifecycleOwnsObject(ReceiverId, CallerRoots, Paths(), OffsetStates(), Changed(), WorkLeft) Then _
        LifecycleAddRoot Result, ContractSymbols(CalleeId).ReceiverVariableId
    CallTypeId = ContractNodes(CallId).SymbolId
    For Ordinal As LongInt = 0 To ContractSymbols(CalleeId).ExplicitCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        SourceSlot = DispatchParameterAt(CalleeId, Ordinal, WorkLeft)
        If SourceSlot < 0 Then Continue For
        ParameterId = ContractParameters(SourceSlot).SymbolId
        ' ByVal UDTs are independent copies. Pointers and ByRef UDTs can
        ' retain the address; scalar field values cannot.
        If (ContractSymbols(ParameterId).DataTypeId And &H1E0) = 0 Then
            If ContractParameters(SourceSlot).ModeText <> "byref" OrElse _
               (ContractSymbols(ParameterId).DataTypeId And &H1F) <> 20 Then Continue For
        End If
        ActualOrdinal = Ordinal
        If ContractNodes(CallId).CallKind = "virtual" Then ActualOrdinal += 1
        ActualSlot = DispatchParameterAt(CallTypeId, ActualOrdinal, WorkLeft)
        If ActualSlot < 0 Then Continue For
        ArgumentId = ContractCallArgument(CallId, ContractParameters(ActualSlot).SymbolId, WorkLeft)
        If ContractParameters(SourceSlot).ModeText = "byref" AndAlso _
           (ContractSymbols(ParameterId).DataTypeId And &H1E0) <> 0 AndAlso _
           ArgumentId > 0 AndAlso ContractNodes(ArgumentId).ClassId = 6 Then _
            ArgumentId = ContractNodes(ArgumentId).LeftId
        If LifecycleOwnsObject(ArgumentId, CallerRoots, Paths(), OffsetStates(), Changed(), WorkLeft) Then _
            LifecycleAddRoot Result, ContractParameters(SourceSlot).VariableId
    Next Ordinal
    Return Result
End Function

Function LifecycleCallValues(ByVal CallId As LongInt, ByVal CalleeId As LongInt, _
    ByRef CallerValues As String, Changed() As UByte, ByRef WorkLeft As LongInt) As String

    Dim As String Result, KeyText
    Dim As LongInt SourceSlot, ActualSlot, ActualOrdinal, ArgumentId, VariableId
    For Ordinal As LongInt = 0 To ContractSymbols(CalleeId).ExplicitCount - 1
        SourceSlot = DispatchParameterAt(CalleeId, Ordinal, WorkLeft)
        If WorkLeft < 0 Then Exit For
        If SourceSlot < 0 OrElse ContractParameters(SourceSlot).ModeText <> "byval" Then Continue For
        VariableId = ContractParameters(SourceSlot).VariableId
        If VariableId < 1 OrElse Changed(VariableId) Then Continue For
        ActualOrdinal = Ordinal
        If ContractNodes(CallId).CallKind = "virtual" Then ActualOrdinal += 1
        ActualSlot = DispatchParameterAt(ContractNodes(CallId).SymbolId, ActualOrdinal, WorkLeft)
        If ActualSlot < 0 Then Continue For
        ArgumentId = ContractCallArgument(CallId, ContractParameters(ActualSlot).SymbolId, WorkLeft)
        KeyText = LifecycleScalarKey(ArgumentId, CallerValues, Changed(), WorkLeft)
        If Len(KeyText) Then Result += "|" + LTrim(Str(VariableId)) + "=" + KeyText + "|"
    Next Ordinal
    Return Result
End Function

' -------------------------------------------------------------------------
' User-body call graph and honest lifecycle-header reporting
' -------------------------------------------------------------------------

Sub LifecycleCheckRoot(ByRef RootPath As String, ByVal LifecycleId As LongInt, _
    FirstMembers() As LongInt, NextMembers() As LongInt, FirstCalls() As LongInt, _
    NextCalls() As LongInt, Paths() As ContractStoragePath, OffsetStates() As UByte, _
    Changed() As UByte, FirstRoots() As LongInt, NextRoots() As LongInt, LabelRoots() As LongInt, _
    ReadyRoots() As LongInt, RootMarks() As LongInt, NodeMarks() As LongInt, ByRef Stamp As LongInt, _
    ByVal CheckVirtual As Integer, ByVal CheckAbstract As Integer, ByRef WorkLeft As LongInt)

    Dim As LifecycleContext Contexts(Any)
    Dim As LongInt Heads(0 To LIFECYCLE_HASH_SIZE - 1)
    Dim As LongInt ContextCount, QueueRead, CallerId, NodeId, StaticId, CalleeId, ReceiverId
    Dim As LongInt ActiveTypeId = ContractSymbols(LifecycleId).OwnerId
    Dim As String CallerRoots, CalleeRoots, InitialRoots, CallerValues, CalleeValues, EmptyValues, PhaseText, MessageText
    Dim As String FlowErrorText
    Dim As Integer SameReceiver, IsAbstract
    ReDim Contexts(0 To INITIAL_ARRAY_CAPACITY - 1) As LifecycleContext
    LifecycleAddRoot InitialRoots, ContractSymbols(LifecycleId).ReceiverVariableId
    If Len(InitialRoots) = 0 Then Exit Sub
    PhaseText = IIf(ContractSymbols(LifecycleId).ProcedureKind = "constructor", "construction", "destruction")
    LifecycleAddContext LifecycleId, InitialRoots, EmptyValues, Contexts(), Heads(), ContextCount, WorkLeft
    Do While QueueRead < ContextCount AndAlso WorkLeft >= 0
        CallerId = Contexts(QueueRead).ProcedureId
        CallerRoots = Contexts(QueueRead).ObjectRoots
        CallerValues = Contexts(QueueRead).ScalarValues
        QueueRead += 1
        Stamp += 1
        If LifecycleReachableNodes(CallerId, CallerValues, Changed(), FirstRoots(), NextRoots(), _
           LabelRoots(), RootMarks(), NodeMarks(), Stamp, WorkLeft, FlowErrorText) = 0 Then
            RecordAnalysisFailure "fb-linter: lifecycle analysis incomplete: " + FlowErrorText + " in " + RootPath
            Exit Sub
        End If
        NodeId = FirstCalls(CallerId)
        Do While NodeId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If NodeMarks(NodeId) <> Stamp Then GoTo NextLifecycleCall
            StaticId = ContractNodes(NodeId).SymbolId
            ReceiverId = 0
            If ContractNodes(NodeId).CallKind = "virtual" Then StaticId = ContractNodes(NodeId).StaticTargetId
            If StaticId < 1 OrElse StaticId > UBound(ContractSymbols) Then GoTo NextLifecycleCall
            CalleeId = StaticId
            If ContractSymbols(StaticId).ReceiverParameterId > 0 Then _
                ReceiverId = ContractMethodReceiver(NodeId, CalleeId, WorkLeft)
            SameReceiver = LifecycleOwnsObject(ReceiverId, CallerRoots, Paths(), OffsetStates(), Changed(), WorkLeft)
            If CallerId = LifecycleId AndAlso ContractSymbols(LifecycleId).ProcedureKind = "constructor" AndAlso _
               ContractNodes(NodeId).RootId <= ReadyRoots(LifecycleId) Then
                ' Generated base/field construction precedes the user-body
                ' vptr. Its arguments cannot use the later active-type state.
                If SameReceiver AndAlso ContractNodes(NodeId).CallKind = "virtual" Then
                    RecordAnalysisFailure "fb-linter: unresolved pre-vptr lifecycle call in " + RootPath
                ElseIf ContractSymbols(CalleeId).OriginText = "source" AndAlso _
                       ContractSymbols(CalleeId).BodyStartLine > 0 AndAlso _
                       ContractSymbols(CalleeId).ProcedureKind <> "constructor" AndAlso _
                       ContractSymbols(CalleeId).ProcedureKind <> "destructor" Then
                    CalleeRoots = LifecycleCallRoots(NodeId, CalleeId, ReceiverId, CallerRoots, _
                        Paths(), OffsetStates(), Changed(), WorkLeft)
                    If Len(CalleeRoots) Then RecordAnalysisFailure _
                        "fb-linter: unresolved pre-vptr lifecycle helper in " + RootPath
                End If
                GoTo NextLifecycleCall
            End If
            If ContractNodes(NodeId).CallKind = "virtual" Then
                If SameReceiver = 0 Then GoTo NextLifecycleCall
                CalleeId = LifecycleActiveTarget(ActiveTypeId, StaticId, FirstMembers(), NextMembers(), WorkLeft)
                If CalleeId < 1 Then GoTo NextLifecycleCall
                IsAbstract = ((ContractSymbols(CalleeId).ProcedureAttributes And _
                    FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT) <> 0)
                MessageText = "Compiler-resolved call path may invoke " + _
                    ContractSymbols(ContractSymbols(CalleeId).OwnerId).NameText + "." + _
                    ContractSymbols(CalleeId).NameText + " during " + PhaseText + " of " + _
                    ContractSymbols(ActiveTypeId).NameText + ". "
                If IsAbstract Then
                    If CheckAbstract Then ContractReportBody RootPath, LifecycleId, "FBL-LIFE-002", _
                        "lifecycle", MessageText + "The active type's abstract virtual slot is null."
                    GoTo NextLifecycleCall
                ElseIf CheckVirtual AndAlso DispatchIsVirtual(CalleeId) Then
                    ContractReportBody RootPath, LifecycleId, "FBL-LIFE-001", "lifecycle", _
                        MessageText + "Dispatch uses that active type, not a more-derived completed type; review the intended lifecycle contract."
                End If
            ElseIf ContractNodes(NodeId).CallKind <> "direct" Then
                GoTo NextLifecycleCall
            End If
            With ContractSymbols(CalleeId)
                ' Each lifecycle body is seeded with its own active type.
                ' Never carry a derived assumption into an invoked base body.
                If .ProcedureKind = "constructor" OrElse .ProcedureKind = "destructor" OrElse _
                   .ProcedureKind = "deleting-destructor" Then GoTo NextLifecycleCall
                If .BodyStartLine <= 0 OrElse .OriginText <> "source" Then GoTo NextLifecycleCall
            End With
            CalleeRoots = LifecycleCallRoots(NodeId, CalleeId, ReceiverId, CallerRoots, Paths(), OffsetStates(), Changed(), WorkLeft)
            CalleeValues = LifecycleCallValues(NodeId, CalleeId, CallerValues, Changed(), WorkLeft)
            If Len(CalleeRoots) Then LifecycleAddContext CalleeId, CalleeRoots, CalleeValues, _
                Contexts(), Heads(), ContextCount, WorkLeft
NextLifecycleCall:
            NodeId = NextCalls(NodeId)
        Loop
    Loop
End Sub

Sub RunLifecycleRuleChecks(ByRef RootPath As String)
    Dim As LongInt WorkLeft = LIFECYCLE_MAX_WORK
    Dim As LongInt FirstMembers(Any), NextMembers(Any), FirstCalls(Any), NextCalls(Any), OwnerId, SymbolId, ChildId
    Dim As LongInt FirstRoots(Any), NextRoots(Any), LabelRoots(Any), ReadyRoots(Any), RootMarks(Any), NodeMarks(Any), Stamp
    Dim As ContractStoragePath Paths(Any)
    Dim As UByte OffsetStates(Any), Changed(Any), ByRefFormals(Any)
    Dim As Integer CheckVirtual = ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-LIFE-001", "lifecycle"))
    Dim As Integer CheckAbstract = ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-LIFE-002", "lifecycle"))
    If SemanticLifecycleRulesEnabled() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    ' Two node and symbol sweeps build the root indexes before exploration.
    ' Account for their finite size without changing context or path limits.
    WorkLeft += 2 * UBound(ContractNodes) + 2 * UBound(ContractSymbols) + ContractParameterCount
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    ReDim FirstMembers(0 To UBound(ContractSymbols)) As LongInt
    ReDim NextMembers(0 To UBound(ContractSymbols)) As LongInt
    ReDim FirstCalls(0 To UBound(ContractSymbols)) As LongInt
    ReDim NextCalls(0 To UBound(ContractNodes)) As LongInt
    ReDim Paths(0 To UBound(ContractNodes)) As ContractStoragePath
    ReDim OffsetStates(0 To UBound(ContractNodes)) As UByte
    ReDim Changed(0 To UBound(ContractSymbols)) As UByte
    ReDim ByRefFormals(0 To UBound(ContractSymbols)) As UByte
    ReDim FirstRoots(0 To UBound(ContractSymbols)) As LongInt
    ReDim LabelRoots(0 To UBound(ContractSymbols)) As LongInt
    ReDim ReadyRoots(0 To UBound(ContractSymbols)) As LongInt
    ReDim NextRoots(0 To UBound(ContractNodes)) As LongInt
    ReDim RootMarks(0 To UBound(ContractNodes)) As LongInt
    ReDim NodeMarks(0 To UBound(ContractNodes)) As LongInt
    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Continue For
        NextMembers(SymbolId) = FirstMembers(OwnerId)
        FirstMembers(OwnerId) = SymbolId
    Next SymbolId
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        SymbolId = ContractParameters(ParameterIndex).SymbolId
        If SymbolId > 0 AndAlso ContractParameters(ParameterIndex).ModeText = "byref" Then ByRefFormals(SymbolId) = 1
    Next ParameterIndex
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If .ClassId = 2 AndAlso .InitializationFlag = 0 Then
                ChildId = .LeftId
                If ChildId > 0 AndAlso ContractNodes(ChildId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    SymbolId = ContractNodes(ChildId).SymbolId
                    If SymbolId > 0 Then Changed(SymbolId) = 1
                End If
            ElseIf .ClassId = 22 AndAlso .SymbolId > 0 AndAlso _
                   (.ArgumentMode = "byref" OrElse ByRefFormals(.SymbolId)) Then
                SymbolId = .SymbolId
                ' Receiver and object-reference parameters do not rebind a
                ' caller's pointer. Scalar/pointer ByRef arguments can.
                If SymbolId > 0 AndAlso ((ContractSymbols(SymbolId).DataTypeId And &H1E0) <> 0 OrElse _
                   (ContractSymbols(SymbolId).DataTypeId And &H1F) <> 20) Then
                    ChildId = .LeftId
                    If ChildId > 0 AndAlso ContractNodes(ChildId).ClassId = 6 Then ChildId = ContractNodes(ChildId).LeftId
                    If ChildId > 0 AndAlso ContractNodes(ChildId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                        SymbolId = ContractNodes(ChildId).SymbolId
                        If SymbolId > 0 Then Changed(SymbolId) = 1
                    End If
                End If
            End If
            If .ClassId = 23 AndAlso .SymbolId > 0 Then
                OwnerId = .OwnerId
                If OwnerId > 0 Then
                    SymbolId = ContractSymbols(OwnerId).OwnerId
                    If SymbolId > 0 AndAlso .SymbolId = ContractSymbols(SymbolId).VirtualTableId Then
                        If ReadyRoots(OwnerId) = 0 Then ReadyRoots(OwnerId) = .RootId
                    End If
                End If
            End If
        End With
        If ContractNodes(NodeId).ClassId <> 9 OrElse ContractNodes(NodeId).BodyScaffold Then Continue For
        OwnerId = ContractNodes(NodeId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        NextCalls(NodeId) = FirstCalls(OwnerId)
        FirstCalls(OwnerId) = NodeId
    Next NodeId
    ' Root identities increase in AST list order, independently of the
    ' serializer's right-before-left arrival order within each tree.
    For NodeId As LongInt = UBound(ContractNodes) To 1 Step -1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If .RootId <> NodeId Then Continue For
            OwnerId = .OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
            NextRoots(NodeId) = FirstRoots(OwnerId)
            FirstRoots(OwnerId) = NodeId
            If .ClassId = 21 AndAlso .SymbolId > 0 Then LabelRoots(.SymbolId) = NodeId
        End With
    Next NodeId
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" Then Continue For
            If .ProcedureKind <> "constructor" AndAlso .ProcedureKind <> "destructor" Then Continue For
            If .BodyStartLine <= 0 OrElse .ReceiverVariableId <= 0 Then Continue For
        End With
        LifecycleCheckRoot RootPath, ProcedureId, FirstMembers(), NextMembers(), FirstCalls(), _
            NextCalls(), Paths(), OffsetStates(), Changed(), FirstRoots(), NextRoots(), LabelRoots(), _
            ReadyRoots(), RootMarks(), NodeMarks(), Stamp, CheckVirtual, CheckAbstract, WorkLeft
    Next ProcedureId
    If WorkLeft < 0 Then RecordAnalysisFailure _
        "fb-linter: lifecycle analysis exceeded its independent context/path/work bound for " + RootPath
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_lifecycle_rules.bi
