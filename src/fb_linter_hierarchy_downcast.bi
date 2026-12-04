' Project: fb-linter hierarchy cast policy
' File: fb_linter_hierarchy_downcast.bi
' Purpose: Review unchecked base-to-derived pointer casts.
' Responsibilities: Original typed operations, actual ancestry and strict mode.
' This file intentionally does NOT prove dynamic types or rewrite conversions.
#Ifndef FB_LINTER_HIERARCHY_DOWNCAST_BI
#Define FB_LINTER_HIERARCHY_DOWNCAST_BI

Const HIERARCHY_DOWNCAST_WORK_LIMIT As LongInt = 32000000
Const HIERARCHY_DOWNCAST_SITE_LIMIT As Integer = 100000
Const HIERARCHY_DOWNCAST_HAS_RTTI As LongInt = &H00400000
Const HIERARCHY_DOWNCAST_VTABLE_HEADER As LongInt = 2
Const HIERARCHY_DOWNCAST_INDEX_LIMIT As LongInt = 64 * 1024 * 1024

' -------------------------------------------------------------------------
' Complete canonical type ancestry and actual virtual interface
' -------------------------------------------------------------------------

Private Function HierarchyDowncastType(ByVal TypeId As LongInt, ByRef FailureText As String) As Integer
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then
        FailureText = "hierarchy downcast nominal type is unavailable": Return 0
    End If
    With ContractSymbols(TypeId)
        Dim As String TypeKey = LTrim(Str(TypeId))
        Dim As LongInt LayoutRow = Schema27Find("U", TypeKey)
        Dim As LongInt FinalRow = Schema27Find("K", "symbol", TypeKey, "layout-finalized")
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .IsUnion OrElse _
           LayoutRow = 0 OrElse FinalRow = 0 OrElse Schema27Number(FinalRow, 4) <> 1 OrElse _
           .ElementBytes < 1 OrElse EnumCanonicalSymbolId(Schema27Number(LayoutRow, 3)) <> .BaseTypeId Then
            FailureText = "hierarchy downcast finalized ancestry is incomplete": Return 0
        End If
    End With
    Return -1
End Function

Private Function HierarchyDowncastAncestry(ByVal DerivedId As LongInt, ByVal BaseId As LongInt, _
    ByRef IsDowncast As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    IsDowncast = 0
    If HierarchyDowncastType(DerivedId, FailureText) = 0 OrElse _
       HierarchyDowncastType(BaseId, FailureText) = 0 Then Return 0
    If DerivedId = BaseId Then Return -1
    Dim As LongInt TypeId = DerivedId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "hierarchy downcast ancestry budget exceeded": Return 0
        If HierarchyDowncastType(TypeId, FailureText) = 0 Then Return 0
        Dim As LongInt NextId = ContractSymbols(TypeId).BaseTypeId
        If NextId = 0 Then Return -1
        If NextId = DerivedId OrElse NextId = TypeId Then
            FailureText = "hierarchy downcast ancestry is cyclic": Return 0
        End If
        If NextId = BaseId Then IsDowncast = -1
        TypeId = NextId
    Next Depth
    FailureText = "hierarchy downcast ancestry depth exceeded": Return 0
End Function

Private Function HierarchyDowncastVirtualIndex(RequiredSlots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Bound = UBound(ContractSymbols)
    If Bound > HIERARCHY_DOWNCAST_INDEX_LIMIT \ 4 - 1 Then
        FailureText = "hierarchy downcast interface index exceeds its storage limit": Return 0
    End If
    ReDim RequiredSlots(0 To Bound)
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "hierarchy downcast interface budget exceeded": Return 0
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL) = 0 Then Continue For
            Dim As LongInt OwnerId = EnumCanonicalSymbolId(.OwnerId)
            If OwnerId < 1 OrElse OwnerId > Bound OrElse _
               ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .VirtualSlot < HIERARCHY_DOWNCAST_VTABLE_HEADER OrElse .VirtualSlot > Bound + 2 Then
                FailureText = "hierarchy downcast selected virtual slot is invalid": Return 0
            End If
            If RequiredSlots(OwnerId) <= .VirtualSlot Then RequiredSlots(OwnerId) = CLng(.VirtualSlot + 1)
        End With
    Next SymbolId
    Return -1
End Function

Private Function HierarchyDowncastVirtual(ByVal TypeId As LongInt, ByRef IsVirtual As Integer, _
    RequiredSlots() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    IsVirtual = 0
    Dim As LongInt TableRow = Schema27Find("K", "symbol", LTrim(Str(TypeId)), "virtual-table-elements")
    With ContractSymbols(TypeId)
        If (.StatusFlags And HIERARCHY_DOWNCAST_HAS_RTTI) = 0 Then
            If .VirtualTableElements > 0 OrElse .VirtualTableId > 0 OrElse RequiredSlots(TypeId) > 0 Then
                FailureText = "hierarchy downcast virtual type receipts disagree": Return 0
            End If
            Return -1
        End If
        ' FBC's first two slots are RTTI machinery, not virtual source methods.
        ' Inherited virtual entries still make the source type polymorphic.
        If TableRow = 0 OrElse .VirtualTableId = 0 OrElse _
           Schema27Number(TableRow, 4) < HIERARCHY_DOWNCAST_VTABLE_HEADER Then
            FailureText = "hierarchy downcast virtual interface is incomplete": Return 0
        End If
        IsVirtual = Schema27Number(TableRow, 4) > HIERARCHY_DOWNCAST_VTABLE_HEADER
    End With
    ' Method F records retain their assigned slots independently of the type's
    ' K table size. Inherited slots cannot disappear from a descendant table.
    Dim As LongInt SourceSlots = Schema27Number(TableRow, 4), CurrentId = TypeId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "hierarchy downcast virtual ancestry budget exceeded": Return 0
        If HierarchyDowncastType(CurrentId, FailureText) = 0 Then Return 0
        Dim As LongInt ParentTable = Schema27Find("K", "symbol", LTrim(Str(CurrentId)), "virtual-table-elements")
        If RequiredSlots(CurrentId) > SourceSlots OrElse _
           Schema27Number(ParentTable, 4) > SourceSlots Then
            FailureText = "hierarchy downcast virtual slots exceed the source table": Return 0
        End If
        CurrentId = ContractSymbols(CurrentId).BaseTypeId
        If CurrentId = 0 Then Return -1
    Next Depth
    FailureText = "hierarchy downcast virtual ancestry depth exceeded": Return 0
    Return 0
End Function

' -------------------------------------------------------------------------
' Exact original casts and all-or-nothing source publication
' -------------------------------------------------------------------------

Sub RunHierarchyDowncastChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-PTR-052", "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: hierarchy downcasts require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "explicit-cast-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-macro-expressions") = 0 Then
            RecordAnalysisFailure "fb-linter: hierarchy downcasts require original cast inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = HIERARCHY_DOWNCAST_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As Long RequiredSlots()
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    If HierarchyDowncastVirtualIndex(RequiredSlots(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "hierarchy downcast expression budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "cast" AndAlso Schema27Value(RowIndex, 3) = "cast" Then
            Dim As SemanticExpressionFact ResultFact, InputFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), ResultFact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), InputFact) = 0 OrElse _
               ResultFact.ModuleOrdinal <> InputFact.ModuleOrdinal Then
                FailureText = "hierarchy downcast original typed inputs are unavailable": Exit Do
            End If
            If ResultFact.PointerDepth = 1 AndAlso InputFact.PointerDepth = 1 AndAlso _
               ResultFact.Primitive = "type" AndAlso InputFact.Primitive = "type" Then
                Dim As LongInt DerivedId = EnumCanonicalSymbolId(ResultFact.SubtypeId)
                Dim As LongInt BaseId = EnumCanonicalSymbolId(InputFact.SubtypeId)
                Dim As Integer IsDowncast, IsVirtual
                If HierarchyDowncastAncestry(DerivedId, BaseId, IsDowncast, WorkLeft, FailureText) = 0 Then Exit Do
                If IsDowncast Then
                    If HierarchyDowncastVirtual(BaseId, IsVirtual, RequiredSlots(), WorkLeft, FailureText) = 0 Then Exit Do
                    If Options.DowncastStrictMode = 0 AndAlso IsVirtual = 0 Then
                        RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                    End If
                    If PendingCount >= HIERARCHY_DOWNCAST_SITE_LIMIT Then FailureText = "hierarchy downcast site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve Messages(0 To UBound(Pending))
                    End If
                    If ExplicitCastStage(RowIndex, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(PendingCount) = "Unchecked pointer cast from a base UDT to its descendant. "
                    If (ContractSymbols(BaseId).StatusFlags And HIERARCHY_DOWNCAST_HAS_RTTI) Then
                        Messages(PendingCount) += "Review a non-null IS-checked boundary when the dynamic type is uncertain. "
                    Else
                        Messages(PendingCount) += "Preserve an explicit construction or ownership invariant for the dynamic type. "
                    End If
                    Messages(PendingCount) += "The cast itself performs no runtime type check. No automatic rewrite."
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: hierarchy downcast publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PTR-052", Messages(Slot), "ptr"
    Next Slot
End Sub

#EndIf
' end of fb_linter_hierarchy_downcast.bi
