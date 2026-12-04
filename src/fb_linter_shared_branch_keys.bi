' Project: fb-linter common branch statements
' File: fb_linter_shared_branch_keys.bi
' Purpose: Compare selected statement trees with proven moved-local mappings.
' Responsibilities: Canonical bindings, constants, conversions and call inputs.
' This file intentionally does NOT infer equal code from source text or names.
#Ifndef FB_LINTER_SHARED_BRANCH_KEYS_BI
#Define FB_LINTER_SHARED_BRANCH_KEYS_BI

Private Function SharedBranchPart(ByRef ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

' Native roots can name a local scope or a parameter's initializer context.
' ST retains the enclosing procedure. Walk compiler owners before comparing
' these domains instead of treating their numeric identities as interchangeable.
Private Function SharedBranchNativeProcedure(ByVal OwnerId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(OwnerId)))
        If OwnerRow = 0 Then Return 0
        If Schema27Number(OwnerRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        OwnerId = Schema27Number(OwnerRow, 11)
        If OwnerId = 0 Then Return 0
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SharedBranchSymbol(ByVal SymbolId As LongInt, ByVal OwnerId As LongInt, Bindings() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
    If SymbolId = 0 Then Return "zero"
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolId < 0 OrElse SymbolId > UBound(ContractSymbols) OrElse SymbolRow = 0 OrElse _
       Schema27Number(SymbolRow, 3) <> ContractSymbols(SymbolId).ClassId Then
        FailureText = "shared branch symbol observation is missing": Return ""
    End If
    With ContractSymbols(SymbolId)
        If .CanonicalId < 1 Then FailureText = "shared branch canonical binding is missing": Return ""
        If Len(.ConstantKey) Then
            Dim As LongInt ConstantRow = Schema27Find("C", "symbol", LTrim(Str(SymbolId)))
            If Schema27Value(ConstantRow, 1) <> "symbol" OrElse _
               Schema27Value(ConstantRow, 3) + ":" + Schema27Value(ConstantRow, 4) <> .ConstantKey Then
                FailureText = "shared branch literal value is missing": Return ""
            End If
            Return "literal:" + SharedBranchPart(.ConstantKey)
        End If
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return ""
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) AndAlso _
           IfChainSymbolOwner(SymbolId, OwnerId, WorkLeft) = 0 Then Return ""
        If Bindings(.CanonicalId) > 0 Then Return LTrim(Str(Bindings(.CanonicalId)))
        Return LTrim(Str(.CanonicalId))
    End With
End Function

' Compare the selected tree, including runtime PRINT helpers. Every retained
' child keeps its statement owner. Temporary storage and opaque node classes
' cannot establish equivalence; they remain quiet. Length-prefixed values keep
' punctuation and embedded zero units distinct without reading source spelling.
Private Function SharedBranchNodeKey(ByVal NodeId As LongInt, ByVal StatementId As LongInt, _
    ByVal OwnerId As LongInt, Bindings() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) OrElse NodeRow = 0 OrElse _
       Schema27Number(NodeRow, 4) <> ContractNodes(NodeId).ClassId OrElse _
       Schema27Number(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3) <> StatementId OrElse _
       SharedBranchNativeProcedure(ContractNodes(NodeId).OwnerId, WorkLeft) <> OwnerId Then
        FailureText = "shared branch native ownership is incomplete": Return ""
    End If
    Dim As String NodeText = LTrim(Str(NodeId)), KeyText, LeftKey, RightKey
    Dim As LongInt LeftStatementId = StatementId
    If Len(Schema27Value(Schema27Find("K", "node", NodeText, "kind"), 4)) = 0 Then
        FailureText = "shared branch native kind is missing": Return ""
    End If
    With ContractNodes(NodeId)
        Dim As String SymbolKey = SharedBranchSymbol(.SymbolId, OwnerId, Bindings(), WorkLeft, FailureText)
        If Len(SymbolKey) = 0 Then Return ""
        KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + _
            LTrim(Str(.SubTypeId)) + ":" + SymbolKey
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Dim As LongInt ConstantRow = Schema27Find("C", "node", NodeText)
            If Len(.ConstantKey) = 0 OrElse Schema27Value(ConstantRow, 1) <> "node" OrElse _
               Schema27Value(ConstantRow, 3) + ":" + Schema27Value(ConstantRow, 4) <> .ConstantKey Then
                FailureText = "shared branch native constant is missing": Return ""
            End If
            KeyText += ":" + SharedBranchPart(.ConstantKey)
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, EQUIVALENT_BRANCH_NODE_OFFSET
            Dim As LongInt OffsetRow = Schema27Find("K", "node", NodeText, "byte-offset")
            If OffsetRow = 0 OrElse Schema27Value(OffsetRow, 4) <> LTrim(Str(.ByteOffset)) Then
                FailureText = "shared branch storage offset is missing": Return ""
            End If
            KeyText += ":offset:" + LTrim(Str(.ByteOffset))
        Case EQUIVALENT_BRANCH_NODE_ASSIGN, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            If .OperatorOptionsKnown = 0 OrElse _
               Schema27Number(Schema27Find("K", "node", NodeText, "operator-options"), 4) <> .OperatorOptions Then
                FailureText = "shared branch selected operator options are missing": Return ""
            End If
            KeyText += ":operator:" + SharedBranchPart(.OperatorText) + ":" + LTrim(Str(.OperatorOptions))
            If .ClassId = EQUIVALENT_BRANCH_NODE_ASSIGN Then
                If Schema20Flag(Schema27Value(Schema27Find("K", "node", NodeText, "initialization"), 4)) = 0 Then
                    FailureText = "shared branch assignment role is missing": Return ""
                End If
                KeyText += ":initialization:" + LTrim(Str(.InitializationFlag))
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Dim As String Properties(0 To 2) = {"conversion", "float-narrowing", "const-conversion"}
            For Slot As Integer = 0 To 2
                Dim As LongInt PropertyRow = Schema27Find("K", "node", NodeText, Properties(Slot))
                If Schema20Flag(Schema27Value(PropertyRow, 4)) = 0 Then
                    FailureText = "shared branch conversion flags are missing": Return ""
                End If
                KeyText += ":" + Properties(Slot) + ":" + Schema27Value(PropertyRow, 4)
            Next Slot
        Case EQUIVALENT_BRANCH_NODE_ADDROF, EQUIVALENT_BRANCH_NODE_FIELD, FBLINT_SEMANTIC_NODE_CLASS_DEREF
            KeyText += ":offset:" + LTrim(Str(.ByteOffset)) + ":" + SharedBranchPart(.OperatorText)
        Case EQUIVALENT_BRANCH_NODE_INDEX
            Dim As LongInt ScaleRow = Schema27Find("K", "node", NodeText, "index-scale")
            If Len(Schema27Value(ScaleRow, 4)) = 0 Then FailureText = "shared branch index scale is missing": Return ""
            KeyText += ":offset:" + LTrim(Str(.ByteOffset)) + ":scale:" + Schema27Value(ScaleRow, 4)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If Schema20Choice(.CallKind, "|direct|virtual|runtime|") = 0 Then Return ""
            Dim As LongInt KindRow = Schema27Find("K", "node", NodeText, "call-kind")
            Dim As LongInt CountRow = Schema27Find("K", "node", NodeText, "argument-count")
            Dim As LongInt CopyRow = Schema27Find("K", "node", NodeText, "copyback-count")
            If Schema27Value(KindRow, 4) <> .CallKind OrElse CountRow = 0 OrElse _
               Schema27Number(CopyRow, 4) < 0 Then
                FailureText = "shared branch selected call inputs are missing": Return ""
            End If
            If Schema27Number(CopyRow, 4) <> 0 Then Return ""
            Dim As LongInt ArgumentId = .RightId, ArgumentCount
            Do While ArgumentId > 0
                WorkLeft -= 1: ArgumentCount += 1
                If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
                   ArgumentCount > UBound(ContractNodes) Then WorkLeft = -1: Return ""
                If ContractNodes(ArgumentId).ClassId <> EQUIVALENT_BRANCH_NODE_ARGUMENT Then
                    FailureText = "shared branch selected call chain is incomplete": Return ""
                End If
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
            If ArgumentCount <> Schema27Number(CountRow, 4) Then
                FailureText = "shared branch selected argument count disagrees": Return ""
            End If
            KeyText += ":call:" + .CallKind + ":" + LTrim(Str(.StaticTargetId))
        Case EQUIVALENT_BRANCH_NODE_ARGUMENT
            Dim As LongInt ModeRow = Schema27Find("K", "node", NodeText, "passing-mode")
            Dim As LongInt DefaultRow = Schema27Find("K", "node", NodeText, "default-argument")
            Dim As LongInt BytesRow = Schema27Find("K", "node", NodeText, "bytes")
            If Schema20Choice(Schema27Value(ModeRow, 4), "|byval|byref|bydesc|default|") = 0 OrElse _
               Schema20Flag(Schema27Value(DefaultRow, 4)) = 0 OrElse Schema27Number(BytesRow, 4) < 0 Then
                FailureText = "shared branch argument conversion is missing": Return ""
            End If
            KeyText += ":argument:" + Schema27Value(ModeRow, 4) + ":" + Schema27Value(DefaultRow, 4) + ":" + Schema27Value(BytesRow, 4)
            If Schema27Number(DefaultRow, 4) = 1 Then
                ' Cloned optional inputs retain the formal declaration's
                ' source statement, while their native parent is this CALL.
                ' Require that independent initializer before accepting its
                ' origin; other children still belong to the current arm.
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then
                    FailureText = "shared branch default formal is missing": Return ""
                End If
                Dim As LongInt DefaultNodeId = ContractSymbols(.SymbolId).DefaultNodeId
                Dim As LongInt DefaultOwnerRow = Schema27Find("OWN", "node", LTrim(Str(DefaultNodeId)))
                LeftStatementId = Schema27Number(DefaultOwnerRow, 3)
                If DefaultNodeId < 1 OrElse Schema27Find("N", LTrim(Str(DefaultNodeId))) = 0 OrElse _
                   DefaultOwnerRow = 0 OrElse LeftStatementId < 1 Then
                    FailureText = "shared branch default initializer provenance is missing": Return ""
                End If
            End If
        Case 15
            Dim As String Edge = Schema27Value(Schema27Find("K", "node", NodeText, "result-edge"), 4)
            If Schema20Choice(Edge, "|none|left|right|") = 0 OrElse Edge <> .ResultEdge Then
                FailureText = "shared branch sequence result is missing": Return ""
            End If
            KeyText += ":result:" + Edge
        Case 24
            ' A declaration can move only after the caller has matched its
            ' complete scalar declaration and installed an explicit mapping.
            Dim As LongInt BindingId = EnumCanonicalSymbolId(.SymbolId)
            If BindingId < 1 OrElse Bindings(BindingId) < 1 Then Return ""
        Case Else: Return ""
        End Select
        LeftKey = SharedBranchNodeKey(.LeftId, LeftStatementId, OwnerId, Bindings(), WorkLeft, FailureText, Depth + 1)
        RightKey = SharedBranchNodeKey(.RightId, StatementId, OwnerId, Bindings(), WorkLeft, FailureText, Depth + 1)
    End With
    If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
    WorkLeft -= Len(KeyText) + Len(LeftKey) + Len(RightKey)
    If WorkLeft < 0 OrElse Len(KeyText) + Len(LeftKey) + Len(RightKey) > POINTER_GUARD_KEY_LIMIT Then
        WorkLeft = -1: Return ""
    End If
    Return KeyText + ":" + SharedBranchPart(LeftKey) + SharedBranchPart(RightKey)
End Function

Private Function SharedBranchStatementKey(ByVal StatementRow As LongInt, Heads() As LongInt, _
    Links() As LongInt, Bindings() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String StatementText = Schema27Value(StatementRow, 1), KeyText
    Dim As LongInt EndRow = Schema27Find("STE", StatementText), NodeId = Heads(StatementRow)
    If Schema20Choice(Schema27Value(EndRow, 2), "|call-or-assignment|declaration|") = 0 OrElse _
       Schema27Value(EndRow, 3) <> "parsed" Then Return ""
    If NodeId = 0 Then
        FailureText = "shared branch parsed statement ownership is missing": Return ""
    End If
    Do While NodeId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return ""
        Select Case ContractNodes(NodeId).ClassId
        Case 2, 9, 15, 24
        Case Else: Return ""
        End Select
        Dim As String NodeKey = SharedBranchNodeKey(NodeId, Schema27Number(StatementRow, 1), _
            Schema27Number(StatementRow, 4), Bindings(), WorkLeft, FailureText)
        If Len(NodeKey) = 0 Then Return ""
        WorkLeft -= Len(NodeKey)
        If WorkLeft < 0 OrElse Len(KeyText) + Len(NodeKey) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
        KeyText += SharedBranchPart(NodeKey)
        NodeId = Links(NodeId)
    Loop
    Return KeyText
End Function

#EndIf
' end of fb_linter_shared_branch_keys.bi
