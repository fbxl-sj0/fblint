' Project: fb-linter Core Foundation API policy
' File: fb_linter_cfnumber.bi
' Purpose: Detect storage-width mismatches in CFNumber API calls.
' Responsibilities:
'   - Identify compiler-selected Core Foundation number functions.
'   - Resolve constant CFNumberType widths for the selected Darwin ABI.
'   - Recover the integral object named by the value-pointer argument.
'   - Publish exact physical findings only after the model is fully checked.
' This file intentionally does NOT contain:
'   - Pointer-target inference or general Core Foundation state modeling.
'   - Floating-storage diagnostics or unresolved CFNumberType guesses.
'   - Non-Darwin API assumptions or automatic source repairs.
' Targets: Native linter host; lint subjects require compiler-selected Darwin facts.
' Module API: RunCFNumberChecks is the internal rule-dispatch entry point.
'
' LLVM's checker compares the width promised by CFNumberType with the integral
' object actually passed by address. The FreeBASIC adaptation additionally
' requires a bodyless C prototype with the real external alias and signature.
' This prevents an unrelated local procedure with the same source name from
' inheriting an Apple API contract.
#Ifndef FB_LINTER_CFNUMBER_BI
#Define FB_LINTER_CFNUMBER_BI

Const CFNUMBER_RULE_ID As String = "FBL-API-032"
Const CFNUMBER_WORK_LIMIT As LongInt = 32000000
Const CFNUMBER_MAX_CAST_DEPTH As Integer = 16
Const CFNUMBER_POINTER_MASK As LongInt = &H1E0
Const CFNUMBER_TYPE_MASK As LongInt = 31

Type CFNumberFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Target and API identity
' -------------------------------------------------------------------------

Private Function CFNumberTargetPointerBytes(ByVal ModuleOrdinal As LongInt, _
    ByRef PointerBytes As LongInt) As Integer
    PointerBytes = 0
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    If TargetRow = 0 Then Return 0
    Dim As String TargetText = Schema27Value(TargetRow, 2)
    Dim As String CpuText = Schema27Value(TargetRow, 3)
    If Left(TargetText, 7) <> "darwin-" AndAlso TargetText <> "darwin" Then Return 0
    If Schema20Choice(CpuText, "|x86|x86-64|aarch64|") = 0 Then Return 0
    PointerBytes = Schema27Number(TargetRow, 6)
    If PointerBytes <> 4 AndAlso PointerBytes <> 8 Then PointerBytes = 0: Return 0
    Return -1
End Function

Private Function CFNumberFormalType(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As Integer, ByRef PrimitiveText As String, _
    ByRef PointerDepth As LongInt, ByRef SubtypeId As LongInt, _
    ByRef StorageBytes As LongInt) As Integer
    PrimitiveText = "": PointerDepth = 0: SubtypeId = 0: StorageBytes = 0
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
        LTrim(Str(Ordinal)))
    If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) <> "byval" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        Schema27Value(FormalRow, 2), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    Return (Len(PrimitiveText) > 0 AndAlso PointerDepth >= 0 AndAlso _
        PointerDepth <= SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT)
End Function

Private Function CFNumberApiKind(ByRef Snapshot As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef PointerBytes As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, _
        WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    Dim As Integer ApiKind
    If AliasText = "CFNumberCreate" Then
        ApiKind = 1
    ElseIf AliasText = "CFNumberGetValue" Then
        ApiKind = 2
    Else
        Return 0
    End If

    Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex
    Dim As LongInt ModuleOrdinal = Schema27Rows(CallRow).ModuleOrdinal
    If CFNumberTargetPointerBytes(ModuleOrdinal, PointerBytes) = 0 Then Return 0
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 OrElse Schema27Number(ProcedureRow, 4) <> 3 OrElse _
       Schema27Find("G", LTrim(Str(ProcedureId)), "3") <> 0 Then Return 0

    Dim As String PrimitiveText(0 To 2)
    Dim As LongInt Depth(0 To 2), Subtype(0 To 2), Bytes(0 To 2)
    For Ordinal As Integer = 0 To 2
        If CFNumberFormalType(ProcedureId, Ordinal, PrimitiveText(Ordinal), _
           Depth(Ordinal), Subtype(Ordinal), Bytes(Ordinal)) = 0 Then Return 0
    Next Ordinal
    If Depth(0) <> 1 OrElse Depth(2) <> 1 OrElse Depth(1) <> 0 OrElse _
       Subtype(1) <> 0 OrElse Bytes(1) <> PointerBytes OrElse _
       Schema20Choice(PrimitiveText(1), _
           "|byte|short|integer|long|longint|") = 0 Then Return 0

    Dim As LongInt ReturnRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    If ReturnRow = 0 Then Return 0
    If ApiKind = 1 Then
        If Schema27Number(ReturnRow, 6) <> 1 Then Return 0
    Else
        If Schema27Value(ReturnRow, 4) <> "ubyte" OrElse _
           Schema27Number(ReturnRow, 5) <> 0 OrElse _
           Schema27Number(ReturnRow, 6) <> 0 OrElse _
           Schema27Number(ReturnRow, 9) <> 1 Then Return 0
    End If
    Return ApiKind
End Function

' -------------------------------------------------------------------------
' Constant and pointed-storage widths
' -------------------------------------------------------------------------

Private Function CFNumberTypeWidth(ByVal NumberKind As ULongInt, _
    ByVal PointerBytes As LongInt, ByRef WidthBits As LongInt) As Integer
    WidthBits = 0
    Select Case NumberKind
    Case 1, 7
        WidthBits = 8
    Case 2, 8
        WidthBits = 16
    Case 3, 5, 9, 12
        WidthBits = 32
    Case 4, 6, 11, 13
        WidthBits = 64
    Case 10
        WidthBits = PointerBytes * 8
    Case Else
        ' LLVM deliberately leaves CFIndex, NSInteger, CGFloat and unknown
        ' values unresolved. Preserve that behavior instead of guessing.
        Return 0
    End Select
    Return -1
End Function

Private Function CFNumberConcreteKind(ByRef Snapshot As SemanticCallIndex, _
    ByVal ArgumentSlot As LongInt, ByRef NumberKind As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    NumberKind = 0
    If ArgumentSlot < 1 OrElse ArgumentSlot > Snapshot.NodeCount Then
        FailureText = "CFNumber type argument is outside the accepted call": Return 0
    End If
    Dim As LongInt ValueSlot = Snapshot.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Snapshot.NodeCount Then
        FailureText = "CFNumber type argument value is unavailable": Return 0
    End If
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Snapshot, ValueSlot, Bits, WorkLeft, _
       FailureText) = 0 Then Return 0
    If Bits.Bits < 1 OrElse Bits.Bits > 64 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Bits.Bits)
    If Mask = 0 OrElse (Bits.OneBits Or Bits.ZeroBits) <> Mask Then Return -1
    NumberKind = Bits.OneBits And Mask
    Return -1
End Function

Private Function CFNumberParsedResult(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To 128
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        If Schema27Find("EX", IdentityText) > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, _
               "pointer-address-kind") > 0 Then Return ExpressionRow
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(OriginHeads) Then Return 0
        Dim As LongInt OriginRow = OriginHeads(ExpressionId), PreviousId
        Do While OriginRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema27Number(OriginRow, 4) > PreviousId Then _
                PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(PreviousId)))
        If PreviousRow = 0 Then Return 0
        If Schema27Rows(PreviousRow).ModuleOrdinal <> _
           Schema27Rows(ExpressionRow).ModuleOrdinal OrElse _
           Schema27Number(PreviousRow, 12) <> _
           Schema27Number(ExpressionRow, 12) OrElse _
           Schema27Number(PreviousRow, 14) <> _
           Schema27Number(ExpressionRow, 14) Then Return ExpressionRow
        ExpressionRow = PreviousRow
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function CFNumberParsedStorage(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef StorageFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    If SemanticValueSpendWork(WorkLeft, "CFNumber storage budget exceeded", _
       FailureText) = 0 Then Return 0
    If Depth > CFNUMBER_MAX_CAST_DEPTH OrElse ExpressionRow = 0 Then Return 0
    ExpressionRow = CFNumberParsedResult(ExpressionRow, OriginHeads(), _
        NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperatorRow = Schema27Find("EX", IdentityText)
    If OperatorRow > 0 Then
        Dim As String FamilyText = Schema27Value(OperatorRow, 2)
        Dim As String OperatorText = Schema27Value(OperatorRow, 3)
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperatorRow, 4))
        Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperatorRow, 5))
        If RightRow = 0 AndAlso LeftRow > 0 AndAlso _
           ((FamilyText = "cast" AndAlso OperatorText = "cast") OrElse _
            (FamilyText = "group" AndAlso OperatorText = "parentheses")) Then
            Return CFNumberParsedStorage(LeftRow, OriginHeads(), _
                NextOrigins(), StorageFact, WorkLeft, FailureText, Depth + 1)
        End If
        Return 0
    End If

    If Schema27Value(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-kind"), 4) <> "address-of" Then Return 0
    Dim As LongInt OperandProperty = Schema27Find("K", "expression", _
        IdentityText, "pointer-address-operand")
    Dim As LongInt TemporaryProperty = Schema27Find("K", "expression", _
        IdentityText, "pointer-address-temporary")
    If OperandProperty = 0 OrElse TemporaryProperty = 0 OrElse _
       Schema27Value(TemporaryProperty, 4) <> "0" Then Return 0
    Dim As LongInt OperandId = Schema27Number(OperandProperty, 4)
    If SemanticExpressionRead(OperandId, StorageFact) = 0 Then
        FailureText = "CFNumber addressed storage expression is incomplete": Return 0
    End If
    If StorageFact.ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal OrElse _
       Schema27Number(Schema27Find("K", "expression", IdentityText, _
           "pointer-address-dtype"), 4) <> StorageFact.Dtype OrElse _
       Schema27Number(Schema27Find("K", "expression", IdentityText, _
           "pointer-address-subtype"), 4) <> StorageFact.SubtypeId Then
        FailureText = "CFNumber address and storage types disagree": Return 0
    End If
    Return -1
End Function

Private Function CFNumberIntegralStorage(ByRef ArgumentFact As SemanticExpressionFact, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef StorageFact As SemanticExpressionFact, ByRef WidthBits As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WidthBits = 0
    If ArgumentFact.RowIndex < 1 Then Return 0
    If CFNumberParsedStorage(ArgumentFact.RowIndex, OriginHeads(), _
       NextOrigins(), StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt BaseType = StorageFact.Dtype And CFNUMBER_TYPE_MASK
    If (StorageFact.Dtype And CFNUMBER_POINTER_MASK) <> 0 OrElse _
       Schema20Choice(LTrim(Str(BaseType)), _
           "|1|2|3|5|6|8|9|10|11|12|13|14|") = 0 Then Return 0
    If StorageFact.HasStorageBytes = 0 OrElse StorageFact.StorageBytes < 1 OrElse _
       StorageFact.StorageBytes > 8 Then Return 0
    Dim As LongInt NativeRow = Schema27Find("Y", _
        LTrim(Str(StorageFact.ModuleOrdinal)), LTrim(Str(BaseType)))
    If NativeRow = 0 OrElse Schema27Number(NativeRow, 4) <> _
       StorageFact.StorageBytes Then
        FailureText = "CFNumber integral storage width is inconsistent": Return 0
    End If
    WidthBits = StorageFact.StorageBytes * 8
    Return -1
End Function

' -------------------------------------------------------------------------
' Diagnostics and atomic publication
' -------------------------------------------------------------------------

Private Function CFNumberArticle(ByVal WidthBits As LongInt, _
    ByVal Uppercase As Integer) As String
    If WidthBits = 8 Then Return IIf(Uppercase, "An ", "an ")
    Return IIf(Uppercase, "A ", "a ")
End Function

Private Function CFNumberMessage(ByVal ApiKind As Integer, _
    ByVal PrimitiveBits As LongInt, ByVal NumberBits As LongInt) As String
    Dim As String MessageText
    If ApiKind = 1 Then
        MessageText = CFNumberArticle(PrimitiveBits, -1) + _
            LTrim(Str(PrimitiveBits)) + _
            "-bit integer is used to initialize a CFNumber object that represents " + _
            CFNumberArticle(NumberBits, 0) + LTrim(Str(NumberBits)) + _
            "-bit integer; "
    Else
        MessageText = "A CFNumber object that represents " + _
            CFNumberArticle(NumberBits, 0) + LTrim(Str(NumberBits)) + _
            "-bit integer is used to initialize " + _
            CFNumberArticle(PrimitiveBits, 0) + LTrim(Str(PrimitiveBits)) + _
            "-bit integer; "
    End If
    If PrimitiveBits < NumberBits Then
        MessageText += LTrim(Str(NumberBits - PrimitiveBits)) + _
            " bits of the CFNumber value will " + _
            IIf(ApiKind = 1, "be garbage.", "overwrite adjacent storage.")
    Else
        MessageText += LTrim(Str(PrimitiveBits - NumberBits)) + _
            " bits of the integer value will be " + _
            IIf(ApiKind = 1, "lost.", "garbage.")
    End If
    Return MessageText
End Function

Sub RunCFNumberChecks(ByRef RootPath As String)
    Dim As String RuleId = CFNUMBER_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-call-bindings") = 0 Then
            RecordAnalysisFailure "fb-linter: CFNumber inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = CFNUMBER_WORK_LIMIT, MaxExpressionId
    Dim As String FailureText
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), _
        OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: CFNumber provenance budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As CFNumberFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount

    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "CFNumber call budget exceeded", _
           FailureText) = 0 Then Exit For
        Dim As LongInt PointerBytes
        Dim As Integer ApiKind = CFNumberApiKind(Snapshot, Slot, PointerBytes, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If ApiKind = 0 Then Continue For

        Dim As LongInt ArgumentSlots(0 To 2)
        Dim As SemanticExpressionFact Arguments(0 To 2)
        For Ordinal As Integer = 0 To 2
            If SemanticCallArgument(Snapshot, Slot, Ordinal, _
               ArgumentSlots(Ordinal), Arguments(Ordinal), WorkLeft, _
               FailureText) = 0 Then Exit For
        Next Ordinal
        If Len(FailureText) Then Exit For

        Dim As ULongInt NumberKind
        If CFNumberConcreteKind(Snapshot, ArgumentSlots(1), NumberKind, _
           WorkLeft, FailureText) = 0 Then Exit For
        If Len(FailureText) Then Exit For
        Dim As LongInt NumberBits
        If CFNumberTypeWidth(NumberKind, PointerBytes, NumberBits) = 0 Then Continue For

        Dim As SemanticExpressionFact StorageFact
        Dim As LongInt PrimitiveBits
        If CFNumberIntegralStorage(Arguments(2), OriginHeads(), NextOrigins(), _
           StorageFact, PrimitiveBits, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        If PrimitiveBits = NumberBits Then Continue For

        Dim As LongInt TargetLocation
        If SemanticCallMappedTargetLocation(Snapshot, Slot, TargetLocation, _
           WorkLeft, FailureText) = 0 Then Exit For
        ' A zero row means several equivalent callee-binding observations were
        ' present in one statement. The helper has already rejected ambiguous
        ' selected calls; the physical value-argument range below owns the
        ' diagnostic site without guessing which duplicate binding to report.
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Arguments(2), Origin, WorkLeft) = 0 OrElse _
           Len(Origin.Path) = 0 OrElse Origin.LineNumber < 1 OrElse _
           Origin.ColumnNumber < 1 Then
            FailureText = "CFNumber value argument has no physical source location": Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = Origin.Path
            .LineNumber = Origin.LineNumber
            .ColumnNumber = Origin.ColumnNumber
            .MessageText = CFNumberMessage(ApiKind, PrimitiveBits, NumberBits)
        End With
        PendingCount += 1
    Next Slot

    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: CFNumber publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "api", SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
' end of fb_linter_cfnumber.bi
