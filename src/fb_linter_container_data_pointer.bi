' Project: fb-linter container readability
' File: fb_linter_container_data_pointer.bi
' Purpose: Review zero-element addresses covered by an explicit API contract.
' Responsibilities: Typed address provenance, compiler-selected Data accessors,
' stable receiver/index evaluation and atomic source-verified publication.
' This file intentionally does NOT infer storage equivalence from method names.
#Ifndef FB_LINTER_CONTAINER_DATA_POINTER_BI
#Define FB_LINTER_CONTAINER_DATA_POINTER_BI

Const CONTAINER_DATA_POINTER_WORK As LongInt = 16000000
Const CONTAINER_DATA_POINTER_SITES As LongInt = 4096

Type ContainerDataPointerInput
    Values(0 To 12) As LongInt
    StatusText As String
End Type

' v1: receiver E, index E, receiver subtype/dtype, actual indexer, prospective
' getter, resolution/error, receiver compatibility, getter dtype/subtype/ByRef.
Private Function ContainerDataPointerRead(ByVal RowIndex As LongInt, ByRef Binding As ContainerDataPointerInput, _
    SourceReceivers() As LongInt, SourceIndexes() As LongInt, ByRef FailureText As String) As Integer
    Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "container data pointer payload is invalid": Return 0
    End If
    Dim As Integer StartPosition = 1
    For Position As Integer = 0 To 12
        Dim As Integer EndPosition = InStr(StartPosition, Payload, Chr(9))
        If Position = 12 Then
            If EndPosition Then FailureText = "container data pointer has extra fields": Return 0
            EndPosition = Len(Payload) + 1
        ElseIf EndPosition = 0 Then
            FailureText = "container data pointer is incomplete": Return 0
        End If
        Dim As String FieldText = Mid(Payload, StartPosition, EndPosition - StartPosition)
        If Position = 7 Then
            Binding.StatusText = FieldText
        ElseIf FblintParseSemanticInteger(FieldText, Binding.Values(Position)) = 0 OrElse Binding.Values(Position) < 0 Then
            FailureText = "container data pointer integer is invalid": Return 0
        End If
        StartPosition = EndPosition + 1
    Next Position
    If Binding.Values(0) <> 1 OrElse Binding.Values(1) = 0 OrElse Binding.Values(2) = 0 OrElse _
       Binding.Values(3) = 0 OrElse Binding.Values(5) = 0 OrElse Binding.Values(9) > 1 OrElse Binding.Values(12) > 1 OrElse _
       Schema20Choice(Binding.StatusText, "|selected|inaccessible|no-data|not-callable|lookup-ambiguous|no-match|ambiguous|") = 0 Then
        FailureText = "container data pointer contract is invalid": Return 0
    End If
    Dim As SemanticExpressionFact ReceiverFact, IndexFact, ElementFact
    If SemanticExpressionRead(Binding.Values(1), ReceiverFact) = 0 OrElse _
       SemanticExpressionRead(Binding.Values(2), IndexFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 2), ElementFact) = 0 OrElse _
       ReceiverFact.ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       IndexFact.ModuleOrdinal <> ReceiverFact.ModuleOrdinal OrElse ElementFact.ModuleOrdinal <> ReceiverFact.ModuleOrdinal OrElse _
       ReceiverFact.SubtypeId <> Binding.Values(3) OrElse ReceiverFact.Dtype <> Binding.Values(4) OrElse _
       ReceiverFact.PointerDepth <> 0 OrElse ReceiverFact.Primitive <> "type" OrElse ElementFact.SymbolId <> Binding.Values(5) OrElse _
       SourceReceivers(ElementFact.RowIndex) <> ReceiverFact.Identity OrElse SourceIndexes(ElementFact.RowIndex) <> IndexFact.Identity Then
        FailureText = "container data pointer source identities are invalid": Return 0
    End If
    Dim As String IndexerText = LTrim(Str(Binding.Values(5))), GetterText = LTrim(Str(Binding.Values(6)))
    Dim As LongInt FunctionRow = Schema27Find("F", IndexerText), TypeRow = Schema27Find("T", IndexerText)
    If Schema27Value(FunctionRow, 2) <> "operator" OrElse Schema27Value(FunctionRow, 10) <> "index" OrElse _
       Schema27Number(FunctionRow, 4) <> 1 OrElse Schema27Number(TypeRow, 6) <> ElementFact.Dtype OrElse _
       Schema27Number(TypeRow, 7) <> ElementFact.SubtypeId Then
        FailureText = "container data pointer indexer signature is invalid": Return 0
    End If
    If Binding.Values(6) = 0 Then
        If Binding.StatusText = "selected" OrElse Binding.StatusText = "inaccessible" OrElse _
           Binding.Values(9) OrElse Binding.Values(10) OrElse Binding.Values(11) OrElse Binding.Values(12) Then
            FailureText = "container data pointer failure carries a selected signature": Return 0
        End If
    Else
        FunctionRow = Schema27Find("F", GetterText): TypeRow = Schema27Find("T", GetterText)
        If (Binding.StatusText <> "selected" AndAlso Binding.StatusText <> "inaccessible") OrElse FunctionRow = 0 OrElse _
           Schema27Value(TypeRow, 3) <> "procedure" OrElse UCase(Schema27Value(TypeRow, 2)) <> "DATA" OrElse _
           Schema27Number(TypeRow, 6) <> Binding.Values(10) OrElse Schema27Number(TypeRow, 7) <> Binding.Values(11) OrElse _
           Schema27Number(FunctionRow, 6) <> Binding.Values(12) Then
            FailureText = "container data pointer getter signature is invalid": Return 0
        End If
    End If
    Return -1
End Function

' Follow only grouping and equal typed parser aliases. A field selection,
' conversion or arithmetic expression must retain its own meaning.
Private Function ContainerDataPointerOriginal(ByRef Fact As SemanticExpressionFact, ByRef PropertyText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(Fact, Current, WorkLeft) = 0 Then Return 0
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", LTrim(Str(Current.Identity)), PropertyText)
        If PropertyRow > 0 Then Return PropertyRow
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 OrElse SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
        If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 OrElse _
           Current.ClassId <> Previous.ClassId OrElse Current.SymbolId <> Previous.SymbolId Then Return 0
        Current = Previous
    Next Depth
    FailureText = "container data pointer provenance depth exceeded"
    Return 0
End Function

Private Function ContainerDataPointerClassify(ByRef Fact As SemanticExpressionFact, ByRef AddressFact As SemanticExpressionFact, _
    ByRef Binding As ContainerDataPointerInput, SourceNodes() As LongInt, ByRef Values As RepeatedValueContext, _
    ByRef WorkLeft As LongInt) As Integer
    If Binding.StatusText <> "selected" OrElse Binding.Values(9) = 0 OrElse _
       Binding.Values(10) <> Fact.Dtype OrElse Binding.Values(11) <> Fact.SubtypeId Then Return 0
    Dim As String QualifiedName
    If DeniedTypeQualifiedName(Binding.Values(3), QualifiedName, WorkLeft) = 0 Then Return 0
    If InStr(";" + Options.DataSubscriptEquivalentTypes + ";", ";" + QualifiedName + ";") = 0 Then Return 0
    Dim As String GetterText = LTrim(Str(Binding.Values(6))), IndexerText = LTrim(Str(Binding.Values(5)))
    ' Optional defaults may execute code. Only a genuinely zero-formal accessor
    ' and a ByRef indexed element participate in this equivalence contract.
    If Schema27Number(Schema27Find("F", GetterText), 4) <> 0 OrElse _
       Schema27Number(Schema27Find("F", IndexerText), 6) = 0 Then Return 0
    Dim As LongInt Parameter = Schema27Find("G", IndexerText, "0")
    Dim As LongInt ParameterType = Schema27Find("NT", "symbol", Schema27Value(Parameter, 2), "value")
    Dim As String Primitive = Schema27Value(ParameterType, 4)
    If Parameter = 0 OrElse Schema27Value(Parameter, 4) <> "byval" OrElse ParameterType = 0 OrElse _
       Schema27Number(ParameterType, 6) <> 0 OrElse ContainerSubscriptIntegerKind(Primitive) = 0 Then Return 0
    Dim As SemanticExpressionFact IndexFact, ReceiverFact
    If SemanticExpressionRead(Binding.Values(2), IndexFact) = 0 OrElse SemanticExpressionRead(Binding.Values(1), ReceiverFact) = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(IndexFact.RowIndex, Magnitude, NegativeValue) = 0 OrElse Magnitude <> 0 Then Return 0
    Dim As String IndexKey = RepeatedSourceKey(IndexFact.RowIndex, Values, WorkLeft)
    If Len(IndexKey) = 0 Then Return 0
    Dim As LongInt ReceiverNode = SourceNodes(ReceiverFact.RowIndex)
    If ReceiverNode <= 0 Then Return 0
    If ReceiverNode > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    ' ByRef argument lowering can move a receiver's source identity onto the
    ' THIS argument wrapper. Follow it only when its formal is this indexer's
    ' compiler-declared instance parameter, rather than an arbitrary argument.
    If ContractNodes(ReceiverNode).ClassId = 22 Then
        If ContractNodes(ReceiverNode).SymbolId <> Schema27Number(Schema27Find("G", IndexerText, "-1"), 2) Then Return 0
        ReceiverNode = ContractNodes(ReceiverNode).LeftId
        If ReceiverNode <= 0 Then Return 0
    End If
    Dim As String ReceiverKey = ArrayGuardReceiverKey(ReceiverNode, WorkLeft)
    If Len(ReceiverKey) = 0 OrElse ContainerSubscriptPersistentReceiver(ReceiverNode, WorkLeft) = 0 Then Return 0
    Dim As String AddressText = LTrim(Str(AddressFact.Identity))
    Return (Schema27Value(Schema27Find("K", "expression", AddressText, "pointer-address-temporary"), 4) = "0")
End Function

Sub RunContainerDataPointerChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Len(Options.DataSubscriptEquivalentTypes) = 0 OrElse _
       RuleIsEnabled("FBL-ARR-020", "arrays") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: container data pointer needs complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 5) = {"container-data-pointer-inputs", "typed-source-expressions", "parsed-expression-origins", _
        "parsed-pointer-addresses", "pointer-access-origins", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: container data pointer needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CONTAINER_DATA_POINTER_WORK, ByteCount, ModuleCount = Schema27Count("M")
    Dim As String FailureText
    If ModuleCount > 4096 Then RecordAnalysisFailure "fb-linter: container data pointer module budget exceeded for " + RootPath: Exit Sub
    Dim As SemanticExpressionPolicyIndex Context
    Dim As RepeatedValueContext Values
    If SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RepeatedValueIndex Values, WorkLeft
    Dim As LongInt DeclaredCounts(), ActualCounts(), SourceNodes(), SourceReceivers(), SourceIndexes()
    Dim As UByte CountSeen()
    ReDim DeclaredCounts(0 To ModuleCount): ReDim ActualCounts(0 To ModuleCount): ReDim CountSeen(0 To ModuleCount)
    ReDim SourceNodes(0 To Schema27RowCount)
    ReDim SourceReceivers(0 To Schema27RowCount): ReDim SourceIndexes(0 To Schema27RowCount)
    Dim As LongInt LinkRow = Schema27First("H")
    Do While LinkRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(LinkRow, 1) = "node" AndAlso Schema27Value(LinkRow, 3) = "expression" AndAlso _
           Schema27Value(LinkRow, 5) = "source-expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(LinkRow, 4)), NodeId = Schema27Number(LinkRow, 2)
            If ExpressionRow > 0 Then
                Dim As LongInt PreviousNode = SourceNodes(ExpressionRow)
                ' Argument lowering can retain both a leaf and its THIS wrapper
                ' under one source identity. Prefer the wrapper; classification
                ' verifies its formal before inspecting the actual address.
                Dim As Integer NewArgument = (ContractNodes(NodeId).ClassId = 22)
                Dim As Integer PreviousArgument
                If PreviousNode > 0 Then PreviousArgument = (ContractNodes(PreviousNode).ClassId = 22)
                If PreviousNode = 0 OrElse PreviousNode = NodeId OrElse (NewArgument AndAlso PreviousArgument = 0) Then
                    SourceNodes(ExpressionRow) = NodeId
                ElseIf PreviousArgument = 0 OrElse NewArgument Then
                    SourceNodes(ExpressionRow) = -1
                End If
            End If
        End If
        Dim As String RoleText = Schema27Value(LinkRow, 5)
        If RoleText = "container-subscript-receiver" OrElse RoleText = "container-subscript-index" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(LinkRow, 2))
            Dim As LongInt SourceRow = Schema27Find("E", Schema27Value(LinkRow, 4))
            If Schema27Value(LinkRow, 1) <> "expression" OrElse Schema27Value(LinkRow, 3) <> "expression" OrElse _
               ResultRow = 0 OrElse SourceRow = 0 OrElse Schema27Number(LinkRow, 6) <> 0 OrElse _
               Schema27Rows(ResultRow).ModuleOrdinal <> Schema27Rows(LinkRow).ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> Schema27Rows(LinkRow).ModuleOrdinal OrElse _
               Schema27Number(SourceRow, 1) >= Schema27Number(ResultRow, 1) OrElse _
               Schema27Find("K", "expression", Schema27Value(LinkRow, 2), "container-data-pointer-input") = 0 Then
                FailureText = "container data pointer source relationship is invalid": Exit Do
            End If
            If RoleText = "container-subscript-receiver" Then
                If SourceReceivers(ResultRow) Then FailureText = "container data pointer receiver relationship is duplicated": Exit Do
                SourceReceivers(ResultRow) = Schema27Number(SourceRow, 1)
            Else
                If SourceIndexes(ResultRow) Then FailureText = "container data pointer index relationship is duplicated": Exit Do
                SourceIndexes(ResultRow) = Schema27Number(SourceRow, 1)
            End If
        End If
        LinkRow = Schema27Rows(LinkRow).NextTag
    Loop
    Dim As String CountPrefix = "container-data-pointer-count:"
    Dim As LongInt PropertyRow = Schema27First("K")
    Do While PropertyRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(PropertyRow, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(PropertyRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then FailureText = "container data pointer module is invalid": Exit Do
        If PropertyName = "container-data-pointer-input" Then
            Dim As ContainerDataPointerInput Binding
            If ContainerDataPointerRead(PropertyRow, Binding, SourceReceivers(), SourceIndexes(), FailureText) = 0 Then Exit Do
            ActualCounts(ModuleOrdinal) += 1
        ElseIf Left(PropertyName, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt RecordedModule
            If Schema27Value(PropertyRow, 1) <> "symbol" OrElse CountSeen(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Mid(PropertyName, Len(CountPrefix) + 1), RecordedModule) = 0 OrElse RecordedModule <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(PropertyRow, 4), DeclaredCounts(ModuleOrdinal)) = 0 OrElse _
               DeclaredCounts(ModuleOrdinal) < 0 OrElse DeclaredCounts(ModuleOrdinal) > 1000000 Then
                FailureText = "container data pointer count is invalid": Exit Do
            End If
            CountSeen(ModuleOrdinal) = 1
        End If
        PropertyRow = Schema27Rows(PropertyRow).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If CountSeen(ModuleOrdinal) = 0 OrElse DeclaredCounts(ModuleOrdinal) <> ActualCounts(ModuleOrdinal) Then
            FailureText = "container data pointer observation count is incomplete": Exit For
        End If
    Next ModuleOrdinal
    Dim As FormalSpanFinding Sites(0 To CONTAINER_DATA_POINTER_SITES - 1)
    Dim As LongInt SiteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
        FailureText = "container data pointer physical sources are incomplete: " + FailureText
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) Then
            If Fact.PointerDepth > 0 Then
                PropertyRow = ContainerDataPointerOriginal(Fact, "pointer-address-kind", WorkLeft, FailureText)
                Dim As String KindText = Schema27Value(PropertyRow, 4)
                If KindText = "address-of" OrElse KindText = "varptr" Then
                    Dim As SemanticExpressionFact AddressFact, OperandFact
                    If SemanticExpressionRead(Schema27Number(PropertyRow, 2), AddressFact) = 0 OrElse _
                       SemanticExpressionRead(Schema27Number(Schema27Find("K", "expression", LTrim(Str(AddressFact.Identity)), _
                           "pointer-address-operand"), 4), OperandFact) = 0 Then
                        FailureText = "container data pointer address input is unavailable": Exit Do
                    End If
                    PropertyRow = ContainerDataPointerOriginal(OperandFact, "container-data-pointer-input", WorkLeft, FailureText)
                    If PropertyRow > 0 Then
                        Dim As ContainerDataPointerInput Binding
                        If ContainerDataPointerRead(PropertyRow, Binding, SourceReceivers(), SourceIndexes(), FailureText) = 0 Then Exit Do
                        Dim As Integer ConstantDeclaration, HasUse
                        If ContainerDataPointerClassify(Fact, AddressFact, Binding, SourceNodes(), Values, WorkLeft) AndAlso _
                           SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                            Dim As SemanticExpressionOrigin Origin
                            If ConstantDeclaration = 0 AndAlso HasUse AndAlso SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) Then
                                If SiteCount >= CONTAINER_DATA_POINTER_SITES Then FailureText = "container data pointer site budget exceeded": Exit Do
                                Dim As FormalSpanFinding Site
                                Dim As String AnchorText
                                If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                                Dim As Integer DuplicateSite
                                For Position As LongInt = 0 To SiteCount - 1
                                    WorkLeft -= 1
                                    If Sites(Position).Path = Site.Path AndAlso Sites(Position).LineNumber = Site.LineNumber AndAlso _
                                       Sites(Position).ColumnNumber = Site.ColumnNumber Then DuplicateSite = -1: Exit For
                                Next Position
                                If DuplicateSite = 0 Then Sites(SiteCount) = Site: SiteCount += 1
                            End If
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "container data pointer traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This configured Data/subscript equivalence contract has an accessible compiler-selected Data accessor with the same pointer type as the zero-element address; review Data(). Preserve evaluation, lifetime, allocation and checks. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-020", MessageText) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: container data pointer publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-020", MessageText, "arrays", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_container_data_pointer.bi
