' Project: fb-linter
' File: fb_linter_literal_buffer_write_rules.bi
' Purpose: Review immutable literal buffers supplied to observed writers.
' Responsibilities: Selected memory APIs and unchanged pointer formals in bodies.
' This file intentionally does NOT derive write effects from names or signatures.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LITERAL_BUFFER_WRITE_RULES_BI
#Define FB_LINTER_LITERAL_BUFFER_WRITE_RULES_BI

' -------------------------------------------------------------------------
' Literal addresses and direct pointer values
' -------------------------------------------------------------------------

Private Function LiteralBufferAddress(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If (.DataTypeId And &H1E0) = 0 Then Return 0
            Return LiteralBufferAddress(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Dim As LongInt ChildId = .LeftId
            If ChildId < 1 Then Return 0
            If ContractNodes(ChildId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then _
                Return LiteralBufferAddress(ContractNodes(ChildId).LeftId, WorkLeft, Depth + 1)
            Dim As LongInt SymbolId = ContractNodes(ChildId).SymbolId
            If ContractNodes(ChildId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
            Return ((ContractSymbols(SymbolId).Attributes And &H400) <> 0)
        Case 23 ' AST OFFSET retains the compiler's literal-storage symbol.
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
            Return ((ContractSymbols(SymbolId).Attributes And &H400) <> 0)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (.DataTypeId And &H1E0) = 0 OrElse (.OperatorText <> "add" AndAlso .OperatorText <> "subtract") Then Return 0
            Return LiteralBufferAddress(.LeftId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function LiteralBufferPointerVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                If (.DataTypeId And &H1E0) <> 0 AndAlso .ByteOffset = 0 Then Return .SymbolId
                Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If (.DataTypeId And &H1E0) = 0 Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If (.DataTypeId And &H1E0) = 0 OrElse (.OperatorText <> "add" AndAlso .OperatorText <> "subtract") Then Return 0
            Case Else: Return 0
            End Select
            NodeId = .LeftId
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function LiteralBufferWriteCall(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer OperationKind = MemoryRawOperation(CallId)
    If OperationKind > 0 Then
        Dim As LongInt SizeId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 2, WorkLeft), WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(SizeId, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
        Return -1
    End If
    Return (StringStorageRuntime(CallId) <> 0)
End Function

' -------------------------------------------------------------------------
' Observed source-body effects
' -------------------------------------------------------------------------

' A BYVAL pointer formal is a local copy of the caller's address. Direct
' reassignment or exposing that copy's address makes its later pointee writes
' unknown. Unseen callees, indirect calls, aliases and assembly do not supply
' a write proof. Branch-dependent writes remain possible writes, not promises
' that every execution reaches them.
Sub RunLiteralBufferWriteChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-STR-011", "str") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As UByte Eligible(), Changed(), Written(), Pending()
    ReDim Eligible(0 To UBound(ContractSymbols))
    ReDim Changed(0 To UBound(ContractSymbols))
    ReDim Written(0 To UBound(ContractSymbols))
    ReDim Pending(0 To UBound(ContractNodes))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        With ContractParameters(ParameterIndex)
            Dim As LongInt VariableId = .VariableId
            If .ModeText <> "byval" OrElse VariableId < 1 OrElse VariableId > UBound(Eligible) Then Continue For
            Dim As LongInt OwnerId = ContractSymbols(VariableId).OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(Eligible) Then Continue For
            If (ContractSymbols(VariableId).DataTypeId And &H1E0) <> 0 AndAlso _
               ContractSymbols(OwnerId).BodyHasOpaqueCode = 0 Then Eligible(VariableId) = 1
        End With
    Next ParameterIndex
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt TargetId, VariableId
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                TargetId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If TargetId > 0 AndAlso ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    VariableId = ContractNodes(TargetId).SymbolId
                    If VariableId > 0 Then Changed(VariableId) = 1
                End If
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                TargetId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If TargetId > 0 AndAlso ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    VariableId = ContractNodes(TargetId).SymbolId
                    If VariableId > 0 Then Changed(VariableId) = 1
                End If
                TargetId = 0
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then TargetId = .LeftId
            Case 23 ' Taking a lowered formal-storage address also exposes its copy.
                VariableId = .SymbolId
                If VariableId > 0 Then Changed(VariableId) = 1
            Case FBLINT_SEMANTIC_NODE_CLASS_CALL
                If LiteralBufferWriteCall(NodeId, WorkLeft) Then
                    Dim As LongInt DestinationId = MemorySizeArgument(NodeId, 0, WorkLeft)
                    VariableId = LiteralBufferPointerVariable(DestinationId, WorkLeft)
                    If VariableId > 0 Then Written(VariableId) = 1
                End If
            End Select
        End With
        TargetId = MemorySemanticUnwrap(TargetId, WorkLeft)
        If TargetId > 0 Then
            Select Case ContractNodes(TargetId).ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                VariableId = ContractNodes(TargetId).SymbolId
                If VariableId > 0 Then Changed(VariableId) = 1
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                VariableId = LiteralBufferPointerVariable(ContractNodes(TargetId).LeftId, WorkLeft)
                If VariableId > 0 Then Written(VariableId) = 1
            End Select
        End If
    Next NodeId
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        If LiteralBufferWriteCall(CallId, WorkLeft) Then
            If LiteralBufferAddress(MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft) Then Pending(CallId) = 1
        End If
        If ContractNodes(CallId).CallKind <> "direct" Then Continue For
        Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
        Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
        Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount AndAlso WorkLeft >= 0
            WorkLeft -= 1
            With ContractParameters(ParameterIndex)
                Dim As LongInt VariableId = .VariableId
                If VariableId > 0 AndAlso VariableId <= UBound(Eligible) Then
                    If Eligible(VariableId) AndAlso Written(VariableId) AndAlso Changed(VariableId) = 0 Then
                        Dim As LongInt ValueId = ContractCallArgument(CallId, .SymbolId, WorkLeft)
                        If LiteralBufferAddress(ValueId, WorkLeft) Then Pending(CallId) = 1
                    End If
                End If
                ParameterIndex = .NextParameter - 1
            End With
        Loop
    Next CallId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: literal buffer write traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For CallId As LongInt = 1 To UBound(Pending)
        If Pending(CallId) Then MemorySemanticReport RootPath, CallId, "FBL-STR-011", _
            "immutable literal storage is supplied to a selected memory writer or a callee with an observed direct pointee write.", "str"
    Next CallId
End Sub

#EndIf
' end of fb_linter_literal_buffer_write_rules.bi
