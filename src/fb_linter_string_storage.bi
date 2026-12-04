' Project: fb-linter
' File: fb_linter_string_storage.bi
' Purpose: Associate parsed character-buffer borrows with local descriptors.
' Responsibilities: Canonical scalar owners, surviving nodes and exact runtimes.
' This file intentionally does NOT infer aliases from names or character values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_STORAGE_BI
#Define FB_LINTER_STRING_STORAGE_BI

Function StringStorageOwner(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 0 Then Return 0
        If (.Attributes And (CONTRACT_SYMBOL_ATTRIB_REF Or &H10000 Or &H4000)) <> 0 Then Return 0
        Select Case .DataTypeId And &H1FF
        Case 4, 7, 17, 18, 26 ' ZString, WString, String, fixed String and UString.
            Return -1
        End Select
        Return 0
    End With
End Function

Sub StringStorageBorrowIndex(NodeOwners() As LongInt, Unevaluated() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), Aliases(), ExpressionOwners()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim ExpressionOwners(0 To MaxExpressionId)
    ReDim NodeOwners(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-address-kind" AndAlso _
           Schema27Value(RowIndex, 4) = "strptr" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If Unevaluated(ExpressionId) = 0 Then
                ' Positive IDs identify local storage. Minus one denotes a
                ' compiler temporary whose lifetime ends with its full expression.
                If Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-temporary"), 4) = "1" Then
                    ExpressionOwners(ExpressionId) = -1
                Else
                    Dim As LongInt InputRow = NumericUngroup(Schema27Find("E", Schema27Value(Schema27Find("K", _
                        "expression", IdentityText, "pointer-address-operand"), 4)), WorkLeft)
                    If Schema27Number(InputRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                        Dim As LongInt OwnerId = ContractResolveSymbol(Schema27Number(InputRow, 13), Aliases(), WorkLeft)
                        If StringStorageOwner(OwnerId) Then ExpressionOwners(ExpressionId) = OwnerId
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt OwnerId = ExpressionOwners(Schema27Number(RowIndex, 4))
            If OwnerId <> 0 Then NodeOwners(NodeId) = OwnerId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Function StringStorageBorrowBase(ByVal NodeId As LongInt, NodeOwners() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        If NodeOwners(NodeId) <> 0 Then Return NodeOwners(NodeId)
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If (.DataTypeId And &H1E0) = 0 OrElse (.OperatorText <> "add" AndAlso .OperatorText <> "subtract") Then Return 0
                NodeId = .LeftId
            Case Else
                Return 0
            End Select
        End With
    Loop
    Return 0
End Function

Function StringStorageDescriptor(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then NodeId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    If (ContractNodes(NodeId).DataTypeId And &H1FF) <> 17 AndAlso _
       (ContractNodes(NodeId).DataTypeId And &H1FF) <> 26 Then Return 0
    Dim As LongInt OwnerId = ContractNodes(NodeId).SymbolId
    If StringStorageOwner(OwnerId) Then Return OwnerId
    Return 0
End Function

Function StringStorageRuntime(ByVal NodeId As LongInt) As Integer
    ' Classification: 1 can replace a buffer, 2 swaps both descriptors,
    ' 3 is a known in-place write. Zero supplies no descriptor effect proof.
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            ' These native interfaces can replace a dynamic buffer or swap its
            ' descriptor. MID assignment and fixed-storage copies do not prove
            ' relocation; a merely writable unknown interface proves no write.
            Select Case .AliasText
            Case "fb_StrInit", "fb_StrAssign", "fb_StrConcatAssign", "fb_StrConcatByref", "fb_StrDelete", "fb_WstrAssignToA", _
                 "fb_WstrAssignToA_Init", "fb_UStrInit", "fb_UStrAssign", "fb_UStrConcatAssign", _
                 "fb_UStrAssignMid", "fb_UStrSetIndex", "fb_UStrLset", "fb_UStrRset": Return 1
            Case "fb_StrSwap": Return 2
            Case "fb_StrAssignMid", "fb_StrLeftSelf", "fb_WstrLeftSelf", "fb_UStrLeftSelf": Return 3
            End Select
        End With
    End With
    Return 0
End Function

#EndIf
' end of fb_linter_string_storage.bi
