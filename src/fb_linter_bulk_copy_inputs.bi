' Project: fb-linter native array bulk copying
' File: fb_linter_bulk_copy_inputs.bi
' Purpose: Prove native scalar index maps and fixed or bounded dynamic array regions.
' Responsibilities: Exact types, original arithmetic, bounds and storage.
' This file intentionally does NOT infer purity or aliasing from source names.
#Ifndef FB_LINTER_BULK_COPY_INPUTS_BI
#Define FB_LINTER_BULK_COPY_INPUTS_BI

Const BULK_COPY_WORK_LIMIT As LongInt = 64000000
Const BULK_COPY_SITE_LIMIT As LongInt = 100000

Type BulkCopyLoop
    HeaderRow As LongInt
    BlockRow As LongInt
    CounterId As LongInt
    BodyCount As LongInt
    CopyCount As LongInt
    CounterRange As NumericOperandRange
    ElementCount As ULongInt
    StepNegative As Integer
    AuxiliaryCount As LongInt
    UnsafeBody As Integer
End Type

Type BulkCopyOperation
    LoopSlot As LongInt
    StatementRow As LongInt
    DestinationId As LongInt
    SourceId As LongInt
    DestinationRange As NumericOperandRange
    SourceRange As NumericOperandRange
    Bytes As ULongInt
    DestinationNegative As Integer
    SourceNegative As Integer
End Type

Type BulkCopyAuxiliary
    LoopSlot As LongInt
    SymbolId As LongInt
    IncrementStatement As LongInt
    InitialValue As NumericRangeValue
    StepNegative As Integer
    Valid As Integer
End Type

Type BulkCopyDynamicShape
    Bounds As NumericOperandRange
    ResizeStatement As LongInt
    ProcedureId As LongInt
    State As UByte
End Type

Type BulkCopyBinding
    KeyText As String
    NextHash As Long
End Type

Private Function BulkCopyNodeSymbol(ByVal NodeId As LongInt, Aliases() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case 17: Return ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
            Case 18
                If .SymbolId > 0 AndAlso ContractSymbols(.SymbolId).ArrayRank <> 0 Then Return ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
                NodeId = .RightId
            Case 5, 6, 19, 20, 25: NodeId = .LeftId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function BulkCopySameRepresentation(ByRef LeftFact As SemanticExpressionFact, ByRef RightFact As SemanticExpressionFact) As Integer
    If LeftFact.ModuleOrdinal <> RightFact.ModuleOrdinal OrElse LeftFact.HasStorageBytes = 0 OrElse RightFact.HasStorageBytes = 0 Then Return 0
    ' Const qualifications do not change a copied scalar's representation.
    ' Preserve the primitive, pointer depth and canonical nominal identity.
    Return (LeftFact.Dtype And &H1FFll) = (RightFact.Dtype And &H1FFll) AndAlso _
        EnumCanonicalSymbolId(LeftFact.SubtypeId) = EnumCanonicalSymbolId(RightFact.SubtypeId) AndAlso LeftFact.StorageBytes = RightFact.StorageBytes
End Function

Private Function BulkCopyReferenceKey(ByVal SymbolId As LongInt, ByVal LocationRow As LongInt) As String
    Return Schema27Key("bulk-array-binding", LTrim(Str(SymbolId)), Schema27Value(LocationRow, 4), Schema27Value(LocationRow, 9))
End Function

Private Function BulkCopyReferenceClosure(Escapes() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal AllowExpandedInputs As Integer = 0) As Integer
    Dim As BulkCopyBinding References()
    Dim As Long Heads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim References(0 To Schema27Count("B"))
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "bulk copy binding closure budget exceeded": Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) AndAlso ContractSymbols(SymbolId).ArrayRank <> 0 AndAlso _
           Escapes(SymbolId) = 0 AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            If LocationRow = 0 Then FailureText = "bulk copy array binding has no physical origin": Return 0
            With References(BindingOrdinal)
                .KeyText = BulkCopyReferenceKey(SymbolId, LocationRow)
                Dim As Long Bucket = Schema27Bucket(.KeyText)
                .NextHash = Heads(Bucket): Heads(Bucket) = CLng(BindingOrdinal)
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "bulk copy expression closure budget exceeded": Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt Subscript = Schema27Find("K", "expression", IdentityText, "array-subscript-symbol")
        Dim As LongInt SymbolId
        If Subscript > 0 Then
            SymbolId = Schema27Number(Subscript, 4)
        ElseIf Schema27Number(RowIndex, 8) = 25 AndAlso Schema27Find("EX", IdentityText) = 0 Then
            SymbolId = Schema27Number(RowIndex, 13)
        End If
        If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) AndAlso ContractSymbols(SymbolId).ArrayRank <> 0 AndAlso Escapes(SymbolId) = 0 Then
            ' An expanded input has a native symbol and a validated macro origin,
            ' but its invocation spelling need not name that symbol. Only callers
            ' with an independent native storage proof may use this path.
            If AllowExpandedInputs AndAlso Schema27Value(RowIndex, 2) = "0" AndAlso _
               Schema27Find("MR", "expression", IdentityText, "start") > 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
            If LocationRow > 0 Then
                Dim As String KeyText = BulkCopyReferenceKey(SymbolId, LocationRow)
                Dim As Long Slot = Heads(Schema27Bucket(KeyText)), Matches
                Do While Slot > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If References(Slot).KeyText = KeyText Then Matches += 1
                    Slot = References(Slot).NextHash
                Loop
                If Matches <> 1 Then FailureText = "bulk copy original array access lacks a unique source binding": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' A coefficient is zero for a constant and one for the exact selected FOR
' counter. Original operands survive folding; inspect them before looking at
' a constant value, so an evaluated effect cannot disappear behind that value.
Private Function BulkCopyLinear(ByVal ExpressionId As LongInt, ByVal CounterId As LongInt, _
    ByRef CounterRange As NumericOperandRange, ByRef Coefficient As Integer, ByRef OffsetValue As NumericRangeValue, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then Return 0
    If Fact.OperatorRow > 0 Then
        Dim As String Family = Schema27Value(Fact.OperatorRow, 2), Code = Schema27Value(Fact.OperatorRow, 3)
        Dim As LongInt LeftId = Schema27Number(Fact.OperatorRow, 4), RightId = Schema27Number(Fact.OperatorRow, 5)
        If LeftId < 1 OrElse LeftId >= ExpressionId OrElse (RightId > 0 AndAlso RightId >= ExpressionId) Then Return 0
        If Family = "group" OrElse Family = "cast" Then
            If Family = "cast" AndAlso Schema27Value(Fact.RowIndex, 11) <> "builtin" AndAlso Schema27Value(Fact.RowIndex, 11) <> "none" Then Return 0
            If BulkCopyLinear(LeftId, CounterId, CounterRange, Coefficient, OffsetValue, WorkLeft, Depth + 1) = 0 Then Return 0
        ElseIf Family = "binary" AndAlso (Code = "add" OrElse Code = "subtract") AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
            Dim As Integer LeftCoefficient, RightCoefficient
            Dim As NumericRangeValue LeftOffset, RightOffset
            If BulkCopyLinear(LeftId, CounterId, CounterRange, LeftCoefficient, LeftOffset, WorkLeft, Depth + 1) = 0 OrElse _
               BulkCopyLinear(RightId, CounterId, CounterRange, RightCoefficient, RightOffset, WorkLeft, Depth + 1) = 0 Then Return 0
            If Code = "subtract" Then
                RightCoefficient = -RightCoefficient
                RightOffset.NegativeValue = Not RightOffset.NegativeValue
            End If
            Coefficient = LeftCoefficient + RightCoefficient
            If Coefficient < 0 OrElse Coefficient > 1 OrElse ArrayRangeAdd(LeftOffset, RightOffset, OffsetValue) = 0 Then Return 0
        Else
            Return 0
        End If
    ElseIf Fact.ClassId = 17 AndAlso Fact.SymbolId = CounterId Then
        Coefficient = 1: OffsetValue.Magnitude = 0: OffsetValue.NegativeValue = 0
    ElseIf Fact.ClassId = 16 AndAlso NumericSemanticInteger(Fact.RowIndex, OffsetValue.Magnitude, OffsetValue.NegativeValue) Then
        Coefficient = 0
    Else
        Return 0
    End If
    Dim As NumericOperandRange ValueRange
    If Coefficient Then
        If ArrayRangeAdd(CounterRange.Minimum, OffsetValue, ValueRange.Minimum) = 0 OrElse _
           ArrayRangeAdd(CounterRange.Maximum, OffsetValue, ValueRange.Maximum) = 0 Then Return 0
    Else
        ValueRange.Minimum = OffsetValue: ValueRange.Maximum = OffsetValue
    End If
    Return ArrayRangeFits(Fact.RowIndex, ValueRange)
End Function

Private Function BulkCopyOriginal(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, "array-subscript-symbol") > 0 Then Return ExpressionRow
        Dim As LongInt Previous = Schema27Alias(Schema27Key("expression-predecessor", IdentityText))
        If Previous > 0 Then
            ExpressionRow = Schema27Find("E", Schema27Value(Previous, 4))
        Else
            Dim As SemanticExpressionFact Fact, Child
            If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse Fact.OperatorRow = 0 Then Return 0
            Dim As String Family = Schema27Value(Fact.OperatorRow, 2)
            If Family <> "group" AndAlso Family <> "cast" Then Return 0
            If SemanticExpressionRead(Schema27Number(Fact.OperatorRow, 4), Child) = 0 OrElse Child.Identity >= Fact.Identity OrElse _
               BulkCopySameRepresentation(Fact, Child) = 0 Then Return 0
            ExpressionRow = Child.RowIndex
        End If
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function BulkCopyArray(ByVal SymbolId As LongInt, ByVal HeaderRow As LongInt, _
    DeclarationRows() As Long, Escapes() As UByte, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse Escapes(SymbolId) OrElse DeclarationRows(SymbolId) = 0 Then Return 0
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 1 OrElse .ElementBytes < 1 Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) <> 0 OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        If (.DataTypeId And &H1E0) = 0 Then
            ' Managed strings and aggregates have assignment/lifetime contracts.
            ' Floating loads can also quiet signalling NaNs on some backends.
            ' A raw byte operation must not silently replace either behavior.
            Select Case .DataTypeId And 31
            Case 1 To 3, 5, 6, 8 To 14
            Case Else: Return 0
            End Select
        End If
    End With
    Dim As LongInt HeaderOwner = Schema27Number(HeaderRow, 4)
    If HeaderOwner < 1 OrElse ContractSymbols(HeaderOwner).BodyHasOpaqueCode Then Return 0
    Dim As LongInt DeclarationRow = DeclarationRows(SymbolId)
    If Schema27Number(DeclarationRow, 4) <> HeaderOwner OrElse DeclarationRow >= HeaderRow Then Return 0
    ' The declaration's lexical lifetime must contain the whole loop. A fresh
    ' per-iteration array cannot become storage for one operation outside it.
    Dim As String OwnerBlock = Schema27Value(DeclarationRow, 3)
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(HeaderRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Schema27Value(BlockRow, 1) = OwnerBlock Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' The shared FOR index protects scalar counters. Its conservative address
' marks also include array descriptor setup, which is not a user escape.
' Rebuild array exposure from actual references and emitted ARG/ADDROF nodes.
Private Sub BulkCopyNativeEscapes(Escapes() As UByte, Aliases() As LongInt, DescriptorOwners() As LongInt, ByRef WorkLeft As LongInt)
    Dim As UByte ReferenceFormals()
    ReDim DescriptorOwners(0 To UBound(ContractSymbols)), ReferenceFormals(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt ArrayId = Schema27Number(RowIndex, 2), DescriptorId = Schema27Number(RowIndex, 4)
            If ArrayId > 0 AndAlso ArrayId <= UBound(Escapes) AndAlso DescriptorId > 0 AndAlso DescriptorId <= UBound(Escapes) Then _
                DescriptorOwners(DescriptorId) = CLng(ArrayId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Original address observations independently cover local pointer stores.
    ' A changed or absent ACC role cannot hide @array(index) behind such an
    ' alias. Compiler descriptor setup has no source address observation.
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-address-operand" Then
            Dim As SemanticExpressionFact Operand
            If SemanticExpressionRead(Schema27Number(RowIndex, 4), Operand) Then
                Dim As LongInt SymbolId = ContractResolveSymbol(Operand.SymbolId, Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then Escapes(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ContractParameterCount - 1
        With ContractParameters(Slot)
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(ReferenceFormals) AndAlso (.ModeText = "byref" OrElse .ModeText = "bydesc") Then ReferenceFormals(.SymbolId) = 1
        End With
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt TargetId
        With ContractNodes(NodeId)
            If .ClassId = 22 Then
                If .ArgumentMode = "byref" OrElse .ArgumentMode = "bydesc" Then
                    TargetId = .LeftId
                ElseIf .SymbolId > 0 AndAlso .SymbolId <= UBound(ReferenceFormals) AndAlso ReferenceFormals(.SymbolId) Then
                    TargetId = .LeftId
                End If
            ElseIf .ClassId = 6 Then
                Dim As LongInt ParentId = .ParentId
                For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
                    WorkLeft -= 1: If WorkLeft < 0 OrElse ParentId < 1 Then Exit For
                    If ContractNodes(ParentId).ClassId = 22 Then TargetId = .LeftId: Exit For
                    ParentId = ContractNodes(ParentId).ParentId
                Next Depth
            End If
        End With
        If TargetId > 0 Then
            Dim As LongInt SymbolId = BulkCopyNodeSymbol(TargetId, Aliases(), WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then
                Escapes(SymbolId) = 1
                If DescriptorOwners(SymbolId) > 0 Then Escapes(DescriptorOwners(SymbolId)) = 1
            End If
        End If
    Next NodeId
End Sub

' Dynamic arrays have no constant A-record bounds. Each local resize must be
' unconditional and have compiler-proven constant bounds. The last resize
' before the loop establishes the current shape; ERASE and unproved changes
' remain unknown.
Private Sub BulkCopyDynamicShapeIndex(Shapes() As BulkCopyDynamicShape, FirstTransfers() As LongInt, _
    DescriptorOwners() As LongInt, Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As LongInt Bound = UBound(ContractSymbols)
    ReDim Shapes(0 To Bound), FirstTransfers(0 To Bound)

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "bulk copy transfer index budget exceeded": Exit Sub
        Dim As Integer MayTransfer
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            ' These descriptor changes are indexed separately below. Counting
            ' one REDIM as a procedure transfer would hide a later known shape.
            If ArrayResizeRuntime(NodeId) = 0 AndAlso ArrayStorageErase(NodeId) = 0 Then _
                MayTransfer = -1
        ElseIf ContractNodes(NodeId).ClassId = 7 AndAlso _
            Schema20Choice(ContractNodes(NodeId).BranchKind, _
                "|unconditional|indirect|unknown|subroutine-return|") <> 0 Then
            MayTransfer = -1
        End If
        If MayTransfer = 0 Then Continue For
        Dim As LongInt ProcedureId = ContractNodes(NodeId).OwnerId
        If ProcedureId < 1 OrElse ProcedureId > Bound Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As LongInt StatementRow
        If OwnerRow > 0 Then StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow < 1 Then
            FirstTransfers(ProcedureId) = -1
        ElseIf FirstTransfers(ProcedureId) = 0 OrElse _
               (FirstTransfers(ProcedureId) > 0 AndAlso StatementRow < FirstTransfers(ProcedureId)) Then
            FirstTransfers(ProcedureId) = CLng(StatementRow)
        End If
    Next NodeId

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "bulk copy dynamic shape budget exceeded": Exit Sub
        Dim As Integer ResizeKind = ArrayResizeRuntime(NodeId)
        Dim As Integer IsErase = ArrayStorageErase(NodeId)
        If ResizeKind = 0 AndAlso IsErase = 0 Then Continue For
        Dim As LongInt ArrayId = ArrayStorageArgument(MemorySizeArgument(NodeId, 0, WorkLeft), _
            DescriptorOwners(), Aliases(), WorkLeft)
        If WorkLeft < 0 Then FailureText = "bulk copy dynamic descriptor input is incomplete": Exit Sub
        If ArrayId < 1 OrElse ArrayId > Bound Then Continue For
        If ContractSymbols(ArrayId).ArrayIsRuntime = 0 OrElse ContractSymbols(ArrayId).ArrayRank <> 1 Then Continue For
        If IsErase Then Shapes(ArrayId).State = 2: Continue For
        If Shapes(ArrayId).State = 2 Then Continue For

        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As LongInt StatementRow
        If OwnerRow > 0 Then StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        Dim As LongInt ProcedureId
        If StatementRow > 0 Then ProcedureId = Schema27Number(StatementRow, 4)
        If StatementRow < 1 OrElse ProcedureId < 1 OrElse ProcedureId > Bound OrElse _
           ArrayStorageLocal(ArrayId) = 0 Then
            Shapes(ArrayId).State = 2: Continue For
        End If

        Dim As ArrayStorageResize Shape
        Shape.ArrayId = ArrayId
        Shape.NodeId = NodeId
        Shape.StatementRow = StatementRow
        Shape.Kind = ResizeKind
        Shape.Rank = 0
        Shape.HasConstantShape = 0
        ArrayStorageShape Shape, WorkLeft
        If WorkLeft < 0 Then FailureText = "bulk copy dynamic bound traversal budget exceeded": Exit Sub
        Dim As Integer UnconditionalResize = ArrayStorageUnconditional(StatementRow, WorkLeft)
        If WorkLeft < 0 Then FailureText = "bulk copy dynamic scope budget exceeded": Exit Sub
        If Shape.HasConstantShape = 0 OrElse Shape.Rank <> 1 OrElse UnconditionalResize = 0 Then
            Shapes(ArrayId).State = 2: Continue For
        End If
        With Shapes(ArrayId)
            If .State = 0 Then
                .Bounds.Minimum = Shape.LowerBounds(0)
                .Bounds.Maximum = Shape.UpperBounds(0)
                .ResizeStatement = StatementRow
                .ProcedureId = ProcedureId
                .State = 1
            ElseIf .State = 1 Then
                If .ProcedureId <> ProcedureId OrElse .ResizeStatement < 1 OrElse _
                   .ResizeStatement = StatementRow OrElse _
                   Schema27Rows(.ResizeStatement).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                    .State = 2
                ElseIf StatementRow > .ResizeStatement Then
                    .Bounds.Minimum = Shape.LowerBounds(0)
                    .Bounds.Maximum = Shape.UpperBounds(0)
                    .ResizeStatement = StatementRow
                End If
            End If
        End With
    Next NodeId

    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "bulk copy dynamic owner budget exceeded": Exit Sub
        With Shapes(SymbolId)
            If .State = 1 AndAlso .ProcedureId > 0 AndAlso _
               (FirstTransfers(.ProcedureId) < 0 OrElse _
                (FirstTransfers(.ProcedureId) > 0 AndAlso FirstTransfers(.ProcedureId) < .ResizeStatement)) Then .State = 2
        End With
    Next SymbolId
End Sub

Private Function BulkCopyArrayBounds(ByVal SymbolId As LongInt, ByVal HeaderRow As LongInt, _
    FirstBounds() As LongInt, NextBounds() As LongInt, Shapes() As BulkCopyDynamicShape, _
    FirstTransfers() As LongInt, ByRef Bounds As NumericOperandRange, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(SymbolId).ArrayIsRuntime = 0 Then _
        Return ArrayRangeDimension(SymbolId, 0, FirstBounds(), NextBounds(), Bounds, WorkLeft)
    If SymbolId > UBound(Shapes) Then Return 0
    Dim As LongInt ProcedureId = Schema27Number(HeaderRow, 4)
    With Shapes(SymbolId)
        If .State <> 1 OrElse ProcedureId < 1 OrElse ProcedureId > UBound(FirstTransfers) OrElse _
           .ProcedureId <> ProcedureId OrElse .ResizeStatement >= HeaderRow Then Return 0
        If FirstTransfers(ProcedureId) < 0 OrElse _
           (FirstTransfers(ProcedureId) > 0 AndAlso FirstTransfers(ProcedureId) < .ResizeStatement) Then Return 0
        If Schema27Rows(.ResizeStatement).ModuleOrdinal <> Schema27Rows(HeaderRow).ModuleOrdinal Then Return 0
        Bounds = .Bounds
    End With
    Return -1
End Function

Private Function BulkCopyRegion(ByVal ExpressionRow As LongInt, ByRef LoopFact As BulkCopyLoop, ByVal LoopSlot As LongInt, _
    ByVal StatementRow As LongInt, Auxiliary() As BulkCopyAuxiliary, ByVal AuxiliaryCount As LongInt, ByRef TraversalNegative As Integer, _
    ByRef SymbolId As LongInt, ByRef Region As NumericOperandRange, FirstBounds() As LongInt, NextBounds() As LongInt, _
    DeclarationRows() As Long, Escapes() As UByte, Shapes() As BulkCopyDynamicShape, FirstTransfers() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt SymbolRow = Schema27Find("K", "expression", IdentityText, "array-subscript-symbol")
    If SymbolRow = 0 Then Return 0
    SymbolId = Schema27Number(SymbolRow, 4)
    If BulkCopyArray(SymbolId, LoopFact.HeaderRow, DeclarationRows(), Escapes(), WorkLeft) = 0 OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "array-subscript-rank"), 4) <> "1" OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "array-storage-kind"), 4) <> "variable" Then Return 0
    Dim As LongInt IndexId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-index:0"), 4)
    Dim As Integer Coefficient
    Dim As NumericRangeValue OffsetValue
    Dim As NumericOperandRange IndexRange = LoopFact.CounterRange
    Dim As Integer Accepted = BulkCopyLinear(IndexId, LoopFact.CounterId, IndexRange, Coefficient, OffsetValue, WorkLeft)
    TraversalNegative = LoopFact.StepNegative
    If Accepted = 0 OrElse Coefficient <> 1 Then
        Accepted = 0
        For Slot As LongInt = 1 To AuxiliaryCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            With Auxiliary(Slot)
                If .Valid = 0 OrElse .LoopSlot <> LoopSlot Then Continue For
                Dim As NumericRangeValue FirstValue = .InitialValue, LastValue, DeltaValue
                DeltaValue.Magnitude = LoopFact.ElementCount - 1: DeltaValue.NegativeValue = .StepNegative
                If .IncrementStatement < StatementRow Then
                    Dim As NumericRangeValue OneStep
                    OneStep.Magnitude = 1: OneStep.NegativeValue = .StepNegative
                    If ArrayRangeAdd(FirstValue, OneStep, FirstValue) = 0 Then Continue For
                End If
                If ArrayRangeAdd(FirstValue, DeltaValue, LastValue) = 0 Then Continue For
                If .StepNegative Then
                    IndexRange.Minimum = LastValue: IndexRange.Maximum = FirstValue
                Else
                    IndexRange.Minimum = FirstValue: IndexRange.Maximum = LastValue
                End If
                Coefficient = 0
                If BulkCopyLinear(IndexId, .SymbolId, IndexRange, Coefficient, OffsetValue, WorkLeft) AndAlso Coefficient = 1 Then
                    Accepted = -1: TraversalNegative = .StepNegative: Exit For
                End If
            End With
        Next Slot
    End If
    If Accepted = 0 OrElse Coefficient <> 1 Then Return 0
    If ArrayRangeAdd(IndexRange.Minimum, OffsetValue, Region.Minimum) = 0 OrElse _
       ArrayRangeAdd(IndexRange.Maximum, OffsetValue, Region.Maximum) = 0 Then Return 0
    Dim As NumericOperandRange Bounds
    If BulkCopyArrayBounds(SymbolId, LoopFact.HeaderRow, FirstBounds(), NextBounds(), Shapes(), FirstTransfers(), Bounds, WorkLeft) = 0 Then Return 0
    Return NumericRangeCompare(Region.Minimum, Bounds.Minimum) >= 0 AndAlso NumericRangeCompare(Region.Maximum, Bounds.Maximum) <= 0
End Function

#EndIf
' end of fb_linter_bulk_copy_inputs.bi
