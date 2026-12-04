' Project: fb-linter
' File: fb_linter_pointer_array_rules.bi
' Purpose: Review indexed storage owned by stable local allocations.
' Responsibilities: Actual allocation capacities and canonical pointer inputs.
' This file intentionally does NOT guess array ownership from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_ARRAY_RULES_BI
#Define FB_LINTER_POINTER_ARRAY_RULES_BI

Type PointerArrayCapacity
    Elements As ULongInt
    Known As Integer
    IsCleared As Integer
    HasArrayUse As Integer
End Type

Function PointerArrayElementBytes(ByVal SymbolId As LongInt, ByVal ModuleOrdinal As LongInt) As LongInt
    With ContractSymbols(SymbolId)
        Dim As LongInt PointerDepth = .DataTypeId And &H1E0
        If PointerDepth = 0 Then Return 0
        If PointerDepth > &H20 Then Return Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "9"), 4)
        If (.DataTypeId And 31) = 20 Then
            If .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) Then Return ContractSymbols(.SubTypeId).ElementBytes
            Return 0
        End If
        Return Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(.DataTypeId And 31))), 4)
    End With
End Function

' Counts come from the selected call's converted arguments. Division avoids
' overflow while reducing an actual byte capacity to complete typed elements.
' A reallocation is outside this initial ownership proof.
Sub PointerArrayCapacities(Owners() As MemoryFamilyOwner, Capacities() As PointerArrayCapacity, ByRef WorkLeft As LongInt)
    ReDim Capacities(0 To UBound(Owners))
    For SymbolId As LongInt = 1 To UBound(Owners)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With Owners(SymbolId)
            If .InitializerId = 0 OrElse .Escapes OrElse .HasOtherWrite Then Continue For
            Dim As LongInt ValueId = MemoryFamilyValue(ContractNodes(.InitializerId).RightId, WorkLeft)
            Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("N", LTrim(Str(.InitializerId)))).ModuleOrdinal
            Dim As LongInt ElementBytes = PointerArrayElementBytes(SymbolId, ModuleOrdinal)
            If ElementBytes < 1 Then Continue For
            Dim As ULongInt CountValue, UnitValue
            Dim As Integer NegativeValue
            If .Family = MEMORY_FAMILY_RAW AndAlso MemorySemanticCall(ValueId) = 1 Then
                Dim As LongInt ArgumentId = MemorySemanticUnwrap(MemorySizeArgument(ValueId, 0, WorkLeft), WorkLeft)
                If ArgumentId = 0 OrElse MemorySizeInteger(ArgumentId, CountValue, NegativeValue) = 0 OrElse NegativeValue Then Continue For
                Dim As LongInt ProcedureId = ContractNodes(ValueId).SymbolId
                If ContractSymbols(ProcedureId).AliasText = "calloc" Then
                    ArgumentId = MemorySemanticUnwrap(MemorySizeArgument(ValueId, 1, WorkLeft), WorkLeft)
                    If ArgumentId = 0 OrElse MemorySizeInteger(ArgumentId, UnitValue, NegativeValue) = 0 OrElse NegativeValue Then Continue For
                    If CountValue > 0 AndAlso UnitValue > &HFFFFFFFFFFFFFFFFULL \ CountValue Then Continue For
                    CountValue *= UnitValue
                    Capacities(SymbolId).IsCleared = -1
                End If
                Capacities(SymbolId).Elements = CountValue \ CULngInt(ElementBytes)
                Capacities(SymbolId).Known = -1
            ElseIf .Family = MEMORY_FAMILY_SCALAR OrElse .Family = MEMORY_FAMILY_ARRAY Then
                Dim As String TemporaryText = LTrim(Str(ContractNodes(ValueId).SymbolId))
                Dim As String CountText = Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-elements"), 4)
                If CountText = "unknown" OrElse ConversionIntegerMagnitude(CountText, CountValue, NegativeValue) = 0 OrElse NegativeValue Then Continue For
                Capacities(SymbolId).Elements = CountValue
                Capacities(SymbolId).Known = -1
                Capacities(SymbolId).IsCleared = (Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-clear"), 4) = "1")
            End If
        End With
    Next SymbolId
End Sub

Sub RunPointerArrayChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-019", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-021", "ptr") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-indexes"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed allocation index inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT, Aliases(), DeleteStatements()
    Dim As MemoryFamilyOwner Owners()
    ReDim Owners(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim DeleteStatements(0 To Schema27RowCount)
    MemoryFamilyObservations Owners(), DeleteStatements(), Aliases(), WorkLeft
    Dim As PointerArrayCapacity Capacities()
    PointerArrayCapacities Owners(), Capacities(), WorkLeft
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings(), LiveIndexes()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    ReDim LiveIndexes(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                If (ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse ContractNodes(NodeId).ClassId = 19) AndAlso _
                   Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then LiveIndexes(Schema27Number(RowIndex, 4)) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-index-operand" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            ' Address-only one-past indexing is permitted. It has no actual
            ' dereference snapshot, as do calls removed by SIZEOF evaluation.
            If Unevaluated(ExpressionId) OrElse LiveIndexes(ExpressionId) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt PointerRow = NumericUngroup(Schema27Find("E", Schema27Value(RowIndex, 4)), WorkLeft)
            PointerRow = ExpressionParsedResult(PointerRow, OriginHeads(), NextOrigins(), WorkLeft)
            If Schema27Number(PointerRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(PointerRow, 13), Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Capacities) AndAlso Capacities(SymbolId).Known Then
                    Dim As LongInt IndexRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "pointer-index-index"), 4))
                    Dim As ULongInt IndexValue
                    Dim As Integer NegativeValue
                    If NumericSemanticInteger(IndexRow, IndexValue, NegativeValue) Then
                        If NegativeValue OrElse IndexValue >= Capacities(SymbolId).Elements Then Findings(ExpressionId) = 1
                        If IndexValue > 0 Then Capacities(SymbolId).HasArrayUse = -1
                    Else
                        Capacities(SymbolId).HasArrayUse = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: pointer array work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, "FBL-PTR-019", _
            "compiler-valued index lies outside the complete element capacity of this stable local allocation.", "ptr"
    Next ExpressionId
    For SymbolId As LongInt = 1 To UBound(Capacities)
        If Capacities(SymbolId).HasArrayUse = 0 OrElse Capacities(SymbolId).Elements < 2 OrElse Owners(SymbolId).Family <> MEMORY_FAMILY_RAW Then Continue For
        With ContractSymbols(SymbolId)
            Dim As ConversionNumericType ElementType
            Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("N", LTrim(Str(Owners(SymbolId).InitializerId)))).ModuleOrdinal
            If (.DataTypeId And &H1E0) = &H20 AndAlso NumericSemanticType(.DataTypeId - &H20, .SubTypeId, ElementType, ModuleOrdinal) Then
                MemorySemanticReport RootPath, Owners(SymbolId).InitializerId, "FBL-PTR-021", _
                    "stable local raw storage is indexed as a primitive numeric array; consider a dynamic array with compiler-owned bounds and lifetime.", "ptr"
            End If
        End With
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_pointer_array_rules.bi
