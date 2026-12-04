' Project: fb-linter large ByVal parameter policy
' File: fb_linter_large_byval_inputs.bi
' Purpose: Prove original aggregate writes and native read-only uses.
' Responsibilities: Typed storage roots, copyability and selected call contracts.
' This file intentionally does NOT infer purity from names or ABI pointer syntax.
#Ifndef FB_LINTER_LARGE_BYVAL_INPUTS_BI
#Define FB_LINTER_LARGE_BYVAL_INPUTS_BI

Const LARGE_BYVAL_WORK_LIMIT As LongInt = 64000000
Const LARGE_BYVAL_SITE_LIMIT As LongInt = 100000
Const LARGE_BYVAL_MEMBER_NODE As Integer = 19 ' AST_NODECLASS_FIELD in ast.bi.
Const LARGE_BYVAL_INDEX_NODE As Integer = 18 ' AST_NODECLASS_IDX in ast.bi.
Const LARGE_BYVAL_ARGUMENT_NODE As Integer = 22 ' AST_NODECLASS_ARG in ast.bi.
Const LARGE_BYVAL_MEMORY_NODE As Integer = 12 ' AST_NODECLASS_MEM in ast.bi.
Const LARGE_BYVAL_HAS_RTTI As LongInt = &H00400000 ' FB_SYMBSTATS_HASRTTI.

Function ParseLargeByvalLimit(ByRef OptionName As String, ByRef TextValue As String) As LongInt
    ' Layout sizes use signed 64-bit bytes. Check each decimal step before
    ' multiplying, including the maximum representable configuration value.
    Const MaximumValue As LongInt = &H7FFFFFFFFFFFFFFFll
    Dim As LongInt ResultValue
    Dim As Integer IsValid = (Len(TextValue) > 0)
    For Position As Integer = 1 To Len(TextValue)
        Dim As Integer DigitValue = Asc(Mid(TextValue, Position, 1)) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then IsValid = 0: Exit For
        If ResultValue > (MaximumValue - DigitValue) \ 10 Then IsValid = 0: Exit For
        ResultValue = ResultValue * 10 + DigitValue
    Next Position
    If IsValid = 0 Then
        Print "fb-linter: "; OptionName; " requires a non-negative 64-bit byte count: "; TextValue
        End 2
    End If
    Return ResultValue
End Function

Private Function LargeByvalTrivial(ByVal TypeId As LongInt) As Integer
    With ContractSymbols(TypeId)
        ' This is symbCompIsTrivial() from symbols/symb-comp.bas. The body
        ' PARAMVARBYVAL flag independently confirms the compiler ABI choice.
        Return .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
            .CopyConstructorId = 0 AndAlso .DestructorId = 0 AndAlso (.StatusFlags And LARGE_BYVAL_HAS_RTTI) = 0
    End With
End Function

' Original assignment trees survive self-assignment removal and compound
' lowering. Follow the destination's address, not an index used to compute it.
Private Function LargeByvalDestination(ByRef Storage As AssignmentStorage, Nodes() As Long, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Identity = Storage.LeftRoot
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse Identity < 1 OrElse Identity > Storage.NodeCount Then Return 0
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Identity), 4)
        If FblintTsvField(Payload, 15) <> "complete" Then Return 0
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0)), LeftId = ValLng(FblintTsvField(Payload, 13))
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        Select Case ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, LARGE_BYVAL_INDEX_NODE
            If SymbolId > 0 AndAlso ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Return SymbolId
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            If LeftId < 1 Then Return 0
            Dim As String InputPayload = Schema27Value(Nodes(Storage.NodeBase + LeftId), 4)
            Dim As LongInt InputClass = ValLng(FblintTsvField(InputPayload, 0))
            If InputClass = LARGE_BYVAL_MEMBER_NODE Then
                If (ValLng(FblintTsvField(InputPayload, 1)) And &H1E0) Then Return 0
            ElseIf InputClass = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt InputSymbol = EnumCanonicalSymbolId(ValLng(FblintTsvField(InputPayload, 3)))
                If InputSymbol > 0 AndAlso (ContractSymbols(InputSymbol).DataTypeId And &H1E0) Then Return 0
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If LeftId < 1 Then Return 0
            Dim As String InputPayload = Schema27Value(Nodes(Storage.NodeBase + LeftId), 4)
            If (ValLng(FblintTsvField(Payload, 1)) And &H1E0) AndAlso _
               (ValLng(FblintTsvField(InputPayload, 1)) And &H1E0) = 0 Then Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            ' Storage pointer arithmetic places the address on the left;
            ' scalar index reads on the right do not write their variables.
            If (ValLng(FblintTsvField(Payload, 1)) And &H1E0) = 0 Then Return 0
        Case LARGE_BYVAL_MEMBER_NODE, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
        Case Else: Return 0
        End Select
        Identity = LeftId
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function LargeByvalRead(ByVal StartId As LongInt, ByRef Context As ParameterApiIndex, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt NodeId = StartId
    Dim As Integer AddressValue, FieldValue
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 Then Return 0
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case LARGE_BYVAL_MEMBER_NODE
                FieldValue = -1
            Case LARGE_BYVAL_INDEX_NODE
                If .RightId = NodeId Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                AddressValue = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                ' A pointer field's value can be read to access other storage.
                ' Writing that pointee does not write this aggregate's member.
                If FieldValue AndAlso (ContractNodes(NodeId).DataTypeId And &H1E0) AndAlso AddressValue = 0 Then Return -1
                AddressValue = 0
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If FieldValue AndAlso AddressValue = 0 AndAlso (ContractNodes(NodeId).DataTypeId And &H1FF) <> 20 Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                If (.DataTypeId And &H1E0) = 0 AndAlso (.DataTypeId And 31) <> 20 AndAlso AddressValue = 0 Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .RightId <> NodeId Then Return 0
                Dim As LongInt TargetId = .LeftId
                If TargetId > 0 Then
                    Dim As LongInt TargetSymbol = EnumCanonicalSymbolId(ContractNodes(TargetId).SymbolId)
                    If TargetSymbol > 0 AndAlso (ContractSymbols(TargetSymbol).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) Then _
                        Return (ContractSymbols(TargetSymbol).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0
                End If
                Return AddressValue = 0
            Case LARGE_BYVAL_MEMORY_NODE
                Return .MemoryOperation = "move" AndAlso .RightId = NodeId
            Case LARGE_BYVAL_ARGUMENT_NODE
                Dim As LongInt FormalId = EnumCanonicalSymbolId(.SymbolId)
                If FormalId < 1 OrElse FormalId > UBound(Context.Slots) Then Return 0
                Dim As LongInt Slot = Context.Slots(FormalId)
                Dim As String ModeText = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(FormalId)), "formal-accepted-mode"), 4)
                ' THIS has no written formal-mode occurrence. Its exact G
                ' receiver identity is always ByRef; Const is in its dtype.
                If Len(ModeText) = 0 AndAlso (ContractSymbols(FormalId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM) Then
                    Dim As LongInt OwnerId = EnumCanonicalSymbolId(ContractSymbols(FormalId).OwnerId)
                    If OwnerId > 0 AndAlso ContractSymbols(OwnerId).ReceiverParameterId = FormalId Then ModeText = "2"
                End If
                If Slot > 0 AndAlso ModeText = "1" Then
                    If (ContractSymbols(FormalId).DataTypeId And &H1FF) = 20 Then Return -1
                    Return AddressValue = 0
                End If
                Return ModeText = "2" AndAlso (ContractSymbols(FormalId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0
            Case Else: Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    WorkLeft = -1: Return 0
End Function

#EndIf
' end of fb_linter_large_byval_inputs.bi
