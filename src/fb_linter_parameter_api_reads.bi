' Project: fb-linter
' File: fb_linter_parameter_api_reads.bi
' Purpose: Prove const-correct reads of compiler-owned BYREF values.
' Responsibilities: Native use paths, selected formals, signatures and reference closure.
' This file intentionally does NOT infer uses from physical lines or certify
' arbitrary callee effects. Unknown uses prevent the recommendation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_API_READS_BI
#Define FB_LINTER_PARAMETER_API_READS_BI
#Include Once "fb_linter_native_argument_access.bi"

' Bound parent walks independently of the accepted model's total node count.
Const PARAMETER_API_READ_DEPTH_LIMIT As LongInt = 16384

Private Function ParameterApiPrivate(ByVal ProcedureId As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        Return ((.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) <> 0 AndAlso _
            (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) = 0 AndAlso _
            (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED Or _
             FBLINT_SEMANTIC_PROC_ATTRIB_METHOD)) = 0 AndAlso .BodyHasOpaqueCode = 0 AndAlso _
            Len(.AliasText) = 0 AndAlso Len(.BodySourcePath) > 0)
    End With
End Function

Private Function ParameterApiReadArgument(ByVal ArgumentId As LongInt, ByVal AddressTaken As Integer, _
    ByVal PointerValue As Integer, Modes() As UByte, CallOwners() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt CallId = NativeArgumentCall(ArgumentId, CallOwners(), WorkLeft, FailureText)
    If CallId = 0 OrElse Len(FailureText) Then Return 0
    If NativeArgumentReadOnly(ArgumentId, CallId, AddressTaken, PointerValue, Modes()) Then Return -1
    Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
    If FormalId < 1 OrElse FormalId > UBound(Modes) OrElse _
       ContractSymbols(FormalId).OwnerId <> ContractNodes(CallId).SymbolId OrElse _
       Schema27Property(LTrim(Str(CallId)), "copyback-count") <> "0" Then Return 0
    ' Const ByRef of a pointer protects that pointer slot. The shared receiver
    ' helper intentionally distinguishes pointee constness for other policies;
    ' this rule instead reviews mutability of the referenced value itself.
    Return (Modes(FormalId) = 2 AndAlso _
        (ContractSymbols(FormalId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0)
End Function

Private Function ParameterApiReadPath(ByVal NodeId As LongInt, ByVal ProcedureId As LongInt, _
    ByVal VariableId As LongInt, Modes() As UByte, CallOwners() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DataTypeId = ContractSymbols(VariableId).DataTypeId
    ' Match FBC typeAddrOf, including pointer depth and every Const level.
    ' OR-ing one pointer bit would misidentify a ByRef pointer as one level.
    Dim As LongInt AddressType = (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK) Or _
        ((DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) + _
         (1 Shl FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION)) Or _
        ((DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_CONST_MASK) Shl 1) Or _
        (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK)
    If ContractNodes(NodeId).OwnerId <> ProcedureId OrElse ContractNodes(NodeId).DataTypeId <> AddressType Then Return 0
    Dim As Integer AddressTaken = -1
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) Then
        With ContractNodes(ParentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso .LeftId = NodeId Then
                If .DataTypeId = DataTypeId AndAlso .SubTypeId = ContractSymbols(VariableId).SubTypeId Then
                    AddressTaken = 0: NodeId = ParentId
                Else
                    ' A direct record field lowers as FIELD(DEREF(receiver)).
                    ' Its DEREF has the field's type, rather than the record's.
                    Dim As LongInt FieldNode = .ParentId
                    If FieldNode < 1 OrElse FieldNode > UBound(ContractNodes) Then Return 0
                    Dim As LongInt FieldId = ContractNodes(FieldNode).SymbolId
                    If ContractNodes(FieldNode).ClassId <> 19 OrElse ContractNodes(FieldNode).LeftId <> ParentId OrElse _
                       FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
                    If (DataTypeId And &H1FF) <> 20 OrElse ContractSymbols(FieldId).OwnerId <> _
                       ContractSymbols(VariableId).SubTypeId Then Return 0
                    AddressTaken = 0: NodeId = FieldNode
                End If
            End If
        End With
    End If
    For Depth As LongInt = 1 To PARAMETER_API_READ_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only parent budget exceeded": Return 0
        ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        With ContractNodes(ParentId)
            If .OwnerId <> ProcedureId Then Return 0
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                Return (AddressTaken = 0 AndAlso .RightId = NodeId AndAlso .OperatorText = "assign" AndAlso _
                    Schema27Value(Schema27Find("N", LTrim(Str(ParentId))), 7) = "builtin")
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                If AddressTaken OrElse Schema27Value(Schema27Find("N", LTrim(Str(ParentId))), 7) <> "builtin" Then Return 0
                ' Compound updates can survive as an in-place operation,
                ' without an enclosing assignment. Its left operand is written.
                If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .LeftId = NodeId AndAlso _
                   .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then Return 0
                Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If .LeftId <> NodeId Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                ' Reading a pointer slot can access writable pointee storage.
                ' Const on this parameter does not make that pointee immutable.
                Return (AddressTaken = 0 AndAlso .LeftId = NodeId AndAlso _
                    (ContractNodes(NodeId).DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0)
            Case 19 ' FBC AST_NODECLASS_FIELD, preserving actual member identity.
                If AddressTaken OrElse .LeftId <> NodeId Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .LeftId <> NodeId Then Return 0
                AddressTaken = -1
            Case POINTER_FLOW_NODE_CLASS_ARGUMENT
                If .LeftId <> NodeId Then Return 0
                Return ParameterApiReadArgument(ParentId, AddressTaken, _
                    (ContractNodes(NodeId).DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0, _
                    Modes(), CallOwners(), WorkLeft, FailureText)
            Case Else
                Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    FailureText = "API read-only parent depth exceeded": Return 0
End Function

Private Function CollectParameterApiReads(ByRef Context As ParameterApiIndex, ReadOnlyFlags() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Variables(), References(), Reads()
    Dim As UByte UnsafeUses(), Modes()
    Dim As Integer EscapedProcedures()
    Dim As LongInt CallOwners()
    Dim As LongInt SymbolBound = UBound(Context.Slots)
    ReDim Variables(0 To SymbolBound): ReDim References(0 To SymbolBound)
    ReDim Reads(0 To SymbolBound): ReDim UnsafeUses(0 To SymbolBound): ReDim ReadOnlyFlags(0 To SymbolBound)
    ReDim Modes(0 To SymbolBound): ReDim EscapedProcedures(0 To SymbolBound)
    ReDim CallOwners(0 To UBound(ContractNodes))
    UnusedArgumentCallbackTargets EscapedProcedures(), WorkLeft
    ' OFFSET observations survive even when an address is folded out of the
    ' executable AST. A callback's established mutable signature remains fixed.
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "API callback budget exceeded": Return 0
        If Schema27Number(RowIndex, 8) = 23 Then
            Dim As LongInt TargetId = ParameterApiCanonical(Schema27Number(RowIndex, 13))
            If TargetId > 0 AndAlso ContractSymbols(TargetId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then EscapedProcedures(TargetId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "API formal modes exceed work budget": Return 0
        With ContractParameters(Slot)
            Dim As LongInt FormalId = ParameterApiCanonical(.SymbolId)
            If FormalId < 1 OrElse FormalId > SymbolBound Then FailureText = "API selected formal identity is unavailable": Return 0
            If .ModeText = "byval" Then Modes(FormalId) = 1
            If .ModeText = "byref" Then Modes(FormalId) = 2
        End With
    Next Slot
    For ParameterId As LongInt = 1 To SymbolBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only formal budget exceeded": Return 0
        Dim As LongInt Slot = Context.Slots(ParameterId)
        If Slot = 0 OrElse ParameterApiPrivate(Context.Owners(ParameterId)) = 0 OrElse _
           EscapedProcedures(Context.Owners(ParameterId)) Then Continue For
        With ContractParameters(Slot - 1)
            If .ModeText <> "byref" OrElse .VariableId = 0 OrElse .DescriptorRank <> 0 Then Continue For
            If .VariableId < 1 OrElse .VariableId > SymbolBound Then FailureText = "API body variable is unavailable": Return 0
            With ContractSymbols(.VariableId)
                If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 OrElse _
                   (.DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 OrElse .ArrayRank <> 0 Then Continue For
                Dim As LongInt BaseType = .DataTypeId And &H1FF
                If FblintSemanticCompilerNumericTypeCode(.DataTypeId) = 0 AndAlso _
                   (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) = 0 AndAlso _
                   BaseType <> 10 AndAlso BaseType <> 17 AndAlso BaseType <> 18 AndAlso BaseType <> 20 Then Continue For
            End With
            Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(.VariableId)), "direct-source-write"), 4)
            If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then FailureText = "API read-only write observation is unavailable": Return 0
            If WriteFlag = "1" Then Continue For
            If Variables(.VariableId) <> 0 Then FailureText = "API body variable belongs to repeated formals": Return 0
            Variables(.VariableId) = ParameterId
        End With
    Next ParameterId
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only binding budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 1))
            If SymbolId > 0 AndAlso SymbolId <= SymbolBound Then
                If Variables(SymbolId) > 0 Then References(Variables(SymbolId)) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A generated identifier can have no editable token extent. FBC then
    ' emits a distinct symbol reference origin instead of a B occurrence.
    ' Count that receipt once so an erased or unevaluated macro use cannot
    ' disappear from the same closure that protects physical references.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only macro reference budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
            If SymbolId > 0 AndAlso SymbolId <= SymbolBound Then
                If Variables(SymbolId) > 0 Then References(Variables(SymbolId)) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only AST budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then FailureText = "API read-only AST is unavailable": Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso .SymbolId > 0 Then
                If .SymbolId > SymbolBound Then FailureText = "API read-only variable identity is invalid": Return 0
                Dim As LongInt ParameterId = Variables(.SymbolId)
                If ParameterId > 0 Then
                    Reads(ParameterId) += 1
                    If ParameterApiReadPath(NodeId, Context.Owners(ParameterId), .SymbolId, Modes(), CallOwners(), WorkLeft, FailureText) = 0 Then UnsafeUses(ParameterId) = 1
                    If Len(FailureText) Then Return 0
                    If WorkLeft < 0 Then FailureText = "API read-only parent traversal exceeds work budget": Return 0
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ParameterId As LongInt = 1 To SymbolBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API read-only closure exceeds work budget": Return 0
        ' Count every compiler binding, including generated and included uses.
        ' Unevaluated or erased inputs without an observed read path stay quiet.
        If Reads(ParameterId) > 0 AndAlso Reads(ParameterId) = References(ParameterId) AndAlso _
           UnsafeUses(ParameterId) = 0 Then
            Dim As LongInt DeclarationRow = Context.Declarations(ParameterId)
            Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(DeclarationRow, 1), "range")
            If DeclarationRow = 0 OrElse LocationRow = 0 Then
                FailureText = "API read-only formal report observation is unavailable": Return 0
            End If
            ' A generated formal without a mapped declaration has no precise
            ' edit/review site. Follow the upstream expansion exclusion; do
            ' not publish a plausible warning at invented line zero.
            If Schema27Value(LocationRow, 11) = "mapped" Then ReadOnlyFlags(ParameterId) = 1
        End If
    Next ParameterId
    Return -1
End Function

#EndIf
' end of fb_linter_parameter_api_reads.bi
