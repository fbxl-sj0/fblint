' Project: fb-linter shared optional default analysis
' File: fb_linter_shared_default_inputs.bi
' Purpose: Trace accepted storage roots and propagate writable parameter uses.
' Responsibilities: Native address depth, reference aliases and bounded effects.
' This file intentionally does NOT infer heap ownership or unknown call targets.
#Ifndef FB_LINTER_SHARED_DEFAULT_INPUTS_BI
#Define FB_LINTER_SHARED_DEFAULT_INPUTS_BI

Const SHARED_DEFAULT_WORK_LIMIT As LongInt = 64000000
Const SHARED_DEFAULT_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const SHARED_DEFAULT_SITE_LIMIT As LongInt = 100000
' The language allows eight pointer levels; extra field paths saturate at 15.
Const SHARED_DEFAULT_EFFECT_DEPTH As Integer = 15
Const SHARED_DEFAULT_REF_ATTRIBUTE As LongInt = &H40000
Const SHARED_DEFAULT_RESULT_ATTRIBUTE As LongInt = &H20000

Type SharedDefaultEdge
    CalleeParameter As Long
    CallerParameter As Long
    AddressDepth As Integer
End Type

Private Function SharedDefaultMidWriter(ByVal ProcedureId As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "runtime" Then Return 0
        Dim As Integer IsWide = UCase(.NameText) = "FB_WSTRASSIGNMID"
        If IsWide = 0 AndAlso UCase(.NameText) <> "FB_STRASSIGNMID" Then Return 0
        ' These are compiler-registered RTL identities, not source spellings.
        ' rtl-string.bas declares one writable destination and readonly source
        ' operands; str_midassign.c/strw_midassign.c implement that contract.
        Dim As String AliasText = IIf(IsWide, "fb_WstrAssignMid", "fb_StrAssignMid")
        Dim As LongInt Count = IIf(IsWide, 5, 4)
        If (.StatusFlags And &H20) = 0 OrElse .AliasText <> AliasText OrElse _
           .ProcedureKind <> "sub" OrElse .ExplicitCount <> Count OrElse .ReturnByRef Then
            FailureText = "shared default MID runtime identity is inconsistent": Return 0
        End If
        For Ordinal As Integer = 0 To CInt(Count) - 1
            Dim As LongInt ParameterRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
            Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(ParameterRow, 2))
            If ParameterId < 1 Then FailureText = "shared default MID runtime formal is missing": Return 0
            Dim As String ModeText = "byval"
            Dim As LongInt Dtype = 8 Or &H200 ' Native INTEGER, accepted Const value.
            If Ordinal = 0 Then
                Dtype = IIf(IsWide, 7 + 32, 17) ' WCHAR Ptr or dynamic String.
                If IsWide = 0 Then ModeText = "byref"
            ElseIf Ordinal = Count - 1 Then
                Dtype = IIf(IsWide, 7 + 32 + &H400, 17 + &H200)
                If IsWide = 0 Then ModeText = "byref"
            End If
            If Schema27Value(ParameterRow, 4) <> ModeText OrElse ContractSymbols(ParameterId).DataTypeId <> Dtype Then
                FailureText = "shared default MID runtime signature is inconsistent": Return 0
            End If
        Next Ordinal
    End With
    Return -1
End Function

Private Function SharedDefaultDepthBit(ByVal Depth As Integer) As ULong
    If Depth < 0 Then Return 0
    If Depth > SHARED_DEFAULT_EFFECT_DEPTH Then Depth = SHARED_DEFAULT_EFFECT_DEPTH
    Return CULng(1) Shl Depth
End Function

Private Function SharedDefaultReferenceValue(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt Initializer = ContractSymbols(SymbolId).InitializerAssignmentId
    If Initializer > 0 AndAlso Initializer <= UBound(ContractNodes) Then Return ContractNodes(Initializer).RightId
    ' Static ByRef declarations have data initializers instead of executable
    ' ASSIGN nodes. Their exact initializer assignment retains the bound address.
    Initializer = ContractSymbols(SymbolId).InitializerNodeId
    If Initializer < 1 OrElse Initializer > UBound(ContractNodes) OrElse ContractNodes(Initializer).ClassId <> 36 Then Return 0
    Initializer = ContractNodes(Initializer).LeftId
    If Initializer < 1 OrElse ContractNodes(Initializer).ClassId <> 38 OrElse ContractNodes(Initializer).RightId > 0 OrElse _
       EnumCanonicalSymbolId(ContractNodes(Initializer).SymbolId) <> SymbolId Then Return 0
    Return ContractNodes(Initializer).LeftId
End Function

Private Function SharedDefaultNativeRoot(ByVal NodeId As LongInt, ByRef AddressDepth As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    AddressDepth = 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "shared default address budget exceeded": Return 0
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR, 18 ' FBC IDX has its array symbol.
                Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
                If SymbolId < 1 Then Return 0
                If (ContractSymbols(SymbolId).Attributes And SHARED_DEFAULT_REF_ATTRIBUTE) Then
                    If (ContractSymbols(SymbolId).Attributes And &H2) AndAlso _
                       ContractSymbols(ContractSymbols(SymbolId).OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return 0
                    NodeId = SharedDefaultReferenceValue(SymbolId)
                Else
                    Return SymbolId
                End If
            Case 23 ' FBC OFFSET retains an address of static storage.
                AddressDepth -= 1: Return EnumCanonicalSymbolId(.SymbolId)
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                AddressDepth += 1: NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                AddressDepth -= 1: NodeId = .LeftId
            Case 19 ' FIELD can use an address directly without an explicit DEREF.
                If .LeftId < 1 Then Return 0
                If ContractNodes(.LeftId).DataTypeId And &H1E0 Then AddressDepth += 1
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If .LeftId < 1 OrElse (.DataTypeId And &H1E0) = 0 OrElse _
                   (ContractNodes(.LeftId).DataTypeId And &H1E0) = 0 Then Return 0
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If (.DataTypeId And &H1E0) = 0 OrElse Schema20Choice(.OperatorText, "|add|subtract|") = 0 Then Return 0
                NodeId = .LeftId
            Case 25 ' NIDXARRAY preserves its underlying storage expression.
                NodeId = .LeftId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    FailureText = "shared default address depth exceeded": Return 0
End Function

Private Function SharedDefaultStoreRoot(ByRef Storage As AssignmentStorage, Nodes() As Long, _
    ByRef AddressDepth As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt Identity = Storage.LeftRoot
    AddressDepth = 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "shared default store budget exceeded": Return 0
        If Identity < 1 OrElse Identity > Storage.NodeCount Then Return 0
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Identity), 4)
        If FblintTsvField(Payload, 15) <> "complete" Then Return 0
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0)), LeftId = ValLng(FblintTsvField(Payload, 13))
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        Select Case ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, 18
            If SymbolId < 1 Then Return 0
            If ContractSymbols(SymbolId).Attributes And SHARED_DEFAULT_REF_ATTRIBUTE Then
                If (ContractSymbols(SymbolId).Attributes And &H2) AndAlso _
                   ContractSymbols(ContractSymbols(SymbolId).OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return 0
                Dim As Integer AliasDepth
                SymbolId = SharedDefaultNativeRoot(SharedDefaultReferenceValue(SymbolId), AliasDepth, WorkLeft, FailureText)
                AddressDepth += AliasDepth
            End If
            Return SymbolId
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF: AddressDepth += 1
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF: AddressDepth -= 1
        Case 19
            If LeftId < 1 Then Return 0
            Dim As String Child = Schema27Value(Nodes(Storage.NodeBase + LeftId), 4)
            If ValLng(FblintTsvField(Child, 1)) And &H1E0 Then AddressDepth += 1
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If LeftId < 1 OrElse (ValLng(FblintTsvField(Payload, 1)) And &H1E0) = 0 Then Return 0
            Dim As String Child = Schema27Value(Nodes(Storage.NodeBase + LeftId), 4)
            If (ValLng(FblintTsvField(Child, 1)) And &H1E0) = 0 Then Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (ValLng(FblintTsvField(Payload, 1)) And &H1E0) = 0 Then Return 0
        Case 25
        Case Else: Return 0
        End Select
        Identity = LeftId
    Next Depth
    FailureText = "shared default store depth exceeded": Return 0
End Function

Private Function SharedDefaultValueNode(ByVal ParameterId As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt NodeId = ContractSymbols(ParameterId).DefaultNodeId
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "shared default lacks its native initializer": Return 0
    End If
    ' Unwrap exactly the parameter initializer, never a fresh aggregate value's
    ' internal field initializers. Those fields do not alias the whole default.
    If ContractNodes(NodeId).ClassId = 36 Then
        NodeId = ContractNodes(NodeId).LeftId
        If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> 38 OrElse ContractNodes(NodeId).RightId > 0 OrElse _
           EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId) <> ParameterId Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    End If
    Return NodeId
End Function

Private Function SharedDefaultPersistent(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .OriginText = "source" AndAlso _
            (.Attributes And &H2) <> 0 AndAlso (.Attributes And (&H1000 Or SHARED_DEFAULT_REF_ATTRIBUTE)) = 0
    End With
End Function

Private Function SharedDefaultEffects(Variables() As Long, Modes() As UByte, Owners() As Long, _
    Effects() As ULong, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Bound = UBound(ContractSymbols), RowIndex = Schema27First("G")
    Dim As Long BodyVariables()
    Dim As UByte RuntimeWriters()
    ReDim Variables(0 To Bound): ReDim Modes(0 To Bound): ReDim Owners(0 To Bound)
    ReDim Effects(0 To Bound): ReDim BodyVariables(0 To Bound): ReDim RuntimeWriters(0 To Bound)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default runtime identity budget exceeded": Return 0
        If SharedDefaultMidWriter(ProcedureId, FailureText) Then RuntimeWriters(ProcedureId) = 1
        If Len(FailureText) Then Return 0
    Next ProcedureId
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default signature budget exceeded": Return 0
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2)), ModeValue
        Select Case Schema27Value(RowIndex, 4)
        Case "byval": ModeValue = 1
        Case "byref": ModeValue = 2
        Case "bydesc": ModeValue = 3
        Case "vararg": ModeValue = 4
        End Select
        If ProcedureId < 1 OrElse ParameterId < 1 OrElse ModeValue = 0 Then FailureText = "shared default signature identity is invalid": Return 0
        If ContractSymbols(ProcedureId).OriginText = "source" OrElse RuntimeWriters(ProcedureId) Then
            If Modes(ParameterId) > 0 AndAlso (Modes(ParameterId) <> ModeValue OrElse Owners(ParameterId) <> ProcedureId) Then
                FailureText = "shared default signature refreshes disagree": Return 0
            End If
            Modes(ParameterId) = CUByte(ModeValue): Owners(ParameterId) = CLng(ProcedureId)
            If RuntimeWriters(ProcedureId) AndAlso Schema27Value(RowIndex, 3) = "0" Then Effects(ParameterId) Or= SharedDefaultDepthBit(1)
            Dim As LongInt VariableId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 7))
            If VariableId > 0 Then
                If (Variables(VariableId) > 0 AndAlso Variables(VariableId) <> ParameterId) OrElse _
                   (BodyVariables(ParameterId) > 0 AndAlso BodyVariables(ParameterId) <> VariableId) OrElse _
                   ContractSymbols(VariableId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   EnumCanonicalSymbolId(ContractSymbols(VariableId).OwnerId) <> ProcedureId Then
                    FailureText = "shared default body storage disagrees with its formal": Return 0
                End If
                Variables(VariableId) = CLng(ParameterId): BodyVariables(ParameterId) = CLng(VariableId)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default direct-write budget exceeded": Return 0
        If BodyVariables(ParameterId) < 1 Then Continue For
        If ContractSymbols(Owners(ParameterId)).BodyHasOpaqueCode Then Continue For
        Dim As String Flag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(BodyVariables(ParameterId))), "direct-source-write"), 4)
        If Flag <> "0" AndAlso Flag <> "1" Then FailureText = "shared default direct-write observation is missing": Return 0
        If Flag = "1" Then Effects(ParameterId) Or= SharedDefaultDepthBit(IIf(Modes(ParameterId) = 2, 1, 0))
    Next ParameterId
    Dim As AssignmentStorage Stores()
    Dim As Long StorageNodes()
    Dim As LongInt StoreCount, StorageNodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, StorageNodes(), StorageNodeCount) = 0 Then
        FailureText = "shared default assignment storage is incomplete": Return 0
    End If
    For Slot As LongInt = 1 To StoreCount
        Dim As Integer AddressDepth
        Dim As LongInt VariableId = SharedDefaultStoreRoot(Stores(Slot), StorageNodes(), AddressDepth, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If VariableId < 1 OrElse Variables(VariableId) = 0 Then Continue For
        Dim As LongInt ParameterId = Variables(VariableId)
        If ContractSymbols(Owners(ParameterId)).BodyHasOpaqueCode Then Continue For
        If Modes(ParameterId) = 2 AndAlso AddressDepth < 1 Then AddressDepth = 1
        Effects(ParameterId) Or= SharedDefaultDepthBit(AddressDepth)
    Next Slot
    Dim As UByte ActiveNodes()
    ReDim ActiveNodes(0 To UBound(ContractNodes))
    RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default phase budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
            If ContractNodes(NodeId).OwnerId <> EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2)) Then
                FailureText = "shared default native phase ownership disagrees": Return 0
            End If
            ActiveNodes(NodeId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Source access observations also cover writable intrinsic operands, such
    ' as a String field passed to MID/INPUT. Runtime lowering can replace the
    ' final ACC role with ByRef, so retain any original write observation.
    Dim As UByte WrittenBindings()
    ReDim WrittenBindings(0 To Schema27Count("B"))
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default access budget exceeded": Return 0
        Dim As LongInt BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > UBound(WrittenBindings) Then FailureText = "shared default access identity is invalid": Return 0
        If Schema20Choice(Schema27Value(RowIndex, 2), "|write|read-write|") Then WrittenBindings(BindingId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default writable binding budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If BindingId > 0 AndAlso BindingId <= UBound(WrittenBindings) AndAlso WrittenBindings(BindingId) Then
                Dim As Integer AddressDepth
                Dim As LongInt VariableId = SharedDefaultNativeRoot(Schema27Number(RowIndex, 2), AddressDepth, WorkLeft, FailureText)
                If Len(FailureText) Then Return 0
                If VariableId > 0 AndAlso Variables(VariableId) > 0 Then
                    Dim As LongInt ParameterId = Variables(VariableId)
                    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingId))), 3))
                    If EnumCanonicalSymbolId(Schema27Number(StatementRow, 4)) <> Owners(ParameterId) Then
                        FailureText = "shared default writable binding belongs to another procedure": Return 0
                    End If
                    If ContractSymbols(Owners(ParameterId)).BodyHasOpaqueCode = 0 Then
                        Dim As LongInt BoundSymbol = EnumCanonicalSymbolId(Schema27Number(Schema27Find("B", LTrim(Str(BindingId))), 1))
                        If Modes(ParameterId) = 2 AndAlso AddressDepth < 1 Then AddressDepth = 1
                        If Modes(ParameterId) = 1 AndAlso AddressDepth = 0 AndAlso _
                           (ContractSymbols(ParameterId).DataTypeId And &H1E0) AndAlso _
                           ContractSymbols(BoundSymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then AddressDepth = 1
                        Effects(ParameterId) Or= SharedDefaultDepthBit(AddressDepth)
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As SharedDefaultEdge Edges()
    Dim As LongInt EdgeCount
    ReDim Edges(0 To 31)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default call inventory budget exceeded": Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse ActiveNodes(NodeId) = 0 OrElse .LeftId > 0 Then Continue For
            If .OwnerId < 1 OrElse ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Continue For
            Dim As LongInt TargetId = EnumCanonicalSymbolId(.SymbolId), ArgumentId = .RightId
            If .CallKind <> "direct" Then
                ' Intrinsic calls retain a distinct native call-kind. Admit only
                ' the registered, signature-checked writable RTL contracts.
                If .CallKind <> "runtime" OrElse TargetId < 1 OrElse RuntimeWriters(TargetId) = 0 Then Continue For
            End If
            Do While ArgumentId > 0
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default call argument budget exceeded": Return 0
                If ContractNodes(ArgumentId).ClassId <> 22 Then FailureText = "shared default argument chain is invalid": Return 0
                Dim As LongInt ParameterId = EnumCanonicalSymbolId(ContractNodes(ArgumentId).SymbolId)
                If ParameterId > 0 AndAlso Owners(ParameterId) = TargetId AndAlso _
                   (Modes(ParameterId) = 2 OrElse (Modes(ParameterId) = 1 AndAlso (ContractSymbols(ParameterId).DataTypeId And &H1E0))) Then
                    Dim As Integer AddressDepth
                    Dim As LongInt VariableId = SharedDefaultNativeRoot(ContractNodes(ArgumentId).LeftId, AddressDepth, WorkLeft, FailureText)
                    If Len(FailureText) Then Return 0
                    If VariableId > 0 AndAlso Variables(VariableId) > 0 Then
                        Dim As LongInt CallerParameter = Variables(VariableId)
                        If Owners(CallerParameter) <> .OwnerId Then FailureText = "shared default call storage belongs to another procedure": Return 0
                        If EdgeCount > UBound(Edges) Then ReDim Preserve Edges(0 To (UBound(Edges) + 1) * 2 - 1)
                        Edges(EdgeCount).CalleeParameter = CLng(ParameterId)
                        Edges(EdgeCount).CallerParameter = CLng(CallerParameter)
                        Edges(EdgeCount).AddressDepth = AddressDepth: EdgeCount += 1
                    End If
                End If
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
        End With
    Next NodeId
    ' Propagate actual direct-call address composition to a fixed point. A
    ' ByVal local reassignment cannot write its caller's storage; only pointer
    ' dereferences propagate from a ByVal pointer signature. No depth is guessed
    ' from the ABI-lowered ARG passing-mode string.
    Dim As ULong Seeds()
    Dim As UByte Rebound()
    ReDim Seeds(0 To Bound): ReDim Rebound(0 To Bound)
    For ParameterId As LongInt = 1 To Bound
        Seeds(ParameterId) = Effects(ParameterId)
    Next ParameterId
    Dim As Integer Changed
    ' First establish possible pointer rebinding, including writes through a
    ' helper's ByRef pointer. Then recompute without assuming that a rebound
    ' ByVal pointer still addresses its incoming default. This is intentionally
    ' conservative when order/path facts cannot establish the original target.
    For Phase As Integer = 0 To 1
      If Phase = 1 Then
        For ParameterId As LongInt = 1 To Bound
            If Modes(ParameterId) = 1 AndAlso (Effects(ParameterId) And 1) Then Rebound(ParameterId) = 1
            Effects(ParameterId) = Seeds(ParameterId)
            If Rebound(ParameterId) Then Effects(ParameterId) And= 1
        Next ParameterId
      End If
      Do
        Changed = 0
        For Slot As LongInt = 0 To EdgeCount - 1
            With Edges(Slot)
                Dim As ULong Added
                For Depth As Integer = IIf(Modes(.CalleeParameter) = 1, 1, 0) To SHARED_DEFAULT_EFFECT_DEPTH
                    WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "shared default effect propagation budget exceeded": Return 0
                    If Effects(.CalleeParameter) And SharedDefaultDepthBit(Depth) Then Added Or= SharedDefaultDepthBit(Depth + .AddressDepth)
                Next Depth
                If Phase = 1 AndAlso Rebound(.CallerParameter) Then Added And= 1
                If (Effects(.CallerParameter) Or Added) <> Effects(.CallerParameter) Then
                    Effects(.CallerParameter) Or= Added: Changed = -1
                End If
            End With
        Next Slot
      Loop While Changed
    Next Phase
    Return -1
End Function

#EndIf
' end of fb_linter_shared_default_inputs.bi
