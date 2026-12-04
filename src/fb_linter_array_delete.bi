' Project: fb-linter array deletion safety
' File: fb_linter_array_delete.bi
' Purpose: Detect unsafe Delete[] of a derived array through a base pointer.
' Responsibilities: Prove local ownership, element layouts and destructor dispatch.
' This file intentionally does NOT infer aliases, escaped ownership or dynamic types.
'
' FreeBASIC lowers a destructor-bearing Delete[] with the static pointer type.
' That type selects both the destructor dispatch and the stride used to walk
' backward through the array. The rule reports only when compiler facts prove
' that the allocated derived type makes one of those choices unsafe.
#Ifndef FB_LINTER_ARRAY_DELETE_BI
#Define FB_LINTER_ARRAY_DELETE_BI

Const ARRAY_DELETE_RULE_ID As String = "FBL-PTR-046"
Const ARRAY_DELETE_WORK_LIMIT As LongInt = 32 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const ARRAY_DELETE_MAX_TYPE_DEPTH As Integer = 128

Type ArrayDeleteFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Compiler-defined allocation and type facts
' -------------------------------------------------------------------------

Private Function ArrayDeleteNumber(ByVal RowIndex As LongInt, _
    ByVal FieldIndex As Integer, ByVal Minimum As LongInt, _
    ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse _
       Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function ArrayDeleteTypeLayout(ByVal TypeId As LongInt, _
    ByRef ElementBytes As LongInt) As Integer
    ElementBytes = 0
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    Dim As String TypeText = LTrim(Str(TypeId))
    Dim As LongInt TypeRow = Schema27Find("T", TypeText)
    Dim As LongInt LayoutRow = Schema27Find("U", TypeText)
    If TypeRow = 0 OrElse LayoutRow = 0 OrElse _
       Schema27Value(TypeRow, 3) <> "type" OrElse _
       Schema27Value(TypeRow, 4) <> "aggregate" OrElse _
       Schema27Value(LayoutRow, 2) <> "type" OrElse _
       Schema27Value(Schema27Find("K", "symbol", TypeText, _
       "layout-finalized"), 4) <> "1" Then Return 0
    If ArrayDeleteNumber(TypeRow, 13, 1, &H7FFFFFFF, _
       ElementBytes) = 0 Then Return 0
    Return (ElementBytes = ContractSymbols(TypeId).ElementBytes)
End Function

Private Function ArrayDeleteBaseRelation(ByVal DerivedId As LongInt, _
    ByVal BaseId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer Depth
    Do While DerivedId > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > ARRAY_DELETE_MAX_TYPE_DEPTH Then
            FailureText = "array Delete inheritance depth or work budget exceeded"
            Return 0
        End If
        If DerivedId = BaseId Then Return -1
        If DerivedId > UBound(ContractSymbols) Then
            FailureText = "array Delete inheritance identity is invalid"
            Return 0
        End If
        Dim As LongInt LayoutRow = Schema27Find("U", LTrim(Str(DerivedId)))
        If LayoutRow = 0 OrElse Schema27Value(LayoutRow, 2) <> "type" OrElse _
           Schema27Number(LayoutRow, 3) <> ContractSymbols(DerivedId).BaseTypeId Then
            FailureText = "array Delete inheritance receipt is incomplete"
            Return 0
        End If
        DerivedId = ContractSymbols(DerivedId).BaseTypeId
    Loop
    Return 0
End Function

Private Function ArrayDeleteAllocation(ByVal InitializerId As LongInt, _
    ByRef AllocatedTypeId As LongInt, ByRef HasElements As Integer, _
    ByRef HasMultipleElements As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    AllocatedTypeId = 0: HasElements = 0: HasMultipleElements = 0
    If InitializerId < 1 OrElse InitializerId > UBound(ContractNodes) OrElse _
       ContractNodes(InitializerId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return 0
    Dim As LongInt ValueId = MemoryFamilyValue( _
        ContractNodes(InitializerId).RightId, WorkLeft)
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) OrElse _
       ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt TemporaryId = ContractNodes(ValueId).SymbolId
    If TemporaryId < 1 OrElse TemporaryId > UBound(ContractSymbols) Then Return 0
    Dim As String TemporaryText = LTrim(Str(TemporaryId))
    If Schema27Value(Schema27Find("K", "symbol", TemporaryText, _
       "memory-new-kind"), 4) <> "array" OrElse _
       Schema27Value(Schema27Find("K", "symbol", TemporaryText, _
       "memory-new-placement"), 4) <> "0" Then Return 0
    Dim As LongInt AllocatedDtype
    If ArrayDeleteNumber(Schema27Find("K", "symbol", TemporaryText, _
       "memory-new-dtype"), 4, 0, &H1FF, AllocatedDtype) = 0 OrElse _
       ArrayDeleteNumber(Schema27Find("K", "symbol", TemporaryText, _
       "memory-new-subtype"), 4, 1, UBound(ContractSymbols), _
       AllocatedTypeId) = 0 Then
        FailureText = "array New type receipt is invalid"
        Return 0
    End If
    If AllocatedDtype <> 20 OrElse _
       AllocatedTypeId <> ContractSymbols(TemporaryId).SubTypeId Then
        FailureText = "array New type receipt disagrees with its compiler temporary"
        Return 0
    End If
    Dim As String CountText = Schema27Value(Schema27Find("K", "symbol", _
        TemporaryText, "memory-new-elements"), 4)
    If CountText = "unknown" Then
        HasElements = -1: HasMultipleElements = -1
        Return -1
    End If
    Dim As LongInt ElementCount
    If FblintParseSemanticInteger(CountText, ElementCount) = 0 OrElse _
       CountText <> LTrim(Str(ElementCount)) OrElse ElementCount < 0 Then
        FailureText = "array New element-count receipt is invalid"
        Return 0
    End If
    HasElements = (ElementCount > 0)
    HasMultipleElements = (ElementCount > 1)
    Return -1
End Function

' -------------------------------------------------------------------------
' FreeBASIC-specific unsafe release predicate
' -------------------------------------------------------------------------

Private Function ArrayDeleteCleanupMismatch(ByVal StaticTypeId As LongInt, _
    ByVal AllocatedTypeId As LongInt) As Integer
    Dim As LongInt StaticDestructor = ContractSymbols(StaticTypeId).DestructorId
    Dim As LongInt AllocatedDestructor = ContractSymbols(AllocatedTypeId).DestructorId
    If AllocatedDestructor <= 0 OrElse AllocatedDestructor = StaticDestructor Then Return 0
    If StaticDestructor <= 0 OrElse StaticDestructor > UBound(ContractSymbols) Then Return -1
    ' A positive vtable slot proves that FreeBASIC will dispatch from each
    ' correctly addressed element. Zero is not treated as virtual evidence.
    Return (ContractSymbols(StaticDestructor).VirtualSlot <= 0)
End Function

Private Function ArrayDeleteLocation(ByVal ExpressionRow As LongInt, _
    ByRef Path As String, ByRef LineNumber As LongInt, _
    ByRef ColumnNumber As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    If ExpressionRow <= 0 OrElse _
       SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then Return 0
    Path = Origin.Path
    LineNumber = Origin.LineNumber
    ColumnNumber = Origin.ColumnNumber
    Return (Len(Path) > 0 AndAlso LineNumber > 0 AndAlso ColumnNumber > 0)
End Function

' A declaration without an initializer is common for pointer owners. The
' existing memory-family pass intentionally ignores later acquisition. Add
' only compiler-observed New[] assignments, then reuse its escape/write scan.
Private Sub ArrayDeleteSupplementAssignments(Owners() As MemoryFamilyOwner, _
    DeleteStatements() As LongInt, Supplemental() As UByte, _
    AcquisitionOrders() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String)
    Dim As LongInt MaxExpressionId, RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "array Delete expression index budget exceeded": Exit Sub
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then _
            MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ExpressionNodes()
    ReDim ExpressionNodes(0 To MaxExpressionId)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "array Delete source-expression index budget exceeded": Exit Sub
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            If ExpressionId > 0 AndAlso ExpressionId <= MaxExpressionId AndAlso _
               PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then
                ExpressionNodes(ExpressionId) = NodeId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Dim As LongInt ExpressionId, SymbolId, ValueNode, TemporaryNode
    Dim As LongInt TemporaryId, AssignmentNode
    Dim As Integer Depth
    Dim As String TemporaryText
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "array Delete assignment index budget exceeded": Exit Sub
        If Schema27Value(RowIndex, 1) <> "expression" OrElse _
           Schema27Value(RowIndex, 3) <> "source-assignment-symbol" Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        ExpressionId = Schema27Number(RowIndex, 2)
        SymbolId = Schema27Number(RowIndex, 4)
        If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
           SymbolId < 1 OrElse SymbolId > UBound(Owners) OrElse _
           Owners(SymbolId).InitializerId > 0 Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.DataTypeId And &H1FF) <> 52 Then _
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End With
        ValueNode = ExpressionNodes(ExpressionId)
        If ValueNode < 1 OrElse ValueNode > UBound(ContractNodes) Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        TemporaryNode = MemoryFamilyValue(ValueNode, WorkLeft)
        If TemporaryNode < 1 OrElse TemporaryNode > UBound(ContractNodes) OrElse _
           ContractNodes(TemporaryNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        TemporaryId = ContractNodes(TemporaryNode).SymbolId
        If TemporaryId < 1 OrElse TemporaryId > UBound(ContractSymbols) Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        TemporaryText = LTrim(Str(TemporaryId))
        If Schema27Value(Schema27Find("K", "symbol", TemporaryText, _
           "memory-new-kind"), 4) <> "array" OrElse _
           Schema27Value(Schema27Find("K", "symbol", TemporaryText, _
           "memory-new-placement"), 4) <> "0" Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        AssignmentNode = ValueNode: Depth = 0
        Do While AssignmentNode > 0 AndAlso AssignmentNode <= UBound(ContractNodes) AndAlso _
                 ContractNodes(AssignmentNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > ARRAY_DELETE_MAX_TYPE_DEPTH Then
                FailureText = "array Delete assignment ancestry exceeded its budget"
                Exit Sub
            End If
            AssignmentNode = ContractNodes(AssignmentNode).ParentId
        Loop
        If AssignmentNode < 1 OrElse AssignmentNode > UBound(ContractNodes) OrElse _
           MemorySemanticPhase(AssignmentNode) = 0 Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Owners(SymbolId).InitializerId = AssignmentNode
        Owners(SymbolId).Family = MEMORY_FAMILY_ARRAY
        Supplemental(SymbolId) = 1
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
            Schema27Find("OWN", "node", LTrim(Str(AssignmentNode))), 3))
        If StatementRow = 0 OrElse Schema27Number(StatementRow, 8) < 0 Then
            FailureText = "array Delete acquisition statement is unavailable"
            Exit Sub
        End If
        AcquisitionOrders(SymbolId) = Schema27Number(StatementRow, 8)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' Inspect only uses at or after a later acquisition. This avoids treating the
' compiler's earlier zero-initialization of a declaration as a pointer escape.
Private Sub ArrayDeleteSupplementUses(Owners() As MemoryFamilyOwner, _
    DeleteStatements() As LongInt, Supplemental() As UByte, _
    AcquisitionOrders() As LongInt, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt SymbolId = MemorySemanticVariable(NodeId, WorkLeft)
        If SymbolId < 1 OrElse SymbolId > UBound(Supplemental) OrElse _
           Supplemental(SymbolId) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
            Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow = 0 OrElse _
           Schema27Number(StatementRow, 8) < AcquisitionOrders(SymbolId) Then Continue For
        If DeleteStatements(StatementRow) > 0 Then Continue For

        Dim As LongInt AncestorId = NodeId, ParentId, CallId
        Dim As Integer Depth, IsDereference
        Do
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > ARRAY_DELETE_MAX_TYPE_DEPTH Then WorkLeft = -1: Exit Sub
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
                        If ParentId <> Owners(SymbolId).InitializerId Then _
                            Owners(SymbolId).HasOtherWrite = -1
                    ElseIf ContractNodes(ParentId).RightId = AncestorId Then
                        Owners(SymbolId).Escapes = -1
                    End If
                End If
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If IsDereference = 0 AndAlso _
                   ContractNodes(ParentId).LeftId = AncestorId AndAlso _
                   ContractNodes(AncestorId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   (ContractNodes(ParentId).DataTypeId And &H1E0) <> 0 AndAlso _
                   ContractNodes(ParentId).OperatorOptionsKnown AndAlso _
                   (ContractNodes(ParentId).OperatorOptions And 1) = 0 AndAlso _
                   ContractNodes(ParentId).BranchTargetId = 0 Then _
                    Owners(SymbolId).HasOtherWrite = -1
            Case 22
                CallId = ContractNodes(ParentId).ParentId
                Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = 22
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Sub
                    CallId = ContractNodes(CallId).ParentId
                Loop
                Dim As LongInt CalleeId
                Dim As LongInt ReceiverId = ContractMethodReceiver(CallId, CalleeId, WorkLeft)
                If CallId > 0 AndAlso ContractNodes(CallId).CallKind = "runtime" Then _
                    CalleeId = ContractNodes(CallId).SymbolId
                Dim As LongInt SubTypeId = ContractSymbols(SymbolId).SubTypeId
                If SubTypeId > 0 AndAlso _
                   CalleeId = ContractSymbols(SubTypeId).DestructorId AndAlso _
                   MemoryFamilyReceiver(ReceiverId, WorkLeft) = SymbolId Then
                    Owners(SymbolId).HasDestruction = -1
                ElseIf MemorySemanticCall(CallId) <> 2 AndAlso _
                       (IsDereference = 0 OrElse _
                        MemorySemanticByValue(ParentId, CallId, WorkLeft) = 0) Then
                    Owners(SymbolId).Escapes = -1
                End If
            End Select
            AncestorId = ParentId
        Loop
    Next NodeId
End Sub

Sub RunArrayDeleteChecks(ByRef RootPath As String)
    Dim As String RuleId = ARRAY_DELETE_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-storage-families") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: array Delete inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = ARRAY_DELETE_WORK_LIMIT
    Dim As MemoryFamilyOwner Owners()
    Dim As LongInt DeleteStatements(), Aliases()
    Dim As UByte Supplemental()
    Dim As LongInt AcquisitionOrders()
    Dim As String FailureText
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ReDim Owners(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim Supplemental(0 To UBound(ContractSymbols))
    ReDim AcquisitionOrders(0 To UBound(ContractSymbols))
    ReDim DeleteStatements(0 To Schema27RowCount)
    MemoryFamilyObservations Owners(), DeleteStatements(), Aliases(), WorkLeft
    ArrayDeleteSupplementAssignments Owners(), DeleteStatements(), _
        Supplemental(), AcquisitionOrders(), WorkLeft, FailureText
    If Len(FailureText) = 0 Then ArrayDeleteSupplementUses Owners(), _
        DeleteStatements(), Supplemental(), AcquisitionOrders(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: array Delete ownership budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As ArrayDeleteFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    For StatementRow As LongInt = 1 To UBound(DeleteStatements)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "array Delete work budget exceeded": Exit For
        Dim As LongInt ReleaseRow = DeleteStatements(StatementRow)
        If ReleaseRow = 0 OrElse Schema27Value(ReleaseRow, 4) <> "array" Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(ReleaseRow, 2))
        If Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractResolveSymbol( _
            Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
        If SymbolId < 1 OrElse SymbolId > UBound(Owners) Then Continue For
        If Supplemental(SymbolId) AndAlso _
           Schema27Number(StatementRow, 8) < AcquisitionOrders(SymbolId) Then Continue For
        With Owners(SymbolId)
            If .InitializerId = 0 OrElse .Family <> MEMORY_FAMILY_ARRAY OrElse _
               .Escapes OrElse .HasOtherWrite Then Continue For
        End With
        If (ContractSymbols(SymbolId).DataTypeId And &H1FF) <> 52 Then Continue For
        Dim As LongInt StaticTypeId = ContractSymbols(SymbolId).SubTypeId
        Dim As LongInt AllocatedTypeId
        Dim As Integer HasElements, HasMultipleElements
        If ArrayDeleteAllocation(Owners(SymbolId).InitializerId, _
           AllocatedTypeId, HasElements, HasMultipleElements, _
           WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        If HasElements = 0 OrElse AllocatedTypeId = StaticTypeId Then Continue For
        If ArrayDeleteBaseRelation(AllocatedTypeId, StaticTypeId, _
           WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        Dim As LongInt StaticBytes, AllocatedBytes
        If ArrayDeleteTypeLayout(StaticTypeId, StaticBytes) = 0 OrElse _
           ArrayDeleteTypeLayout(AllocatedTypeId, AllocatedBytes) = 0 Then
            FailureText = "array Delete type layout is incomplete"
            Exit For
        End If
        Dim As Integer CleanupMismatch = ArrayDeleteCleanupMismatch( _
            StaticTypeId, AllocatedTypeId)
        Dim As Integer StrideMismatch = (HasMultipleElements AndAlso _
            StaticBytes <> AllocatedBytes AndAlso _
            ContractSymbols(StaticTypeId).DestructorId > 0)
        If CleanupMismatch = 0 AndAlso StrideMismatch = 0 Then Continue For

        Dim As String SitePath
        Dim As LongInt SiteLine, SiteColumn
        If ArrayDeleteLocation(ExpressionRow, SitePath, SiteLine, _
           SiteColumn, WorkLeft) = 0 Then
            FailureText = "array Delete source location is unavailable"
            Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = SitePath: .LineNumber = SiteLine: .ColumnNumber = SiteColumn
            .MessageText = "Delete[] releases an array allocated as '" + _
                ContractSymbols(AllocatedTypeId).NameText + "' through base pointer '" + _
                ContractSymbols(StaticTypeId).NameText + "'. "
            If StrideMismatch Then
                .MessageText += "FreeBASIC's static destructor stride is " + _
                    LTrim(Str(StaticBytes)) + " bytes but the allocated element stride is " + _
                    LTrim(Str(AllocatedBytes)) + " bytes. "
            End If
            If CleanupMismatch Then _
                .MessageText += "The static destructor is not a proved virtual path to the allocated destructor. "
            .MessageText += "Preserve the allocated pointer type until Delete[]; no automatic rewrite."
        End With
        PendingCount += 1
    Next StatementRow
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: array Delete publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "ptr", SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
' end of fb_linter_array_delete.bi
