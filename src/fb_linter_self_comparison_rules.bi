' Project: fb-linter
' File: fb_linter_self_comparison_rules.bi
' Purpose: Review built-in comparisons that repeat the same selected value.
' Responsibilities: Stable original storage, exact constants and pure runtime inputs.
' This file intentionally does NOT assume floating self comparisons are constant.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SELF_COMPARISON_RULES_BI
#Define FB_LINTER_SELF_COMPARISON_RULES_BI

Type RepeatedOperationSite
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    ExpressionRow As LongInt
End Type

Declare Sub ExtendSelfComparisonProofs(Pending() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String)
Declare Sub CollectRepeatedOperationSites(Pending() As UByte, Sites() As RepeatedOperationSite, _
    ByRef SiteCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)

' -------------------------------------------------------------------------
' Selected pure runtime calls retain every actual argument and conversion
' -------------------------------------------------------------------------

Private Function SelfComparisonNativeKey(ByVal NodeId As LongInt, ManagedStrings() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        Dim As String Prefix = LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId)) + ":"
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return ""
            If (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return ""
            If BooleanPredicateStableSymbol(SymbolId) = 0 Then
                If ManagedStrings(SymbolId) = 0 OrElse ContractSymbols(SymbolId).DataTypeId <> 17 OrElse _
                   .DataTypeId <> 49 OrElse .ByteOffset <> 0 Then Return ""
            End If
            ' Explicit pointer storage does not establish stable pointee bytes.
            ' The descriptor pointer for source BYVAL STRING has an exact G link.
            If (.DataTypeId And &H1E0) AndAlso ManagedStrings(SymbolId) = 0 Then Return ""
            Return Prefix + "variable:" + LTrim(Str(ContractSymbols(SymbolId).CanonicalId)) + ":" + LTrim(Str(.ByteOffset))
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            If Len(.ConstantKey) Then Return Prefix + .ConstantKey
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 6 ' Built-in conversion or address of owned storage.
            Dim As String Child = SelfComparisonNativeKey(.LeftId, ManagedStrings(), WorkLeft, Depth + 1)
            If Len(Child) Then Return Prefix + LTrim(Str(.ClassId)) + ":" + SelfAssignmentPart(Child)
        End Select
    End With
    Return ""
End Function

Private Function SelfComparisonRuntimeKey(ByVal ExpressionRow As LongInt, Calls() As LongInt, _
    ManagedStrings() As UByte, OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As String
    ExpressionRow = NumericUngroup(ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft), WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As LongInt CallId = Calls(ExpressionRow)
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return ""
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return ""
    If ContractNodes(CallId).CallKind <> "runtime" OrElse ContractSymbols(ProcedureId).OriginText <> "runtime" Then Return ""
    Dim As String AliasText = ContractSymbols(ProcedureId).AliasText
    Select Case AliasText
    Case "fb_StrLen", "fb_WstrLen", "fb_UStrLen"
        If Schema27Value(Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "size-query-kind"), 4) <> "len" Then Return ""
    Case "fb_IntToStr", "fb_UIntToStr", "fb_LongintToStr", "fb_ULongintToStr", "fb_FloatToStr", "fb_DoubleToStr", "fb_BoolToStr", _
         "fb_IntToStrQB", "fb_UIntToStrQB", "fb_LongintToStrQB", "fb_ULongintToStrQB", "fb_FloatToStrQB", "fb_DoubleToStrQB"
        ' These compiler-selected STR helpers format their supplied scalar.
        ' User procedures and overloaded conversions have no runtime identity.
    Case Else: Return ""
    End Select
    Dim As LongInt ParameterCount = Schema27Number(Schema27Find("F", LTrim(Str(ProcedureId))), 4)
    If ParameterCount < 1 OrElse ParameterCount > 4 Then Return ""
    Dim As String Result = "runtime:" + LTrim(Str(ProcedureId))
    For Ordinal As LongInt = 0 To ParameterCount - 1
        Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
        If ParameterIndex < 0 Then Return ""
        Dim As LongInt ArgumentId = ContractCallArgument(CallId, ContractParameters(ParameterIndex).SymbolId, WorkLeft)
        If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return ""
        ' ContractCallArgument already returns the ARG's value child.
        Dim As String ArgumentKey = SelfComparisonNativeKey(ArgumentId, ManagedStrings(), WorkLeft)
        If Len(ArgumentKey) = 0 Then Return ""
        Result += SelfAssignmentPart(ArgumentKey)
    Next Ordinal
    Return Result
End Function

Private Function SelfComparisonLiteral(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = NumericUngroup(ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow AndAlso Schema20Choice(Schema27Value(OperandRow, 2), "|leaf|literal|") = 0 Then Return 0
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return -1
    Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(ExpressionRow, 13))
    Return (Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        (Schema27Number(SymbolRow, 7) And COMPARISON_PAIR_LITERAL_ATTRIB))
End Function

' Folding preserves values but can erase the distinction between two named
' constants. Keep their parser-owned identities alongside the storage key.
' Unnamed literals still compare by their selected value. Groups are transparent;
' operations, indexes and actual runtime arguments retain their own positions.
Private Function SelfComparisonNamedConstants(ByVal ExpressionRow As LongInt, Calls() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As String Identity = Schema27Value(ExpressionRow, 1)
    If Schema27Value(Schema27Find("K", "expression", Identity, "constant-atom-kind"), 4) = "named-constant" Then
        Dim As String SymbolText = Schema27Value(Schema27Find("K", "expression", Identity, "constant-symbol"), 4)
        If Schema27Find("S", SymbolText) = 0 Then
            FailureText = "self comparison constant identity is unavailable": Return ""
        End If
        Return "constant:" + SymbolText
    End If
    Dim As String Result, LeftPart, RightPart
    Dim As LongInt OperandRow = Schema27Find("EX", Identity)
    Select Case Schema27Value(OperandRow, 2)
    Case "group"
        Return SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(OperandRow, 4)), Calls(), _
            OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
    Case "binary", "unary", "cast"
        LeftPart = SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(OperandRow, 4)), Calls(), _
            OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
        If Schema27Value(OperandRow, 2) = "binary" Then
            RightPart = SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(OperandRow, 5)), Calls(), _
                OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
        End If
        If Len(LeftPart) OrElse Len(RightPart) Then
            Result = Schema27Value(OperandRow, 2) + ":" + Schema27Value(OperandRow, 3) + ":" + _
                Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14) + ":" + _
                SelfAssignmentPart(LeftPart) + SelfAssignmentPart(RightPart)
        End If
    Case Else
        Dim As LongInt FormatRow = Schema27Find("K", "expression", Identity, "string-intrinsic-kind")
        If Schema20Choice(Schema27Value(FormatRow, 4), "|str|str-qb|wstr|") Then
            Dim As LongInt InputRow = Schema27Find("K", "expression", Identity, "string-intrinsic-argument-1")
            LeftPart = SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(InputRow, 4)), Calls(), _
                OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
            If Len(LeftPart) Then Return Schema27Value(FormatRow, 4) + ":" + SelfAssignmentPart(LeftPart)
            Return ""
        End If
        Dim As LongInt QueryRow = Schema27Find("K", "expression", Identity, "size-query-operand")
        If QueryRow > 0 Then
            Return SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(QueryRow, 4)), Calls(), _
                OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
        End If
        Dim As LongInt RankRow = Schema27Find("K", "expression", Identity, "array-subscript-rank")
        If RankRow > 0 Then
            Dim As LongInt RankCount = Schema27Number(RankRow, 4)
            If RankCount < 0 OrElse RankCount > WorkLeft Then WorkLeft = -1: Return ""
            Dim As Integer HasNamedConstant
            For Ordinal As LongInt = 0 To RankCount - 1
                Dim As LongInt IndexRow = Schema27Find("K", "expression", Identity, "array-subscript-index:" + LTrim(Str(Ordinal)))
                LeftPart = SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(IndexRow, 4)), Calls(), _
                    OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
                If Len(LeftPart) Then HasNamedConstant = -1
                Result += SelfAssignmentPart(LeftPart)
            Next Ordinal
            If HasNamedConstant = 0 Then Result = ""
        ElseIf Calls(ExpressionRow) > 0 Then
            Dim As LongInt ArgumentId = ContractNodes(Calls(ExpressionRow)).RightId
            Dim As Integer HasNamedConstant
            Do While ArgumentId > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                If ArgumentId > UBound(ContractNodes) OrElse ContractNodes(ArgumentId).ClassId <> 22 Then
                    FailureText = "self comparison original argument chain is unavailable": Return ""
                End If
                Dim As LongInt InputRow = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression")
                LeftPart = ""
                If InputRow > 0 Then
                    LeftPart = SelfComparisonNamedConstants(Schema27Find("E", Schema27Value(InputRow, 4)), Calls(), _
                        OriginHeads(), NextOrigins(), WorkLeft, FailureText, Depth + 1)
                End If
                If Len(LeftPart) Then HasNamedConstant = -1
                Result += SelfAssignmentPart(LeftPart)
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
            If HasNamedConstant = 0 Then Result = ""
        End If
    End Select
    WorkLeft -= Len(Result)
    Return Result
End Function

' -------------------------------------------------------------------------
' Original comparison forests and atomic publication
' -------------------------------------------------------------------------

Sub RunSelfComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-NUM-021", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: self comparisons require a complete current model for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-comparison-storage-trees"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-string-format-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original self comparison storage or format inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT, MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), ManagedStrings(0 To UBound(ContractSymbols)), Pending(0 To Schema27RowCount)
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As LongInt Calls(0 To Schema27RowCount), RowIndex = Schema27First("G")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt VariableId = Schema27Number(RowIndex, 7)
        If VariableId > 0 AndAlso VariableId <= UBound(ManagedStrings) AndAlso _
           Schema27Value(RowIndex, 4) = "byval" AndAlso ContractSymbols(VariableId).DataTypeId = 17 Then ManagedStrings(VariableId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso ExpressionRow > 0 Then
                If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                   ContractNodes(NodeId).SymbolId = Schema27Number(ExpressionRow, 13) Then
                    If Calls(ExpressionRow) = 0 Then
                        Calls(ExpressionRow) = NodeId
                    ElseIf Calls(ExpressionRow) <> NodeId Then
                        Calls(ExpressionRow) = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount
    If IndexComparisonStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots()) = 0 Then
        RecordAnalysisFailure "fb-linter: self comparison storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    For Slot As LongInt = 1 To StoreCount
        Dim As LongInt ExpressionRow = Stores(Slot).ExpressionRow
        If Unevaluated(Schema27Number(ExpressionRow, 1)) OrElse BooleanPredicateComparison(ExpressionRow) = 0 Then Continue For
        Dim As Integer Floating
        Dim As String Domain = ComparisonPairDomain(ExpressionRow, Floating)
        If Len(Domain) = 0 Then Continue For
        Dim As String LeftKey, RightKey
        If ComparisonPairKeys(Stores(Slot).InputStorage, NodeRows(), LeftKey, RightKey, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        If Len(LeftKey) = 0 Then LeftKey = BooleanRangeManagedStringKey(Stores(Slot).InputStorage, NodeRows(), Stores(Slot).InputStorage.LeftRoot, ManagedStrings())
        If Len(RightKey) = 0 Then RightKey = BooleanRangeManagedStringKey(Stores(Slot).InputStorage, NodeRows(), Stores(Slot).InputStorage.RightRoot, ManagedStrings())
        If Len(LeftKey) = 0 Then LeftKey = SelfComparisonRuntimeKey(LeftRow, Calls(), ManagedStrings(), OriginHeads(), NextOrigins(), WorkLeft)
        If Len(RightKey) = 0 Then RightKey = SelfComparisonRuntimeKey(RightRow, Calls(), ManagedStrings(), OriginHeads(), NextOrigins(), WorkLeft)
        If SelfComparisonLiteral(LeftRow, OriginHeads(), NextOrigins(), WorkLeft) AndAlso _
           SelfComparisonLiteral(RightRow, OriginHeads(), NextOrigins(), WorkLeft) Then
            Dim As BooleanRangeRelation Relation
            If BooleanRangeGetRelation(ExpressionRow, Stores(Slot).InputStorage, NodeRows(), ManagedStrings(), Relation, WorkLeft, FailureText) Then
                If Relation.LeftOperand.ValueKnown AndAlso Relation.RightOperand.ValueKnown Then
                    LeftKey = Relation.LeftOperand.SubjectKey: RightKey = Relation.RightOperand.SubjectKey
                End If
            End If
        End If
        WorkLeft -= 1 + Len(LeftKey) + Len(RightKey)
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Len(LeftKey) AndAlso LeftKey = RightKey Then
            Dim As String LeftConstants = SelfComparisonNamedConstants(LeftRow, Calls(), OriginHeads(), NextOrigins(), WorkLeft, FailureText)
            Dim As String RightConstants = SelfComparisonNamedConstants(RightRow, Calls(), OriginHeads(), NextOrigins(), WorkLeft, FailureText)
            If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            If LeftConstants = RightConstants Then Pending(ExpressionRow) = IIf(Floating, 2, 1)
        End If
    Next Slot
    If WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then ExtendSelfComparisonProofs Pending(), WorkLeft, FailureText
    If WorkLeft < 0 Then FailureText = "self comparison work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As RepeatedOperationSite Sites()
    Dim As LongInt SiteCount
    CollectRepeatedOperationSites Pending(), Sites(), SiteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    For Slot As LongInt = 1 To SiteCount
        Dim As LongInt ExpressionRow = Sites(Slot).ExpressionRow
        Dim As String MessageText = "built-in comparison repeats the same stable compiler-selected value; check whether a different operand was intended."
        If Pending(ExpressionRow) = 2 Then MessageText = "floating comparison repeats the same stable selected value; equality or inequality may intentionally test NaN, so review the intent without assuming a constant result."
        ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-NUM-021", MessageText, "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_self_comparison_rules.bi
