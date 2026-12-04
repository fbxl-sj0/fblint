' Project: fb-linter native array use
' File: fb_linter_collection_reads.bi
' Purpose: Review local arrays which are mutated but never queried or exposed.
' Responsibilities: Complete source-use joins and atomic advisory publication.
' This file intentionally does NOT delete storage, allocation or cleanup effects.
#Ifndef FB_LINTER_COLLECTION_READS_BI
#Define FB_LINTER_COLLECTION_READS_BI
#Include Once "fb_linter_collection_inputs.bi"

Sub RunCollectionReadChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-ARR-016"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "arr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: unqueried arrays require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 1 To 9
            Dim As String Feature
            Select Case FeatureIndex
            Case 1: Feature = "native-array-variable-mutation-inputs"
            Case 2: Feature = "typed-source-expressions"
            Case 3: Feature = "parsed-expression-origins"
            Case 4: Feature = "array-subscript-inputs"
            Case 5: Feature = "array-bound-query-inputs"
            Case 6: Feature = "array-storage-inputs"
            Case 7: Feature = "declaration-typing-inputs"
            Case 8: Feature = "assignment-storage-trees"
            Case 9: Feature = "macro-reference-origins"
            End Select
            If ExpressionReceiptCapability(ModuleOrdinal, Feature) = 0 Then
                RecordAnalysisFailure "fb-linter: unqueried arrays require " + Feature + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = COLLECTION_WORK_LIMIT
    Dim As String FailureText
    Dim As CollectionMutationInput Erases()
    Dim As LongInt EraseCount
    If IndexCollectionMutations(Erases(), EraseCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If CLngInt(Schema27Count("B")) * Sizeof(CollectionUse) + _
       CLngInt(UBound(ContractSymbols) + 1) * Sizeof(CollectionLocal) > 256ll * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: unqueried array scratch exceeds its memory budget for " + RootPath: Exit Sub
    End If
    Dim As CollectionLocal Locals()
    ReDim Locals(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(Locals)
        Locals(SymbolId).Blocked = Not CollectionCandidate(SymbolId)
    Next SymbolId
    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) Then Locals(SymbolId).Blocked = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' One group owns every B reference to the same array in one statement.
    ' Multiple occurrences are conservatively queries. In particular, neither
    ' a self-index nor a right-hand read can be mistaken for the destination.
    Dim As CollectionUse Uses()
    Dim As Long Heads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim Uses(0 To Schema27Count("B"))
    Dim As LongInt UseCount, BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Locals) Then FailureText = "unqueried array binding identity is unavailable": Exit Do
        If Locals(SymbolId).Blocked = 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            Dim As LongInt StatementRow
            If OwnerRow > 0 Then StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If LocationRow = 0 OrElse StatementRow = 0 Then FailureText = "unqueried array binding ownership is unavailable": Exit Do
            Select Case Schema27Value(RowIndex, 2)
            Case "declaration"
                If Locals(SymbolId).DeclarationLocation > 0 Then Locals(SymbolId).Blocked = -1
                Locals(SymbolId).DeclarationLocation = LocationRow: Locals(SymbolId).DeclarationStatement = StatementRow
            Case "reference"
                Dim As LongInt Slot = CollectionUseSlot(SymbolId, StatementRow, Uses(), Heads(), WorkLeft)
                If Slot = 0 Then
                    UseCount += 1: Slot = UseCount
                    With Uses(Slot)
                        .KeyText = CollectionUseKey(SymbolId, StatementRow): .SymbolId = SymbolId
                        .StatementRow = StatementRow: .LocationRow = LocationRow
                        Dim As Long Bucket = Schema27Bucket(.KeyText)
                        .NextHash = Heads(Bucket): Heads(Bucket) = CLng(Slot)
                    End With
                End If
                Uses(Slot).BindingCount += 1
                If Uses(Slot).BindingCount > 1 Then Uses(Slot).Query = -1
            Case Else
                Locals(SymbolId).Blocked = -1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' Original parser selections provide an independent read witness. Losing
    ' a B row must never turn a right-hand read into a write-only declaration.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt SubscriptRow = Schema27Find("K", "expression", IdentityText, "array-subscript-symbol")
        Dim As LongInt BoundRow = Schema27Find("K", "expression", IdentityText, "array-bound-symbol")
        Dim As LongInt ValueRow = Schema27Find("K", "expression", IdentityText, "bound-value-symbol")
        Dim As LongInt SymbolId
        If SubscriptRow > 0 Then
            SymbolId = Schema27Number(SubscriptRow, 4)
        ElseIf BoundRow > 0 Then
            SymbolId = Schema27Number(BoundRow, 4)
        ElseIf ValueRow > 0 AndAlso Schema27Number(RowIndex, 8) = 17 Then
            SymbolId = Schema27Number(ValueRow, 4)
        End If
        If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) AndAlso Locals(SymbolId).Blocked = 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
            If LocationRow > 0 Then
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse Fact.StatementRow = 0 Then
                    FailureText = "unqueried array original expression ownership is unavailable": Exit Do
                End If
                Dim As LongInt Slot = CollectionUseSlot(SymbolId, Fact.StatementRow, Uses(), Heads(), WorkLeft)
                If Slot = 0 Then FailureText = "unqueried array expression has no source binding": Exit Do
                If BoundRow > 0 OrElse SubscriptRow = 0 Then
                    Uses(Slot).Query = -1
                Else
                    If Uses(Slot).BindingCount = 1 AndAlso _
                       (Schema27Value(LocationRow, 4) <> Schema27Value(Uses(Slot).LocationRow, 4) OrElse _
                        Schema27Value(LocationRow, 9) <> Schema27Value(Uses(Slot).LocationRow, 9)) Then
                        FailureText = "unqueried array expression and binding disagree": Exit Do
                    End If
                    Uses(Slot).ExpressionCount += 1: Uses(Slot).ExpressionRow = RowIndex
                    If Uses(Slot).ExpressionCount > 1 Then Uses(Slot).Query = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As AssignmentStorage Stores()
    Dim As Long NodeRows()
    Dim As LongInt StoreCount, NodeCount
    If Len(FailureText) = 0 AndAlso IndexAssignmentStorage(Stores(), StoreCount, NodeRows(), NodeCount) = 0 Then _
        FailureText = "unqueried array assignment coverage is incomplete"
    For StoreSlot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Stores(StoreSlot)
            Dim As String Payload = Schema27Value(.Input.PropertyRow, 4)
            Dim As String KindText = FblintTsvField(Payload, 2)
            If FblintTsvField(Payload, 4) <> "builtin" OrElse (KindText <> "copy" AndAlso KindText <> "compound") Then Continue For
            Dim As LongInt SourceRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(.Input.LeftRow, 1)))
            Dim As LongInt OriginalRow
            If SourceRow > 0 Then OriginalRow = Schema27Find("E", Schema27Value(SourceRow, 4))
            Dim As LongInt SymbolId
            If OriginalRow > 0 Then
                Dim As LongInt SubscriptRow = Schema27Find("K", "expression", Schema27Value(OriginalRow, 1), "array-subscript-symbol")
                If SubscriptRow > 0 Then SymbolId = Schema27Number(SubscriptRow, 4)
            End If
            If SymbolId = 0 Then SymbolId = CollectionStorage(Stores(StoreSlot), .LeftRoot, NodeRows(), 0, WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) Then
                Dim As LongInt Slot = CollectionUseSlot(SymbolId, .Input.StatementRow, Uses(), Heads(), WorkLeft)
                If Slot > 0 AndAlso Uses(Slot).ExpressionCount = 1 AndAlso Uses(Slot).BindingCount = 1 Then
                    If OriginalRow = 0 OrElse OriginalRow = Uses(Slot).ExpressionRow Then Uses(Slot).Mutation = -1
                End If
            End If
        End With
    Next StoreSlot

    For EraseSlot As LongInt = 1 To EraseCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Erases(EraseSlot)
            Dim As LongInt Slot = CollectionUseSlot(.SymbolId, .StatementRow, Uses(), Heads(), WorkLeft)
            If Slot > 0 AndAlso .DirectPlace AndAlso .Generated = 0 AndAlso Uses(Slot).BindingCount = 1 Then
                Dim As LongInt LocationRow = Uses(Slot).LocationRow
                If Schema27Value(LocationRow, 4) = Schema27Value(.LocationRow, 4) AndAlso _
                   Schema27Number(LocationRow, 9) >= Schema27Number(.LocationRow, 9) AndAlso _
                   Schema27Number(LocationRow, 10) <= Schema27Number(.LocationRow, 10) Then Uses(Slot).Mutation = -1
            End If
        End With
    Next EraseSlot
    For Slot As LongInt = 1 To UseCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Uses(Slot)
            If .Mutation AndAlso .Query = 0 Then
                Locals(.SymbolId).Mutations += 1
            Else
                Locals(.SymbolId).Blocked = -1
            End If
        End With
    Next Slot

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To COLLECTION_SITE_LIMIT - 1)
    Dim As LongInt PendingCount
    For SymbolId As LongInt = 1 To UBound(Locals)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Locals(SymbolId)
            If .Blocked OrElse .Mutations = 0 OrElse .DeclarationLocation = 0 Then Continue For
            If PendingCount >= COLLECTION_SITE_LIMIT Then FailureText = "unqueried array finding limit exceeded": Exit For
            Dim As AssignmentStorage Site
            Site.LocationRow = .DeclarationLocation
            If SelfAssignmentSite(Site, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1
        End With
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "unqueried array traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This local array is mutated but never queried or exposed. Review whether the collection is needed; preserve bound, index, value, allocation and cleanup effects. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: unqueried array publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "arr", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_collection_reads.bi
