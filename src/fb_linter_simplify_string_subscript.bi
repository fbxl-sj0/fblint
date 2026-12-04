' Project: fb-linter String readability
' File: fb_linter_simplify_string_subscript.bi
' Purpose: Review scalar element access through an immediate builtin StrPtr.
' Responsibilities: Original pointer provenance, element domains and atomic sites.
' This file intentionally does NOT replace substring accesses or rewrite source.
#Ifndef FB_LINTER_SIMPLIFY_STRING_SUBSCRIPT_BI
#Define FB_LINTER_SIMPLIFY_STRING_SUBSCRIPT_BI

Const SIMPLIFY_STRING_SUBSCRIPT_WORK As LongInt = 16000000
Const SIMPLIFY_STRING_SUBSCRIPT_SITES As LongInt = 4096

' StrPtr returns a ZString/WString pointer, not an array of numeric codes.
' Thus PRINT StrPtr(s)[i] can print a suffix, whereas PRINT s[i] prints a code.
' Only an actual scalar-consuming native context, or a numeric element-pointer
' conversion, establishes that removing the buffer access keeps that contract.
Private Function SimplifyStringSubscriptNumeric(ByVal Dtype As LongInt, ByVal SubtypeId As LongInt, _
    ByVal ModuleOrdinal As LongInt, ByRef NumericType As ConversionNumericType) As Integer
    Return NumericSemanticType(Dtype, SubtypeId, NumericType, ModuleOrdinal, -1)
End Function

Private Function SimplifyStringSubscriptAddress(ByRef PointerFact As SemanticExpressionFact, _
    ByRef StorageFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = PointerFact
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        Dim As LongInt KindRow = Schema27Find("K", "expression", IdentityText, "pointer-address-kind")
        If KindRow Then
            If Schema27Value(KindRow, 4) <> "strptr" Then Return 0
            Dim As LongInt InputRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
            Dim As LongInt TemporaryRow = Schema27Find("K", "expression", IdentityText, "pointer-address-temporary")
            Dim As LongInt DtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-dtype")
            Dim As LongInt SubtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-subtype")
            If InputRow = 0 OrElse TemporaryRow = 0 OrElse DtypeRow = 0 OrElse SubtypeRow = 0 OrElse _
               SemanticExpressionRead(Schema27Number(InputRow, 4), StorageFact) = 0 Then
                FailureText = "string subscript address inputs are unavailable": Return 0
            End If
            If StorageFact.StatementRow <> Current.StatementRow OrElse StorageFact.ModuleOrdinal <> Current.ModuleOrdinal OrElse _
               StorageFact.Dtype <> Schema27Number(DtypeRow, 4) OrElse StorageFact.SubtypeId <> Schema27Number(SubtypeRow, 4) Then
                FailureText = "string subscript address input types disagree": Return 0
            End If
            If Schema27Value(TemporaryRow, 4) = "1" Then Return 0
            If Schema27Value(TemporaryRow, 4) <> "0" Then FailureText = "string subscript temporary flag is invalid": Return 0
            Return (StorageFact.PointerDepth = 0 AndAlso StorageFact.SubtypeId = 0 AndAlso _
                Schema20Choice(StorageFact.Primitive, "|string|fixed-string|zstring|wstring|"))
        End If
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) Then
            If Operation.Family = "group" Then
                Current = Operation.OriginalLeft
            ElseIf Operation.Family = "cast" AndAlso Current.PointerDepth = 1 AndAlso Current.SubtypeId = 0 AndAlso _
                   Operation.OriginalLeft.PointerDepth = 1 AndAlso Operation.OriginalLeft.SubtypeId = 0 AndAlso _
                   Schema27Value(Current.RowIndex, 11) = "builtin" Then
                Current = Operation.OriginalLeft
            Else
                Return 0
            End If
        Else
            Dim As SemanticExpressionFact Previous
            If SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
            If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 Then Return 0
            Current = Previous
        End If
    Next Depth
    FailureText = "string subscript address provenance budget exceeded": Return 0
End Function

Private Function SimplifyStringSubscriptScalarUse(ByRef Fact As SemanticExpressionFact, ByVal Head As LongInt, _
    NextUses() As LongInt, ByVal ElementBytes As LongInt, ByVal ElementSigned As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Observed
    Do While Head > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(Head, 2)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        Dim As SemanticContractNode Parent = ContractNodes(ParentId)
        Dim As ConversionNumericType NumericType
        Dim As Integer ScalarUse
        If Parent.ClassId = 5 AndAlso Parent.LeftId = NodeId Then
            ScalarUse = SimplifyStringSubscriptNumeric(Parent.DataTypeId, Parent.SubTypeId, Fact.ModuleOrdinal, NumericType)
        ElseIf (Parent.ClassId = 3 OrElse Parent.ClassId = 4) AndAlso _
               Schema20Choice(Parent.OperatorText, "|add|subtract|multiply|divide|integer-divide|modulo|power|shift-left|shift-right|and|or|xor|equal|not-equal|less-than|less-equal|greater-than|greater-equal|negate|not|") Then
            ScalarUse = SimplifyStringSubscriptNumeric(Parent.DataTypeId, Parent.SubTypeId, Fact.ModuleOrdinal, NumericType)
        ElseIf Parent.ClassId = 2 AndAlso Parent.LeftId = NodeId AndAlso Parent.RightId > 0 AndAlso Parent.RightId <= UBound(ContractNodes) Then
            If SimplifyStringSubscriptNumeric(ContractNodes(Parent.RightId).DataTypeId, ContractNodes(Parent.RightId).SubTypeId, _
               Fact.ModuleOrdinal, NumericType) Then
                ScalarUse = (NumericType.IsFloating = 0 AndAlso NumericType.BitWidth \ 8 = ElementBytes AndAlso _
                    NumericType.IsSigned = ElementSigned)
            End If
        End If
        If ScalarUse = 0 Then Return 0
        Observed = -1
        Head = NextUses(Head)
    Loop
    Return Observed
End Function

Sub RunSimplifyStringSubscriptChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-037", "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: string subscript needs complete compiler-owned inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 6) = {"typed-source-expressions", "parsed-expression-origins", "parsed-pointer-addresses", _
        "parsed-pointer-indexes", "pointer-index-lvalues", "pointer-access-origins", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: string subscript needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SIMPLIFY_STRING_SUBSCRIPT_WORK, ByteCount, MaxExpressionId
    Dim As String FailureText
    Dim As SemanticExpressionPolicyIndex Context
    If SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        MaxExpressionId = IIf(MaxExpressionId > Schema27Number(RowIndex, 1), MaxExpressionId, Schema27Number(RowIndex, 1))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt Heads(), NextUses()
    ReDim Heads(0 To MaxExpressionId): ReDim NextUses(0 To Schema27RowCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt Identity = Schema27Number(RowIndex, 4)
            If Identity > 0 AndAlso Identity <= MaxExpressionId Then NextUses(RowIndex) = Heads(Identity): Heads(Identity) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Sites(0 To SIMPLIFY_STRING_SUBSCRIPT_SITES - 1)
    Dim As LongInt SiteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
        FailureText = "string subscript physical sources are incomplete: " + FailureText
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "pointer-index-input" Then
            Dim As SemanticExpressionFact Fact, PointerFact, StorageFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), PointerFact) = 0 Then
                FailureText = "string subscript typed pointer input is unavailable": Exit Do
            End If
            If SimplifyStringSubscriptAddress(PointerFact, StorageFact, WorkLeft, FailureText) Then
                Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), IIf(StorageFact.Primitive = "wstring", "7", "3"))
                Dim As LongInt ElementBytes = Schema27Number(TypeRow, 4)
                Dim As Integer ElementSigned = IIf(Schema27Number(TypeRow, 6), -1, 0)
                Dim As ConversionNumericType NumericType
                Dim As Integer Compatible
                If SimplifyStringSubscriptNumeric(Fact.Dtype, Fact.SubtypeId, Fact.ModuleOrdinal, NumericType) Then
                    Compatible = (NumericType.IsFloating = 0 AndAlso NumericType.BitWidth \ 8 = ElementBytes AndAlso _
                        NumericType.IsSigned = ElementSigned)
                ElseIf Fact.PointerDepth = 0 AndAlso Fact.SubtypeId = 0 AndAlso Fact.HasStorageBytes AndAlso _
                       Fact.StorageBytes = ElementBytes AndAlso _
                       (Fact.Primitive = "zstring" OrElse Fact.Primitive = "wstring") Then
                    Compatible = SimplifyStringSubscriptScalarUse(Fact, Heads(Fact.Identity), NextUses(), ElementBytes, ElementSigned, WorkLeft)
                End If
                Dim As Integer ConstantDeclaration, HasUse
                ' Direct indexing inherits the receiver qualification. An
                ' explicit pointer cast that changes it expresses a different
                ' access contract, even when its numeric widths happen to match.
                If (Fact.Dtype And Not 31) <> (StorageFact.Dtype And Not 31) Then Compatible = 0
                If Compatible AndAlso SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                    If ConstantDeclaration = 0 AndAlso HasUse Then
                        If SiteCount >= SIMPLIFY_STRING_SUBSCRIPT_SITES Then FailureText = "string subscript site budget exceeded": Exit Do
                        Dim As SemanticExpressionOrigin Origin
                        Dim As String AnchorText
                        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
                           UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                            If Len(FailureText) = 0 Then FailureText = "string subscript physical origin is unavailable"
                            Exit Do
                        End If
                        SiteCount += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "string subscript traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Builtin StrPtr buffer is immediately indexed as the same numeric character element; review direct string indexing. " + _
        "Keep the receiver and index evaluation, code-unit domain, bounds and storage lifetime unchanged. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-037", MessageText) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: string subscript publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-037", MessageText, "string", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_simplify_string_subscript.bi
