' Project: fb-linter
' File: fb_linter_memory_size_rules.bi
' Purpose: Review typed allocation sizes and direct reallocation assignments.
' Responsibilities: Canonical runtime calls, original size queries and type layout.
' This file intentionally does NOT guess pointer types from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMORY_SIZE_RULES_BI
#Define FB_LINTER_MEMORY_SIZE_RULES_BI

' Rebuilt for each accepted root. These lists retain contributing query
' provenance, not aliases between equal values or AST storage owners.
Dim Shared MemorySizeOriginHeads() As LongInt
Dim Shared MemorySizeOriginNext() As LongInt

' -------------------------------------------------------------------------
' Selected argument and pointee types
' -------------------------------------------------------------------------

Function MemorySizeArgument(ByVal CallId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
    If ParameterIndex < 0 Then Return 0
    Return ContractCallArgument(CallId, ContractParameters(ParameterIndex).SymbolId, WorkLeft)
End Function

' The ARG receipt owns the original parsed input. The value child may already
' contain folding, pointer scaling or runtime conversions that erase it.
Function MemorySemanticArgumentExpression(ByVal CallId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Dim As LongInt ParameterIndex = ContractParameterAt(ContractNodes(CallId).SymbolId, Ordinal)
    If ParameterIndex < 0 Then Return 0
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Do While ArgumentId > 0 AndAlso ArgumentId <= UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(ArgumentId).SymbolId = ContractParameters(ParameterIndex).SymbolId Then _
            Return Schema27Find("E", Schema27Value(Schema27Find("K", "node", _
                LTrim(Str(ArgumentId)), "call-argument-expression"), 4))
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Function MemorySizeReallocation(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            Return (.OriginText = "runtime" AndAlso .NameText = "REALLOCATE" AndAlso .AliasText = "realloc")
        End With
    End With
End Function

Function MemorySizeInteger(ByVal NodeId As LongInt, ByRef Magnitude As ULongInt, _
    ByRef NegativeValue As Integer) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As String ValueKey = ContractNodes(NodeId).ConstantKey
    Dim As Integer Separator = InStr(ValueKey, ":")
    If Separator < 1 Then Return 0
    If Left(ValueKey, Separator - 1) <> "signed" AndAlso Left(ValueKey, Separator - 1) <> "unsigned" Then Return 0
    Return ConversionIntegerMagnitude(Mid(ValueKey, Separator + 1), Magnitude, NegativeValue)
End Function

' Exact storage keys retain every field identity. Merely counting fields can
' confuse record.left with record.right. Dynamic indexing and calls stay unknown.
Function MemorySizeStorageKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return ""
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    Dim As String ChildKey
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If .SymbolId > 0 Then Return "v:" + LTrim(Str(.SymbolId)) + ":" + LTrim(Str(.ByteOffset))
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return MemorySizeStorageKey(.LeftId, WorkLeft, Depth + 1)
        Case 19 ' AST_NODECLASS_FIELD, preserving its canonical field symbol.
            ChildKey = MemorySizeStorageKey(.LeftId, WorkLeft, Depth + 1)
            If Len(ChildKey) > 0 Then Return "f:" + LTrim(Str(.SymbolId)) + ":" + LTrim(Str(.ByteOffset)) + ":" + ChildKey
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            ChildKey = MemorySizeStorageKey(.LeftId, WorkLeft, Depth + 1)
            If Len(ChildKey) > 0 Then Return "d:" + LTrim(Str(.ByteOffset)) + ":" + ChildKey
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (.DataTypeId And &H1E0) = 0 OrElse (.OperatorText <> "add" AndAlso .OperatorText <> "subtract") Then Return ""
            If .RightId < 1 OrElse .RightId > UBound(ContractNodes) Then Return ""
            Dim As String OffsetKey = ContractNodes(.RightId).ConstantKey
            If Left(OffsetKey, 7) <> "signed:" AndAlso Left(OffsetKey, 9) <> "unsigned:" Then Return ""
            ChildKey = MemorySizeStorageKey(.LeftId, WorkLeft, Depth + 1)
            If Len(ChildKey) > 0 Then Return .OperatorText + ":" + OffsetKey + ":" + ChildKey
        End Select
    End With
    Return ""
End Function

Function MemorySizeManaged(ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If (DataTypeId And &H1E0) <> 0 Then Return 0
    ' Dynamic String and UString contain owned storage, unlike fixed buffers.
    If (DataTypeId And 31) = 17 OrElse (DataTypeId And 31) = 26 Then Return -1
    If SubTypeId < 1 OrElse SubTypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SubTypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        If .DefaultConstructorId > 0 OrElse .DestructorId > 0 OrElse .VirtualTableElements > 0 Then Return -1
        Dim As LongInt FieldId = .FirstField
        Dim As LongInt VisitedCount
        Do While FieldId > 0
            WorkLeft -= 1: VisitedCount += 1
            If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) OrElse VisitedCount > UBound(ContractSymbols) Then
                WorkLeft = -1
                Return 0
            End If
            With ContractSymbols(FieldId)
                If .ArrayIsRuntime Then Return -1
                If MemorySizeManaged(.DataTypeId, .SubTypeId, WorkLeft, Depth + 1) Then Return -1
                FieldId = .NextField
            End With
        Loop
    End With
    Return 0
End Function

Function MemorySizePointeeBytes(ByVal TargetId As LongInt, ByVal ModuleOrdinal As LongInt) As LongInt
    With ContractNodes(TargetId)
        If (.DataTypeId And &H1E0) <> &H20 Then Return 0
        If .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) Then Return ContractSymbols(.SubTypeId).ElementBytes
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(.DataTypeId And 31)))
        Return Schema27Number(TypeRow, 4)
    End With
End Function

Function MemorySizeQuery(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef KindText As String = "", ByVal PointerOnly As Integer = -1, ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If ExpressionRow = 0 Then Return 0
    Dim As String ExpressionId = Schema27Value(ExpressionRow, 1)
    Dim As LongInt QueryRow = Schema27Find("K", "expression", ExpressionId, "size-query-dtype")
    If QueryRow > 0 AndAlso (Len(KindText) = 0 OrElse _
       Schema27Value(Schema27Find("K", "expression", ExpressionId, "size-query-kind"), 4) = KindText) Then
        If PointerOnly = 0 OrElse ((Schema27Number(QueryRow, 4) And &H1E0) <> 0 AndAlso _
           Schema27Value(Schema27Find("K", "expression", ExpressionId, "size-query-input"), 4) <> "array") Then Return ExpressionRow
    End If
    Dim As LongInt Operands = Schema27Find("EX", ExpressionId)
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt OriginRow = MemorySizeOriginHeads(Schema27Number(ExpressionRow, 1))
    Do While OriginRow > 0
        Dim As LongInt OriginResult = MemorySizeQuery(Schema27Find("E", Schema27Value(OriginRow, 4)), _
            WorkLeft, KindText, PointerOnly, Depth + 1)
        If OriginResult > 0 Then Return OriginResult
        If WorkLeft < 0 Then Return 0
        OriginRow = MemorySizeOriginNext(OriginRow)
    Loop
    If Operands = 0 Then Return 0
    Dim As LongInt ResultRow = MemorySizeQuery(Schema27Find("E", Schema27Value(Operands, 4)), WorkLeft, KindText, PointerOnly, Depth + 1)
    If ResultRow > 0 Then Return ResultRow
    Return MemorySizeQuery(Schema27Find("E", Schema27Value(Operands, 5)), WorkLeft, KindText, PointerOnly, Depth + 1)
End Function

Sub MemorySizeExpressionIndex(Expressions() As LongInt, SizeQueries() As LongInt, ByRef WorkLeft As LongInt)
    ReDim Expressions(0 To UBound(ContractNodes))
    ReDim SizeQueries(0 To UBound(ContractNodes))
    Dim As LongInt MaxExpressionId, ExpressionId
    Dim As LongInt ExpressionIndex = Schema27First("E")
    Do While ExpressionIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        ExpressionId = Schema27Number(ExpressionIndex, 1)
        If ExpressionId > MaxExpressionId Then MaxExpressionId = ExpressionId
        ExpressionIndex = Schema27Rows(ExpressionIndex).NextTag
    Loop
    ReDim MemorySizeOriginHeads(0 To MaxExpressionId)
    ReDim MemorySizeOriginNext(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H"), NodeId, ExpressionRow
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            NodeId = Schema27Number(RowIndex, 2)
            ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeId > 0 AndAlso NodeId <= UBound(Expressions) Then
                ' A folded AST can retain an operand and its later result.
                ' The result owns the complete EX tree; the earliest operand
                ' alone cannot describe a multiplication's original size input.
                If Schema27Number(ExpressionRow, 1) > Schema27Number(Expressions(NodeId), 1) Then Expressions(NodeId) = ExpressionRow
                If Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "size-query-kind") > 0 Then _
                    SizeQueries(NodeId) = ExpressionRow
            End If
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso _
               Schema27Value(RowIndex, 5) = "size-query-source" Then
            ExpressionId = Schema27Number(RowIndex, 2)
            MemorySizeOriginNext(RowIndex) = MemorySizeOriginHeads(ExpressionId)
            MemorySizeOriginHeads(ExpressionId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' Compiler-owned allocation and reallocation reviews
' -------------------------------------------------------------------------

#Include Once "fb_linter_realloc_overwrite_inputs.bi"

Sub RunMemorySizeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL802", "memory") = 0 AndAlso RuleIsEnabled("FBL-PTR-004", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-005", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-006", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-007", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-008", "ptr") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As Integer QueryFactsAvailable = -1
    If RuleIsEnabled("FBL-PTR-005", "ptr") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
                QueryFactsAvailable = 0
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: size query inputs are unavailable for " + RootPath
                Exit For
            End If
        Next ModuleOrdinal
    End If
    Dim As Integer CheckOverwrite = RuleIsEnabled("FBL802", "memory") OrElse RuleIsEnabled("FBL-PTR-006", "ptr")
    Dim As ReallocCopyContext RetainedCopies
    Dim As String OverwriteFailure
    If CheckOverwrite Then
        Dim As String CopyFailure
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If ExpressionReceiptCapability(ModuleOrdinal, "native-ir-control-flow") = 0 OrElse _
               ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 Then
                RecordAnalysisFailure "fb-linter: reallocation overwrite facts are unavailable for " + RootPath: Exit Sub
            End If
        Next ModuleOrdinal
        If ReallocCopyInit(RetainedCopies, WorkLeft, CopyFailure) = 0 Then
            If Len(CopyFailure) = 0 Then CopyFailure = "reallocation copy flow is unavailable"
            RecordAnalysisFailure "fb-linter: " + CopyFailure + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As LongInt Expressions(), SizeQueries()
    Dim As UByte FindingsByNode()
    MemorySizeExpressionIndex Expressions(), SizeQueries(), WorkLeft
    ReDim FindingsByNode(0 To UBound(ContractNodes))
    Dim As LongInt NodeId
    Dim As LongInt TargetId, CallId, SizeId, ItemSizeId, InputId, PhaseRow, ElementBytes, QueryRow
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue, IsReallocation
    For NodeId = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        TargetId = ContractNodes(NodeId).LeftId
        CallId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
        If TargetId < 1 OrElse CallId < 1 Then Continue For
        IsReallocation = MemorySizeReallocation(CallId)
        Dim As Integer ExternalReallocation
        If CheckOverwrite Then ExternalReallocation = ReallocExternalCall(CallId, OverwriteFailure)
        If Len(OverwriteFailure) Then
            RecordAnalysisFailure "fb-linter: " + OverwriteFailure + " for " + RootPath: Exit Sub
        End If
        If ExternalReallocation Then
            PhaseRow = MemorySemanticPhase(NodeId)
            If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then
                InputId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
                Dim As String TargetKey = MemorySizeStorageKey(TargetId, WorkLeft)
                Dim As String InputKey = MemorySizeStorageKey(InputId, WorkLeft)
                If Len(TargetKey) > 0 AndAlso TargetKey = InputKey Then
                    If ReallocCopyRetained(TargetId, CallId, PhaseRow, RetainedCopies, WorkLeft) = 0 Then FindingsByNode(NodeId) Or= 1
                End If
            End If
            ' Imported C realloc has target-library zero-size behavior. The
            ' native ReAllocate release exemption below does not apply here.
            Continue For
        End If
        If MemorySemanticCall(CallId) <> 1 AndAlso IsReallocation = 0 Then Continue For
        PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As Integer SizeOrdinal = IIf(IsReallocation, 1, 0)
        SizeId = MemorySemanticUnwrap(MemorySizeArgument(CallId, SizeOrdinal, WorkLeft), WorkLeft)
        If SizeId = 0 Then Continue For
        Dim As Integer HasExactSize = MemorySizeInteger(SizeId, Magnitude, NegativeValue)
        ItemSizeId = 0
        If IsReallocation = 0 AndAlso ContractSymbols(ContractNodes(CallId).SymbolId).NameText = "CALLOCATE" Then
            ItemSizeId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 1, WorkLeft), WorkLeft)
            Dim As ULongInt ItemBytes
            Dim As Integer ItemNegative
            If HasExactSize = 0 OrElse MemorySizeInteger(ItemSizeId, ItemBytes, ItemNegative) = 0 OrElse NegativeValue OrElse ItemNegative Then
                HasExactSize = 0
            ElseIf ItemBytes = 0 OrElse Magnitude = 0 Then
                Magnitude = 0
            ElseIf Magnitude > Not(0ull) \ ItemBytes Then
                HasExactSize = 0
            Else
                Magnitude *= ItemBytes
            End If
        End If
        ' A zero-size realloc releases its block. A null result there does not
        ' lose the original allocation through an allocation-failure path.
        If HasExactSize AndAlso Magnitude = 0 Then Continue For
        If IsReallocation Then
            InputId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
            Dim As String TargetKey = MemorySizeStorageKey(TargetId, WorkLeft)
            Dim As String InputKey = MemorySizeStorageKey(InputId, WorkLeft)
            If CheckOverwrite AndAlso Len(TargetKey) > 0 AndAlso TargetKey = InputKey Then
                If ReallocCopyRetained(TargetId, CallId, PhaseRow, RetainedCopies, WorkLeft) = 0 Then FindingsByNode(NodeId) Or= 1
            End If
        End If
        If (ContractNodes(TargetId).DataTypeId And &H1E0) <> &H20 Then Continue For
        Dim As LongInt PointeeType = ContractNodes(TargetId).DataTypeId - &H20
        If MemorySizeManaged(PointeeType, ContractNodes(TargetId).SubTypeId, WorkLeft) Then
            FindingsByNode(NodeId) Or= IIf(IsReallocation, 8, 16)
        End If
        If IsReallocation = 0 Then
            ElementBytes = MemorySizePointeeBytes(TargetId, Schema27Rows(PhaseRow).ModuleOrdinal)
            If HasExactSize AndAlso NegativeValue = 0 AndAlso ElementBytes > 0 AndAlso Magnitude < CULngInt(ElementBytes) Then _
                FindingsByNode(NodeId) Or= 2
            QueryRow = 0
            If QueryFactsAvailable Then
                QueryRow = SizeQueries(SizeId)
                If QueryRow = 0 Then QueryRow = MemorySizeQuery(Expressions(SizeId), WorkLeft)
                ' CALLOCATE multiplies count by item size. Either argument can
                ' contain a folded pointer-size query, so retain both inputs.
                If QueryRow = 0 AndAlso ItemSizeId > 0 Then
                    QueryRow = SizeQueries(ItemSizeId)
                    If QueryRow = 0 Then QueryRow = MemorySizeQuery(Expressions(ItemSizeId), WorkLeft)
                End If
            End If
            If QueryRow > 0 Then
                QueryRow = MemorySizeQuery(QueryRow, WorkLeft)
                If QueryRow > 0 Then
                    FindingsByNode(NodeId) Or= 4
                    SizeQueries(NodeId) = QueryRow
                End If
            End If
        End If
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: memory size work budget exceeded for " + RootPath
        Exit Sub
    End If
    For NodeId = 1 To UBound(FindingsByNode)
        If FindingsByNode(NodeId) And 1 Then
            MemorySemanticReport RootPath, NodeId, "FBL802", "compiler-selected reallocation overwrites the pointer passed to realloc; allocation failure can lose its original value."
            If RuleIsEnabled("FBL-PTR-006", "ptr") Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-006", _
                "compiler-selected reallocation overwrites its original pointer storage.", "ptr"
        End If
        If FindingsByNode(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, _
            "FBL-PTR-004", "compiler-valued allocation byte count is smaller than one element of its selected pointer target type.", "ptr"
        If FindingsByNode(NodeId) And 4 Then NumericSemanticReport RootPath, SizeQueries(NodeId), 0, _
            "FBL-PTR-005", "compiler-selected allocation size query measures pointer storage; review whether pointee storage was intended.", "ptr"
        If FindingsByNode(NodeId) And 8 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-007", _
            "compiler-selected raw reallocation of managed storage bypasses constructor and relocation policy.", "ptr"
        If FindingsByNode(NodeId) And 16 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-008", _
            "compiler-selected raw allocation for a managed type bypasses its initialization policy.", "ptr"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_memory_size_rules.bi
