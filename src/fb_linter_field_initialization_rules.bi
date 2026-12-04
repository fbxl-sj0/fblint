' Project: fb-linter declaration policy
' File: fb_linter_field_initialization_rules.bi
' Purpose: Review immediate field assignments after native default initialization.
' Responsibilities: Native field order, local storage, parsed adjacency and sites.
' This file intentionally does NOT parse TYPE bodies or evaluate source expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FIELD_INITIALIZATION_RULES_BI
#Define FB_LINTER_FIELD_INITIALIZATION_RULES_BI

' This includes indexing and proposed findings. Publication is budgeted before
' any finding is visible, so a late limit cannot leave a partial rule result.
Const FIELD_INITIALIZATION_WORK_LIMIT As LongInt = 64000000

' -------------------------------------------------------------------------
' Complete native aggregate layouts
' -------------------------------------------------------------------------

Private Function FieldInitializationNested(ByVal TypeId As LongInt, ValidTypes() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > 64 Then WorkLeft = -1: Return 0
    If TypeId < 1 OrElse TypeId > UBound(ValidTypes) Then Return 0
    If ValidTypes(TypeId) = 0 Then Return 0
    For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "declared-field:" + LTrim(Str(Ordinal))), 4)
        If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(FieldId).DataTypeId = 20 Then
            If FieldInitializationNested(ContractSymbols(FieldId).SubTypeId, ValidTypes(), WorkLeft, Depth + 1) = 0 Then Return 0
        End If
    Next Ordinal
    Return -1
End Function

Private Function FieldInitializationTypes(ValidTypes() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim ValidTypes(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .OriginText <> "source" OrElse _
               .IsUnion OrElse .BaseTypeId <> 0 OrElse .HasDeclaredFieldCount = 0 OrElse .DeclaredFieldCount < 1 OrElse _
               .DefaultConstructorId <> 0 OrElse .CopyConstructorId <> 0 OrElse .ConstCopyConstructorId <> 0 OrElse _
               .DestructorId <> 0 OrElse .CopyAssignmentId <> 0 OrElse .ConstCopyAssignmentId <> 0 OrElse _
               .VirtualTableId <> 0 OrElse .VirtualTableElements <> 0 Then Continue For
            Dim As String TypeText = LTrim(Str(SymbolId))
            If Schema27Value(Schema27Find("K", "symbol", TypeText, "layout-finalized"), 4) <> "1" Then Continue For
            ValidTypes(SymbolId) = 1
        End With
    Next SymbolId
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractSymbols(SymbolId)
            Dim As LongInt OwnerId = .OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(ValidTypes) OrElse ValidTypes(OwnerId) = 0 Then Continue For
            ' Ordinary methods and nested declarations do not change aggregate
            ' initialization. A constructor changes TYPE into a constructor call.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                If .ProcedureKind = "constructor" Then ValidTypes(OwnerId) = 0
                Continue For
            End If
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OriginText <> "source" OrElse _
               .HasFieldArrayRank = 0 OrElse .FieldArrayRank < 0 OrElse .ArrayIsRuntime OrElse _
               .InitializerNodeId <> 0 OrElse .VisibilityText <> "public" OrElse .ElementBytes < 1 Then
                ValidTypes(OwnerId) = 0: Continue For
            End If
            If (.DataTypeId And &H1E0) = 0 Then
                Select Case .DataTypeId
                Case 1, 2, 3, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 20
                    ' Plain scalar values have the same assignment conversion in
                    ' a positional initializer. Managed strings do not.
                Case Else
                    ValidTypes(OwnerId) = 0: Continue For
                End Select
            End If
            Dim As String FieldText = LTrim(Str(SymbolId))
            If Schema27Value(Schema27Find("K", "symbol", FieldText, "bit-width"), 4) <> "0" Then ValidTypes(OwnerId) = 0
        End With
    Next SymbolId
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If ValidTypes(SymbolId) = 0 Then Continue For
        Dim As LongInt PreviousEnd
        Dim As String TypeText = LTrim(Str(SymbolId))
        For Ordinal As LongInt = 1 To ContractSymbols(SymbolId).DeclaredFieldCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", TypeText, "declared-field:" + LTrim(Str(Ordinal))), 4)
            If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
            Dim As LongInt FieldRow = Schema27Find("T", LTrim(Str(FieldId)))
            Dim As LongInt OffsetBytes = Schema27Number(FieldRow, 14)
            Dim As LongInt LengthBytes = ContractSymbols(FieldId).ElementBytes
            ' The explicit native order determines argument order. Layout
            ' checks separately reject overlapping anonymous/union storage.
            If OffsetBytes < PreviousEnd OrElse LengthBytes > ContractSymbols(SymbolId).ElementBytes OrElse _
               OffsetBytes > ContractSymbols(SymbolId).ElementBytes - LengthBytes Then
                ValidTypes(SymbolId) = 0: Exit For
            End If
            PreviousEnd = OffsetBytes + LengthBytes
        Next Ordinal
    Next SymbolId
    ' A fixed array may be left at its default value; an aggregate field can
    ' itself be supplied as a positional value. Both require trivial element
    ' types all the way down, so no hidden construction or cleanup moves.
    For SymbolId As LongInt = 1 To UBound(ValidTypes)
        If ValidTypes(SymbolId) Then
            If FieldInitializationNested(SymbolId, ValidTypes(), WorkLeft) = 0 Then ValidTypes(SymbolId) = 0
        End If
    Next SymbolId
    Return -1
End Function

' -------------------------------------------------------------------------
' Original direct field stores and effect order
' -------------------------------------------------------------------------

Private Function FieldInitializationPayload(ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, _
    Nodes() As Long, ByRef WorkLeft As LongInt) As String
    WorkLeft -= 1
    If NodeId < 1 OrElse NodeId > Store.NodeCount Then Return ""
    Dim As String Payload = Schema27Value(Nodes(Store.NodeBase + NodeId), 4)
    WorkLeft -= Len(Payload)
    Return Payload
End Function

Private Function FieldInitializationConstant(ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, _
    Nodes() As Long, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > 64 Then WorkLeft = -1: Return 0
    Dim As String Payload = FieldInitializationPayload(Store, NodeId, Nodes(), WorkLeft)
    If WorkLeft < 0 OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Select Case ValLng(FblintTsvField(Payload, 0))
    Case 16
        Return FblintTsvField(Payload, 11) <> "none"
    Case 5
        Return FieldInitializationConstant(Store, ValLng(FblintTsvField(Payload, 13)), Nodes(), WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

Private Function FieldInitializationField(ByRef Store As AssignmentStorage, ByVal VariableId As LongInt, _
    Nodes() As Long, ByRef WorkLeft As LongInt) As LongInt
    Dim As String Assignment = Schema27Value(Store.Input.PropertyRow, 4)
    If FblintTsvField(Assignment, 2) <> "copy" OrElse FblintTsvField(Assignment, 4) <> "builtin" Then Return 0
    Dim As String Payload = FieldInitializationPayload(Store, Store.LeftRoot, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> 19 OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt FieldId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
    If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(FieldId).OwnerId <> ContractSymbols(VariableId).SubTypeId Then Return 0
    ' A constant array subscript may already have folded into VAR's offset.
    ' Selecting an array field's first element is not a whole-field store.
    If ContractSymbols(FieldId).FieldArrayRank <> 0 Then Return 0
    Payload = FieldInitializationPayload(Store, ValLng(FblintTsvField(Payload, 13)), Nodes(), WorkLeft)
    ' Require the actual local aggregate, not a pointer loaded from one of its
    ' fields, an alias, an indexed receiver or an overloaded property.
    If ValLng(FblintTsvField(Payload, 0)) <> 17 OrElse _
       EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3))) <> VariableId OrElse _
       FblintTsvField(Payload, 15) <> "complete" OrElse _
       ValLng(FblintTsvField(Payload, 13)) <> 0 OrElse ValLng(FblintTsvField(Payload, 14)) <> 0 Then Return 0
    If ValLng(FblintTsvField(Payload, 6)) <> Schema27Number(Schema27Find("T", LTrim(Str(FieldId))), 14) Then Return 0
    Return FieldId
End Function

' -------------------------------------------------------------------------
' Declaration adjacency and atomic publication
' -------------------------------------------------------------------------

Sub RunFieldInitializationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFieldInitializationRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: field initialization requires complete current compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Caps(0 To 6) = {"declaration-typing-inputs", "source-assignment-inputs", "assignment-storage-trees", _
        "bound-expression-symbols", "typed-source-expressions", "macro-reference-origins", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If AggregateFieldOrderAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: field initialization layout is incomplete for " + RootPath: Exit Sub
        End If
        For Slot As Integer = 0 To 6
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Caps(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: field initialization observation " + Caps(Slot) + " is unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    ' Bound scratch before allocating row-indexed tables. Assignment forests
    ' have their own validated size and traversal limits in the shared index.
    If Schema27RowCount * 128 + CLngInt(UBound(ContractSymbols) + 1) * 16 > 256 * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: field initialization scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FIELD_INITIALIZATION_WORK_LIMIT, GroupCount, InputCount, StoreCount, NodeCount
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes(), StoreSlots(), BindingFirst(), BindingNext(), NativeFirst(), NativeNext(), FieldOrdinals(), Seen()
    Dim As UByte ValidTypes()
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 OrElse _
       IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 OrElse _
       FieldInitializationTypes(ValidTypes(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: field initialization inputs are incomplete for " + RootPath: Exit Sub
    End If
    ReDim StoreSlots(0 To Schema27RowCount), BindingFirst(0 To Schema27RowCount), BindingNext(0 To Schema27RowCount)
    ReDim NativeFirst(0 To Schema27RowCount), NativeNext(0 To Schema27RowCount)
    ReDim FieldOrdinals(0 To UBound(ContractSymbols)), Seen(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To StoreCount
        Dim As LongInt StRow = Stores(Slot).Input.StatementRow
        If StoreSlots(StRow) Then StoreSlots(StRow) = -1 Else StoreSlots(StRow) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingOrdinal += 1
        Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
        If OwnerRow > 0 Then BindingNext(RowIndex) = BindingFirst(OwnerRow): BindingFirst(OwnerRow) = CLng(RowIndex)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 4) = 17 Then
            Dim As String NodeText = Schema27Value(RowIndex, 1)
            Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", NodeText), 2))
            Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeText), 3))
            If OwnerRow > 0 AndAlso Schema27Value(PhaseRow, 3) = "pre-load" Then
                NativeNext(RowIndex) = NativeFirst(OwnerRow): NativeFirst(OwnerRow) = CLng(RowIndex)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For TypeId As LongInt = 1 To UBound(ValidTypes)
        If ValidTypes(TypeId) = 0 Then Continue For
        For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt FieldId = Schema27Number(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "declared-field:" + LTrim(Str(Ordinal))), 4)
            FieldOrdinals(FieldId) = CLng(Ordinal)
        Next Ordinal
    Next TypeId
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            Dim As LongInt GroupSlot = .GroupSlot, StatementRow = Groups(GroupSlot).StatementRow
            ' Only the last declarator may receive effectful expressions without
            ' moving them before another declarator's initializer.
            If Groups(GroupSlot).KindText <> "dim" OrElse Slot <> Groups(GroupSlot).Offset + Groups(GroupSlot).Count OrElse .InitializerKind <> 0 Then Continue For
            Dim As LongInt VariableId = Schema27Number(.SymbolRow, 1)
            If VariableId < 1 OrElse VariableId > UBound(ContractSymbols) Then Continue For
            Dim As LongInt TypeId = ContractSymbols(VariableId).SubTypeId
            If TypeId < 1 OrElse TypeId > UBound(ValidTypes) OrElse ValidTypes(TypeId) = 0 Then Continue For
            With ContractSymbols(VariableId)
                If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .DataTypeId <> 20 OrElse .StorageText <> "local" OrElse _
                   .ArrayRank <> 0 OrElse (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                   FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) Then Continue For
            End With
            Dim As LongInt ProcedureId = Schema27Number(Schema27Find("S", Schema27Value(StatementRow, 4)), 1)
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
            If ContractSymbols(ProcedureId).ClassId <> 3 OrElse ContractSymbols(ProcedureId).OriginText <> "source" Then Continue For
            Dim As LongInt NextRow = Schema27Rows(StatementRow).NextTag, Count, PreviousOrdinal
            Dim As Integer Matched = -1, Ordered = -1, AllConstant = -1
            Do While NextRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                If Schema27Value(NextRow, 2) <> Schema27Value(StatementRow, 2) OrElse _
                   Schema27Value(NextRow, 3) <> Schema27Value(StatementRow, 3) OrElse _
                   Schema27Value(NextRow, 4) <> Schema27Value(StatementRow, 4) OrElse _
                   Schema27Rows(NextRow).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("STE", Schema27Value(NextRow, 1)), 3) <> "parsed" Then Exit Do
                Dim As LongInt StoreSlot = StoreSlots(NextRow)
                If StoreSlot < 1 Then Exit Do
                Dim As LongInt FieldId = FieldInitializationField(Stores(StoreSlot), VariableId, Nodes(), WorkLeft)
                If FieldId = 0 Then Exit Do
                If Seen(FieldId) = Slot Then Matched = 0: Exit Do
                Seen(FieldId) = CLng(Slot)
                Dim As Integer Pure = FieldInitializationConstant(Stores(StoreSlot), Stores(StoreSlot).RightRoot, Nodes(), WorkLeft)
                If Pure = 0 Then AllConstant = 0
                Dim As LongInt References, BindingRow = BindingFirst(NextRow)
                Do While BindingRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If EnumCanonicalSymbolId(Schema27Number(BindingRow, 1)) = VariableId Then References += 1
                    BindingRow = BindingNext(BindingRow)
                Loop
                ' Opaque call trees need the independent source binding stream:
                ' the destination contributes one reference; any other use is
                ' a self-reference that cannot move into its own initializer.
                If References > 1 OrElse (Pure = 0 AndAlso References <> 1) Then Matched = 0: Exit Do
                ' Macro bodies can reference this local without a physical B
                ' occurrence. The complete pre-load tree includes actual CALL
                ' arguments as well as their lowered field/address operands.
                ' Exactly one native VAR use belongs to the proven destination.
                Dim As LongInt NativeReferences, NativeRow = NativeFirst(NextRow)
                Do While NativeRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If EnumCanonicalSymbolId(Schema27Number(NativeRow, 9)) = VariableId Then NativeReferences += 1
                    NativeRow = NativeNext(NativeRow)
                Loop
                If NativeReferences <> 1 Then Matched = 0: Exit Do
                Dim As LongInt Ordinal = FieldOrdinals(FieldId)
                If Ordinal <= PreviousOrdinal Then Ordered = 0
                PreviousOrdinal = Ordinal: Count += 1
                NextRow = Schema27Rows(NextRow).NextTag
            Loop
            If Count < 2 OrElse Matched = 0 OrElse (Ordered = 0 AndAlso AllConstant = 0) Then Continue For
            With Pending(PendingCount)
                .Path = RootPath: .ColumnNumber = 1
                DeclarationTypeSite Inputs(Slot).PropertyRow, Inputs(Slot).SourceId, StatementRow, RootPath, .Path, .LineNumber, .ColumnNumber
                If .LineNumber > 0 Then PendingCount += 1
            End With
        End With
    Next Slot
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: field initialization traversal limit exceeded for " + RootPath: Exit Sub
    Dim As String MessageText = "Local UDT fields are assigned immediately after default initialization; consider a positional Type<UDT>(...) initializer. Supply preceding defaults explicitly and preserve expression order. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL-DECL-024", MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: field initialization publication limit exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-DECL-024", MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_field_initialization_rules.bi
