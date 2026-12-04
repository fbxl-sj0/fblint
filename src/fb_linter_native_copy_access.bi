' Project: fb-linter native value-access infrastructure
' File: fb_linter_native_copy_access.bi
' Purpose: Qualify read-only uses of candidate value copies.
' Responsibilities: Original access roles, native mutation paths and selected const/value calls.
' This file intentionally does NOT infer hidden aliases, callee purity or whole-program effects.

#Ifndef FB_LINTER_NATIVE_COPY_ACCESS_BI
#Define FB_LINTER_NATIVE_COPY_ACCESS_BI
#Include Once "fb_linter_native_lifetime.bi"
#Include Once "fb_linter_native_argument_access.bi"
#Include Once "fb_linter_native_macro_access.bi"

Type NativeCopySourceUse
    SymbolId As LongInt
    StatementRow As LongInt
    RoleCode As UByte
End Type

Private Function NativeCopyUseSlot(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    Uses() As NativeCopySourceUse, ByVal InsertUse As Integer, _
    ByRef WorkLeft As LongInt) As LongInt
    ' Prime multipliers spread the two dense identities. Model identity bounds
    ' keep this calculation within 64 bits. At most half the table is occupied.
    Dim As LongInt Slot = (CULngInt(SymbolId) * 131071 + CULngInt(StatementRow) * 31) Mod UBound(Uses) + 1
    Do
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Uses(Slot)
            If .SymbolId = SymbolId AndAlso .StatementRow = StatementRow Then Return Slot
            If .SymbolId = 0 Then
                If InsertUse = 0 Then Return 0
                .SymbolId = SymbolId: .StatementRow = StatementRow
                Return Slot
            End If
        End With
        Slot += 1
        If Slot > UBound(Uses) Then Slot = 1
    Loop
End Function

Private Function NativeCopyReadPath(ByVal NodeId As LongInt, ByVal SourceRole As UByte, _
    NodeRoles() As UByte, Modes() As UByte, CallOwners() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer AddressTaken, PointerFieldValue, OriginalRead = (SourceRole = 1)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "copy access path budget or identity is invalid": Return 0
        End If
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId = 0 Then
            ' A ByRef role must reach its call and selected formal. A detached
            ' root proves only an ordinary read, not a read-only reference.
            Return (SourceRole = 1 AndAlso AddressTaken = 0)
        End If
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then
            FailureText = "copy access parent is unavailable": Return 0
        End If
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case 19 ' A value field retains its own original access role.
                If .LeftId <> NodeId OrElse ParentId > UBound(NodeRoles) Then Return 0
                If NodeRoles(ParentId) = 0 OrElse NodeRoles(ParentId) = 2 OrElse _
                   NodeRoles(ParentId) = 3 OrElse NodeRoles(ParentId) = 4 Then Return 0
                OriginalRead = (NodeRoles(ParentId) = 1)
                PointerFieldValue = (OriginalRead AndAlso _
                    (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0)
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .LeftId <> NodeId Then Return 0
                AddressTaken = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                Return (.RightId = NodeId AndAlso AddressTaken = 0)
            Case POINTER_FLOW_NODE_CLASS_ARGUMENT
                If .LeftId <> NodeId Then Return 0
                Dim As LongInt CallId = NativeArgumentCall(ParentId, CallOwners(), WorkLeft, FailureText)
                If CallId = 0 Then Return 0
                If ContractNodes(CallId).CallKind = "runtime" Then
                    ' Builtin source access roles distinguish print/query inputs
                    ' from assignment destinations. Generated cleanup has no
                    ' original binding and never enters this source-use walk.
                    Return OriginalRead
                End If
                Return NativeArgumentReadOnly(ParentId, CallId, AddressTaken, PointerFieldValue, Modes())
            Case FBLINT_SEMANTIC_NODE_CLASS_CALL
                ' A virtual dispatch reads the table through a separate native
                ' path. The receiver argument is checked independently below.
                If .LeftId = NodeId AndAlso .CallKind = "virtual" AndAlso .StaticTargetId > 0 Then Return -1
                Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                If .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso _
                   .LeftId = NodeId Then Return 0
                If AddressTaken Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                If .LeftId <> NodeId Then Return 0
                ' A value copy preserves a pointer field, not its pointee.
                ' Reading that pointer and then accessing pointed storage does
                ' not modify the copied object's own state. Native Const UDT
                ' fixtures compile the same operations through a Const reference.
                If PointerFieldValue AndAlso AddressTaken = 0 Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If .LeftId <> NodeId Then Return 0
            Case Else
                If AddressTaken Then Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    FailureText = "copy access path depth exceeded"
    Return 0
End Function

Private Function NativeCopySourceReceiverRole(ByVal NodeId As LongInt, NodeRoles() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As UByte
    ' Lowering a ByVal UDT formal can replace its base VAR and lose that VAR's
    ' source tag. The selected FIELD keeps its own exact occurrence. Its base
    ' evaluates the receiver; the field's role is checked by NativeCopyReadPath.
    ' This bounded value-edge walk never treats generated cleanup as a source use.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "copy source receiver budget exceeded": Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId = 0 Then Return 0
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then
            FailureText = "copy source receiver parent is invalid": Return 0
        End If
        With ContractNodes(ParentId)
            If .LeftId <> NodeId Then Return 0
            Select Case .ClassId
            Case 19 ' Native value-field node.
                If NodeRoles(ParentId) <> 0 Then Return 1
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Case Else
                Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    FailureText = "copy source receiver depth exceeded"
    Return 0
End Function

Private Function NativeCopyReadAccess(Candidates() As UByte, ReadBindings() As UByte, _
    UnsafeSymbols() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Capabilities(0 To 3) = {"lowered-ast", "formal-passing-modes", _
        "selected-call-argument-inputs", "source-call-bindings"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Capabilities(Slot)), 3) <> "available" Then
                FailureText = "copy access native call inputs are unavailable": Return 0
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt BindingCount = Schema27Count("B"), SymbolBound = UBound(ContractSymbols)
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES OrElse _
       SymbolBound <> UBound(Candidates) Then
        FailureText = "copy access inventory bounds are invalid": Return 0
    End If
    Dim As LongInt BindingSymbols(), BindingStatements(), BindingRows(), CallOwners()
    Dim As UByte Roles(), Modes(), NodeRoles(), SeenSymbols(), MacroRoles()
    ReDim BindingSymbols(0 To BindingCount), BindingStatements(0 To BindingCount), BindingRows(0 To BindingCount)
    ReDim Roles(0 To BindingCount), ReadBindings(0 To BindingCount)
    ReDim UnsafeSymbols(0 To SymbolBound), SeenSymbols(0 To SymbolBound), Modes(0 To SymbolBound)
    ReDim NodeRoles(0 To UBound(ContractNodes)), CallOwners(0 To UBound(ContractNodes))
    If NativeMacroAccessIndex(MacroRoles(), WorkLeft, FailureText) = 0 Then Return 0
    If NativeMacroAccessNodes(NodeRoles(), WorkLeft, FailureText) = 0 Then Return 0
    For SymbolId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        ' A ByRef macro role is only a candidate for the native path below.
        ' Its exact surviving node must select a const/value formal; writes,
        ' addresses, callees and unknown modes remain unsafe.
        If Candidates(SymbolId) AndAlso _
           (MacroRoles(SymbolId) And NATIVE_MACRO_ACCESS_COPY_UNSAFE) <> 0 Then _
            UnsafeSymbols(SymbolId) = 1
    Next SymbolId
    Dim As NativeCopySourceUse Uses()
    ReDim Uses(0 To BindingCount * 2 + 1)
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt ParameterId = ContractParameters(Slot).SymbolId
        If ParameterId < 1 OrElse ParameterId > SymbolBound Then
            FailureText = "copy access formal identity is invalid": Return 0
        End If
        Select Case ContractParameters(Slot).ModeText
        Case "byval": Modes(ParameterId) = 1
        Case "byref": Modes(ParameterId) = 2
        Case Else: Modes(ParameterId) = 3
        End Select
    Next Slot
    Dim As LongInt Ordinal, RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: Ordinal += 1
        If WorkLeft < 0 OrElse Ordinal > BindingCount Then
            FailureText = "copy access binding inventory is invalid": Return 0
        End If
        BindingRows(Ordinal) = RowIndex
        BindingSymbols(Ordinal) = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        BindingStatements(Ordinal) = Schema27Find("ST", Schema27Value(Schema27Find( _
            "OWN", "binding", LTrim(Str(Ordinal))), 3))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Ordinal <> BindingCount Then FailureText = "copy access binding inventory is incomplete": Return 0
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Ordinal = Schema27Number(RowIndex, 1)
        If Ordinal < 1 OrElse Ordinal > BindingCount Then FailureText = "copy access role identity is invalid": Return 0
        Dim As UByte RoleCode
        Select Case Schema27Value(RowIndex, 2)
        Case "read": RoleCode = 1
        Case "write": RoleCode = 2
        Case "read-write": RoleCode = 3
        Case "address": RoleCode = 4
        Case "byref": RoleCode = 5
        Case "callee": RoleCode = 6
        Case Else: FailureText = "copy access role is invalid": Return 0
        End Select
        If Roles(Ordinal) <> 0 AndAlso Roles(Ordinal) <> RoleCode Then
            FailureText = "copy access roles conflict": Return 0
        End If
        Roles(Ordinal) = RoleCode
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Ordinal = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = BindingSymbols(Ordinal)
        If SymbolId < 1 OrElse SymbolId > UBound(Candidates) OrElse Candidates(SymbolId) = 0 OrElse _
           Schema27Value(BindingRows(Ordinal), 2) <> "reference" Then Continue For
        If Roles(Ordinal) = 0 OrElse BindingStatements(Ordinal) = 0 Then
            FailureText = "copy access source reference is incomplete": Return 0
        End If
        If Roles(Ordinal) <> 1 AndAlso Roles(Ordinal) <> 5 Then UnsafeSymbols(SymbolId) = 1
        Dim As LongInt Slot = NativeCopyUseSlot(SymbolId, BindingStatements(Ordinal), Uses(), -1, WorkLeft)
        If Slot = 0 Then Exit For
        If Uses(Slot).RoleCode = 0 Then
            Uses(Slot).RoleCode = Roles(Ordinal)
        ElseIf Roles(Ordinal) <> 1 Then
            Uses(Slot).RoleCode = Roles(Ordinal)
        End If
    Next Ordinal
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Ordinal = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(NodeRoles) OrElse Ordinal < 1 OrElse Ordinal > BindingCount Then
                FailureText = "copy access native binding is invalid": Return 0
            End If
            If Roles(Ordinal) <> 0 Then
                If NodeRoles(NodeId) = 0 OrElse NodeRoles(NodeId) = Roles(Ordinal) Then
                    NodeRoles(NodeId) = Roles(Ordinal)
                ElseIf (NodeRoles(NodeId) = 1 AndAlso Roles(Ordinal) = 5) OrElse _
                       (NodeRoles(NodeId) = 5 AndAlso Roles(Ordinal) = 1) Then
                    NodeRoles(NodeId) = 5
                Else
                    NodeRoles(NodeId) = 3
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
        If SymbolId < 1 OrElse SymbolId > UBound(Candidates) OrElse Candidates(SymbolId) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
            "OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow = 0 Then Continue For
        Dim As UByte RoleCode = NodeRoles(NodeId)
        If RoleCode = 0 Then
            Dim As LongInt Slot = NativeCopyUseSlot(SymbolId, StatementRow, Uses(), 0, WorkLeft)
            If Slot > 0 Then
                RoleCode = Uses(Slot).RoleCode
            Else
                RoleCode = NativeCopySourceReceiverRole(NodeId, NodeRoles(), WorkLeft, FailureText)
                If Len(FailureText) Then Return 0
                If RoleCode = 0 Then Continue For
            End If
        End If
        SeenSymbols(SymbolId) = 1
        If NativeCopyReadPath(NodeId, RoleCode, NodeRoles(), Modes(), CallOwners(), WorkLeft, FailureText) = 0 Then _
            UnsafeSymbols(SymbolId) = 1
        If Len(FailureText) > 0 Then Return 0
    Next NodeId
    For Ordinal = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = BindingSymbols(Ordinal)
        If Roles(Ordinal) = 1 Then
            ReadBindings(Ordinal) = 1
        ElseIf Roles(Ordinal) = 5 AndAlso SymbolId > 0 AndAlso SymbolId <= SymbolBound AndAlso _
           SeenSymbols(SymbolId) AndAlso UnsafeSymbols(SymbolId) = 0 Then
            ReadBindings(Ordinal) = 1
        End If
    Next Ordinal
    If WorkLeft < 0 Then FailureText = "copy access index budget exceeded": Return 0
    Return -1
End Function

Private Function NativeCopyFormalParameters(ParameterIds() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim ParameterIds(0 To UBound(ContractSymbols))
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "copy formal-variable budget exceeded": Return 0
        With ContractParameters(Slot)
            If .ModeText <> "byval" AndAlso .ModeText <> "byref" Then Continue For
            Dim As LongInt VariableId = EnumCanonicalSymbolId(.VariableId)
            Dim As LongInt ParameterId = EnumCanonicalSymbolId(.SymbolId)
            If VariableId < 1 OrElse ParameterId < 1 Then Continue For
            If ContractSymbols(VariableId).ArrayRank <> 0 Then Continue For
            If ParameterIds(VariableId) <> 0 AndAlso ParameterIds(VariableId) <> ParameterId Then
                FailureText = "copy formal-variable identity conflicts": Return 0
            End If
            ParameterIds(VariableId) = ParameterId
        End With
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_native_copy_access.bi
