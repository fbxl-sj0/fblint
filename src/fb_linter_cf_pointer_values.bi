''
'' Project: fb-linter Core Foundation pointer-sized values
'' File: fb_linter_cf_pointer_values.bi
'' Purpose: Check backing element widths passed to Core Foundation containers.
'' Responsibilities:
''   - Recognize exact Darwin CFArray, CFDictionary and CFSet creation calls.
''   - Recover storage types hidden by an explicit pointer conversion.
''   - Compare proved element widths with the selected target pointer width.
''   - Publish bounded physical findings only after the whole model succeeds.
'' This file intentionally does NOT contain:
''   - Collection bounds, callbacks, ownership or lifetime analysis.
''   - Name-only API matching or guesses for incomplete element types.
''   - Automatic source rewrites.

#Ifndef FB_LINTER_CF_POINTER_VALUES_BI
#Define FB_LINTER_CF_POINTER_VALUES_BI

#Include Once "fb_linter_semantic_native_calls.bi"

Const CF_POINTER_VALUES_RULE As String = "FBL-API-049"
Const CF_POINTER_VALUES_CATEGORY As String = "api"

Const CF_POINTER_VALUES_ARRAY As UByte = 1
Const CF_POINTER_VALUES_DICTIONARY As UByte = 2
Const CF_POINTER_VALUES_SET As UByte = 3

Const CF_POINTER_VALUES_DEPTH_LIMIT As Integer = 128
Const CF_POINTER_VALUES_FINDING_LIMIT As LongInt = 4096
Const CF_POINTER_VALUES_WORK_LIMIT As LongInt = _
    48 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type CFPointerValuesFinding
    Path As String
    ApiName As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    ArgumentOrdinal As Integer
    PointerBytes As LongInt
End Type

'' -------------------------------------------------------------------------
'' Target and external API contracts
'' -------------------------------------------------------------------------

Private Function CFPointerValuesTarget(ByVal ModuleOrdinal As LongInt, _
    ByRef PointerBytes As LongInt) As Integer

    PointerBytes = 0
    If ModuleOrdinal < 1 OrElse ModuleOrdinal > Schema27Count("M") Then Return 0
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    If TargetRow = 0 OrElse Left(LCase(Schema27Value(TargetRow, 2)), 6) <> _
       "darwin" Then Return 0
    PointerBytes = Schema27Number(TargetRow, 6)
    If PointerBytes < 1 OrElse PointerBytes > 16 OrElse _
       (PointerBytes And (PointerBytes - 1)) <> 0 Then Return 0
    Return -1
End Function

Private Function CFPointerValuesFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As LongInt

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Visits
    Do While Slot > 0
        Visits += 1
        If Slot - 1 > UBound(ContractParameters) OrElse _
           Visits > ContractParameterCount Then Return 0
        With ContractParameters(Slot - 1)
            If .Ordinal = Ordinal AndAlso .ModeText = "byval" Then Return .SymbolId
            Slot = .NextParameter
        End With
    Loop
    Return 0
End Function

Private Function CFPointerValuesPointerFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt, ByVal ExpectedDepth As Integer) As Integer

    Dim As LongInt SymbolId = CFPointerValuesFormal(ProcedureId, Ordinal)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return (((ContractSymbols(SymbolId).DataTypeId And &H1E0) Shr 5) = _
        ExpectedDepth)
End Function

Private Function CFPointerValuesIntegerFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer

    Dim As LongInt SymbolId = CFPointerValuesFormal(ProcedureId, Ordinal)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 Then Return 0
        Select Case .DataTypeId And 31
        Case 2, 3, 5, 6, 8 To 14: Return -1
        End Select
    End With
    Return 0
End Function

Private Function CFPointerValuesPrototype(ByVal ProcedureId As LongInt, _
    ByVal ExpectedCount As LongInt) As Integer

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            .OriginText = "source" AndAlso .CallingConvention = "cdecl" AndAlso _
            .ProcedureKind = "function" AndAlso .ExplicitCount = ExpectedCount AndAlso _
            .BodyStartLine = 0 AndAlso .ProcedurePrototypeRowId > 0 AndAlso _
            ((.DataTypeId And &H1E0) Shr 5) = 1)
    End With
End Function

Private Function CFPointerValuesClassify(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef AliasText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As UByte

    AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, _
        FailureText, -1)
    If WorkLeft < 0 OrElse Len(FailureText) > 0 OrElse Len(AliasText) = 0 Then Return 0
    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Select Case AliasText
    Case "CFArrayCreate"
        If CFPointerValuesPrototype(ProcedureId, 4) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 0, 1) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 1, 2) AndAlso _
           CFPointerValuesIntegerFormal(ProcedureId, 2) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 3, 1) Then _
            Return CF_POINTER_VALUES_ARRAY
    Case "CFDictionaryCreate"
        If CFPointerValuesPrototype(ProcedureId, 6) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 0, 1) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 1, 2) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 2, 2) AndAlso _
           CFPointerValuesIntegerFormal(ProcedureId, 3) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 4, 1) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 5, 1) Then _
            Return CF_POINTER_VALUES_DICTIONARY
    Case "CFSetCreate"
        If CFPointerValuesPrototype(ProcedureId, 4) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 0, 1) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 1, 2) AndAlso _
           CFPointerValuesIntegerFormal(ProcedureId, 2) AndAlso _
           CFPointerValuesPointerFormal(ProcedureId, 3, 1) Then _
            Return CF_POINTER_VALUES_SET
    End Select
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Original storage and target-width proof
'' -------------------------------------------------------------------------

Private Function CFPointerValuesStripCasts(ByRef InputFact As SemanticExpressionFact, _
    ByRef ResultFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ResultFact = InputFact
    For Depth As Integer = 0 To CF_POINTER_VALUES_DEPTH_LIMIT - 1
        If SemanticValueSpendWork(WorkLeft, _
           "Core Foundation value provenance budget exceeded", FailureText) = 0 Then Return 0
        ' The compiler can publish a fresh selected-argument observation after
        ' the original CAST or CPTR node. Walk only exact same-value receipts;
        ' a changed type, class or symbol is not a transparent observation.
        Do While ResultFact.OperatorRow = 0 AndAlso _
           Schema27Find("K", "expression", LTrim(Str(ResultFact.Identity)), _
           "pointer-address-kind") = 0
            Dim As SemanticExpressionFact ObservedFact
            If SemanticExpressionPredecessor(ResultFact, ObservedFact) = 0 Then Exit Do
            If ObservedFact.Identity >= ResultFact.Identity OrElse _
               ObservedFact.ModuleOrdinal <> ResultFact.ModuleOrdinal OrElse _
               SemanticExpressionSameType(ResultFact, ObservedFact) = 0 OrElse _
               ObservedFact.ClassId <> ResultFact.ClassId OrElse _
               ObservedFact.SymbolId <> ResultFact.SymbolId Then Exit Do
            ResultFact = ObservedFact
            If SemanticValueSpendWork(WorkLeft, _
               "Core Foundation value observation budget exceeded", _
               FailureText) = 0 Then Return 0
        Loop
        If ResultFact.OperatorRow = 0 Then Return -1
        Dim As String FamilyText = Schema27Value(ResultFact.OperatorRow, 2)
        Dim As String OperatorText = Schema27Value(ResultFact.OperatorRow, 3)
        If FamilyText <> "group" AndAlso FamilyText <> "cast" Then Return -1
        If (FamilyText = "group" AndAlso OperatorText <> "parentheses") OrElse _
           (FamilyText = "cast" AndAlso OperatorText <> "cast") Then Return -1
        If FamilyText = "cast" AndAlso _
           Schema20Choice(Schema27Value(ResultFact.RowIndex, 11), _
           "|builtin|none|") = 0 Then Return -1
        Dim As LongInt OperandId = Schema27Number(ResultFact.OperatorRow, 4)
        Dim As SemanticExpressionFact OperandFact
        If OperandId < 1 OrElse SemanticExpressionRead(OperandId, OperandFact) = 0 OrElse _
           OperandFact.Identity >= ResultFact.Identity OrElse _
           OperandFact.ModuleOrdinal <> ResultFact.ModuleOrdinal Then
            FailureText = "Core Foundation cast operand is unavailable": Return 0
        End If
        If FamilyText = "group" AndAlso _
           SemanticExpressionSameType(ResultFact, OperandFact) = 0 Then
            FailureText = "Core Foundation grouping changed type": Return 0
        End If
        ResultFact = OperandFact
    Next Depth
    FailureText = "Core Foundation cast depth exceeded"
    Return 0
End Function

Private Function CFPointerValuesReceipt(ByRef InputFact As SemanticExpressionFact, _
    ByVal PropertyText As String, ByRef ResultFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If SemanticExpressionUngroup(InputFact, ResultFact, WorkLeft) = 0 Then
        FailureText = "Core Foundation value grouping is unavailable": Return 0
    End If
    For Depth As Integer = 0 To CF_POINTER_VALUES_DEPTH_LIMIT - 1
        If SemanticValueSpendWork(WorkLeft, _
           "Core Foundation value receipt budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Find("K", "expression", LTrim(Str(ResultFact.Identity)), _
           PropertyText) > 0 Then Return -1
        Dim As SemanticExpressionFact PreviousFact
        If ResultFact.OperatorRow > 0 OrElse _
           SemanticExpressionPredecessor(ResultFact, PreviousFact) = 0 Then Return -1
        If PreviousFact.Identity >= ResultFact.Identity OrElse _
           SemanticExpressionSameType(ResultFact, PreviousFact) = 0 OrElse _
           PreviousFact.ClassId <> ResultFact.ClassId OrElse _
           PreviousFact.SymbolId <> ResultFact.SymbolId Then Return -1
        ResultFact = PreviousFact
    Next Depth
    FailureText = "Core Foundation value receipt depth exceeded"
    Return 0
End Function

Private Function CFPointerValuesNull(ByRef Fact As SemanticExpressionFact) As Integer
    If Schema20Choice(Fact.ValueKind, "|signed|unsigned|") = 0 Then Return 0
    Dim As LongInt ValueNumber
    If FblintParseSemanticSignedInteger(Fact.ValueText, ValueNumber) = 0 Then Return 0
    Return (ValueNumber = 0)
End Function

Private Function CFPointerValuesAggregateBytes(ByVal SubtypeId As LongInt, _
    ByRef BytesValue As LongInt, ByRef Known As Integer, _
    ByRef FailureText As String) As Integer

    BytesValue = 0: Known = 0
    If SubtypeId < 1 OrElse SubtypeId > UBound(ContractSymbols) Then
        FailureText = "Core Foundation element subtype is unavailable": Return 0
    End If
    With ContractSymbols(SubtypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
           .ClassId <> CONTRACT_SYMBOL_TYPEDEF Then Return -1
        If .ElementBytes > 0 Then BytesValue = .ElementBytes: Known = -1
    End With
    Return -1
End Function

Private Function CFPointerValuesPrimitiveBytes(ByRef Fact As SemanticExpressionFact, _
    ByVal DataTypeId As LongInt, ByRef BytesValue As LongInt, _
    ByRef Known As Integer, ByRef FailureText As String) As Integer

    BytesValue = 0: Known = 0
    Dim As LongInt TypeCode = DataTypeId And 31
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), _
        LTrim(Str(TypeCode)))
    If TypeRow = 0 Then
        FailureText = "Core Foundation primitive layout is unavailable": Return 0
    End If
    Dim As String SizeText = Schema27Value(TypeRow, 4)
    If Len(SizeText) = 0 OrElse TypeCode = 0 OrElse _
       Schema20Choice(Fact.Primitive, "|any|fwdref|va_list|") Then Return -1
    BytesValue = Schema27Number(TypeRow, 4)
    If BytesValue > 0 Then Known = -1
    Return -1
End Function

Private Function CFPointerValuesValueBytes(ByRef Fact As SemanticExpressionFact, _
    ByVal PointerBytes As LongInt, ByRef BytesValue As LongInt, _
    ByRef Known As Integer, ByRef FailureText As String) As Integer

    BytesValue = 0: Known = 0
    If Fact.PointerDepth > 0 Then BytesValue = PointerBytes: Known = -1: Return -1
    If Fact.SubtypeId > 0 Then Return CFPointerValuesAggregateBytes( _
        Fact.SubtypeId, BytesValue, Known, FailureText)
    If Fact.HasStorageBytes Then
        If Fact.StorageBytes > 0 Then BytesValue = Fact.StorageBytes: Known = -1
        Return -1
    End If
    Return CFPointerValuesPrimitiveBytes(Fact, Fact.Dtype, BytesValue, _
        Known, FailureText)
End Function

Private Function CFPointerValuesPointeeBytes(ByRef Fact As SemanticExpressionFact, _
    ByVal PointerBytes As LongInt, ByRef BytesValue As LongInt, _
    ByRef Known As Integer, ByRef FailureText As String) As Integer

    BytesValue = 0: Known = 0
    If Fact.PointerDepth > 1 Then BytesValue = PointerBytes: Known = -1: Return -1
    If Fact.PointerDepth = 1 Then
        If Fact.SubtypeId > 0 Then Return CFPointerValuesAggregateBytes( _
            Fact.SubtypeId, BytesValue, Known, FailureText)
        Return CFPointerValuesPrimitiveBytes(Fact, Fact.Dtype, BytesValue, _
            Known, FailureText)
    End If
    If Fact.SymbolId > 0 AndAlso Fact.SymbolId <= UBound(ContractSymbols) AndAlso _
       ContractSymbols(Fact.SymbolId).ArrayRank > 0 Then
        With ContractSymbols(Fact.SymbolId)
            If .SubTypeId > 0 Then Return CFPointerValuesAggregateBytes( _
                .SubTypeId, BytesValue, Known, FailureText)
            Dim As SemanticExpressionFact ElementFact = Fact
            ElementFact.Dtype = .DataTypeId
            ElementFact.SubtypeId = .SubTypeId
            Return CFPointerValuesPrimitiveBytes(ElementFact, .DataTypeId, _
                BytesValue, Known, FailureText)
        End With
    End If
    ' A non-null scalar is neither a pointer nor an array. Width zero is a
    ' known mismatch, not the conservative unknown used for incomplete types.
    Known = -1
    Return -1
End Function

Private Function CFPointerValuesBackingBytes(ByRef InputFact As SemanticExpressionFact, _
    ByVal PointerBytes As LongInt, ByRef BytesValue As LongInt, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As SemanticExpressionFact StorageFact
    If CFPointerValuesStripCasts(InputFact, StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    If CFPointerValuesNull(StorageFact) Then Known = 0: BytesValue = 0: Return -1

    Dim As SemanticExpressionFact ReceiptFact
    If CFPointerValuesReceipt(StorageFact, "pointer-address-kind", ReceiptFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(ReceiptFact.Identity))
    Dim As LongInt AddressRow = Schema27Find("K", "expression", IdentityText, _
        "pointer-address-kind")
    If AddressRow > 0 AndAlso Schema27Value(AddressRow, 4) = "address-of" Then
        Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, _
            "pointer-address-operand")
        Dim As SemanticExpressionFact OperandFact, OriginalFact
        If OperandId < 1 OrElse SemanticExpressionRead(OperandId, OperandFact) = 0 Then
            FailureText = "Core Foundation address operand is unavailable": Return 0
        End If
        If CFPointerValuesStripCasts(OperandFact, OriginalFact, WorkLeft, _
           FailureText) = 0 Then Return 0
        Return CFPointerValuesValueBytes(OriginalFact, PointerBytes, _
            BytesValue, Known, FailureText)
    End If
    Return CFPointerValuesPointeeBytes(StorageFact, PointerBytes, _
        BytesValue, Known, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Atomic finding collection and publication
'' -------------------------------------------------------------------------

Private Function CFPointerValuesCheckArgument(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal Ordinal As Integer, _
    ByRef Good As Integer, ByRef ArgumentFact As SemanticExpressionFact, _
    ByRef PointerBytes As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Good = -1: PointerBytes = 0
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Calls, CallSlot, Ordinal, ArgumentSlot, _
       ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
    If CFPointerValuesTarget(ArgumentFact.ModuleOrdinal, PointerBytes) = 0 Then
        FailureText = "Core Foundation argument target model is unavailable": Return 0
    End If
    Dim As LongInt ElementBytes
    Dim As Integer Known
    If CFPointerValuesBackingBytes(ArgumentFact, PointerBytes, ElementBytes, _
       Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known AndAlso ElementBytes <> PointerBytes Then Good = 0
    Return -1
End Function

Private Function CFPointerValuesAddFinding(ByRef ArgumentFact As SemanticExpressionFact, _
    ByRef ApiName As String, ByVal Ordinal As Integer, ByVal PointerBytes As LongInt, _
    Findings() As CFPointerValuesFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If FindingCount >= CF_POINTER_VALUES_FINDING_LIMIT Then
        FailureText = "Core Foundation pointer-sized value finding limit exceeded": Return 0
    End If
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(ArgumentFact, Origin, WorkLeft, 0) = 0 OrElse _
       Len(Origin.Path) = 0 OrElse Origin.LineNumber < 1 OrElse _
       Origin.ColumnNumber < 1 Then
        FailureText = "Core Foundation argument source is unavailable": Return 0
    End If
    FindingCount += 1
    With Findings(FindingCount)
        .Path = Origin.Path
        .ApiName = ApiName
        .LineNumber = Origin.LineNumber
        .ColumnNumber = Origin.ColumnNumber
        .ArgumentOrdinal = Ordinal
        .PointerBytes = PointerBytes
    End With
    Return -1
End Function

Private Function CFPointerValuesCheckCall(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal KindValue As UByte, _
    ByRef AliasText As String, Findings() As CFPointerValuesFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As Integer FirstOrdinal = 1, LastOrdinal = 1
    If KindValue = CF_POINTER_VALUES_DICTIONARY Then LastOrdinal = 2
    For Ordinal As Integer = FirstOrdinal To LastOrdinal
        Dim As Integer Good
        Dim As SemanticExpressionFact ArgumentFact
        Dim As LongInt PointerBytes
        If CFPointerValuesCheckArgument(Calls, CallSlot, Ordinal, Good, _
           ArgumentFact, PointerBytes, WorkLeft, FailureText) = 0 Then Return 0
        If Good = 0 Then
            If CFPointerValuesAddFinding(ArgumentFact, AliasText, Ordinal, _
               PointerBytes, Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
            ' LLVM emits only the first bad dictionary buffer for one call.
            Return -1
        End If
    Next Ordinal
    Return -1
End Function

Sub RunCFPointerValuesChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(CF_POINTER_VALUES_RULE, CF_POINTER_VALUES_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Core Foundation pointer-sized values require complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Required(0 To 7) = { _
        "accepted-primitive-type-layouts", "explicit-cast-inputs", _
        "parsed-expression-origins", "parsed-pointer-addresses", _
        "procedure-linkage", "selected-call-argument-inputs", _
        "source-call-bindings", "typed-source-expressions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt PointerBytes
        If CFPointerValuesTarget(ModuleOrdinal, PointerBytes) = 0 Then Exit Sub
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Required(CapabilityIndex)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: Core Foundation pointer-sized values require " + _
                    Required(CapabilityIndex) + " for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = CF_POINTER_VALUES_WORK_LIMIT
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = _
            "Core Foundation call model is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As CFPointerValuesFinding Findings()
    ReDim Findings(0 To CF_POINTER_VALUES_FINDING_LIMIT)
    Dim As LongInt FindingCount
    For CallSlot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "Core Foundation call scan budget exceeded", FailureText) = 0 Then Exit For
        Dim As String AliasText
        Dim As UByte KindValue = CFPointerValuesClassify(Calls, CallSlot, _
            AliasText, WorkLeft, FailureText)
        If Len(FailureText) > 0 Then Exit For
        If KindValue > 0 AndAlso CFPointerValuesCheckCall(Calls, CallSlot, _
           KindValue, AliasText, Findings(), FindingCount, WorkLeft, _
           FailureText) = 0 Then Exit For
    Next CallSlot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "Core Foundation pointer-sized value work budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For FindingIndex As LongInt = 1 To FindingCount
        With Findings(FindingIndex)
            Dim As String PositionName = "third"
            If .ArgumentOrdinal = 1 Then PositionName = "second"
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                CF_POINTER_VALUES_RULE, "The " + PositionName + _
                " argument to '" + .ApiName + "' must refer to elements whose width matches the target's " + _
                LTrim(Str(.PointerBytes)) + "-byte pointer representation.", _
                CF_POINTER_VALUES_CATEGORY
        End With
    Next FindingIndex
End Sub

#EndIf
'' end of fb_linter_cf_pointer_values.bi
