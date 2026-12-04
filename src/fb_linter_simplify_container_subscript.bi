' Project: fb-linter container readability
' File: fb_linter_simplify_container_subscript.bi
' Purpose: Review Data buffers covered by an explicit indexing API contract.
' Responsibilities: Compiler-selected replacement bindings, conversion domains,
' stable inputs and atomic source-verified publication.
' This file intentionally does NOT infer layout contracts from method names.
#Ifndef FB_LINTER_SIMPLIFY_CONTAINER_SUBSCRIPT_BI
#Define FB_LINTER_SIMPLIFY_CONTAINER_SUBSCRIPT_BI

Const SIMPLIFY_CONTAINER_SUBSCRIPT_WORK As LongInt = 16000000
Const SIMPLIFY_CONTAINER_SUBSCRIPT_SITES As LongInt = 4096

Type ContainerSubscriptInput
    Values(0 To 14) As LongInt
    StatusText As String
    ModeText As String
End Type

' Version 1 carries typed identities rather than a proposed source spelling.
' 0 version; 1 pointer E; 2 index E; 3 receiver type; 4 getter; 5 indexer;
' 6 resolution status; 7 error; 8/9 index parameter dtype/subtype; 10 mode;
' 11/12 declared result dtype/subtype; 13 ByRef result; 14 receiver compatible.
Private Function ContainerSubscriptRead(ByVal RowIndex As LongInt, ByRef Binding As ContainerSubscriptInput, _
    ByRef FailureText As String) As Integer
    Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "container replacement payload is invalid": Return 0
    End If
    Dim As Integer StartPosition = 1
    For Position As Integer = 0 To 14
        Dim As Integer EndPosition = InStr(StartPosition, Payload, Chr(9))
        If Position = 14 Then
            If EndPosition Then FailureText = "container replacement has extra fields": Return 0
            EndPosition = Len(Payload) + 1
        ElseIf EndPosition = 0 Then
            FailureText = "container replacement is incomplete": Return 0
        End If
        Dim As String FieldText = Mid(Payload, StartPosition, EndPosition - StartPosition)
        Select Case Position
        Case 6: Binding.StatusText = FieldText
        Case 10: Binding.ModeText = FieldText
        Case Else
            If FblintParseSemanticInteger(FieldText, Binding.Values(Position)) = 0 OrElse Binding.Values(Position) < 0 Then
                FailureText = "container replacement integer is invalid": Return 0
            End If
        End Select
        StartPosition = EndPosition + 1
    Next Position
    If Binding.Values(0) <> 1 OrElse Binding.Values(1) = 0 OrElse Binding.Values(2) = 0 OrElse _
       Binding.Values(3) = 0 OrElse Binding.Values(4) = 0 OrElse Binding.Values(13) > 1 OrElse Binding.Values(14) > 1 OrElse _
       Schema20Choice(Binding.StatusText, "|selected|inaccessible|no-overload|no-match|ambiguous|") = 0 OrElse _
       Schema20Choice(Binding.ModeText, "|none|byval|byref|bydesc|") = 0 Then
        FailureText = "container replacement contract is invalid": Return 0
    End If
    Dim As SemanticExpressionFact PointerFact, IndexFact
    If SemanticExpressionRead(Binding.Values(1), PointerFact) = 0 OrElse _
       SemanticExpressionRead(Binding.Values(2), IndexFact) = 0 OrElse _
       Binding.Values(2) <> Schema27Number(RowIndex, 2) OrElse PointerFact.PointerDepth = 0 OrElse _
       PointerFact.ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       IndexFact.ModuleOrdinal <> PointerFact.ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("T", LTrim(Str(Binding.Values(3)))), 3) <> "type" OrElse _
       Schema27Value(Schema27Find("T", LTrim(Str(Binding.Values(4)))), 3) <> "procedure" Then
        FailureText = "container replacement source identities are invalid": Return 0
    End If
    Dim As String SelectedText = LTrim(Str(Binding.Values(5)))
    Dim As String GetterText = LTrim(Str(Binding.Values(4)))
    Dim As LongInt GetterRow = Schema27Find("F", GetterText)
    If GetterRow = 0 OrElse Schema27Number(GetterRow, 4) <> 0 OrElse _
       Schema27Find("G", GetterText, "-1") = 0 Then
        FailureText = "container replacement getter signature is invalid": Return 0
    End If
    If Binding.Values(5) = 0 Then
        If Binding.StatusText = "selected" OrElse Binding.StatusText = "inaccessible" OrElse _
           Binding.ModeText <> "none" OrElse Binding.Values(8) OrElse Binding.Values(9) OrElse _
           Binding.Values(11) OrElse Binding.Values(12) OrElse Binding.Values(13) OrElse Binding.Values(14) Then
            FailureText = "container replacement failure carries a selected signature": Return 0
        End If
    Else
        Dim As LongInt FunctionRow = Schema27Find("F", SelectedText)
        Dim As LongInt TypeRow = Schema27Find("T", SelectedText)
        Dim As LongInt ParameterRow = Schema27Find("G", SelectedText, "0")
        Dim As LongInt ParameterType = Schema27Find("T", Schema27Value(ParameterRow, 2))
        If (Binding.StatusText <> "selected" AndAlso Binding.StatusText <> "inaccessible") OrElse _
           Schema27Value(FunctionRow, 2) <> "operator" OrElse Schema27Number(FunctionRow, 4) <> 1 OrElse _
           Schema27Number(FunctionRow, 6) <> Binding.Values(13) OrElse _
           Schema27Number(TypeRow, 6) <> Binding.Values(11) OrElse Schema27Number(TypeRow, 7) <> Binding.Values(12) OrElse _
           ParameterType = 0 OrElse Schema27Number(ParameterType, 6) <> Binding.Values(8) OrElse _
           Schema27Number(ParameterType, 7) <> Binding.Values(9) OrElse Schema27Value(ParameterRow, 4) <> Binding.ModeText Then
            FailureText = "container replacement declaration disagrees with its signature": Return 0
        End If
    End If
    Return -1
End Function

Private Function ContainerSubscriptIntegerKind(ByRef Primitive As String) As Integer
    If InStr("|byte|short|integer|long|longint|integer128|", "|" + Primitive + "|") Then Return 1
    If InStr("|ubyte|ushort|uinteger|ulong|ulongint|uinteger128|", "|" + Primitive + "|") Then Return -1
    Return 0
End Function

' Pointer indexing converts to native signed Integer. A different formal is
' equivalent only when both conversions retain the same mathematical value.
' Type-domain comparisons avoid overflowing host arithmetic for 128-bit inputs.
Private Function ContainerSubscriptIndexDomain(ByRef Binding As ContainerSubscriptInput, _
    ByRef PointerFact As SemanticExpressionFact, ByRef IndexFact As SemanticExpressionFact) As Integer
    If Binding.ModeText <> "byval" OrElse PointerFact.HasStorageBytes = 0 Then Return 0
    Dim As LongInt Parameter = Schema27Find("G", LTrim(Str(Binding.Values(5))), "0")
    Dim As LongInt ParameterType = Schema27Find("NT", "symbol", Schema27Value(Parameter, 2), "value")
    If Schema27Number(ParameterType, 6) <> 0 Then Return 0
    Dim As String ParameterPrimitive = Schema27Value(ParameterType, 4)
    Dim As Integer ParameterKind = ContainerSubscriptIntegerKind(ParameterPrimitive)
    Dim As LongInt ParameterBytes = Schema27Number(ParameterType, 9), NativeBytes = PointerFact.StorageBytes
    If ParameterKind = 0 OrElse ParameterBytes < 1 OrElse ParameterBytes > 16 OrElse _
       (NativeBytes <> 4 AndAlso NativeBytes <> 8) Then Return 0
    If ParameterKind = 1 AndAlso ParameterBytes = NativeBytes Then Return -1
    Dim As String SourcePrimitive = IndexFact.Primitive
    Dim As Integer SourceKind = ContainerSubscriptIntegerKind(SourcePrimitive)
    If SourceKind = 0 OrElse IndexFact.HasStorageBytes = 0 Then Return 0
    Dim As LongInt NativeBits = NativeBytes * 8 - 1
    Dim As LongInt ParameterBits = ParameterBytes * 8 - IIf(ParameterKind = 1, 1, 0)
    Dim As LongInt SourceBits = IndexFact.StorageBytes * 8 - IIf(SourceKind = 1, 1, 0)
    If SourceKind = 1 AndAlso ParameterKind = 1 AndAlso SourceBits <= NativeBits AndAlso SourceBits <= ParameterBits Then Return -1
    If SourceKind = -1 AndAlso SourceBits <= NativeBits AndAlso SourceBits <= ParameterBits Then Return -1
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(IndexFact.RowIndex, Magnitude, NegativeValue) = 0 Then Return 0
    If NegativeValue AndAlso ParameterKind = -1 Then Return 0
    Dim As LongInt RetainedBits = NativeBits
    If ParameterBits < RetainedBits Then RetainedBits = ParameterBits
    ' Native signed domains limit this shift to 31 or 63 bits.
    Dim As ULongInt LimitValue = CULngInt(1) Shl RetainedBits
    If NegativeValue = 0 Then LimitValue -= 1
    Return IIf(Magnitude <= LimitValue, -1, 0)
End Function

Private Function ContainerSubscriptPersistentReceiver(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId = 0 Then Return -1
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    With ContractNodes(NodeId)
        If .SymbolId > 0 Then
            If .SymbolId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
            If (ContractSymbols(.SymbolId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT)) <> 0 Then Return 0
        End If
        If .LeftId > 0 Then
            If ContainerSubscriptPersistentReceiver(.LeftId, WorkLeft, Depth + 1) = 0 Then Return 0
        End If
        If .RightId > 0 Then
            If ContainerSubscriptPersistentReceiver(.RightId, WorkLeft, Depth + 1) = 0 Then Return 0
        End If
    End With
    Return -1
End Function

Private Function ContainerSubscriptClassify(ByRef Fact As SemanticExpressionFact, ByRef PointerFact As SemanticExpressionFact, _
    ByRef IndexFact As SemanticExpressionFact, ByRef Binding As ContainerSubscriptInput, ByRef Calls As SemanticCallIndex, _
    CallForRow() As LongInt, ByRef Values As RepeatedValueContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Binding.Values(1) <> PointerFact.Identity OrElse Binding.Values(2) <> IndexFact.Identity Then
        FailureText = "container replacement belongs to another pointer subscript": Return 0
    End If
    If Binding.StatusText <> "selected" OrElse Binding.Values(13) = 0 OrElse Binding.Values(14) = 0 OrElse _
       Binding.Values(11) <> Fact.Dtype OrElse Binding.Values(12) <> Fact.SubtypeId Then Return 0
    Dim As String QualifiedName
    If DeniedTypeQualifiedName(Binding.Values(3), QualifiedName, WorkLeft) = 0 Then Return 0
    If InStr(";" + Options.DataSubscriptEquivalentTypes + ";", ";" + QualifiedName + ";") = 0 Then Return 0
    Dim As String GetterText = LTrim(Str(Binding.Values(4)))
    If UCase(Schema27Value(Schema27Find("T", GetterText), 2)) <> "DATA" Then Return 0
    If ContainerSubscriptIndexDomain(Binding, PointerFact, IndexFact) = 0 Then Return 0
    Dim As String IndexKey = RepeatedSourceKey(IndexFact.RowIndex, Values, WorkLeft)
    If Len(IndexKey) = 0 Then Return 0
    Dim As LongInt CallSlot = CallForRow(PointerFact.RowIndex), ArgumentSlot
    If CallSlot <= 0 Then Return 0
    ' This compiler observation requires zero explicit arguments and a pointer
    ' result, including BYREF pointer results. The sole native ARG is therefore
    ' THIS; no stack-result argument exists. Validate that complete shape rather
    ' than assuming a position in a multi-argument calling convention. Virtual
    ' lowering may give its ABI pointer signature different formal identities.
    ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
    If ArgumentSlot <= 0 Then FailureText = "container getter instance argument is unavailable": Return 0
    If Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 4) <> 22 OrElse _
       Calls.Nodes(ArgumentSlot).RightSlot <> 0 OrElse Calls.Nodes(ArgumentSlot).LeftSlot = 0 Then
        FailureText = "container getter instance argument is inconsistent": Return 0
    End If
    Dim As LongInt ReceiverSlot = Calls.Nodes(ArgumentSlot).LeftSlot
    Dim As LongInt ReceiverId = Schema27Number(Calls.Nodes(ReceiverSlot).RowIndex, 1)
    Dim As String ReceiverKey = ArrayGuardReceiverKey(ReceiverId, WorkLeft)
    If Len(ReceiverKey) = 0 OrElse ContainerSubscriptPersistentReceiver(ReceiverId, WorkLeft) = 0 Then Return 0
    Return -1
End Function

Sub RunSimplifyContainerSubscriptChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Len(Options.DataSubscriptEquivalentTypes) = 0 OrElse _
       RuleIsEnabled("FBL-ARR-019", "arrays") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: container subscript needs complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 7) = {"subscript-replacement-inputs", "typed-source-expressions", "parsed-expression-origins", _
        "parsed-pointer-indexes", "pointer-index-lvalues", "pointer-access-origins", "selected-call-argument-inputs", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: container subscript needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SIMPLIFY_CONTAINER_SUBSCRIPT_WORK, ByteCount
    Dim As String FailureText
    Dim As SemanticExpressionPolicyIndex Context
    Dim As RepeatedValueContext Values
    Dim As SemanticCallIndex Calls
    If SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 OrElse _
       SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RepeatedValueIndex Values, WorkLeft
    Dim As LongInt CallForRow()
    ReDim CallForRow(0 To Schema27RowCount)
    ' The generic direct-call cache deliberately excludes virtual calls and
    ' BYREF result wrappers. Replacement facts already identify the selected
    ' language getter. Use its explicit source-expression links to locate the
    ' native argument chain without mistaking a pointer signature for a method.
    Dim As LongInt SourceRow = Schema27First("H")
    Do While SourceRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(SourceRow, 1) = "node" AndAlso Schema27Value(SourceRow, 3) = "expression" AndAlso _
           Schema27Value(SourceRow, 5) = "source-expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(SourceRow, 4))
            Dim As LongInt NativeRow = Schema27Find("N", Schema27Value(SourceRow, 2))
            Dim As LongInt Slot = Calls.RowToNode(NativeRow)
            For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
                WorkLeft -= 1
                If WorkLeft < 0 OrElse Slot = 0 Then Exit For
                Dim As LongInt ClassId = Schema27Number(Calls.Nodes(Slot).RowIndex, 4)
                If ClassId = 9 Then Exit For
                If ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                    Slot = 0: Exit For
                End If
                Slot = Calls.Nodes(Slot).LeftSlot
                If Depth = SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1
            Next Depth
            If ExpressionRow > 0 AndAlso Slot > 0 Then
                If CallForRow(ExpressionRow) = 0 OrElse CallForRow(ExpressionRow) = Slot Then
                    CallForRow(ExpressionRow) = Slot
                Else
                    CallForRow(ExpressionRow) = -1
                End If
            End If
        End If
        SourceRow = Schema27Rows(SourceRow).NextTag
    Loop
    Dim As LongInt PropertyRow = Schema27First("K")
    Dim As LongInt ModuleCount = Schema27Count("M")
    If ModuleCount > 4096 Then
        RecordAnalysisFailure "fb-linter: container subscript module budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt DeclaredCounts(), ActualCounts()
    Dim As UByte CountSeen(), PropertySeen()
    ReDim DeclaredCounts(0 To ModuleCount): ReDim ActualCounts(0 To ModuleCount)
    ReDim CountSeen(0 To ModuleCount): ReDim PropertySeen(0 To Schema27RowCount)
    Dim As String CountPrefix = "subscript-replacement-count:"
    Do While PropertyRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(PropertyRow, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(PropertyRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
            FailureText = "container replacement module is invalid": Exit Do
        End If
        If PropertyName = "subscript-replacement-input" Then
            Dim As ContainerSubscriptInput Binding
            If ContainerSubscriptRead(PropertyRow, Binding, FailureText) = 0 Then Exit Do
            ActualCounts(ModuleOrdinal) += 1
        ElseIf Left(PropertyName, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt RecordedModule
            If Schema27Value(PropertyRow, 1) <> "symbol" OrElse CountSeen(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Mid(PropertyName, Len(CountPrefix) + 1), RecordedModule) = 0 OrElse RecordedModule <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(PropertyRow, 4), DeclaredCounts(ModuleOrdinal)) = 0 OrElse _
               DeclaredCounts(ModuleOrdinal) < 0 OrElse DeclaredCounts(ModuleOrdinal) > 1000000 Then
                FailureText = "container replacement count is invalid": Exit Do
            End If
            CountSeen(ModuleOrdinal) = 1
        End If
        PropertyRow = Schema27Rows(PropertyRow).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If CountSeen(ModuleOrdinal) = 0 OrElse DeclaredCounts(ModuleOrdinal) <> ActualCounts(ModuleOrdinal) Then
            FailureText = "container replacement observation count is incomplete": Exit For
        End If
    Next ModuleOrdinal
    Dim As FormalSpanFinding Sites(0 To SIMPLIFY_CONTAINER_SUBSCRIPT_SITES - 1)
    Dim As String Messages(0 To SIMPLIFY_CONTAINER_SUBSCRIPT_SITES - 1)
    Dim As LongInt SiteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
        FailureText = "container subscript physical sources are incomplete: " + FailureText
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "pointer-index-input" Then
            Dim As SemanticExpressionFact Fact, PointerFact, OffsetFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), PointerFact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 6), OffsetFact) = 0 Then
                FailureText = "container subscript pointer inputs are unavailable": Exit Do
            End If
            PropertyRow = Schema27Find("K", "expression", LTrim(Str(OffsetFact.Identity)), "subscript-replacement-input")
            If PropertyRow > 0 Then
                PropertySeen(PropertyRow) = 1
                Dim As ContainerSubscriptInput Binding
                If ContainerSubscriptRead(PropertyRow, Binding, FailureText) = 0 Then Exit Do
                Dim As Integer Pattern = ContainerSubscriptClassify(Fact, PointerFact, OffsetFact, Binding, Calls, CallForRow(), Values, WorkLeft, FailureText)
                Dim As Integer ConstantDeclaration, HasUse
                If Pattern AndAlso SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                    If ConstantDeclaration = 0 AndAlso HasUse Then
                        If SiteCount >= SIMPLIFY_CONTAINER_SUBSCRIPT_SITES Then FailureText = "container subscript site budget exceeded": Exit Do
                        Dim As SemanticExpressionOrigin Origin
                        Dim As String AnchorText
                        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
                           UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                            If Len(FailureText) = 0 Then FailureText = "container subscript physical origin is unavailable"
                            Exit Do
                        End If
                        Messages(SiteCount) = "This configured Data/subscript equivalence contract has an accessible compiler-selected ByRef indexer with the same element and index conversions; review direct container indexing. Preserve evaluation, lifetime, allocation and checks. No automatic rewrite."
                        SiteCount += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    PropertyRow = Schema27First("K")
    Do While PropertyRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(PropertyRow, 3) = "subscript-replacement-input" AndAlso PropertySeen(PropertyRow) = 0 Then
            FailureText = "container replacement has no pointer-index relationship": Exit Do
        End If
        PropertyRow = Schema27Rows(PropertyRow).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "container subscript traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-019", Messages(Position)) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: container subscript publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-019", Messages(Position), "arrays", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_simplify_container_subscript.bi
