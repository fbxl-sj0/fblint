' Project: fb-linter
' File: fb_linter_lifecycle_flow.bi
' Purpose: Follow compiler-owned branches before examining lifecycle calls.
' Responsibilities: Reachable roots, guarded expression arms and stable values.
' This file intentionally does NOT parse source control flow or solve arbitrary
' constraints, floating-point arithmetic, or mutable interprocedural storage.
'
' Schema 20 supplies ordered procedure roots and canonical branch labels.
' Relational BOP roots jump when their result is true; inverse-branch reverses
' that test. IIF contains a branch-to-false condition and separate true/false
' arms. Unknown conditions retain both paths. Unconditional branches never
' gain an invented fallthrough. All queues are root-local and work-bounded.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_LIFECYCLE_FLOW_BI
#Define FB_LINTER_LIFECYCLE_FLOW_BI

Function LifecycleScalarKey(ByVal NodeId As LongInt, ByRef Values As String, _
    Changed() As UByte, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String

    Dim As LongInt SymbolId, ChildId
    Dim As Integer Position, EndPosition
    Dim As String KeyText, PrefixText, ChildKey
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CONTRACT_MAX_PATH_DEPTH Then
        WorkLeft = -1
        Return ""
    End If
    KeyText = ContractNodes(NodeId).ConstantKey
    If Left(KeyText, 7) = "signed:" OrElse Left(KeyText, 9) = "unsigned:" Then Return KeyText
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(Changed) OrElse Changed(SymbolId) Then Return ""
            PrefixText = "|" + LTrim(Str(SymbolId)) + "="
            Position = InStr(Values, PrefixText)
            If Position = 0 Then Return ""
            Position += Len(PrefixText)
            EndPosition = InStr(Position, Values, "|")
            If EndPosition > Position Then Return Mid(Values, Position, EndPosition - Position)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            ChildId = .LeftId
            If ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then Return ""
            ChildKey = LifecycleScalarKey(ChildId, Values, Changed(), WorkLeft, Depth + 1)
            ' Do not pretend that a narrowing or signedness conversion is
            ' transparent. Zero and unchanged integral types are exact.
            If ChildKey = "signed:0" OrElse ChildKey = "unsigned:0" OrElse _
               (.DataTypeId And &H1FF) = (ContractNodes(ChildId).DataTypeId And &H1FF) Then Return ChildKey
        End If
    End With
    Return ""
End Function

Function LifecycleCompareKeys(ByRef LeftKey As String, ByRef RightKey As String) As Integer
    Dim As Integer LeftNegative = (Left(LeftKey, 8) = "signed:-")
    Dim As Integer RightNegative = (Left(RightKey, 8) = "signed:-")
    Dim As LongInt LeftSigned, RightSigned
    Dim As ULongInt LeftUnsigned, RightUnsigned
    If LeftNegative OrElse RightNegative Then
        If LeftNegative = 0 Then Return 1
        If RightNegative = 0 Then Return -1
        LeftSigned = ValLng(Mid(LeftKey, 8))
        RightSigned = ValLng(Mid(RightKey, 8))
        If LeftSigned < RightSigned Then Return -1
        If LeftSigned > RightSigned Then Return 1
    Else
        LeftUnsigned = ValULng(Mid(LeftKey, InStr(LeftKey, ":") + 1))
        RightUnsigned = ValULng(Mid(RightKey, InStr(RightKey, ":") + 1))
        If LeftUnsigned < RightUnsigned Then Return -1
        If LeftUnsigned > RightUnsigned Then Return 1
    End If
    Return 0
End Function

Function LifecycleBranchTruth(ByVal NodeId As LongInt, ByRef Values As String, _
    Changed() As UByte, ByRef WorkLeft As LongInt) As Integer

    Dim As String LeftKey, RightKey
    Dim As Integer Comparison, Result
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return -1
    With ContractNodes(NodeId)
        If .BranchKind = "unconditional" Then Return 1
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return -1
        LeftKey = LifecycleScalarKey(.LeftId, Values, Changed(), WorkLeft)
        RightKey = LifecycleScalarKey(.RightId, Values, Changed(), WorkLeft)
        If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return -1
        Comparison = LifecycleCompareKeys(LeftKey, RightKey)
        Select Case .OperatorText
        Case "equal": Result = (Comparison = 0)
        Case "not-equal": Result = (Comparison <> 0)
        Case "less-than": Result = (Comparison < 0)
        Case "greater-than": Result = (Comparison > 0)
        Case "less-or-equal": Result = (Comparison <= 0)
        Case "greater-or-equal": Result = (Comparison >= 0)
        Case Else: Return -1
        End Select
        If .InverseBranch Then Result = Not Result
    End With
    Return Abs(Result <> 0)
End Function

Sub LifecyclePushNode(ByVal NodeId As LongInt, Queue() As LongInt, _
    ByRef Count As LongInt, Marks() As LongInt, ByVal Stamp As LongInt, ByRef WorkLeft As LongInt)

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Marks(NodeId) = Stamp Then Exit Sub
    If Count > UBound(ContractNodes) Then
        WorkLeft = -1
        Exit Sub
    End If
    If Count > UBound(Queue) Then ReDim Preserve Queue(0 To (UBound(Queue) * 2) + 1) As LongInt
    Queue(Count) = NodeId
    Count += 1
    Marks(NodeId) = Stamp
End Sub

Sub LifecycleMarkTree(ByVal RootId As LongInt, ByRef Values As String, Changed() As UByte, _
    NodeMarks() As LongInt, ByVal Stamp As LongInt, ByRef WorkLeft As LongInt)

    Dim As LongInt Queue(Any), Count, ReadIndex, NodeId, ChoicesId, ArmsId, ConditionId
    Dim As Integer BranchTruth
    ReDim Queue(0 To INITIAL_ARRAY_CAPACITY - 1) As LongInt
    LifecyclePushNode RootId, Queue(), Count, NodeMarks(), Stamp, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        NodeId = Queue(ReadIndex)
        ReadIndex += 1
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
                ' Follow the load contract, not the serializer's child order.
                LifecyclePushNode .LeftId, Queue(), Count, NodeMarks(), Stamp, WorkLeft
                ChoicesId = .RightId
                If ChoicesId < 1 OrElse ChoicesId > UBound(ContractNodes) Then Continue Do
                NodeMarks(ChoicesId) = Stamp
                ConditionId = ContractNodes(ChoicesId).LeftId
                ArmsId = ContractNodes(ChoicesId).RightId
                LifecyclePushNode ConditionId, Queue(), Count, NodeMarks(), Stamp, WorkLeft
                If ArmsId < 1 OrElse ArmsId > UBound(ContractNodes) Then Continue Do
                NodeMarks(ArmsId) = Stamp
                BranchTruth = LifecycleBranchTruth(ConditionId, Values, Changed(), WorkLeft)
                ' The IIF condition branches to its false arm on success.
                If BranchTruth <> 1 Then LifecyclePushNode ContractNodes(ArmsId).LeftId, _
                    Queue(), Count, NodeMarks(), Stamp, WorkLeft
                If BranchTruth <> 0 Then LifecyclePushNode ContractNodes(ArmsId).RightId, _
                    Queue(), Count, NodeMarks(), Stamp, WorkLeft
            Else
                LifecyclePushNode .LeftId, Queue(), Count, NodeMarks(), Stamp, WorkLeft
                LifecyclePushNode .RightId, Queue(), Count, NodeMarks(), Stamp, WorkLeft
            End If
        End With
    Loop
End Sub

Function LifecycleReachableNodes(ByVal ProcedureId As LongInt, ByRef Values As String, _
    Changed() As UByte, FirstRoots() As LongInt, NextRoots() As LongInt, LabelRoots() As LongInt, _
    RootMarks() As LongInt, NodeMarks() As LongInt, ByVal Stamp As LongInt, _
    ByRef WorkLeft As LongInt, ByRef ErrorText As String) As Integer

    Dim As LongInt Queue(Any), Count, ReadIndex, NodeId, TargetId, TargetRoot
    Dim As Integer BranchTruth
    ErrorText = ""
    ReDim Queue(0 To INITIAL_ARRAY_CAPACITY - 1) As LongInt
    LifecyclePushNode FirstRoots(ProcedureId), Queue(), Count, RootMarks(), Stamp, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        NodeId = Queue(ReadIndex)
        ReadIndex += 1
        LifecycleMarkTree NodeId, Values, Changed(), NodeMarks(), Stamp, WorkLeft
        With ContractNodes(NodeId)
            TargetId = .BranchTargetId
            If TargetId > 0 AndAlso TargetId <= UBound(LabelRoots) Then
                TargetRoot = LabelRoots(TargetId)
                If TargetRoot < 1 OrElse ContractNodes(TargetRoot).OwnerId <> ProcedureId Then
                    ErrorText = "compiler branch target has no matching procedure root"
                    Return 0
                End If
                BranchTruth = LifecycleBranchTruth(NodeId, Values, Changed(), WorkLeft)
                If BranchTruth <> 0 Then LifecyclePushNode TargetRoot, Queue(), Count, RootMarks(), Stamp, WorkLeft
                If BranchTruth = 1 Then Continue Do
            ElseIf .ClassId = 7 AndAlso (.BranchKind = "indirect" OrElse _
                   .BranchKind = "subroutine-return") Then
                ' A missing target cannot establish a clean call path.
                ErrorText = "indirect/subroutine control transfer has no resolved lifecycle path"
                Return 0
            ElseIf .ClassId = 8 Then
                ' Jump-table target pairs need separate retention. Refuse a
                ' truncated path instead of silently following fallthrough.
                ErrorText = "jump-table target pairs are unavailable in the accepted compiler model"
                Return 0
            End If
            LifecyclePushNode NextRoots(NodeId), Queue(), Count, RootMarks(), Stamp, WorkLeft
        End With
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_lifecycle_flow.bi
