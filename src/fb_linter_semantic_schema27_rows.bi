' Project: fb-linter semantic row index
' File: fb_linter_semantic_schema27_rows.bi
' Purpose: Append validated records without publishing a failed row allocation.
' Responsibilities: Managed row growth, duplicate policy and index publication.
' This file intentionally does NOT read models or validate their whole graphs.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_ROWS_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_ROWS_BI

Function Schema27GrowRows(ByVal NewCapacity As Long) As Integer
    If NewCapacity < 1 OrElse NewCapacity > SCHEMA27_ROW_LIMIT + 1 Then Return 0
#Ifdef FBLINT_SCHEMA27_UNIT_GROW_HOOK
    ' The unit gate may reject this request before the allocator is called.
    ' Normal product builds do not define this internal test hook.
    If FBLINT_SCHEMA27_UNIT_GROW_HOOK(NewCapacity) = 0 Then Return 0
#EndIf
    ReDim Preserve Schema27Rows(0 To NewCapacity - 1) As Schema27Record
    ' Optimized builds do not automatically check the runtime resize result.
    ' Publish capacity only after the expected range and storage exist.
    If LBound(Schema27Rows) <> 0 OrElse UBound(Schema27Rows) <> NewCapacity - 1 OrElse _
       @Schema27Rows(0) = 0 Then Return 0
    Return -1
End Function

Function Schema27Add(Fields() As String, ByRef LineText As String, _
    ByVal ModuleOrdinal As LongInt) As Integer

    If Schema27HashArraysAllocated = 0 Then Return 0
    Dim As String TagText = Fields(0)
    Dim As String First = Fields(1), Second, Third
    Dim As Integer TagIndex = Schema27Tag(TagText)
    Dim As Integer Refresh
    Dim As String KeyText
    Dim As Integer Bucket
    Dim As LongInt OldIndex, IdentityLimit
    Dim As Long NewCapacity
    If TagIndex < 0 OrElse TagIndex > UBound(Schema27TagHeads) Then Return 0
    If TagText = "S" OrElse TagText = "N" OrElse TagText = "E" Then
        ' Only symbol identities index the bounded symbol-type table. Node and
        ' expression identities are row-backed and follow the model row budget.
        IdentityLimit = SCHEMA27_ROW_LIMIT
        If TagText = "S" Then IdentityLimit = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
        If Schema20Decimal(Fields(1), 0) = 0 OrElse _
           FblintParseSemanticInteger(Fields(1), OldIndex) = 0 OrElse OldIndex < 1 OrElse _
           OldIndex > IdentityLimit Then
            Schema27Failure = "invalid " + TagText + " identity " + Fields(1)
            Return 0
        End If
    End If
    Select Case TagText
    Case "M", "B", "I", "P", "V", "D", "H", "J", "O", "CE", "SOP", "A", "Z"
        First = LTrim(Str(Schema27Count(TagText) + 1))
    Case "Q": First = LTrim(Str(ModuleOrdinal))
    Case "Y": First = LTrim(Str(ModuleOrdinal)): Second = Fields(1)
    Case "T", "F", "G", "U", "C", "K": Refresh = -1
    End Select
    Select Case TagText
    Case "G": Second = Fields(3)
    Case "C", "USE", "ORIG", "OWN": Second = Fields(2)
    Case "K", "NT", "LOC", "MR": Second = Fields(2): Third = Fields(3)
    Case "OPT": Second = Fields(2): Third = Fields(3)
    Case "MT": Second = IIf(Fields(3) = "parameter", "formal", "body"): Third = Fields(2)
    Case "MA", "MS", "ASM", "EV", "CL", "CAP": Second = Fields(2)
    Case "MAP": First = Fields(10)
    End Select
    If TagText = "MR" Then Third = Fields(4)
    If TagText = "NT" AndAlso Fields(1) = "symbol" Then Refresh = -1
    KeyText = Schema27Key(TagText, First, Second, Third)
    ' Insertion already owns the decoded key. Reuse it and its bucket for
    ' duplicate detection; full equality still controls refresh and refusal.
    Bucket = Schema27IndexBucket(KeyText)
    OldIndex = Schema27FindKey(KeyText, Bucket)
    If OldIndex > 0 AndAlso Refresh = 0 Then
        Schema27Failure = "duplicate semantic key " + KeyText
        Return 0
    End If
    ' Namespace lifetime and native lookup records are immutable occurrences.
    ' Refreshing a damaged copy could otherwise replace evidence before proof.
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Left(Fields(3), 15) = "namespace-using" OrElse Left(Fields(3), 17) = "namespace-import:" OrElse _
        Left(Fields(3), 24) = "namespace-import-remove:" OrElse Left(Fields(3), 23) = "namespace-import-state:" OrElse _
        Left(Fields(3), 18) = "namespace-refresh:" OrElse Left(Fields(3), 25) = "namespace-refresh-result:" OrElse _
        Left(Fields(3), 18) = "namespace-binding:" OrElse Left(Fields(3), 24) = "namespace-binding-count:" OrElse _
        Left(Fields(3), 28) = "namespace-visibility-counts:" OrElse Left(Fields(3), 18) = "namespace-applied-" OrElse _
        Left(Fields(3), 15) = "namespace-event" OrElse Left(Fields(3), 14) = "native-lookup:" OrElse _
        Fields(3) = "native-lookup-counts") Then Return 0
    ' Parsed transfer inputs are immutable original occurrences. A later
    ' refresh must not hide a contradictory selected PUT operand.
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 14) = "file-transfer-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 24) = "unevaluated-query-range-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Left(Fields(3), 16) = "selected-member-" OrElse Left(Fields(3), 18) = "selected-nonfield-") Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 12) = "select-case-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 18) = "source-call-macro-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 13) = "if-condition-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 14) = "array-storage-" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Left(Fields(3), Len("type-shape-")) = "type-shape-" OrElse _
        Left(Fields(3), Len("accepted-type-shape-")) = "accepted-type-shape-") Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 28) = "accepted-line-comment-count:" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Left(Fields(3), 22) = "include-request-count:" OrElse Left(Fields(3), 23) = "include-request-origin:" OrElse _
        Left(Fields(3), 22) = "include-request-scope:") Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Left(Fields(3), 17) = "consumed-keyword:" OrElse Left(Fields(3), 23) = "consumed-keyword-count:") Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso Left(Fields(3), 29) = "accepted-variable-name-count:" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       Left(Fields(3), Len("variable-declaration-spelling:")) = "variable-declaration-spelling:" Then Return 0
    ' Original declaration occurrences have unique receipt identities. Unlike
    ' mutable symbol properties, they cannot be refreshed by a repeated K row.
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       Left(Fields(3), Len("type-declaration-spelling:")) = "type-declaration-spelling:" Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       Schema20Choice(Fields(3), "|enum-declaration-input|enum-element-input|original-iif-inputs|numeric-conversion-input|") Then Return 0
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       (Schema20Choice(Fields(3), "|constant-symbol|constant-atom-kind|bound-value-symbol|formal-span-kind|assignment-target-dtype|assignment-kind|unevaluated-query-input|variable-linkage|") OrElse _
        Left(Fields(3), 11) = "size-query-" OrElse Left(Fields(3), 16) = "pointer-address-" OrElse _
        Left(Fields(3), 11) = "memory-new-" OrElse Left(Fields(3), 15) = "memory-release-" OrElse _
        Left(Fields(3), 17) = "numeric-selected-" OrElse Left(Fields(3), 16) = "numeric-literal-" OrElse _
        Left(Fields(3), 15) = "original-float-" OrElse _
        Left(Fields(3), 20) = "pointer-dereference-" OrElse Left(Fields(3), 14) = "pointer-index-" OrElse _
        Left(Fields(3), 19) = "string-initializer-" OrElse Left(Fields(3), 15) = "loop-condition-" OrElse _
        Left(Fields(3), 16) = "array-subscript-" OrElse Left(Fields(3), 12) = "array-bound-" OrElse _
        Left(Fields(3), 18) = "array-initializer-" OrElse Fields(3) = "call-argument-expression") Then
        If Schema27Value(OldIndex, 4) <> Fields(4) Then Return 0
    End If
    If TagText = "K" AndAlso OldIndex > 0 AndAlso _
       Left(Fields(3), Len("numeric-conversion-count:")) = "numeric-conversion-count:" Then Return 0
    If Schema27RowCount >= SCHEMA27_ROW_LIMIT Then Return 0
    If Schema27RowCount + 1 >= Schema27Capacity Then
        NewCapacity = Schema27Capacity * 2
        If NewCapacity = 0 Then NewCapacity = 256
        If NewCapacity > SCHEMA27_ROW_LIMIT + 1 Then NewCapacity = SCHEMA27_ROW_LIMIT + 1
        If Schema27GrowRows(NewCapacity) = 0 Then
            Schema27Failure = "row storage allocation failed"
            Return 0
        End If
        Schema27Capacity = NewCapacity
    End If
    If Schema27Binary = 0 Then
        If Schema27LinePoolUsed < 0 OrElse Len(LineText) > Len(Schema27LinePool) - Schema27LinePoolUsed Then Return 0
    End If
    Schema27RowCount += 1
    With Schema27Rows(Schema27RowCount)
        If Schema27Binary <> 0 Then
            .LineOffset = Schema27Binary->Row_Start
            .LineLength = Schema27Binary->Row_Length
        Else
            .LineOffset = Schema27LinePoolUsed
            .LineLength = Len(LineText)
            If .LineLength > 0 Then _
                Mid$(Schema27LinePool, Schema27LinePoolUsed + 1, .LineLength) = LineText
            Schema27LinePoolUsed += .LineLength
        End If
        .KeyText = KeyText
        .ModuleOrdinal = ModuleOrdinal
        .NextHash = Schema27HashHeads(Bucket)
        Schema27HashHeads(Bucket) = Schema27RowCount
    End With
    If Schema27TagTails(TagIndex) > 0 Then _
        Schema27Rows(Schema27TagTails(TagIndex)).NextTag = Schema27RowCount
    Schema27TagTails(TagIndex) = Schema27RowCount
    If Schema27TagHeads(TagIndex) = 0 Then Schema27TagHeads(TagIndex) = Schema27RowCount
    Schema27TagCounts(TagIndex) += 1
    Return -1
End Function


#EndIf
' end of fb_linter_semantic_schema27_rows.bi
