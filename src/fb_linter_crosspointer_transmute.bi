' Project: fb-linter pointer representation policy
' File: fb_linter_crosspointer_transmute.bi
' Purpose: Detect full representation copies between T and T Ptr storage.
' Responsibilities: Prove memcpy identity, direct storage, exact source and
' destination types, target pointer width and complete copy size.
' This file intentionally does NOT treat CPtr, Cast, ordinary assignment,
' aggregates, array elements, aliases or partial copies as transmutes.
'
' Clippy crosspointer_transmute reports a transmute in either direction between
' T and a raw pointer to the same T. Rust rejects unequal-size transmutes before
' this lint runs. FreeBASIC has no transmute intrinsic, so the transferable case
' is a compiler-selected C memcpy that copies one complete, pointer-sized object
' between direct scalar T storage and direct T Ptr storage.
#Ifndef FB_LINTER_CROSSPOINTER_TRANSMUTE_BI
#Define FB_LINTER_CROSSPOINTER_TRANSMUTE_BI

Const CROSSPOINTER_TRANSMUTE_RULE_ID As String = "FBL-PTR-054"
Const CROSSPOINTER_TRANSMUTE_WORK_LIMIT As LongInt = 32000000

Type CrosspointerTransmuteStorage
    Fact As SemanticExpressionFact
    Dtype As LongInt
    SubtypeId As LongInt
    PointerDepth As Integer
    StorageBytes As LongInt
    Primitive As String
    TypeText As String
End Type

Type CrosspointerTransmuteFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Direct source storage
' -------------------------------------------------------------------------

Private Function CrosspointerTransmuteStorageRead( _
    ByRef ArgumentFact As SemanticExpressionFact, _
    ByVal PointerBytes As LongInt, _
    ByRef Result As CrosspointerTransmuteStorage, _
    ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As CrosspointerTransmuteStorage EmptyResult
    Result = EmptyResult
    If ArgumentFact.PointerDepth <> 1 AndAlso _
       ArgumentFact.PointerDepth <> 2 Then Return 0

    Dim As SemanticExpressionFact AddressFact
    If BitwisePointerCastInputReceipt(ArgumentFact, AddressFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) Then Return 0

    Dim As String IdentityText = LTrim(Str(AddressFact.Identity))
    Dim As LongInt KindRow = Schema27Find("K", "expression", _
        IdentityText, "pointer-address-kind")
    If KindRow = 0 OrElse Schema27Value(KindRow, 4) <> "address-of" Then _
        Return 0

    Dim As LongInt TemporaryValue, OperandId, AddressDtype, AddressSubtype
    If BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-temporary"), 4, 0, 1, TemporaryValue) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-operand"), 4, 1, Schema27Count("E"), OperandId) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-dtype"), 4, 0, &H7FFFFFFF, AddressDtype) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-subtype"), 4, 0, Schema27Count("T"), AddressSubtype) = 0 Then
        FailureText = "cross-pointer transmute address receipt is invalid"
        Return 0
    End If
    If TemporaryValue Then Return 0

    Dim As SemanticExpressionFact StorageFact
    If SemanticExpressionRead(OperandId, StorageFact) = 0 Then
        FailureText = "cross-pointer transmute address operand is unavailable"
        Return 0
    End If
    If AddressDtype <> StorageFact.Dtype OrElse _
       AddressSubtype <> StorageFact.SubtypeId Then
        FailureText = "cross-pointer transmute address type is inconsistent"
        Return 0
    End If
    If StorageFact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       StorageFact.SymbolId < 1 OrElse _
       StorageFact.SymbolId > UBound(ContractSymbols) OrElse _
       StorageFact.HasStorageBytes = 0 OrElse _
       StorageFact.StorageBytes <> PointerBytes OrElse _
       (StorageFact.PointerDepth <> 0 AndAlso _
       StorageFact.PointerDepth <> 1) Then Return 0

    With ContractSymbols(StorageFact.SymbolId)
        If .CanonicalId <> StorageFact.SymbolId OrElse _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .ArrayRank <> 0 OrElse _
           .DataTypeId <> StorageFact.Dtype OrElse _
           .SubTypeId <> StorageFact.SubtypeId Then Return 0
    End With

    Dim As LongInt TypeRow = Schema27Find("T", _
        LTrim(Str(StorageFact.SymbolId)))
    Dim As LongInt DeclaredDtype, DeclaredSubtype, DeclaredBytes
    If TypeRow = 0 OrElse Schema27Value(TypeRow, 3) <> "variable" OrElse _
       Schema27Value(TypeRow, 18) <> "source" Then Return 0
    If BitwisePointerCastNumber(TypeRow, 6, 0, &H7FFFFFFF, _
       DeclaredDtype) = 0 OrElse _
       BitwisePointerCastNumber(TypeRow, 7, 0, Schema27Count("T"), _
       DeclaredSubtype) = 0 OrElse _
       BitwisePointerCastNumber(TypeRow, 13, 1, 32, _
       DeclaredBytes) = 0 Then
        FailureText = "cross-pointer transmute storage type is invalid"
        Return 0
    End If
    If DeclaredDtype <> StorageFact.Dtype OrElse _
       DeclaredSubtype <> StorageFact.SubtypeId OrElse _
       DeclaredBytes <> StorageFact.StorageBytes OrElse _
       ((DeclaredDtype And &H1E0) Shr 5) <> StorageFact.PointerDepth Then
        FailureText = "cross-pointer transmute storage type is inconsistent"
        Return 0
    End If

    Result.Fact = StorageFact
    Result.Dtype = DeclaredDtype
    Result.SubtypeId = DeclaredSubtype
    Result.PointerDepth = StorageFact.PointerDepth
    Result.StorageBytes = DeclaredBytes
    Result.Primitive = StorageFact.Primitive
    Result.TypeText = Schema27Value(TypeRow, 5)
    Return (Len(Result.TypeText) > 0)
End Function

Private Function CrosspointerTransmutePair( _
    ByRef Destination As CrosspointerTransmuteStorage, _
    ByRef Source As CrosspointerTransmuteStorage, _
    ByRef PointerStorage As CrosspointerTransmuteStorage, _
    ByRef ValueStorage As CrosspointerTransmuteStorage) As Integer
    Dim As CrosspointerTransmuteStorage EmptyStorage
    PointerStorage = EmptyStorage
    ValueStorage = EmptyStorage
    If Destination.PointerDepth = 1 AndAlso Source.PointerDepth = 0 Then
        PointerStorage = Destination
        ValueStorage = Source
    ElseIf Destination.PointerDepth = 0 AndAlso Source.PointerDepth = 1 Then
        PointerStorage = Source
        ValueStorage = Destination
    Else
        Return 0
    End If

    If PointerStorage.SubtypeId <> 0 OrElse ValueStorage.SubtypeId <> 0 OrElse _
       PointerStorage.Primitive <> ValueStorage.Primitive OrElse _
       (PointerStorage.Dtype And 31) <> (ValueStorage.Dtype And 31) Then _
        Return 0
    If Schema20Choice(PointerStorage.Primitive, _
       "|boolean|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|single|double|") = 0 Then _
        Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Selected memcpy calls and atomic publication
' -------------------------------------------------------------------------

Sub RunCrosspointerTransmuteChecks(ByRef RootPath As String)
    Dim As String RuleId = CROSSPOINTER_TRANSMUTE_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: cross-pointer transmute inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = CROSSPOINTER_TRANSMUTE_WORK_LIMIT
    Dim As String FailureText
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As CrosspointerTransmuteFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "cross-pointer transmute work budget exceeded", _
           FailureText) = 0 Then Exit For
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If AliasText <> "memcpy" Then Continue For
        Dim As LongInt ProcedureId = _
            Schema27Number(Snapshot.Nodes(Slot).RowIndex, 9)
        If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 OrElse _
           SemanticCallFormal(ProcedureId, 1, "ptr") = 0 OrElse _
           SemanticCallFormal(ProcedureId, 2, "size") = 0 Then Continue For

        Dim As LongInt ArgumentSlots(0 To 2)
        Dim As SemanticExpressionFact Arguments(0 To 2)
        If SemanticCallArgument(Snapshot, Slot, 0, ArgumentSlots(0), _
           Arguments(0), WorkLeft, FailureText) = 0 OrElse _
           SemanticCallArgument(Snapshot, Slot, 1, ArgumentSlots(1), _
           Arguments(1), WorkLeft, FailureText) = 0 OrElse _
           SemanticCallArgument(Snapshot, Slot, 2, ArgumentSlots(2), _
           Arguments(2), WorkLeft, FailureText) = 0 Then Exit For
        If Arguments(0).ModuleOrdinal <> Arguments(1).ModuleOrdinal Then _
            Continue For

        Dim As LongInt PointerBytes
        If BitwisePointerCastPointerBytes(Arguments(0).ModuleOrdinal, _
           PointerBytes) = 0 Then
            FailureText = "cross-pointer transmute target width is invalid"
            Exit For
        End If
        Dim As CrosspointerTransmuteStorage Destination, Source
        If CrosspointerTransmuteStorageRead(Arguments(0), PointerBytes, _
           Destination, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        If CrosspointerTransmuteStorageRead(Arguments(1), PointerBytes, _
           Source, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If

        Dim As CrosspointerTransmuteStorage PointerStorage, ValueStorage
        If CrosspointerTransmutePair(Destination, Source, PointerStorage, _
           ValueStorage) = 0 Then Continue For

        Dim As ULongInt SizeBytes
        Dim As Integer SizeKnown
        If BitwisePointerCastKnownSize(Snapshot, ArgumentSlots(2), SizeBytes, _
           SizeKnown, WorkLeft, FailureText) = 0 Then Exit For
        If Len(FailureText) Then Exit For
        If SizeKnown = 0 OrElse SizeBytes <> CULngInt(PointerBytes) Then _
            Continue For

        Dim As String SitePath
        Dim As LongInt SiteLine, SiteColumn
        If BitwisePointerCastLocation(Snapshot, Slot, SitePath, SiteLine, _
           SiteColumn, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then _
                FailureText = "cross-pointer transmute location is unavailable"
            Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = SitePath
            .LineNumber = SiteLine
            .ColumnNumber = SiteColumn
            .MessageText = "Compiler-selected memcpy copies all bytes between " + _
                ValueStorage.TypeText + " and " + PointerStorage.TypeText + _
                " storage; this is a cross-pointer transmute between a value and a pointer to that value type. Review the intended representation and use an explicit conversion where appropriate."
        End With
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: cross-pointer transmute publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "ptr", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_crosspointer_transmute.bi
