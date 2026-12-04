' Project: fb-linter
' File: fb_linter_comparison_pair_rules.bi
' Purpose: Review repeated built-in relations over stable original values.
' Responsibilities: Typed storage keys, selected domains and relation algebra.
' This file intentionally does NOT rewrite expressions or assume floating order.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_COMPARISON_PAIR_RULES_BI
#Define FB_LINTER_COMPARISON_PAIR_RULES_BI

' FB_SYMBATTRIB_LITERAL identifies compiler-owned immutable literal storage.
Const COMPARISON_PAIR_LITERAL_ATTRIB As LongInt = &H400

' -------------------------------------------------------------------------
' Relation domains and stable original operand forests
' -------------------------------------------------------------------------

' Less, equal and greater occupy bits 1, 2 and 4. IEEE comparisons also have
' an unordered state at bit 8: <> includes it, while all ordered relations
' exclude it. A combined mask must correspond to an actual single relation.
Private Function ComparisonPairRelation(ByRef OperationText As String, ByVal Floating As Integer) As Integer
    Select Case OperationText
    Case "equal": Return 2
    Case "not-equal": Return IIf(Floating, 13, 5)
    Case "less-than": Return 1
    Case "less-or-equal": Return 3
    Case "greater-than": Return 4
    Case "greater-or-equal": Return 6
    End Select
    Return 0
End Function

Private Function ComparisonPairDomain(ByVal ExpressionRow As LongInt, ByRef Floating As Integer) As String
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    Dim As ConversionNumericType LeftType, RightType
    Floating = 0
    If NumericComparisonType(NumericSelectedOperand(ExpressionId, 0), LeftType) AndAlso _
       NumericComparisonType(NumericSelectedOperand(ExpressionId, -1), RightType) Then
        If LeftType.BitWidth <> RightType.BitWidth OrElse LeftType.IsSigned <> RightType.IsSigned OrElse _
           LeftType.IsFloating <> RightType.IsFloating OrElse LeftType.IsBoolean <> RightType.IsBoolean Then Return ""
        If LeftType.IsBoolean Then Return "boolean"
        Floating = LeftType.IsFloating
        Return "numeric:" + LTrim(Str(LeftType.BitWidth)) + ":" + LTrim(Str(LeftType.IsSigned)) + ":" + LTrim(Str(Floating))
    End If
    Dim As LongInt OriginalRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OriginalRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OriginalRow, 5))
    If LeftRow = 0 OrElse RightRow = 0 Then Return ""
    Dim As LongInt LeftTypeRow = Schema27Find("NT", "expression", Schema27Value(LeftRow, 1), "value")
    Dim As LongInt RightTypeRow = Schema27Find("NT", "expression", Schema27Value(RightRow, 1), "value")
    If LeftTypeRow = 0 OrElse RightTypeRow = 0 Then Return ""
    ' Dynamic, fixed, zero-terminated and wide strings use their selected
    ' built-in lexical relation. The repeated keys retain each actual type;
    ' a literal need not have the same storage representation as its receiver.
    If Schema27Number(LeftTypeRow, 6) = 0 AndAlso Schema27Number(RightTypeRow, 6) = 0 AndAlso _
       Schema20Choice(Schema27Value(LeftTypeRow, 4), "|string|fixed-string|zstring|wstring|") AndAlso _
       Schema20Choice(Schema27Value(RightTypeRow, 4), "|string|fixed-string|zstring|wstring|") Then Return "string"
    If Schema27Value(LeftRow, 12) <> Schema27Value(RightRow, 12) OrElse _
       Schema27Value(LeftRow, 14) <> Schema27Value(RightRow, 14) Then Return ""
    If Schema27Value(LeftTypeRow, 4) = "enum" AndAlso Schema27Value(RightTypeRow, 4) = "enum" Then
        ' Same-enum comparisons do not enter the primitive selected-input
        ' receipt family. Their native enum domain is nevertheless a total
        ' integer order; keep the actual subtype rather than guessing a cast.
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "10")
        If Schema27Value(TypeRow, 3) = "integer" AndAlso Schema27Number(TypeRow, 4) > 0 AndAlso _
           Schema27Number(TypeRow, 4) <= 8 Then Return "enum:" + Schema27Value(LeftRow, 14)
    End If
    If Schema27Value(LeftTypeRow, 4) = "boolean" AndAlso Schema27Value(RightTypeRow, 4) = "boolean" Then Return "boolean"
    If Schema27Number(LeftTypeRow, 6) > 0 AndAlso Schema27Number(RightTypeRow, 6) > 0 Then
        Return "pointer:" + Schema27Value(LeftRow, 12) + ":" + Schema27Value(LeftRow, 14)
    End If
    Return ""
End Function

Private Function ComparisonPairKeys(ByRef Storage As AssignmentStorage, NodeRows() As Long, _
    ByRef LeftKey As String, ByRef RightKey As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Keys()
    If SelfAssignmentKeys(Storage, NodeRows(), Keys(), WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As UByte Stable(0 To Storage.NodeCount)
    Stable(0) = 1
    For Identity As LongInt = Storage.NodeCount To 1 Step -1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + Identity), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13)), RightId = ValLng(FblintTsvField(Payload, 14))
        If Len(Keys(Identity)) = 0 OrElse Stable(LeftId) = 0 OrElse Stable(RightId) = 0 Then Continue For
        Select Case ClassId
        Case 17, 18, 23
            Dim As LongInt SymbolId = ValLng(FblintTsvField(Payload, 3))
            If BooleanPredicateStableSymbol(SymbolId) = 0 Then
                Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
                If ClassId <> 17 OrElse Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   (Schema27Number(SymbolRow, 7) And COMPARISON_PAIR_LITERAL_ATTRIB) = 0 Then Continue For
            End If
        Case 9, 20
            ' Calls and external pointee reads can observe changing state.
            ' Fields retain their receiver; arrays retain their actual owner
            ' and descriptor through the recursively checked local leaves.
            Continue For
        End Select
        Stable(Identity) = 1
    Next Identity
    If Stable(Storage.LeftRoot) Then LeftKey = Keys(Storage.LeftRoot)
    If Stable(Storage.RightRoot) Then RightKey = Keys(Storage.RightRoot)
    Return -1
End Function

Private Function ComparisonPairFrame(ByVal ExpressionRow As LongInt, Slots() As Long, _
    LeftKeys() As String, RightKeys() As String, Domains() As String, FloatingDomains() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef LeftKey As String, ByRef RightKey As String, _
    ByRef RelationMask As Integer, ByRef Domain As String, ByRef Floating As Integer, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If BooleanPredicateComparison(ExpressionRow) = 0 Then Return 0
    Dim As LongInt Slot = Slots(ExpressionRow)
    If Slot = 0 Then Return 0
    LeftKey = LeftKeys(Slot): RightKey = RightKeys(Slot): Domain = Domains(Slot): Floating = FloatingDomains(Slot)
    If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 OrElse LeftKey = RightKey OrElse Len(Domain) = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If LeftKey > RightKey Then
        Swap LeftKey, RightKey
        OperationText = NumericReverseComparison(OperationText)
    End If
    RelationMask = ComparisonPairRelation(OperationText, Floating)
    Return RelationMask <> 0
End Function

' -------------------------------------------------------------------------
' Complete all proofs before publishing review advice
' -------------------------------------------------------------------------

Sub RunComparisonPairChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-BOOL-016", "bool") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-comparison-storage-trees"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original comparison storage is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount, WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As String FailureText
    If IndexComparisonStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots()) = 0 Then
        RecordAnalysisFailure "fb-linter: comparison storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String LeftKeys(0 To StoreCount), RightKeys(0 To StoreCount), Domains(0 To StoreCount)
    Dim As UByte FloatingDomains(0 To StoreCount)
    For Slot As LongInt = 1 To StoreCount
        Dim As LongInt ExpressionRow = Stores(Slot).ExpressionRow
        If BooleanPredicateComparison(ExpressionRow) = 0 Then Continue For
        Dim As Integer Floating
        Domains(Slot) = ComparisonPairDomain(ExpressionRow, Floating)
        FloatingDomains(Slot) = IIf(Floating, 1, 0)
        If Len(Domains(Slot)) = 0 Then Continue For
        If ComparisonPairKeys(Stores(Slot).InputStorage, NodeRows(), LeftKeys(Slot), RightKeys(Slot), WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String OperationText = Schema27Value(OperandRow, 3)
        Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
        If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(OperandRow, 2) = "binary" AndAlso _
           BooleanAlgebraBuiltin(ExpressionRow) AndAlso Schema20Choice(OperationText, "|and|logical-and|or|logical-or|") Then
            Dim As String LeftFirst, LeftSecond, RightFirst, RightSecond, LeftDomain, RightDomain
            Dim As Integer LeftMask, RightMask, LeftFloating, RightFloating, ResultMask
            If ComparisonPairFrame(Schema27Find("E", Schema27Value(OperandRow, 4)), Slots(), LeftKeys(), RightKeys(), Domains(), FloatingDomains(), _
               OriginHeads(), NextOrigins(), LeftFirst, LeftSecond, LeftMask, LeftDomain, LeftFloating, WorkLeft) AndAlso _
               ComparisonPairFrame(Schema27Find("E", Schema27Value(OperandRow, 5)), Slots(), LeftKeys(), RightKeys(), Domains(), FloatingDomains(), _
               OriginHeads(), NextOrigins(), RightFirst, RightSecond, RightMask, RightDomain, RightFloating, WorkLeft) Then
                If LeftFirst = RightFirst AndAlso LeftSecond = RightSecond AndAlso LeftDomain = RightDomain Then
                    If OperationText = "and" OrElse OperationText = "logical-and" Then
                        ResultMask = LeftMask And RightMask
                    Else
                        ResultMask = LeftMask Or RightMask
                    End If
                    Dim As Integer SingleRelation
                    Dim As String Relations(0 To 5) = {"equal", "not-equal", "less-than", "less-or-equal", "greater-than", "greater-or-equal"}
                    For RelationIndex As Integer = 0 To 5
                        If ResultMask = ComparisonPairRelation(Relations(RelationIndex), LeftFloating) Then SingleRelation = -1
                    Next RelationIndex
                    If SingleRelation AndAlso ResultMask <> LeftMask AndAlso ResultMask <> RightMask Then Pending(ExpressionRow) = 1
                End If
            End If
        End If
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: comparison pair work budget exceeded for " + RootPath: Exit Sub
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        If Pending(ExpressionRow) Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-BOOL-016", _
            "two built-in comparisons of the same stable operands can be combined into one relation.", "bool"
    Next ExpressionRow
End Sub

#EndIf
' end of fb_linter_comparison_pair_rules.bi
