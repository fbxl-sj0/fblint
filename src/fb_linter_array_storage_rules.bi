' Project: fb-linter
' File: fb_linter_array_storage_rules.bi
' Purpose: Review adjacent compiler-selected resizes of local dynamic arrays.
' Responsibilities: Descriptor identity, requested shapes and observed element writes.
' This file intentionally does NOT infer allocation success or alias field instances.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_STORAGE_RULES_BI
#Define FB_LINTER_ARRAY_STORAGE_RULES_BI

' -------------------------------------------------------------------------
' Per-root storage and selected descriptor helpers
' -------------------------------------------------------------------------

' Shapes are stored per resize, not per symbol or AST node. This limit bounds
' retained analysis memory to a few MiB even when the input has many symbols.
Const ARRAY_STORAGE_RESIZE_LIMIT As Integer = 16384

Type ArrayStorageResize
    ArrayId As LongInt
    NodeId As LongInt
    StatementRow As LongInt
    Slot As LongInt
    Kind As Integer
    Rank As Integer
    HasConstantShape As Integer
    LowerBounds(0 To 7) As NumericRangeValue
    UpperBounds(0 To 7) As NumericRangeValue
End Type

' This context belongs to one accepted root and is destroyed on return.
' Indexing completes before any findings are published, including budget failure.
Type ArrayStorageContext
    Blocks(Any) As CompilerControlBlock
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    Aliases(Any) As LongInt
    DescriptorOwners(Any) As LongInt
    Predecessors(Any) As LongInt
    ResizeSlots(Any) As LongInt
    WriteSlots(Any) As LongInt
    DeclarationSlots(Any) As LongInt
    EraseSlots(Any) As LongInt
    Incoming(Any) As UByte
    UnknownSlots(Any) As UByte
    Pending(Any) As UByte
    Resizes(Any) As ArrayStorageResize
    ResizeCount As Integer
End Type


Private Function ArrayStorageArgument(ByVal NodeId As LongInt, DescriptorOwners() As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        Select Case ContractNodes(NodeId).ClassId
        Case 5, 6, 25 ' Conversion, address and whole-array wrapper.
            NodeId = ContractNodes(NodeId).LeftId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Dim As LongInt SymbolId = ContractResolveSymbol(ContractNodes(NodeId).SymbolId, Aliases(), WorkLeft)
            If SymbolId < 1 Then Return 0
            If DescriptorOwners(SymbolId) > 0 Then Return DescriptorOwners(SymbolId)
            If ContractSymbols(SymbolId).ArrayRank <> 0 Then Return SymbolId
            Return 0
        Case Else: Return 0
        End Select
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ArrayStorageLocal(ByVal ArrayId As LongInt) As Integer
    If ArrayId < 1 OrElse ArrayId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ArrayId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .SubTypeId <> 0 OrElse .ArrayRank = 0 OrElse .ArrayIsRuntime = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    Return -1
End Function

Private Function ArrayStorageErase(ByVal NodeId As LongInt) As Integer
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" OrElse .ExplicitCount <> 1 Then Return 0
            Select Case .AliasText
            Case "fb_ArrayErase", "fb_ArrayStrErase": Return -1
            End Select
        End With
    End With
    Return 0
End Function

' Conditional and loop bodies may be protected by an emptiness test. Until
' branch predicates refine storage state, report only an unconditional site.
Private Function ArrayStorageUnconditional(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    ' Top-level DIM storage may belong to FBC's compiler-generated module
    ' constructor, with no lexical BLK. It is local stack storage in that
    ' observed procedure. MAINPROC/GLOBALCTOR are FBC symb.bi status bits.
    If StatementRow > 0 AndAlso Schema27Value(StatementRow, 3) = "0" Then
        Dim As LongInt OwnerId = Schema27Number(StatementRow, 4)
        If OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols) Then
            With ContractSymbols(OwnerId)
                Return (.ClassId = 3 AndAlso .OriginText = "compiler" AndAlso (.StatusFlags And &H11000) <> 0)
            End With
        End If
        Return 0
    End If
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        Select Case Schema27Value(BlockRow, 5)
        Case "procedure": Return -1
        Case "scope"
        Case Else: Return 0
        End Select
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' Only a single predecessor chain establishes ordering here. Reaching a
' declaration or ERASE before any selected resize proves empty local storage.
' A resize ends the proof without claiming that its allocation succeeded.
Private Function ArrayStorageEmpty(ByVal Slot As LongInt, ByVal ArrayId As LongInt, _
    Blocks() As CompilerControlBlock, Predecessors() As LongInt, Incoming() As UByte, _
    UnknownSlots() As UByte, ResizeSlots() As LongInt, Resizes() As ArrayStorageResize, _
    DeclarationSlots() As LongInt, EraseSlots() As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot < 1 OrElse UnknownSlots(Slot) OrElse Blocks(Slot).HasOpaqueFlow Then Return 0
        If ResizeSlots(Slot) > 0 AndAlso Resizes(ResizeSlots(Slot)).ArrayId = ArrayId Then Return 0
        If EraseSlots(Slot) = ArrayId Then Return 2
        If DeclarationSlots(Slot) = ArrayId Then Return 1
        If Incoming(Slot) <> 1 Then Return 0
        Slot = Predecessors(Slot)
    Next Depth
    Return 0
End Function

Private Sub ArrayStorageShape(ByRef Resize As ArrayStorageResize, ByRef WorkLeft As LongInt)
    Dim As ULongInt Dimensions
    Dim As Integer NegativeValue
    If MemorySizeInteger(MemorySemanticUnwrap(MemorySizeArgument(Resize.NodeId, 4, WorkLeft), WorkLeft), Dimensions, NegativeValue) = 0 OrElse _
       NegativeValue OrElse Dimensions < 1 OrElse Dimensions > 8 Then Exit Sub
    If Schema27Number(Schema27Find("K", "node", LTrim(Str(Resize.NodeId)), "argument-count"), 4) <> 5 + 2 * Dimensions Then Exit Sub
    Dim As LongInt ParameterIndex = ContractParameterAt(ContractNodes(Resize.NodeId).SymbolId, 5)
    If ParameterIndex < 0 OrElse ContractParameters(ParameterIndex).ModeText <> "vararg" Then Exit Sub
    Resize.Rank = CInt(Dimensions)
    Dim As LongInt ArgumentId = ContractNodes(Resize.NodeId).RightId
    ' The selected cdecl chain reverses dimension order and each bound pair.
    For DimensionIndex As Integer = Resize.Rank - 1 To 0 Step -1
        For BoundIndex As Integer = 0 To 1
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Exit Sub
            If ContractNodes(ArgumentId).ClassId <> 22 OrElse ContractNodes(ArgumentId).SymbolId <> ContractParameters(ParameterIndex).SymbolId Then Exit Sub
            Dim As NumericRangeValue BoundValue
            If MemorySizeInteger(MemorySemanticUnwrap(ContractNodes(ArgumentId).LeftId, WorkLeft), BoundValue.Magnitude, BoundValue.NegativeValue) = 0 Then Exit Sub
            If BoundIndex = 0 Then
                Resize.UpperBounds(DimensionIndex) = BoundValue
            Else
                Resize.LowerBounds(DimensionIndex) = BoundValue
            End If
            ArgumentId = ContractNodes(ArgumentId).RightId
        Next BoundIndex
        If NumericRangeCompare(Resize.LowerBounds(DimensionIndex), Resize.UpperBounds(DimensionIndex)) > 0 Then Exit Sub
    Next DimensionIndex
    Resize.HasConstantShape = -1
End Sub

Private Function ArrayStorageElementWrite(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 Then Return 0
        With ContractNodes(ParentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return (.LeftId = NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
               (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then Return (.LeftId = NodeId)
            If (.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso .ClassId <> 19) OrElse .LeftId <> NodeId Then Return 0
        End With
        NodeId = ParentId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' -------------------------------------------------------------------------
' Native action and element-use indexing
' -------------------------------------------------------------------------

Private Function ArrayStorageLive(ByVal NodeId As LongInt, ByRef Context As ArrayStorageContext) As Integer
    Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If Slot < 1 OrElse Slot > UBound(Context.Reachable) OrElse PhaseRow < 1 Then Return 0
    Return (Schema27Number(PhaseRow, 4) = 1 AndAlso Context.UnknownPhases(PhaseRow) = 0 AndAlso Context.Reachable(Slot) <> 0)
End Function

Private Sub ArrayStorageIndexActions(ByRef Context As ArrayStorageContext, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ArrayStorageLive(NodeId, Context) = 0 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 Then Continue For
        Dim As Integer Kind = ArrayResizeRuntime(NodeId)
        If Kind <> 0 Then
            Dim As LongInt ArrayId = ArrayStorageArgument(MemorySizeArgument(NodeId, 0, WorkLeft), Context.DescriptorOwners(), Context.Aliases(), WorkLeft)
            If ArrayStorageLocal(ArrayId) = 0 Then Context.UnknownSlots(Slot) = 1: Continue For
            If Context.ResizeCount >= ARRAY_STORAGE_RESIZE_LIMIT Then WorkLeft = -1: Exit For
            Context.ResizeCount += 1
            If Context.ResizeCount > UBound(Context.Resizes) Then ReDim Preserve Context.Resizes(0 To IIf(Context.ResizeCount * 2 - 1 > ARRAY_STORAGE_RESIZE_LIMIT, ARRAY_STORAGE_RESIZE_LIMIT, Context.ResizeCount * 2 - 1))
            With Context.Resizes(Context.ResizeCount)
                .ArrayId = ArrayId: .NodeId = NodeId: .Slot = Slot: .Kind = Kind
                .StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            End With
            ArrayStorageShape Context.Resizes(Context.ResizeCount), WorkLeft
            If Context.ResizeSlots(Slot) = 0 Then
                Context.ResizeSlots(Slot) = Context.ResizeCount
            Else
                Context.UnknownSlots(Slot) = 1
            End If
        ElseIf ArrayStorageErase(NodeId) Then
            Dim As LongInt ArrayId = ArrayStorageArgument(MemorySizeArgument(NodeId, 0, WorkLeft), Context.DescriptorOwners(), Context.Aliases(), WorkLeft)
            If ArrayStorageLocal(ArrayId) = 0 Then
                Context.UnknownSlots(Slot) = 1
            ElseIf Context.EraseSlots(Slot) = 0 OrElse Context.EraseSlots(Slot) = ArrayId Then
                Context.EraseSlots(Slot) = ArrayId
            Else
                Context.UnknownSlots(Slot) = 1
            End If
        ElseIf ContractNodes(NodeId).ClassId = 24 Then
            Dim As LongInt ArrayId = ContractResolveSymbol(ContractNodes(NodeId).SymbolId, Context.Aliases(), WorkLeft)
            If ArrayStorageLocal(ArrayId) Then
                If Context.DeclarationSlots(Slot) = 0 OrElse Context.DeclarationSlots(Slot) = ArrayId Then
                    Context.DeclarationSlots(Slot) = ArrayId
                Else
                    Context.UnknownSlots(Slot) = 1
                End If
            End If
        ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
            If ContractNodes(NodeId).CallKind <> "runtime" OrElse ProcedureId < 1 Then
                Context.UnknownSlots(Slot) = 1
            Else
                Dim As String AliasText = ContractSymbols(ProcedureId).AliasText
                If Left(AliasText, 13) = "fb_ArrayErase" OrElse Left(AliasText, 16) = "fb_ArrayDestruct" OrElse _
                   AliasText = "memcpy" OrElse AliasText = "memmove" OrElse AliasText = "memset" Then Context.UnknownSlots(Slot) = 1
            End If
        ElseIf ContractNodes(NodeId).ClassId = 12 Then
            Dim As LongInt ArrayId = ArrayStorageArgument(ContractNodes(NodeId).LeftId, Context.DescriptorOwners(), Context.Aliases(), WorkLeft)
            ' The compiler zeroes unused descriptor dimensions in the same
            ' declaration root. That internal fill cannot replace the array.
            If ArrayId < 1 OrElse Context.DeclarationSlots(Slot) <> ArrayId OrElse _
               ContractNodes(NodeId).MemoryOperation <> "fill" OrElse ContractNodes(NodeId).FillByte <> 0 Then Context.UnknownSlots(Slot) = 1
        ElseIf ContractNodes(NodeId).ClassId = 27 OrElse ContractNodes(NodeId).ClassId = 28 Then
            Context.UnknownSlots(Slot) = 1
        End If
    Next NodeId
End Sub

Private Sub ArrayStorageIndexUses(ByRef Context As ArrayStorageContext, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt PropertyRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "array-subscript-symbol")
            Dim As LongInt ArrayId = ContractResolveSymbol(Schema27Number(PropertyRow, 4), Context.Aliases(), WorkLeft)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If ArrayStorageLocal(ArrayId) AndAlso ArrayStorageLive(NodeId, Context) Then
                Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 4)), 3))
                Dim As Integer EmptyKind
                If ArrayStorageUnconditional(StatementRow, WorkLeft) Then EmptyKind = ArrayStorageEmpty(Slot, ArrayId, Context.Blocks(), Context.Predecessors(), Context.Incoming(), Context.UnknownSlots(), _
                    Context.ResizeSlots(), Context.Resizes(), Context.DeclarationSlots(), Context.EraseSlots(), WorkLeft)
                Dim As LongInt AccessRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                If EmptyKind > 0 Then Context.Pending(AccessRow) Or= IIf(EmptyKind = 2, 16, 8)
            End If
            If ArrayStorageLocal(ArrayId) AndAlso ArrayStorageLive(NodeId, Context) AndAlso ArrayStorageElementWrite(NodeId, WorkLeft) Then
                Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
                If Slot > 0 Then
                    If Context.WriteSlots(Slot) = 0 OrElse Context.WriteSlots(Slot) = ArrayId Then
                        Context.WriteSlots(Slot) = ArrayId
                    Else
                        Context.UnknownSlots(Slot) = 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Sub ArrayStorageCompareResizes(ByRef Context As ArrayStorageContext, ByRef WorkLeft As LongInt)
    For ResizeIndex As Integer = 1 To Context.ResizeCount
        Dim As LongInt Slot = Context.Resizes(ResizeIndex).Slot
        If Context.UnknownSlots(Slot) Then Continue For
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Context.Incoming(Slot) <> 1 Then Exit For
            Slot = Context.Predecessors(Slot)
            If Slot < 1 OrElse Context.UnknownSlots(Slot) OrElse Context.Blocks(Slot).HasOpaqueFlow Then Exit For
            If Context.EraseSlots(Slot) = Context.Resizes(ResizeIndex).ArrayId Then Exit For
            If Context.Resizes(ResizeIndex).Kind = 1 AndAlso Context.WriteSlots(Slot) = Context.Resizes(ResizeIndex).ArrayId Then
                Context.Pending(Context.Resizes(ResizeIndex).StatementRow) Or= 4
                Exit For
            End If
            Dim As LongInt PreviousIndex = Context.ResizeSlots(Slot)
            If PreviousIndex < 1 OrElse Context.Resizes(PreviousIndex).ArrayId <> Context.Resizes(ResizeIndex).ArrayId Then Continue For
            If Context.Resizes(ResizeIndex).Kind = 2 AndAlso Context.Resizes(ResizeIndex).HasConstantShape AndAlso _
               Context.Resizes(PreviousIndex).HasConstantShape AndAlso Context.Resizes(ResizeIndex).Rank = Context.Resizes(PreviousIndex).Rank Then
                For DimensionIndex As Integer = 0 To Context.Resizes(ResizeIndex).Rank - 1
                    If NumericRangeCompare(Context.Resizes(ResizeIndex).LowerBounds(DimensionIndex), Context.Resizes(PreviousIndex).LowerBounds(DimensionIndex)) <> 0 Then _
                        Context.Pending(Context.Resizes(ResizeIndex).StatementRow) Or= 1
                    If DimensionIndex > 0 AndAlso NumericRangeCompare(Context.Resizes(ResizeIndex).UpperBounds(DimensionIndex), Context.Resizes(PreviousIndex).UpperBounds(DimensionIndex)) <> 0 Then _
                        Context.Pending(Context.Resizes(ResizeIndex).StatementRow) Or= 2
                Next DimensionIndex
            End If
            Exit For
        Next Depth
    Next ResizeIndex
End Sub

' -------------------------------------------------------------------------
' Model gating, stage ownership and atomic reporting
' -------------------------------------------------------------------------

Sub RunArrayStorageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-ARR-002", "arrays") = 0 AndAlso RuleIsEnabled("FBL-ARR-003", "arrays") = 0 AndAlso _
        RuleIsEnabled("FBL-ARR-009", "arr") = 0 AndAlso RuleIsEnabled("FBL-ARR-004", "arr") = 0 AndAlso _
        RuleIsEnabled("FBL-ARR-007", "arr") = 0 AndAlso RuleIsEnabled("FBL522", "arrays") = 0) Then Exit Sub
    If RuleIsEnabled("FBL-ARR-009", "arr") OrElse RuleIsEnabled("FBL-ARR-004", "arr") OrElse RuleIsEnabled("FBL-ARR-007", "arr") OrElse RuleIsEnabled("FBL522", "arrays") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-subscript-inputs"), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: array population observations are unavailable for " + RootPath
                Exit Sub
            End If
        Next ModuleOrdinal
    End If
    Dim As ArrayStorageContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: array resize control flow is unavailable for " + RootPath + ": " + FailureText: Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: array storage reachability is incomplete for " + RootPath: Exit Sub
    ReDim Context.Aliases(0 To UBound(ContractSymbols)): ReDim Context.DescriptorOwners(0 To UBound(ContractSymbols))
    ReDim Context.Predecessors(0 To BlockCount): ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.ResizeSlots(0 To BlockCount): ReDim Context.WriteSlots(0 To BlockCount): ReDim Context.UnknownSlots(0 To BlockCount)
    ReDim Context.DeclarationSlots(0 To BlockCount): ReDim Context.EraseSlots(0 To BlockCount)
    ReDim Context.Pending(0 To Schema27RowCount): ReDim Context.Resizes(0 To 127)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Context.Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt ArrayId = ContractResolveSymbol(Schema27Number(RowIndex, 2), Context.Aliases(), WorkLeft)
            Dim As LongInt DescriptorId = ContractResolveSymbol(Schema27Number(RowIndex, 4), Context.Aliases(), WorkLeft)
            If DescriptorId > 0 Then Context.DescriptorOwners(DescriptorId) = ArrayId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CE")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SourceSlot = Schema27Rows(Schema27Find("CB", Schema27Value(RowIndex, 2))).WorkOrdinal
        Dim As LongInt TargetSlot = Schema27Rows(RowIndex).WorkValue
        If SourceSlot > 0 AndAlso TargetSlot > 0 AndAlso Context.Blocks(SourceSlot).Terminates = 0 Then
            If Context.Incoming(TargetSlot) = 0 Then
                Context.Predecessors(TargetSlot) = SourceSlot: Context.Incoming(TargetSlot) = 1
            ElseIf Context.Predecessors(TargetSlot) <> SourceSlot Then
                Context.Incoming(TargetSlot) = 2
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ArrayStorageIndexActions Context, WorkLeft
    ArrayStorageIndexUses Context, WorkLeft
    ArrayStorageCompareResizes Context, WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array storage work budget exceeded for " + RootPath: Exit Sub
    For StatementRow As LongInt = 1 To UBound(Context.Pending)
        If Context.Pending(StatementRow) = 0 Then Continue For
        If Context.Pending(StatementRow) And 8 Then NumericSemanticReport RootPath, StatementRow, 0, "FBL-ARR-004", _
            "compiler-selected element access uses a local dynamic array before any observed allocation.", "arr"
        If Context.Pending(StatementRow) And 16 Then NumericSemanticReport RootPath, StatementRow, 0, "FBL522", _
            "compiler-selected element access follows Erase of local dynamic storage without an intervening resize.", "arrays"
        If Context.Pending(StatementRow) And 16 Then NumericSemanticReport RootPath, StatementRow, 0, "FBL-ARR-007", _
            "compiler-selected element access follows Erase of dynamic storage without an intervening resize.", "arr"
        If (Context.Pending(StatementRow) And 7) = 0 Then Continue For
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
        If Context.Pending(StatementRow) And 1 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-ARR-002", _
            "ReDim Preserve requests a lower bound different from the preceding compiler-selected resize; review preserved indices.", "arrays"
        If Context.Pending(StatementRow) And 2 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-ARR-003", _
            "ReDim Preserve changes an inner dimension relative to the preceding compiler-selected resize; review preserved element positions.", "arrays"
        If Context.Pending(StatementRow) And 4 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-ARR-009", _
            "compiler-selected ReDim without Preserve follows an observed array element write; existing contents are discarded.", "arr"
    Next StatementRow
End Sub

#EndIf
' end of fb_linter_array_storage_rules.bi
