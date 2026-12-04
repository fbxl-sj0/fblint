' Project: fb-linter
' File: fb_linter_memory_family_rules.bi
' Purpose: Review stable local allocation and release families.
' Responsibilities: Parsed New/Delete selections, typed cleanup and local uses.
' This file intentionally does NOT infer heap aliases or all-path destruction.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMORY_FAMILY_RULES_BI
#Define FB_LINTER_MEMORY_FAMILY_RULES_BI

Type MemoryFamilyOwner
    InitializerId As LongInt
    Family As Integer
    Managed As Integer
    HasOtherWrite As Integer
    Escapes As Integer
    HasDestruction As Integer
    PlacementOperand As LongInt
End Type

' Family codes describe the parsed operation: raw storage, scalar New and
' array New. Placement construction supplies no allocation ownership here.
Const MEMORY_FAMILY_RAW As Integer = 1
Const MEMORY_FAMILY_SCALAR As Integer = 2
Const MEMORY_FAMILY_ARRAY As Integer = 3
Const MEMORY_FAMILY_PLACEMENT As Integer = 4

Function MemoryFamilyValue(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                NodeId = .LeftId
            Case 15 ' LINK retains the compiler-selected result child.
                Select Case .ResultEdge
                Case "left": NodeId = .LeftId
                Case "right": NodeId = .RightId
                Case Else: Return 0
                End Select
            Case Else
                Return NodeId
            End Select
        End With
    Loop
    Return 0
End Function

Function MemoryFamilyReceiver(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, FBLINT_SEMANTIC_NODE_CLASS_DEREF
                NodeId = .LeftId
            Case Else
                Return MemorySemanticVariable(NodeId, WorkLeft)
            End Select
        End With
    Loop
    Return 0
End Function

Sub MemoryFamilyInitializers(Owners() As MemoryFamilyOwner, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
           ContractNodes(NodeId).InitializationFlag = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt SymbolId = MemorySemanticVariable(ContractNodes(NodeId).LeftId, WorkLeft)
        If SymbolId = 0 Then Continue For
        Dim As LongInt ValueId = MemoryFamilyValue(ContractNodes(NodeId).RightId, WorkLeft)
        If ValueId = 0 Then Continue For
        Dim As Integer Family
        If MemorySemanticCall(ValueId) = 1 OrElse MemorySizeReallocation(ValueId) Then
            Family = MEMORY_FAMILY_RAW
        ElseIf ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As String TemporaryId = LTrim(Str(ContractNodes(ValueId).SymbolId))
            Select Case Schema27Value(Schema27Find("K", "symbol", TemporaryId, "memory-new-kind"), 4)
            Case "scalar": Family = MEMORY_FAMILY_SCALAR
            Case "array": Family = MEMORY_FAMILY_ARRAY
            End Select
            If Family > 0 AndAlso Schema27Value(Schema27Find("K", "symbol", TemporaryId, "memory-new-placement"), 4) = "1" Then _
                Family = MEMORY_FAMILY_PLACEMENT
        End If
        If Family = 0 Then Continue For
        With Owners(SymbolId)
            If .InitializerId > 0 Then .Escapes = -1
            .InitializerId = NodeId
            .Family = Family
            .Managed = MemorySizeManaged(ContractSymbols(SymbolId).DataTypeId - &H20, ContractSymbols(SymbolId).SubTypeId, WorkLeft)
            If Family = MEMORY_FAMILY_PLACEMENT Then .PlacementOperand = Schema27Number(Schema27Find("K", "symbol", _
                LTrim(Str(ContractNodes(ValueId).SymbolId)), "memory-new-placement-operand"), 4)
        End With
    Next NodeId
End Sub

Sub MemoryFamilyUses(Owners() As MemoryFamilyOwner, DeleteStatements() As LongInt, _
    ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt SymbolId = MemorySemanticVariable(NodeId, WorkLeft)
        If SymbolId = 0 OrElse Owners(SymbolId).InitializerId = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        ' DELETE lowering copies its pointer into private temporaries and
        ' calls cleanup/free. Those generated uses do not escape its owner.
        If StatementRow > 0 AndAlso DeleteStatements(StatementRow) > 0 Then Continue For
        Dim As LongInt AncestorId = NodeId
        Dim As LongInt ParentId, CallId
        Dim As Integer Depth, IsDereference
        Do
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
            ParentId = ContractNodes(AncestorId).ParentId
            If ParentId < 1 Then Exit Do
            Select Case ContractNodes(ParentId).ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If IsDereference = 0 Then Owners(SymbolId).Escapes = -1
            Case 18, FBLINT_SEMANTIC_NODE_CLASS_DEREF
                IsDereference = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If IsDereference = 0 Then
                    If ContractNodes(ParentId).LeftId = AncestorId Then
                        If ParentId <> Owners(SymbolId).InitializerId Then Owners(SymbolId).HasOtherWrite = -1
                    ElseIf ContractNodes(ParentId).RightId = AncestorId Then
                        Owners(SymbolId).Escapes = -1
                    End If
                End If
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                ' GAS can keep a compound pointer write as an in-place BOP
                ' after removing its ASSIGN wrapper. A cleared ALLOCRES bit
                ' identifies that accepted write, rather than an offset read.
                If IsDereference = 0 AndAlso ContractNodes(ParentId).LeftId = AncestorId AndAlso _
                   ContractNodes(AncestorId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   (ContractNodes(ParentId).DataTypeId And &H1E0) <> 0 AndAlso _
                   ContractNodes(ParentId).OperatorOptionsKnown AndAlso _
                   (ContractNodes(ParentId).OperatorOptions And 1) = 0 AndAlso ContractNodes(ParentId).BranchTargetId = 0 Then _
                    Owners(SymbolId).HasOtherWrite = -1
            Case 22 ' ARG chains identify selected formal slots.
                CallId = ContractNodes(ParentId).ParentId
                Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = 22
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Sub
                    CallId = ContractNodes(CallId).ParentId
                Loop
                Dim As LongInt CalleeId
                Dim As LongInt ReceiverId = ContractMethodReceiver(CallId, CalleeId, WorkLeft)
                If CallId > 0 AndAlso ContractNodes(CallId).CallKind = "runtime" Then CalleeId = ContractNodes(CallId).SymbolId
                Dim As LongInt SubTypeId = ContractSymbols(SymbolId).SubTypeId
                If SubTypeId > 0 AndAlso CalleeId = ContractSymbols(SubTypeId).DestructorId AndAlso _
                   MemoryFamilyReceiver(ReceiverId, WorkLeft) = SymbolId Then
                    Owners(SymbolId).HasDestruction = -1
                ElseIf IsDereference AndAlso CallId > 0 AndAlso ContractNodes(CallId).CallKind = "runtime" AndAlso _
                       CalleeId > 0 AndAlso ContractSymbols(CalleeId).OriginText = "runtime" AndAlso _
                       ContractSymbols(CalleeId).AliasText = "fb_PrintString" Then
                    ' The native PRINT string ABI borrows a Const descriptor.
                    ' Its temporary cleanup cannot release the owning UDT.
                ElseIf MemorySemanticCall(CallId) <> 2 AndAlso _
                       (IsDereference = 0 OrElse MemorySemanticByValue(ParentId, CallId, WorkLeft) = 0 OrElse _
                        ((ContractNodes(AncestorId).DataTypeId And &H1E0) <> 0 AndAlso _
                         (ContractSymbols(SymbolId).DataTypeId And &H1E0) = &H20)) Then
                    ' Passing a pointer-array element by value consumes the
                    ' slot's data. Passing its storage by reference or passing
                    ' the allocation pointer itself can change owned storage.
                    Owners(SymbolId).Escapes = -1
                End If
            End Select
            AncestorId = ParentId
        Loop
    Next NodeId
End Sub

Sub MemoryFamilyObservations(Owners() As MemoryFamilyOwner, DeleteStatements() As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "memory-release-kind" Then
            Dim As LongInt StatementRow = Schema27Find("ST", _
                Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 2)), 3))
            If StatementRow > 0 Then DeleteStatements(StatementRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    MemoryFamilyInitializers Owners(), WorkLeft
    Dim As UByte OpaquePhases()
    ReDim OpaquePhases(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId = 28 OrElse ContractNodes(NodeId).ClassId = 27 Then
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            If PhaseRow > 0 Then OpaquePhases(PhaseRow) = 1
        End If
    Next NodeId
    For SymbolId As LongInt = 1 To UBound(Owners)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Owners(SymbolId).InitializerId > 0 Then
            Dim As LongInt PhaseRow = MemorySemanticPhase(Owners(SymbolId).InitializerId)
            If PhaseRow > 0 AndAlso OpaquePhases(PhaseRow) Then Owners(SymbolId).Escapes = -1
        End If
    Next SymbolId
    MemoryFamilyUses Owners(), DeleteStatements(), WorkLeft
End Sub

Sub MemoryFamilyReleases(Owners() As MemoryFamilyOwner, DeleteStatements() As LongInt, _
    Aliases() As LongInt, Findings() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex
    For StatementRow As LongInt = 1 To UBound(DeleteStatements)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        RowIndex = DeleteStatements(StatementRow)
        If RowIndex = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
        If Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
        If SymbolId < 1 OrElse SymbolId > UBound(Owners) Then Continue For
        With Owners(SymbolId)
            If .InitializerId = 0 OrElse .Escapes OrElse .HasOtherWrite Then Continue For
            If .Family = MEMORY_FAMILY_RAW Then Findings(RowIndex) Or= 1
            If .Managed AndAlso ((.Family = MEMORY_FAMILY_SCALAR AndAlso Schema27Value(RowIndex, 4) = "array") OrElse _
               (.Family = MEMORY_FAMILY_ARRAY AndAlso Schema27Value(RowIndex, 4) = "scalar")) Then Findings(RowIndex) Or= 2
        End With
    Next StatementRow
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If MemorySemanticCall(NodeId) <> 2 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow = 0 OrElse DeleteStatements(StatementRow) > 0 Then Continue For
        Dim As LongInt SymbolId = MemorySemanticVariable(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
        If SymbolId = 0 Then Continue For
        With Owners(SymbolId)
            If .InitializerId = 0 OrElse .Escapes OrElse .HasOtherWrite Then Continue For
            If .Family = MEMORY_FAMILY_SCALAR OrElse .Family = MEMORY_FAMILY_ARRAY Then
                Findings(StatementRow) Or= 4
                If .Managed AndAlso .HasDestruction = 0 Then Findings(StatementRow) Or= 8
            End If
        End With
    Next NodeId
End Sub

Function MemoryFamilyAddressKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As String
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return ""
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        Dim As String StorageKey = MemorySizeStorageKey(ContractNodes(NodeId).LeftId, WorkLeft)
        If Len(StorageKey) > 0 Then Return "address:" + StorageKey
    ElseIf (ContractNodes(NodeId).DataTypeId And &H1E0) <> 0 Then
        Dim As String StorageKey = MemorySizeStorageKey(NodeId, WorkLeft)
        If Len(StorageKey) > 0 Then Return "pointer:" + StorageKey
    End If
    Return ""
End Function

Sub MemoryFamilyPlacementChecks(Owners() As MemoryFamilyOwner, PlacementFindings() As UByte, _
    ByRef WorkLeft As LongInt)
    ReDim PlacementFindings(0 To UBound(Owners))
    If RuleIsEnabled("FBL-PTR-023", "ptr") = 0 Then Exit Sub
    Dim As Integer HasPlacement
    For SymbolId As LongInt = 1 To UBound(Owners)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Owners(SymbolId).Family = MEMORY_FAMILY_PLACEMENT Then HasPlacement = -1: Exit For
    Next SymbolId
    If HasPlacement = 0 Then Exit Sub
    Dim As LongInt MaxExpressionId
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ExpressionNodes()
    ReDim ExpressionNodes(0 To MaxExpressionId)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then _
                ExpressionNodes(Schema27Number(RowIndex, 4)) = NodeId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(Owners)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With Owners(SymbolId)
            If .Family <> MEMORY_FAMILY_PLACEMENT OrElse .Escapes OrElse .HasOtherWrite OrElse .HasDestruction Then Continue For
            Dim As LongInt SubTypeId = ContractSymbols(SymbolId).SubTypeId
            If SubTypeId < 1 OrElse .Managed = 0 Then Continue For
            Dim As LongInt DestructorId = ContractSymbols(SubTypeId).DestructorId
            If DestructorId = 0 Then Continue For
            Dim As String TargetKey = MemoryFamilyAddressKey(ExpressionNodes(.PlacementOperand), WorkLeft)
            If Len(TargetKey) = 0 Then Continue For
            For NodeId As LongInt = 1 To UBound(ContractNodes)
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Sub
                If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
                Dim As LongInt CalleeId
                Dim As LongInt ReceiverId = ContractMethodReceiver(NodeId, CalleeId, WorkLeft)
                If CalleeId = DestructorId AndAlso MemoryFamilyAddressKey(ReceiverId, WorkLeft) = TargetKey Then
                    .HasDestruction = -1
                    Exit For
                End If
            Next NodeId
            If .HasDestruction = 0 Then PlacementFindings(SymbolId) = 1
        End With
    Next SymbolId
End Sub

Sub RunMemoryFamilyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-010", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-022", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-032", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-023", "ptr") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-storage-families"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed storage families are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As MemoryFamilyOwner Owners()
    Dim As LongInt DeleteStatements(), Aliases()
    Dim As UByte Findings()
    ReDim Owners(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim DeleteStatements(0 To Schema27RowCount)
    ReDim Findings(0 To Schema27RowCount)
    MemoryFamilyObservations Owners(), DeleteStatements(), Aliases(), WorkLeft
    MemoryFamilyReleases Owners(), DeleteStatements(), Aliases(), Findings(), WorkLeft
    Dim As UByte PlacementFindings()
    MemoryFamilyPlacementChecks Owners(), PlacementFindings(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: memory family work budget exceeded for " + RootPath
        Exit Sub
    End If
    For RowIndex As LongInt = 1 To UBound(Findings)
        If Findings(RowIndex) And 1 Then NumericSemanticReport RootPath, Schema27Find("E", Schema27Value(RowIndex, 2)), 0, _
            "FBL-PTR-022", "compiler-owned raw allocation is released by parsed Delete rather than Deallocate.", "ptr"
        If Findings(RowIndex) And 2 Then NumericSemanticReport RootPath, Schema27Find("E", Schema27Value(RowIndex, 2)), 0, _
            "FBL-PTR-032", "compiler-owned New allocation and parsed Delete use different scalar/array forms.", "ptr"
        If Findings(RowIndex) And (4 Or 8) Then
            Dim As String SitePath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, RowIndex, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 Then Continue For
            If Findings(RowIndex) And 4 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-PTR-022", _
                "compiler-owned New allocation is passed to raw Deallocate rather than its Delete family.", "ptr"
            If Findings(RowIndex) And 8 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-PTR-010", _
                "raw Deallocate bypasses the constructed pointee's managed cleanup; no destruction is observed.", "ptr"
        End If
    Next RowIndex
    For SymbolId As LongInt = 1 To UBound(PlacementFindings)
        If PlacementFindings(SymbolId) Then MemorySemanticReport RootPath, Owners(SymbolId).InitializerId, "FBL-PTR-023", _
            "compiler-selected placement construction of a managed pointee has no observed destructor before its stable local owner expires.", "ptr"
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_memory_family_rules.bi
