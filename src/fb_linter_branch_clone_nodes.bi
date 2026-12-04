' Project: fb-linter
' File: fb_linter_branch_clone_nodes.bi
' Purpose: Compare selected native trees with explicit local declaration roles.
' Responsibilities: Bound symbol keys, scoped rollback and stable report order.
' This file intentionally does NOT equate external storage or guess call purity.
#Ifndef FB_LINTER_BRANCH_CLONE_NODES_BI
#Define FB_LINTER_BRANCH_CLONE_NODES_BI

Private Sub BranchCloneRollback(ByVal SavedCount As LongInt, ByRef Bodies As BranchCloneBodies)
    Do While Bodies.BoundCount > SavedCount
        Bodies.BindingKeys(Bodies.BoundSymbols(Bodies.BoundCount)) = ""
        Bodies.BoundCount -= 1
    Loop
End Sub

' Only accepted declarations create local correspondence. The path identifies
' the ordered lexical role inside the compared body, retaining shadowing. A
' global, static or reference keeps its actual storage identity. Local arrays
' retain their declared shape and compiler-selected descriptor correspondence.
Private Function BranchCloneBind(ByVal SymbolId As LongInt, ByRef PathText As String, ByRef Bodies As BranchCloneBodies) As Integer
    SymbolId = EnumCanonicalSymbolId(SymbolId)
    If SymbolId < 1 OrElse SymbolId > UBound(Bodies.BindingKeys) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> 1 OrElse .OriginText <> "source" OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP)) Then Return 0
        Dim As LongInt CleanupRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "automatic-cleanup")
        If CleanupRow < 1 OrElse Schema20Flag(Schema27Value(CleanupRow, 4)) = 0 Then
            Bodies.FailureText = "branch clone local cleanup is missing": Return 0
        End If
        Dim As String BindingKey = "local:" + PathText + ":" + EquivalentBranchPart(UCase(.NameText)) + ":" + _
            LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId)) + ":" + LTrim(Str(.ElementBytes)) + ":" + _
            LTrim(Str(.Attributes)) + ":cleanup:" + Schema27Value(CleanupRow, 4) + ":array:" + Bodies.ArrayShapes(SymbolId)
        If .ArrayRank <> 0 AndAlso Len(Bodies.ArrayShapes(SymbolId)) = 0 Then
            Bodies.FailureText = "branch clone array shape is missing": Return 0
        End If
        If Len(Bodies.BindingKeys(SymbolId)) Then Return (Bodies.BindingKeys(SymbolId) = BindingKey)
        Bodies.WorkLeft -= Len(BindingKey)
        If Bodies.WorkLeft < 0 OrElse Bodies.BoundCount >= UBound(Bodies.BoundSymbols) Then Return 0
        Bodies.BoundCount += 1: Bodies.BoundSymbols(Bodies.BoundCount) = CLng(SymbolId)
        Bodies.BindingKeys(SymbolId) = BindingKey
        Dim As LongInt DescriptorId = Bodies.DescriptorSymbols(SymbolId)
        If DescriptorId > 0 AndAlso DescriptorId <> SymbolId AndAlso Len(Bodies.BindingKeys(DescriptorId)) = 0 Then
            If Bodies.BoundCount >= UBound(Bodies.BoundSymbols) Then Return 0
            Bodies.BoundCount += 1: Bodies.BoundSymbols(Bodies.BoundCount) = CLng(DescriptorId)
            Bodies.BindingKeys(DescriptorId) = BindingKey + ":descriptor"
        End If
    End With
    Return -1
End Function

Private Function BranchCloneSymbol(ByVal SymbolId As LongInt, ByVal OwnerId As LongInt, ByRef Bodies As BranchCloneBodies, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
    If SymbolId = 0 Then Return "zero"
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse SymbolRow = 0 Then
        FailureText = "branch clone selected symbol is missing": Return ""
    End If
    With ContractSymbols(SymbolId)
        If .CanonicalId < 1 OrElse .CanonicalId > UBound(Bodies.BindingKeys) Then FailureText = "branch clone canonical binding is missing": Return ""
        If Len(.ConstantKey) Then
            Dim As LongInt ConstantRow = Schema27Find("C", "symbol", LTrim(Str(SymbolId)))
            If Schema27Value(ConstantRow, 3) + ":" + Schema27Value(ConstantRow, 4) <> .ConstantKey Then
                FailureText = "branch clone literal value is missing": Return ""
            End If
            Return "literal:" + EquivalentBranchPart(.ConstantKey)
        End If
        If Len(Bodies.BindingKeys(.CanonicalId)) Then Return Bodies.BindingKeys(.CanonicalId)
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return ""
        If .ClassId = 1 AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) AndAlso _
           IfChainSymbolOwner(SymbolId, OwnerId, WorkLeft) = 0 Then Return ""
        Return "symbol:" + LTrim(Str(.CanonicalId))
    End With
End Function

' Runtime prototypes have no source declaration statement. Their optional
' integer atoms are nevertheless retained as independent default roots. Accept
' that case only when the selected runtime formal and its cloned constant agree;
' absence of OWN alone never grants this exception to a source declaration.
Private Function BranchCloneRuntimeDefault(ByVal ArgumentId As LongInt, ByVal DefaultId As LongInt, _
    ByVal FormalRow As LongInt, ByVal FormalOwner As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 16
    If WorkLeft < 0 OrElse FormalRow = 0 OrElse FormalOwner < 1 OrElse FormalOwner > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(FormalOwner).OriginText <> "runtime" OrElse _
       ContractSymbols(FormalOwner).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       Schema27Value(FormalRow, 4) <> "byval" OrElse Schema27Value(FormalRow, 5) <> "1" Then Return 0
    Dim As LongInt ArgumentRow = Schema27Find("N", LTrim(Str(ArgumentId)))
    Dim As LongInt DefaultRow = Schema27Find("N", LTrim(Str(DefaultId)))
    Dim As LongInt CloneId = ContractNodes(ArgumentId).LeftId
    If CloneId < 1 OrElse CloneId > UBound(ContractNodes) OrElse DefaultRow = 0 Then Return 0
    Dim As LongInt CloneRow = Schema27Find("N", LTrim(Str(CloneId)))
    Dim As LongInt DefaultValue = Schema27Find("C", "node", LTrim(Str(DefaultId)))
    Dim As LongInt CloneValue = Schema27Find("C", "node", LTrim(Str(CloneId)))
    If CloneRow = 0 OrElse Schema27Rows(CloneRow).ModuleOrdinal <> Schema27Rows(DefaultRow).ModuleOrdinal OrElse _
       Schema27Number(DefaultRow, 2) <> ContractNodes(ArgumentId).SymbolId OrElse _
       Schema27Value(DefaultRow, 3) <> "root" OrElse Len(Schema27Value(DefaultRow, 12)) <> 0 OrElse _
       Schema27Number(DefaultRow, 11) <> 0 OrElse Schema27Number(CloneRow, 11) <> 0 OrElse _
       Schema27Find("OWN", "node", LTrim(Str(DefaultId))) <> 0 OrElse _
       Schema27Find("OWN", "node", LTrim(Str(CloneId))) <> 0 Then Return 0
    If ContractNodes(DefaultId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       ContractNodes(CloneId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       ContractNodes(DefaultId).SymbolId <> 0 OrElse ContractNodes(CloneId).SymbolId <> 0 OrElse _
       ContractNodes(DefaultId).SubTypeId <> 0 OrElse ContractNodes(CloneId).SubTypeId <> 0 OrElse _
       ContractNodes(DefaultId).LeftId <> 0 OrElse ContractNodes(DefaultId).RightId <> 0 OrElse _
       ContractNodes(CloneId).LeftId <> 0 OrElse ContractNodes(CloneId).RightId <> 0 OrElse _
       ContractNodes(DefaultId).DataTypeId <> ContractNodes(CloneId).DataTypeId OrElse _
       Schema20Choice(Schema27Value(DefaultValue, 3), "|signed|unsigned|") = 0 OrElse _
       Schema27Value(CloneValue, 3) <> Schema27Value(DefaultValue, 3) OrElse _
       Schema27Value(CloneValue, 4) <> Schema27Value(DefaultValue, 4) Then Return 0
    ' ARG nodes form a right-linked list below the selected CALL. Following
    ' that actual parent chain prevents borrowing another runtime's formal.
    Dim As LongInt ParentId = Schema27Number(ArgumentRow, 2), ParentDepth
    Do While ParentId > 0
        WorkLeft -= 1: ParentDepth += 1
        If WorkLeft < 0 OrElse ParentDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
        Dim As LongInt ParentRow = Schema27Find("N", LTrim(Str(ParentId)))
        If ParentRow = 0 OrElse Schema27Rows(ParentRow).ModuleOrdinal <> Schema27Rows(ArgumentRow).ModuleOrdinal Then Return 0
        If Schema27Number(ParentRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return Schema27Number(ParentRow, 9) = FormalOwner
        If Schema27Number(ParentRow, 4) <> EQUIVALENT_BRANCH_NODE_ARGUMENT Then Return 0
        ParentId = Schema27Number(ParentRow, 2)
    Loop
    Return 0
End Function

Private Function BranchCloneNodeKey(ByVal NodeId As LongInt, ByVal StatementId As LongInt, _
    ByVal OwnerId As LongInt, ByRef Bodies As BranchCloneBodies, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) OrElse NodeRow = 0 OrElse _
       Schema27Number(NodeRow, 4) <> ContractNodes(NodeId).ClassId OrElse _
       Schema27Number(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3) <> StatementId OrElse _
       SharedBranchNativeProcedure(ContractNodes(NodeId).OwnerId, WorkLeft) <> OwnerId Then
        FailureText = "branch clone native ownership is incomplete": Return ""
    End If
    Dim As String NodeText = LTrim(Str(NodeId)), KeyText, LeftKey, RightKey
    Dim As LongInt LeftStatementId = StatementId
    If Len(Schema27Value(Schema27Find("K", "node", NodeText, "kind"), 4)) = 0 Then
        FailureText = "branch clone native kind is missing": Return ""
    End If
    With ContractNodes(NodeId)
        ' Native AST_NODECLASS_NOP is an empty leaf. Some producers replace
        ' redundant descriptor initialization with these nodes before export.
        ' Do not grant the exception to an unknown node or one with children.
        If .ClassId = 0 Then
            If Schema27Value(Schema27Find("K", "node", NodeText, "kind"), 4) <> "nop" OrElse _
               .LeftId <> 0 OrElse .RightId <> 0 OrElse .SymbolId <> 0 OrElse _
               .DataTypeId <> 0 OrElse .SubTypeId <> 0 Then Return ""
            Return "nop"
        End If
        Dim As String SymbolKey = BranchCloneSymbol(.SymbolId, OwnerId, Bodies, WorkLeft, FailureText)
        If Len(SymbolKey) = 0 Then Return ""
        KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + _
            LTrim(Str(.SubTypeId)) + ":" + SymbolKey
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Dim As LongInt ConstantRow = Schema27Find("C", "node", NodeText)
            If Len(.ConstantKey) = 0 OrElse Schema27Value(ConstantRow, 1) <> "node" OrElse _
               Schema27Value(ConstantRow, 3) + ":" + Schema27Value(ConstantRow, 4) <> .ConstantKey Then
                FailureText = "branch clone native constant is missing": Return ""
            End If
            KeyText += ":" + SharedBranchPart(.ConstantKey)
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, EQUIVALENT_BRANCH_NODE_OFFSET
            Dim As LongInt OffsetRow = Schema27Find("K", "node", NodeText, "byte-offset")
            If OffsetRow = 0 OrElse Schema27Value(OffsetRow, 4) <> LTrim(Str(.ByteOffset)) Then
                FailureText = "branch clone storage offset is missing": Return ""
            End If
            KeyText += ":offset:" + LTrim(Str(.ByteOffset))
        Case EQUIVALENT_BRANCH_NODE_ASSIGN, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            If .OperatorOptionsKnown = 0 OrElse _
               Schema27Number(Schema27Find("K", "node", NodeText, "operator-options"), 4) <> .OperatorOptions Then
                FailureText = "branch clone selected operator options are missing": Return ""
            End If
            KeyText += ":operator:" + SharedBranchPart(.OperatorText) + ":" + LTrim(Str(.OperatorOptions))
            If .ClassId = EQUIVALENT_BRANCH_NODE_ASSIGN Then
                If Schema20Flag(Schema27Value(Schema27Find("K", "node", NodeText, "initialization"), 4)) = 0 Then
                    FailureText = "branch clone assignment role is missing": Return ""
                End If
                KeyText += ":initialization:" + LTrim(Str(.InitializationFlag))
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Dim As String Properties(0 To 2) = {"conversion", "float-narrowing", "const-conversion"}
            For Slot As Integer = 0 To 2
                Dim As LongInt PropertyRow = Schema27Find("K", "node", NodeText, Properties(Slot))
                If Schema20Flag(Schema27Value(PropertyRow, 4)) = 0 Then
                    FailureText = "branch clone conversion flags are missing": Return ""
                End If
                KeyText += ":" + Properties(Slot) + ":" + Schema27Value(PropertyRow, 4)
            Next Slot
        Case EQUIVALENT_BRANCH_NODE_ADDROF, EQUIVALENT_BRANCH_NODE_FIELD, FBLINT_SEMANTIC_NODE_CLASS_DEREF
            KeyText += ":offset:" + LTrim(Str(.ByteOffset)) + ":" + SharedBranchPart(.OperatorText)
        Case EQUIVALENT_BRANCH_NODE_INDEX
            Dim As LongInt ScaleRow = Schema27Find("K", "node", NodeText, "index-scale")
            If Len(Schema27Value(ScaleRow, 4)) = 0 Then FailureText = "branch clone index scale is missing": Return ""
            KeyText += ":offset:" + LTrim(Str(.ByteOffset)) + ":scale:" + Schema27Value(ScaleRow, 4)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If Schema20Choice(.CallKind, "|direct|virtual|runtime|") = 0 Then Return ""
            Dim As LongInt KindRow = Schema27Find("K", "node", NodeText, "call-kind")
            Dim As LongInt CountRow = Schema27Find("K", "node", NodeText, "argument-count")
            Dim As LongInt CopyRow = Schema27Find("K", "node", NodeText, "copyback-count")
            If Schema27Value(KindRow, 4) <> .CallKind OrElse CountRow = 0 OrElse _
               Schema27Number(CopyRow, 4) < 0 Then
                FailureText = "branch clone selected call inputs are missing": Return ""
            End If
            If Schema27Number(CopyRow, 4) <> 0 Then Return ""
            Dim As LongInt ArgumentId = .RightId, ArgumentCount
            Do While ArgumentId > 0
                WorkLeft -= 1: ArgumentCount += 1
                If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
                   ArgumentCount > UBound(ContractNodes) Then WorkLeft = -1: Return ""
                If ContractNodes(ArgumentId).ClassId <> EQUIVALENT_BRANCH_NODE_ARGUMENT Then
                    FailureText = "branch clone selected call chain is incomplete": Return ""
                End If
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
            If ArgumentCount <> Schema27Number(CountRow, 4) Then
                FailureText = "branch clone selected argument count disagrees": Return ""
            End If
            KeyText += ":call:" + .CallKind + ":" + LTrim(Str(.StaticTargetId))
        Case EQUIVALENT_BRANCH_NODE_ARGUMENT
            Dim As LongInt ModeRow = Schema27Find("K", "node", NodeText, "passing-mode")
            Dim As LongInt DefaultRow = Schema27Find("K", "node", NodeText, "default-argument")
            Dim As LongInt BytesRow = Schema27Find("K", "node", NodeText, "bytes")
            If Schema20Choice(Schema27Value(ModeRow, 4), "|byval|byref|bydesc|default|") = 0 OrElse _
               Schema20Flag(Schema27Value(DefaultRow, 4)) = 0 OrElse Schema27Number(BytesRow, 4) < 0 Then
                FailureText = "branch clone argument conversion is missing": Return ""
            End If
            KeyText += ":argument:" + Schema27Value(ModeRow, 4) + ":" + Schema27Value(DefaultRow, 4) + ":" + Schema27Value(BytesRow, 4)
            If Schema27Number(DefaultRow, 4) = 1 Then
                ' Cloned optional inputs retain the formal declaration's
                ' source statement, while their native parent is this CALL.
                ' Require that independent initializer before accepting its
                ' origin; other children still belong to the current arm.
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then
                    FailureText = "branch clone default formal is missing": Return ""
                End If
                Dim As LongInt DefaultNodeId = ContractSymbols(.SymbolId).DefaultNodeId
                Dim As LongInt DefaultOwnerRow = Schema27Find("OWN", "node", LTrim(Str(DefaultNodeId)))
                LeftStatementId = Schema27Number(DefaultOwnerRow, 3)
                If DefaultNodeId < 1 OrElse Schema27Find("N", LTrim(Str(DefaultNodeId))) = 0 Then
                    FailureText = "branch clone default initializer provenance is missing": Return ""
                End If
                ' A scalar BYREF default needs writable storage. FBC lowers it
                ' to ADDROF(temporary = default): the wrapper and temporary
                ' belong to this call, but the cloned value keeps the formal's
                ' statement. Temporary storage is already excluded from keys.
                ' Validate both domains before applying that existing exclusion.
                ' G is indexed by procedure and ordinal, not by parameter ID.
                ' The declaration remains BYREF after its lowered ARG becomes BYVAL.
                Dim As LongInt FormalOwner = ContractSymbols(.SymbolId).OwnerId
                If FormalOwner < 1 OrElse FormalOwner > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                    FailureText = "branch clone default parameter owner is missing": Return ""
                End If
                Dim As LongInt FormalRow, ParameterIndex = ContractSymbols(FormalOwner).FirstParameter - 1
                Do While ParameterIndex >= 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
                    If ParameterIndex >= ContractParameterCount OrElse ParameterIndex > UBound(ContractParameters) Then
                        FailureText = "branch clone default parameter chain is incomplete": Return ""
                    End If
                    If ContractParameters(ParameterIndex).SymbolId = .SymbolId Then
                        FormalRow = Schema27Find("G", LTrim(Str(FormalOwner)), _
                            LTrim(Str(ContractParameters(ParameterIndex).Ordinal)))
                        Exit Do
                    End If
                    ParameterIndex = ContractParameters(ParameterIndex).NextParameter - 1
                Loop
                If DefaultOwnerRow = 0 OrElse LeftStatementId < 1 Then
                    If BranchCloneRuntimeDefault(NodeId, DefaultNodeId, FormalRow, FormalOwner, WorkLeft) = 0 Then
                        FailureText = "branch clone default initializer provenance is missing": Return ""
                    End If
                End If
                If Schema27Value(FormalRow, 4) = "byref" AndAlso Schema27Value(FormalRow, 5) = "1" AndAlso _
                   .LeftId > 0 AndAlso _
                   .LeftId <= UBound(ContractNodes) AndAlso _
                   ContractNodes(.LeftId).ClassId = EQUIVALENT_BRANCH_NODE_ADDROF Then
                    Dim As LongInt WrapperId = .LeftId, AssignmentId = ContractNodes(WrapperId).LeftId
                    If AssignmentId > 0 AndAlso AssignmentId <= UBound(ContractNodes) AndAlso _
                       ContractNodes(AssignmentId).ClassId = EQUIVALENT_BRANCH_NODE_ASSIGN Then
                        Dim As LongInt TemporaryId = ContractNodes(AssignmentId).LeftId
                        Dim As LongInt ValueId = ContractNodes(AssignmentId).RightId
                        If TemporaryId > 0 AndAlso TemporaryId <= UBound(ContractNodes) AndAlso _
                           ValueId > 0 AndAlso ValueId <= UBound(ContractNodes) AndAlso _
                           ContractNodes(TemporaryId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                            Dim As LongInt TemporarySymbol = ContractNodes(TemporaryId).SymbolId
                            If TemporarySymbol > 0 AndAlso TemporarySymbol <= UBound(ContractSymbols) AndAlso _
                               ContractSymbols(TemporarySymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                               (ContractSymbols(TemporarySymbol).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then
                                Dim As LongInt CallerNodes(0 To 2) = {WrapperId, AssignmentId, TemporaryId}
                                For CallerSlot As Integer = 0 To 2
                                    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
                                    Dim As LongInt CallerNodeId = CallerNodes(CallerSlot)
                                    Dim As LongInt CallerNodeRow = Schema27Find("N", LTrim(Str(CallerNodeId)))
                                    Dim As LongInt CallerOwnerRow = Schema27Find("OWN", "node", LTrim(Str(CallerNodeId)))
                                    If CallerNodeRow = 0 OrElse CallerOwnerRow = 0 OrElse _
                                       Schema27Number(CallerNodeRow, 4) <> ContractNodes(CallerNodeId).ClassId OrElse _
                                       Schema27Number(CallerOwnerRow, 3) <> StatementId OrElse _
                                       Len(Schema27Value(Schema27Find("K", "node", LTrim(Str(CallerNodeId)), "kind"), 4)) = 0 OrElse _
                                       SharedBranchNativeProcedure(ContractNodes(CallerNodeId).OwnerId, WorkLeft) <> OwnerId Then
                                        FailureText = "branch clone default temporary ownership is incomplete": Return ""
                                    End If
                                Next CallerSlot
                                If ContractNodes(AssignmentId).OperatorOptionsKnown = 0 OrElse _
                                   Schema27Number(Schema27Find("K", "node", LTrim(Str(AssignmentId)), "operator-options"), 4) <> _
                                   ContractNodes(AssignmentId).OperatorOptions OrElse _
                                   Schema20Flag(Schema27Value(Schema27Find("K", "node", LTrim(Str(AssignmentId)), "initialization"), 4)) = 0 Then
                                    FailureText = "branch clone default temporary initialization is incomplete": Return ""
                                End If
                                Dim As String TemporaryKey = BranchCloneSymbol(TemporarySymbol, OwnerId, Bodies, WorkLeft, FailureText)
                                If Len(FailureText) Then Return ""
                                If Len(TemporaryKey) Then
                                    FailureText = "branch clone default temporary binding disagrees": Return ""
                                End If
                                BranchCloneNodeKey(ValueId, LeftStatementId, _
                                    OwnerId, Bodies, WorkLeft, FailureText, Depth + 3)
                                Return ""
                            End If
                        End If
                    End If
                End If
            End If
        Case 15
            Dim As String Edge = Schema27Value(Schema27Find("K", "node", NodeText, "result-edge"), 4)
            If Schema20Choice(Edge, "|none|left|right|") = 0 OrElse Edge <> .ResultEdge Then
                FailureText = "branch clone sequence result is missing": Return ""
            End If
            KeyText += ":result:" + Edge
        Case 12
            Dim As LongInt OperationRow = Schema27Find("K", "node", NodeText, "memory-operation")
            Dim As LongInt BytesRow = Schema27Find("K", "node", NodeText, "bytes")
            If OperationRow = 0 OrElse BytesRow = 0 OrElse Schema27Value(OperationRow, 4) <> .MemoryOperation OrElse _
               Schema27Number(BytesRow, 4) <> .MemoryBytes Then
                FailureText = "branch clone native memory operation is missing": Return ""
            End If
            KeyText += ":memory:" + .MemoryOperation + ":" + LTrim(Str(.MemoryBytes))
            If .MemoryOperation = "fill" Then
                Dim As LongInt FillRow = Schema27Find("K", "node", NodeText, "fill-byte")
                If FillRow = 0 OrElse Schema27Number(FillRow, 4) <> .FillByte Then
                    FailureText = "branch clone native fill value is missing": Return ""
                End If
                KeyText += ":fill:" + LTrim(Str(.FillByte))
            End If
        Case 24
            ' A declaration can move only after the caller has matched its
            ' complete scalar declaration and installed an explicit mapping.
            Dim As LongInt BindingId = EnumCanonicalSymbolId(.SymbolId)
            If BindingId < 1 OrElse Len(Bodies.BindingKeys(BindingId)) = 0 Then Return ""
        Case Else: Return ""
        End Select
        LeftKey = BranchCloneNodeKey(.LeftId, LeftStatementId, OwnerId, Bodies, WorkLeft, FailureText, Depth + 1)
        RightKey = BranchCloneNodeKey(.RightId, StatementId, OwnerId, Bodies, WorkLeft, FailureText, Depth + 1)
    End With
    If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
    WorkLeft -= Len(KeyText) + Len(LeftKey) + Len(RightKey)
    If WorkLeft < 0 OrElse Len(KeyText) + Len(LeftKey) + Len(RightKey) > BRANCH_CLONE_BODY_KEY_LIMIT Then
        WorkLeft = -1: Return ""
    End If
    Return KeyText + ":" + SharedBranchPart(LeftKey) + SharedBranchPart(RightKey)
End Function

Private Function BranchCloneSort(Pending() As FormalSpanFinding, ByVal CountValue As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If CountValue < 2 Then Return -1
    Dim As FormalSpanFinding Sorted()
    ReDim Sorted(0 To CountValue - 1)
    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < CountValue
        Dim As LongInt StartSlot
        Do While StartSlot < CountValue
            Dim As LongInt MiddleSlot = StartSlot + MergeWidth, EndSlot = MiddleSlot + MergeWidth
            If MiddleSlot > CountValue Then MiddleSlot = CountValue
            If EndSlot > CountValue Then EndSlot = CountValue
            Dim As LongInt LeftSlot = StartSlot, RightSlot = MiddleSlot
            For OutputSlot As LongInt = StartSlot To EndSlot - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer TakeLeft = (RightSlot >= EndSlot)
                If LeftSlot < MiddleSlot AndAlso RightSlot < EndSlot Then
                    If Pending(LeftSlot).Path <> Pending(RightSlot).Path Then
                        TakeLeft = (Pending(LeftSlot).Path < Pending(RightSlot).Path)
                    ElseIf Pending(LeftSlot).LineNumber <> Pending(RightSlot).LineNumber Then
                        TakeLeft = (Pending(LeftSlot).LineNumber < Pending(RightSlot).LineNumber)
                    Else
                        TakeLeft = (Pending(LeftSlot).ColumnNumber <= Pending(RightSlot).ColumnNumber)
                    End If
                End If
                If TakeLeft Then
                    Sorted(OutputSlot) = Pending(LeftSlot): LeftSlot += 1
                Else
                    Sorted(OutputSlot) = Pending(RightSlot): RightSlot += 1
                End If
            Next OutputSlot
            StartSlot = EndSlot
        Loop
        For Slot As LongInt = 0 To CountValue - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Pending(Slot) = Sorted(Slot)
        Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_branch_clone_nodes.bi
