' Project: fb-linter string conversion analysis
' File: fb_linter_redundant_string_cstr.bi
' Purpose: Detect dynamic String values rebuilt through StrPtr or SAdd before
' passing them to a compiler-selected native String formal.
' Responsibilities: Prove the selected source call, formal type, pointer
' round trip, descriptor identity and physical source ownership.
' This file intentionally does NOT inspect C string APIs, fixed storage,
' pointer arithmetic, temporary String storage or offer an automatic rewrite.
#Ifndef FB_LINTER_REDUNDANT_STRING_CSTR_BI
#Define FB_LINTER_REDUNDANT_STRING_CSTR_BI

Const REDUNDANT_STRING_CSTR_RULE_ID As String = "FBL-STR-042"
Const REDUNDANT_STRING_CSTR_WORK_LIMIT As LongInt = 32000000
Const REDUNDANT_STRING_CSTR_PROVENANCE_LIMIT As Integer = 128
Const REDUNDANT_STRING_CSTR_FINDING_LIMIT As LongInt = 100000

Type RedundantStringCStrFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

Private Function RedundantStringCStrNumber(ByVal RowIndex As LongInt, _
    ByVal FieldIndex As Integer, ByVal Minimum As LongInt, _
    ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String NumberText = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(NumberText, Result) = 0 OrElse _
       NumberText <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function RedundantStringCStrSourceProcedure(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
    If TypeRow = 0 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       Schema27Value(TypeRow, 3) <> "procedure" OrElse _
       Schema27Value(TypeRow, 18) <> "source" OrElse _
       ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
       Len(ContractSymbols(ProcedureId).BodySourcePath) = 0 Then Return 0
    Return (Schema27Value(Schema27Find("K", "symbol", ProcedureText, _
        "procedure-linkage"), 4) = "basic")
End Function

Private Function RedundantStringCStrFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer
    If RedundantStringCStrSourceProcedure(ProcedureId) = 0 Then Return 0
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
        LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return 0
    Dim As String PassingMode = Schema27Value(FormalRow, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0

    Dim As LongInt FormalId
    If RedundantStringCStrNumber(FormalRow, 2, 1, Schema27Count("T"), _
       FormalId) = 0 Then Return 0
    Dim As String FormalText = LTrim(Str(FormalId))
    Dim As LongInt TypeRow = Schema27Find("T", FormalText)
    Dim As LongInt NativeTypeRow = Schema27Find("NT", "symbol", _
        FormalText, "value")
    If TypeRow = 0 OrElse NativeTypeRow = 0 OrElse _
       Schema27Value(TypeRow, 3) <> "parameter" OrElse _
       Schema27Value(TypeRow, 4) <> "dynamic-string" OrElse _
       Schema27Value(TypeRow, 18) <> "source" OrElse _
       Schema27Value(NativeTypeRow, 4) <> "string" OrElse _
       Schema27Number(NativeTypeRow, 5) <> 0 OrElse _
       Schema27Number(NativeTypeRow, 6) <> 0 Then Return 0
    Return -1
End Function

Private Function RedundantStringCStrPrevious(ByRef Fact As SemanticExpressionFact, _
    ByRef Previous As SemanticExpressionFact) As Integer
    If SemanticExpressionPredecessor(Fact, Previous) = 0 OrElse _
       Previous.Identity >= Fact.Identity OrElse _
       Previous.ModuleOrdinal <> Fact.ModuleOrdinal OrElse _
       Previous.StatementRow <> Fact.StatementRow OrElse _
       Previous.ClassId <> Fact.ClassId OrElse _
       Previous.SymbolId <> Fact.SymbolId OrElse _
       SemanticExpressionSameType(Fact, Previous) = 0 Then Return 0
    Return -1
End Function

Private Function RedundantStringCStrPhysicalRange(ByRef Fact As SemanticExpressionFact, _
    ByRef Origin As SemanticExpressionOrigin, ByRef WorkLeft As LongInt) As Integer
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then Return 0
    Return (Origin.Generated = 0 AndAlso Origin.HasPhysicalRange AndAlso _
        Len(Origin.Path) > 0 AndAlso Origin.LineNumber > 0 AndAlso _
        Origin.ColumnNumber > 0 AndAlso Origin.StartByte >= 0 AndAlso _
        Origin.EndByte > Origin.StartByte)
End Function

Private Function RedundantStringCStrPointerReceipt( _
    ByRef ActualFact As SemanticExpressionFact, _
    ByRef PointerFact As SemanticExpressionFact, _
    ByRef SourceFact As SemanticExpressionFact, _
    ByRef SiteOrigin As SemanticExpressionOrigin, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(ActualFact, Current, WorkLeft) = 0 Then Return 0

    Dim As SemanticExpressionFact DereferenceFact
    For Depth As Integer = 0 To REDUNDANT_STRING_CSTR_PROVENANCE_LIMIT - 1
        If SemanticValueSpendWork(WorkLeft, _
           "redundant String pointer provenance budget exceeded", _
           FailureText) = 0 Then Return 0
        If Current.OperatorRow > 0 Then
            If Schema27Value(Current.OperatorRow, 2) <> "unary" OrElse _
               Schema27Value(Current.OperatorRow, 3) <> "dereference" Then Return 0
            DereferenceFact = Current
            Exit For
        End If
        Dim As SemanticExpressionFact Previous
        If RedundantStringCStrPrevious(Current, Previous) = 0 Then Return 0
        Current = Previous
    Next Depth
    If DereferenceFact.Identity = 0 Then
        FailureText = "redundant String pointer provenance depth exceeded"
        Return 0
    End If
    If DereferenceFact.Primitive <> "zstring" OrElse _
       DereferenceFact.PointerDepth <> 0 OrElse _
       Schema27Number(Schema27Find("K", "expression", _
       LTrim(Str(DereferenceFact.Identity)), "pointer-dereference-count"), 4) <> 1 Then _
        Return 0

    Dim As LongInt PointerId = Schema27Number(DereferenceFact.OperatorRow, 4)
    If PointerId < 1 OrElse Schema27Number(DereferenceFact.OperatorRow, 5) <> 0 OrElse _
       Schema27Number(Schema27Find("K", "expression", _
       LTrim(Str(DereferenceFact.Identity)), "pointer-dereference-operand"), 4) <> PointerId OrElse _
       SemanticExpressionRead(PointerId, Current) = 0 Then Return 0

    Dim As LongInt AddressRow
    For Depth As Integer = 0 To REDUNDANT_STRING_CSTR_PROVENANCE_LIMIT - 1
        If SemanticValueSpendWork(WorkLeft, _
           "redundant String address provenance budget exceeded", _
           FailureText) = 0 Then Return 0
        AddressRow = Schema27Find("K", "expression", _
            LTrim(Str(Current.Identity)), "pointer-address-kind")
        If AddressRow > 0 Then Exit For
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 OrElse _
           RedundantStringCStrPrevious(Current, Previous) = 0 Then Return 0
        Current = Previous
    Next Depth
    If AddressRow = 0 Then
        FailureText = "redundant String address provenance depth exceeded"
        Return 0
    End If
    If Schema27Value(AddressRow, 4) <> "strptr" OrElse _
       Current.Primitive <> "zstring" OrElse Current.PointerDepth <> 1 OrElse _
       Current.SubtypeId <> 0 Then Return 0
    PointerFact = Current

    Dim As String PointerText = LTrim(Str(PointerFact.Identity))
    Dim As LongInt TemporaryValue, OperandId, AddressDtype, AddressSubtype
    If RedundantStringCStrNumber(Schema27Find("K", "expression", PointerText, _
       "pointer-address-temporary"), 4, 0, 1, TemporaryValue) = 0 OrElse _
       RedundantStringCStrNumber(Schema27Find("K", "expression", PointerText, _
       "pointer-address-operand"), 4, 1, Schema27Count("E"), OperandId) = 0 OrElse _
       RedundantStringCStrNumber(Schema27Find("K", "expression", PointerText, _
       "pointer-address-dtype"), 4, 0, &H7FFFFFFF, AddressDtype) = 0 OrElse _
       RedundantStringCStrNumber(Schema27Find("K", "expression", PointerText, _
       "pointer-address-subtype"), 4, 0, Schema27Count("T"), AddressSubtype) = 0 Then
        FailureText = "redundant String pointer address receipt is invalid"
        Return 0
    End If
    If TemporaryValue Then Return 0
    If SemanticExpressionRead(OperandId, SourceFact) = 0 Then
        FailureText = "redundant String pointer operand is unavailable"
        Return 0
    End If
    Dim As LongInt SourceSymbolId = Schema27Number(Schema27Find("K", _
        "expression", LTrim(Str(SourceFact.Identity)), _
        "bound-value-symbol"), 4)
    If SourceSymbolId = 0 Then SourceSymbolId = SourceFact.SymbolId
    If SourceFact.SymbolId > 0 AndAlso _
       SourceFact.SymbolId <> SourceSymbolId Then Return 0
    If SourceFact.ModuleOrdinal <> ActualFact.ModuleOrdinal OrElse _
       SourceFact.StatementRow <> ActualFact.StatementRow OrElse _
       SourceFact.Primitive <> "string" OrElse SourceFact.PointerDepth <> 0 OrElse _
       SourceFact.SubtypeId <> 0 OrElse SourceSymbolId < 1 OrElse _
       AddressDtype <> SourceFact.Dtype OrElse _
       AddressSubtype <> SourceFact.SubtypeId Then Return 0

    Dim As LongInt SourceTypeRow = Schema27Find("T", _
        LTrim(Str(SourceSymbolId)))
    If SourceTypeRow = 0 OrElse _
       Schema20Choice(Schema27Value(SourceTypeRow, 3), _
       "|variable|field|parameter|") = 0 OrElse _
       Schema27Value(SourceTypeRow, 4) <> "dynamic-string" OrElse _
       Schema27Value(SourceTypeRow, 18) <> "source" OrElse _
       Schema27Number(SourceTypeRow, 6) <> SourceFact.Dtype OrElse _
       Schema27Number(SourceTypeRow, 7) <> SourceFact.SubtypeId Then Return 0

    Dim As SemanticExpressionOrigin ActualOrigin, DereferenceOrigin, SourceOrigin
    If RedundantStringCStrPhysicalRange(ActualFact, ActualOrigin, WorkLeft) = 0 OrElse _
       RedundantStringCStrPhysicalRange(DereferenceFact, DereferenceOrigin, _
       WorkLeft) = 0 OrElse _
       RedundantStringCStrPhysicalRange(PointerFact, SiteOrigin, WorkLeft) = 0 OrElse _
       RedundantStringCStrPhysicalRange(SourceFact, SourceOrigin, WorkLeft) = 0 Then _
        Return 0
    If ComparablePath(ActualOrigin.Path) <> ComparablePath(SiteOrigin.Path) OrElse _
       ComparablePath(DereferenceOrigin.Path) <> ComparablePath(SiteOrigin.Path) OrElse _
       ComparablePath(SourceOrigin.Path) <> ComparablePath(SiteOrigin.Path) OrElse _
       ActualOrigin.StartByte > DereferenceOrigin.StartByte OrElse _
       ActualOrigin.EndByte < DereferenceOrigin.EndByte OrElse _
       DereferenceOrigin.StartByte > SiteOrigin.StartByte OrElse _
       DereferenceOrigin.EndByte < SiteOrigin.EndByte OrElse _
       SiteOrigin.StartByte > SourceOrigin.StartByte OrElse _
       SiteOrigin.EndByte < SourceOrigin.EndByte Then Return 0
    Return -1
End Function

Private Function RedundantStringCStrPhysicalCall(ByRef Snapshot As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef ActualFact As SemanticExpressionFact) As Integer
    If CallSlot < 1 OrElse CallSlot > Snapshot.NodeCount OrElse _
       Snapshot.Nodes(CallSlot).SourceAmbiguous Then Return 0
    Dim As LongInt CallRow = Snapshot.Nodes(CallSlot).RowIndex
    Dim As String CallText = Schema27Value(CallRow, 1)
    If Schema27Find("K", "node", CallText, _
       "source-call-macro-reference") > 0 Then Return 0
    Dim As LongInt LocationRow = Snapshot.Nodes(CallSlot).TargetLocationRow
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
        Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    If SourceRow = 0 OrElse _
       Schema27Number(SourceRow, 4) <> ActualFact.ModuleOrdinal Then Return 0
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", CallText)
    Return (OwnerRow > 0 AndAlso ActualFact.StatementRow > 0 AndAlso _
        Schema27Value(OwnerRow, 3) = Schema27Value(ActualFact.StatementRow, 1))
End Function

Sub RunRedundantStringCStrChecks(ByRef RootPath As String)
    Dim As String RuleId = REDUNDANT_STRING_CSTR_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub

    Dim As String Required(0 To 7) = {"procedure-linkage", _
        "formal-passing-modes", "procedure-typing-inputs", _
        "selected-call-argument-inputs", "source-call-bindings", _
        "source-call-macro-references", "parsed-pointer-addresses", _
        "parsed-pointer-dereferences"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Requirement As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, _
               Required(Requirement)) = 0 Then
                RecordAnalysisFailure "fb-linter: redundant String pointer conversion requires " + _
                    Required(Requirement) + " for " + RootPath
                Exit Sub
            End If
        Next Requirement
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "bound-expression-symbols") = 0 Then
            RecordAnalysisFailure "fb-linter: redundant String pointer conversion source ownership is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = REDUNDANT_STRING_CSTR_WORK_LIMIT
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

    Dim As RedundantStringCStrFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    For CallSlot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "redundant String pointer call budget exceeded", _
           FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Snapshot.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 OrElse _
           Schema27Value(Schema27Find("K", "node", _
           Schema27Value(CallRow, 1), "call-kind"), 4) <> "direct" Then _
            Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        If RedundantStringCStrSourceProcedure(ProcedureId) = 0 Then Continue For
        Dim As LongInt ArgumentCount
        If RedundantStringCStrNumber(Schema27Find("K", "node", _
           Schema27Value(CallRow, 1), "argument-count"), 4, 0, 4096, _
           ArgumentCount) = 0 Then
            FailureText = "redundant String pointer call arity is invalid"
            Exit For
        End If
        For Ordinal As LongInt = 0 To ArgumentCount - 1
            If RedundantStringCStrFormal(ProcedureId, Ordinal) = 0 Then _
                Continue For
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact ActualFact, PointerFact, SourceFact
            If SemanticCallArgument(Snapshot, CallSlot, Ordinal, _
               ArgumentSlot, ActualFact, WorkLeft, FailureText) = 0 Then Exit For
            If Schema27Value(Schema27Find("K", "node", _
               LTrim(Str(Schema27Number(Snapshot.Nodes(ArgumentSlot).RowIndex, 1))), _
               "default-argument"), 4) <> "0" Then Continue For
            If RedundantStringCStrPhysicalCall(Snapshot, CallSlot, _
               ActualFact) = 0 Then Continue For
            Dim As SemanticExpressionOrigin SiteOrigin
            If RedundantStringCStrPointerReceipt(ActualFact, PointerFact, _
               SourceFact, SiteOrigin, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For Else Continue For
            End If
            If PendingCount >= REDUNDANT_STRING_CSTR_FINDING_LIMIT Then
                FailureText = "redundant String pointer finding limit exceeded"
                Exit For
            End If
            If PendingCount > UBound(Pending) Then _
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            With Pending(PendingCount)
                .Path = SiteOrigin.Path
                .LineNumber = SiteOrigin.LineNumber
                .ColumnNumber = SiteOrigin.ColumnNumber
            End With
            PendingCount += 1
        Next Ordinal
        If Len(FailureText) Then Exit For
    Next CallSlot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Const MessageText As String = _
        "This String is converted through StrPtr/SAdd and rebuilt for a native String formal; pass the original String to preserve its full length, including embedded NUL bytes."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: redundant String pointer publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                MessageText, "string", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_redundant_string_cstr.bi
