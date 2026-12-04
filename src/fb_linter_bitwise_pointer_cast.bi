' Project: fb-linter pointer representation policy
' File: fb_linter_bitwise_pointer_cast.bi
' Purpose: Detect complete pointer-object copies performed through C memcpy.
' Responsibilities: Prove API identity, original pointer types, byte count and
' direct pointer-slot provenance before reporting a bitwise pointer transfer.
' This file intentionally does NOT treat ordinary pointer assignment, CPtr,
' partial byte inspection, unknown aliases or source procedures as memcpy.
'
' Clang's bugprone-bitwise-pointer-cast matcher accepts memcpy when its first
' two arguments are pointer-to-pointer expressions. FreeBASIC has no std::bit_cast
' counterpart, so this rule implements the transferable memcpy half. It also
' requires a complete target-width pointer copy. That extra proof avoids calling
' a one-byte inspection or an unknown-length operation a pointer cast.
#Ifndef FB_LINTER_BITWISE_POINTER_CAST_BI
#Define FB_LINTER_BITWISE_POINTER_CAST_BI

Const BITWISE_POINTER_CAST_RULE_ID As String = "FBL-PTR-045"
Const BITWISE_POINTER_CAST_WORK_LIMIT As LongInt = 32000000
Const BITWISE_POINTER_CAST_PROVENANCE_LIMIT As Integer = 128

Type BitwisePointerCastFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Private Function BitwisePointerCastNumber(ByVal RowIndex As LongInt, _
    ByVal FieldIndex As Integer, ByVal Minimum As LongInt, _
    ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse _
       Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function BitwisePointerCastInputReceipt(ByRef Fact As SemanticExpressionFact, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Result, WorkLeft) = 0 Then
        FailureText = "bitwise pointer copy grouping is unavailable"
        Return 0
    End If
    For Depth As Integer = 0 To BITWISE_POINTER_CAST_PROVENANCE_LIMIT - 1
        If SemanticValueSpendWork(WorkLeft, _
           "bitwise pointer copy provenance budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As String IdentityText = LTrim(Str(Result.Identity))
        If Schema27Find("K", "expression", IdentityText, _
           "pointer-address-kind") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If Result.OperatorRow > 0 OrElse _
           SemanticExpressionPredecessor(Result, Previous) = 0 Then Return -1
        If Previous.Identity >= Result.Identity OrElse _
           SemanticExpressionSameType(Result, Previous) = 0 OrElse _
           Previous.ClassId <> Result.ClassId OrElse _
           Previous.SymbolId <> Result.SymbolId Then Return -1
        Result = Previous
    Next Depth
    FailureText = "bitwise pointer copy provenance depth exceeded"
    Return 0
End Function

Private Function BitwisePointerCastPointerBytes(ByVal ModuleOrdinal As LongInt, _
    ByRef PointerBytes As LongInt) As Integer
    Return BitwisePointerCastNumber(Schema27Find("Q", _
        LTrim(Str(ModuleOrdinal))), 6, 1, 32, PointerBytes)
End Function

Private Function BitwisePointerCastSlot(ByRef Fact As SemanticExpressionFact, _
    ByVal PointerBytes As LongInt, ByRef TypeText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    TypeText = ""
    If Fact.PointerDepth <> 2 Then Return 0
    Dim As SemanticExpressionFact AddressFact
    If BitwisePointerCastInputReceipt(Fact, AddressFact, WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) Then Return 0
    Dim As String IdentityText = LTrim(Str(AddressFact.Identity))
    Dim As LongInt KindRow = Schema27Find("K", "expression", IdentityText, _
        "pointer-address-kind")
    If KindRow = 0 OrElse Schema27Value(KindRow, 4) <> "address-of" Then Return 0

    Dim As LongInt TemporaryValue, OperandId, AddressDtype, AddressSubtype
    If BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-temporary"), 4, 0, 1, TemporaryValue) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-operand"), 4, 1, Schema27Count("E"), OperandId) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-dtype"), 4, 0, &H7FFFFFFF, AddressDtype) = 0 OrElse _
       BitwisePointerCastNumber(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-subtype"), 4, 0, Schema27Count("T"), AddressSubtype) = 0 Then
        FailureText = "bitwise pointer copy address receipt is invalid"
        Return 0
    End If
    If TemporaryValue Then Return 0

    Dim As SemanticExpressionFact StorageFact
    If SemanticExpressionRead(OperandId, StorageFact) = 0 Then
        FailureText = "bitwise pointer copy address operand is unavailable"
        Return 0
    End If
    If AddressDtype <> StorageFact.Dtype OrElse _
       AddressSubtype <> StorageFact.SubtypeId Then
        FailureText = "bitwise pointer copy address type is inconsistent"
        Return 0
    End If
    If StorageFact.PointerDepth <> 1 OrElse StorageFact.SymbolId < 1 OrElse _
       StorageFact.HasStorageBytes = 0 OrElse _
       StorageFact.StorageBytes <> PointerBytes Then Return 0

    Dim As String SymbolText = LTrim(Str(StorageFact.SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
    Dim As LongInt DeclaredDtype, DeclaredSubtype, DeclaredBytes
    If TypeRow = 0 OrElse _
       Schema20Choice(Schema27Value(TypeRow, 3), _
       "|variable|field|parameter|") = 0 OrElse _
       Schema27Value(TypeRow, 18) <> "source" Then Return 0
    If BitwisePointerCastNumber(TypeRow, 6, 0, &H7FFFFFFF, DeclaredDtype) = 0 OrElse _
       BitwisePointerCastNumber(TypeRow, 7, 0, Schema27Count("T"), DeclaredSubtype) = 0 OrElse _
       BitwisePointerCastNumber(TypeRow, 13, 1, 32, DeclaredBytes) = 0 Then
        FailureText = "bitwise pointer copy storage type is invalid"
        Return 0
    End If
    If DeclaredDtype <> StorageFact.Dtype OrElse _
       DeclaredSubtype <> StorageFact.SubtypeId OrElse _
       DeclaredBytes <> PointerBytes Then
        FailureText = "bitwise pointer copy storage type is inconsistent"
        Return 0
    End If
    TypeText = Schema27Value(TypeRow, 5)
    Return (Len(TypeText) > 0)
End Function

Private Function BitwisePointerCastKnownSize(ByRef Snapshot As SemanticCallIndex, _
    ByVal ArgumentSlot As LongInt, ByRef SizeBytes As ULongInt, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    SizeBytes = 0: Known = 0
    If ArgumentSlot < 1 OrElse ArgumentSlot > Snapshot.NodeCount Then Return 0
    Dim As LongInt ValueSlot = Snapshot.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Snapshot.NodeCount Then Return 0
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Snapshot, ValueSlot, Bits, WorkLeft, _
       FailureText) = 0 Then Return 0
    If Bits.Bits < 1 OrElse Bits.Bits > 64 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Bits.Bits)
    If (Bits.OneBits Or Bits.ZeroBits) <> Mask Then Return -1
    SizeBytes = Bits.OneBits And Mask
    Known = -1
    Return -1
End Function

Private Function BitwisePointerCastLocation(ByRef Snapshot As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef Path As String, _
    ByRef LineNumber As LongInt, ByRef ColumnNumber As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Path = "": LineNumber = 0: ColumnNumber = 0
    Dim As LongInt LocationRow
    If SemanticCallMappedTargetLocation(Snapshot, Slot, LocationRow, _
       WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then
        Dim As LongInt SourceRow = Schema27Find("SRC", _
            Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", _
            Schema27Value(SourceRow, 3))
        If SourceRow = 0 OrElse FileRow = 0 Then Return 0
        Path = Schema27Value(FileRow, 2)
        LineNumber = Schema27Number(LocationRow, 5)
        ColumnNumber = Schema27Number(LocationRow, 6) + 1
        Return (Len(Path) > 0 AndAlso LineNumber > 0 AndAlso ColumnNumber > 0)
    End If
    Dim As SemanticExpressionFact CallFact
    Dim As SemanticExpressionOrigin Origin
    If Snapshot.Nodes(Slot).SourceAmbiguous OrElse _
       Snapshot.Nodes(Slot).ExpressionId < 1 OrElse _
       SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, CallFact) = 0 OrElse _
       SemanticExpressionGetOrigin(CallFact, Origin, WorkLeft) = 0 Then Return 0
    Path = Origin.Path
    LineNumber = Origin.LineNumber
    ColumnNumber = Origin.ColumnNumber
    Return (Len(Path) > 0 AndAlso LineNumber > 0 AndAlso ColumnNumber > 0)
End Function

Sub RunBitwisePointerCastChecks(ByRef RootPath As String)
    Dim As String RuleId = BITWISE_POINTER_CAST_RULE_ID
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
            RecordAnalysisFailure "fb-linter: bitwise pointer copy inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = BITWISE_POINTER_CAST_WORK_LIMIT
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
    Dim As BitwisePointerCastFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "bitwise pointer copy work budget exceeded", FailureText) = 0 Then Exit For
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
        If Arguments(0).ModuleOrdinal <> Arguments(1).ModuleOrdinal Then Continue For
        Dim As LongInt PointerBytes
        If BitwisePointerCastPointerBytes(Arguments(0).ModuleOrdinal, _
           PointerBytes) = 0 Then
            FailureText = "bitwise pointer copy target width is invalid"
            Exit For
        End If
        Dim As String DestinationType, SourceType
        If BitwisePointerCastSlot(Arguments(0), PointerBytes, DestinationType, _
           WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        If BitwisePointerCastSlot(Arguments(1), PointerBytes, SourceType, _
           WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        Dim As ULongInt SizeBytes
        Dim As Integer SizeKnown
        If BitwisePointerCastKnownSize(Snapshot, ArgumentSlots(2), SizeBytes, _
           SizeKnown, WorkLeft, FailureText) = 0 Then Exit For
        If Len(FailureText) Then Exit For
        If SizeKnown = 0 OrElse SizeBytes <> CULngInt(PointerBytes) Then Continue For

        Dim As String SitePath
        Dim As LongInt SiteLine, SiteColumn
        If BitwisePointerCastLocation(Snapshot, Slot, SitePath, SiteLine, _
           SiteColumn, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then _
                FailureText = "bitwise pointer copy location is unavailable"
            Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = SitePath
            .LineNumber = SiteLine
            .ColumnNumber = SiteColumn
            .MessageText = "Compiler-selected memcpy copies all bytes of " + _
                SourceType + " into a " + DestinationType + _
                " slot; use a typed pointer assignment or an explicit CPtr conversion, and review the pointee and aliasing contract."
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
        RecordAnalysisFailure "fb-linter: bitwise pointer copy publication budget exceeded for " + RootPath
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
' end of fb_linter_bitwise_pointer_cast.bi
