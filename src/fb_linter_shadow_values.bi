' Project: fb-linter native shadow categories
' File: fb_linter_shadow_values.bi
' Purpose: Distinguish simple rebinding, initializer reuse and unrelated locals.
' Responsibilities: Complete initializer intervals and original binding identity.
' This file intentionally does NOT infer value aliases or parse declaration text.
#Ifndef FB_LINTER_SHADOW_VALUES_BI
#Define FB_LINTER_SHADOW_VALUES_BI

Const SHADOW_VALUE_WORK_LIMIT As LongInt = 64000000
Const SHADOW_VALUE_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024

Type ShadowInitializer
    PropertyRow As LongInt
    StatementRow As LongInt
    ModuleOrdinal As LongInt
    FirstExpression As LongInt
    LastExpression As LongInt
    RootExpression As LongInt
    FirstBinding As LongInt
    LastBinding As LongInt
    FirstDetail As LongInt
    LastDetail As LongInt
    MarkerSeen As Integer
End Type

Private Function ShadowNumber(ByRef Text As String, ByRef Value As LongInt) As Integer
    If FblintParseSemanticInteger(Text, Value) = 0 OrElse Value < 0 OrElse Value > Schema27RowCount Then Return 0
    Return Text = LTrim(Str(Value))
End Function

Private Function ShadowPair(ByVal FirstValue As LongInt, ByVal LastValue As LongInt, ByVal Maximum As LongInt) As Integer
    If FirstValue = 0 Then Return LastValue = 0
    Return LastValue >= FirstValue AndAlso LastValue <= Maximum
End Function

Private Function ShadowNameSymbol(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt ParameterLink = Schema27Alias(Schema27Key("source-parameter-variable", LTrim(Str(SymbolId))))
    If ParameterLink Then SymbolId = Schema27Number(ParameterLink, 2)
    Return EnumCanonicalSymbolId(SemanticSourceNameSymbol(SymbolId))
End Function

Private Function ShadowSame(ByVal ExpressionId As LongInt, ByVal PreviousSymbol As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionId < 1 Then Return 0
        Dim As SemanticExpressionFact Fact, Previous
        If SemanticExpressionRead(ExpressionId, Fact) = 0 Then Return 0
        If Fact.OperatorRow Then
            If Schema27Value(Fact.OperatorRow, 2) = "group" Then
                ExpressionId = Schema27Number(Fact.OperatorRow, 4): Continue For
            End If
            If Schema27Value(Fact.OperatorRow, 3) <> "dereference" Then Return 0
        End If
        Dim As String Identity = LTrim(Str(ExpressionId))
        If Schema27Find("K", "expression", Identity, "original-iif-inputs") OrElse _
           Schema27Find("K", "expression", Identity, "pointer-index-operand") Then Return 0
        Dim As LongInt Operand = Schema27Number(Schema27Find("K", "expression", Identity, "pointer-address-operand"), 4)
        If Operand < 1 Then Operand = Schema27Number(Schema27Find("K", "expression", Identity, "pointer-dereference-operand"), 4)
        If Operand > 0 Then
            If Operand >= ExpressionId Then Return 0
            ExpressionId = Operand: Continue For
        End If
        ' A copied result can look like a plain variable after folding.
        ' Inspect its original same-storage expression before accepting a leaf.
        If SemanticExpressionPredecessor(Fact, Previous) Then
            If Previous.Identity >= Fact.Identity OrElse SemanticExpressionSameType(Fact, Previous) = 0 OrElse _
               Fact.ClassId <> Previous.ClassId OrElse Fact.SymbolId <> Previous.SymbolId Then Return 0
            ExpressionId = Previous.Identity: Continue For
        End If
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Identity, "bound-value-symbol"), 4)
        If SymbolId < 1 AndAlso (Fact.ClassId = 17 OrElse Fact.ClassId = 25) Then SymbolId = Fact.SymbolId
        If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
            ' An optimized array element can be VAR at byte offset zero.
            ' Whole-array NIDX storage is a distinct original expression.
            If ContractSymbols(SymbolId).ArrayRank <> 0 AndAlso Fact.ClassId <> 25 Then Return 0
            If ShadowNameSymbol(SymbolId) = PreviousSymbol Then Return -1
        End If
        Return 0
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function ShadowClassify(Inputs() As BindingScopeInput, ByVal InputCount As LongInt, ByRef FailureText As String) As Integer
    Dim As String Required(0 To 9) = {"declaration-initializer-ranges", "declaration-typing-inputs", "typed-source-expressions", _
        "bound-expression-symbols", "parsed-expression-origins", "macro-reference-origins", "procedure-typing-inputs", _
        "parsed-pointer-addresses", "parsed-pointer-dereferences", "pointer-access-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                FailureText = "shadow categories require " + Required(Slot): Return 0
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = SHADOW_VALUE_WORK_LIMIT
    If Bound * 256 + Schema27RowCount * 128 > SHADOW_VALUE_MEMORY_LIMIT Then FailureText = "shadow category scratch limit exceeded": Return 0
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Declarations()
    Dim As LongInt GroupCount, DeclarationCount
    If IndexDeclarationTypes(Groups(), GroupCount, Declarations(), DeclarationCount) = 0 Then FailureText = "shadow declaration inventory is incomplete": Return 0
    Dim As Long Expected(), RootCandidates(), ExpressionRows(), ExpressionSymbols(), BindingSymbols(), DetailSymbols(), ExpandedBindings()
    ReDim Expected(0 To Bound), RootCandidates(0 To Bound), ExpandedBindings(0 To Bound)
    ReDim ExpressionRows(0 To Schema27RowCount), ExpressionSymbols(0 To Schema27RowCount)
    ReDim BindingSymbols(0 To Schema27Count("B")), DetailSymbols(0 To Schema27RowCount)
    Dim As ShadowInitializer Initializers()
    ReDim Initializers(0 To Bound)
    For Slot As LongInt = 1 To DeclarationCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Declarations(Slot)
            Dim As LongInt SymbolId = Schema27Number(.SymbolRow, 1)
            If .InitializerKind < 2 OrElse ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               ContractSymbols(SymbolId).StorageText <> "local" OrElse _
               ContractSymbols(SymbolId).OriginText <> "source" Then Continue For
            If Expected(SymbolId) Then FailureText = "shadow initializer subject is repeated": Return 0
            Expected(SymbolId) = CLng(Groups(.GroupSlot).StatementRow)
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt Identity = Schema27Number(RowIndex, 1), SymbolId
        If Identity > UBound(ExpressionRows) Then FailureText = "shadow expression identity limit exceeded": Return 0
        ExpressionRows(Identity) = CLng(RowIndex)
        SymbolId = Schema27Number(Schema27Find("K", "expression", LTrim(Str(Identity)), "bound-value-symbol"), 4)
        If SymbolId < 1 AndAlso (Schema27Number(RowIndex, 8) = 17 OrElse Schema27Number(RowIndex, 8) = 25) Then SymbolId = Schema27Number(RowIndex, 13)
        If SymbolId > 0 Then ExpressionSymbols(Identity) = CLng(ShadowNameSymbol(SymbolId))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "reference" Then BindingSymbols(BindingOrdinal) = CLng(ShadowNameSymbol(Schema27Number(RowIndex, 1)))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 12) = "declaration-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= Bound Then ExpandedBindings(SymbolId) = -1
        End If
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 10) = "reference-" Then
            Dim As LongInt DetailId
            If ShadowNumber(Mid(RoleText, 11), DetailId) = 0 OrElse DetailId < 1 OrElse DetailSymbols(DetailId) Then
                FailureText = "shadow macro reference identity is invalid": Return 0
            End If
            DetailSymbols(DetailId) = CLng(ShadowNameSymbol(Schema27Number(RowIndex, 2)))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        If RoleText = "declaration-initializer" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse SymbolId < 1 OrElse SymbolId > Bound Then Exit Do
            If Expected(SymbolId) = 0 OrElse Initializers(SymbolId).PropertyRow Then Exit Do
            Dim As String Payload = Schema27Value(RowIndex, 4), ModeText = FblintTsvField(Payload, 0)
            WorkLeft -= Len(Payload): If WorkLeft < 0 Then Exit Do
            Dim As LongInt Values(1 To 9)
            If FblintTsvFieldCount(Payload) <> 10 OrElse Schema20Choice(ModeText, "|copy|reference|") = 0 Then Exit Do
            Dim As Integer Valid = -1
            For FieldIndex As Integer = 1 To 9
                If ShadowNumber(FblintTsvField(Payload, FieldIndex), Values(FieldIndex)) = 0 Then Valid = 0: Exit For
            Next FieldIndex
            If Valid = 0 OrElse Values(1) < 1 OrElse Values(2) < 1 Then Exit Do
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(1)))), SourceRow = Schema27Find("SRC", LTrim(Str(Values(2))))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If StatementRow <> Expected(SymbolId) OrElse SourceRow = 0 Then Exit Do
            If Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Exit Do
            Dim As Integer IsReference = (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) <> 0
            If IsReference <> (ModeText = "reference") Then Exit Do
            If ShadowPair(Values(3), Values(4), UBound(ExpressionRows)) = 0 OrElse _
               ShadowPair(Values(6), Values(7), UBound(BindingSymbols)) = 0 OrElse ShadowPair(Values(8), Values(9), UBound(DetailSymbols)) = 0 Then Exit Do
            If Values(5) Then
                If Values(5) < Values(3) OrElse Values(5) > Values(4) OrElse ExpressionRows(Values(5)) = 0 Then Exit Do
            ElseIf IsReference Then
                Exit Do
            End If
            If Values(3) Then
                For Identity As LongInt = Values(3) To Values(4)
                    WorkLeft -= 1
                    If WorkLeft < 0 OrElse ExpressionRows(Identity) = 0 Then Valid = 0: Exit For
                    If Schema27Rows(ExpressionRows(Identity)).ModuleOrdinal <> ModuleOrdinal Then Valid = 0: Exit For
                Next Identity
            End If
            If Values(6) Then
                For Identity As LongInt = Values(6) To Values(7)
                    WorkLeft -= 1: If WorkLeft < 0 Then Valid = 0: Exit For
                    Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Identity)))
                    If BindingRow = 0 OrElse Schema27Rows(BindingRow).ModuleOrdinal <> ModuleOrdinal Then Valid = 0: Exit For
                Next Identity
            End If
            If Values(5) Then
                If Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Values(5)))), 3) <> LTrim(Str(Values(1))) Then Valid = 0
            End If
            If Valid = 0 Then Exit Do
            With Initializers(SymbolId)
                .PropertyRow = RowIndex: .StatementRow = StatementRow: .ModuleOrdinal = ModuleOrdinal
                .FirstExpression = Values(3): .LastExpression = Values(4): .RootExpression = Values(5)
                .FirstBinding = Values(6): .LastBinding = Values(7): .FirstDetail = Values(8): .LastDetail = Values(9)
            End With
        ElseIf RoleText = "source-assignment-symbol" AndAlso Schema27Value(RowIndex, 1) = "expression" Then
            Dim As String Identity = Schema27Value(RowIndex, 2)
            If Schema27Value(Schema27Find("K", "expression", Identity, "source-assignment-kind"), 4) = "initializer" Then
                Dim As LongInt SymbolId = Schema27Number(RowIndex, 4)
                If SymbolId > 0 AndAlso SymbolId <= Bound AndAlso Expected(SymbolId) Then
                    If RootCandidates(SymbolId) Then RootCandidates(SymbolId) = -1 Else RootCandidates(SymbolId) = CLng(ValLng(Identity))
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 OrElse WorkLeft < 0 Then FailureText = "shadow initializer input is malformed": Return 0
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "declaration-initializer" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 4), OwnerId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > Bound OrElse OwnerId < 1 OrElse OwnerId > Bound Then Exit Do
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse Schema27Value(RowIndex, 6) <> "0" Then Exit Do
            If Initializers(SymbolId).PropertyRow = 0 OrElse Initializers(SymbolId).MarkerSeen Then Exit Do
            If ContractSymbols(OwnerId).ClassId <> 8 OrElse ContractSymbols(OwnerId).OwnerId <> 0 Then Exit Do
            If Schema27Rows(RowIndex).ModuleOrdinal <> Initializers(SymbolId).ModuleOrdinal Then Exit Do
            If Schema27Rows(Schema27Find("S", LTrim(Str(OwnerId)))).ModuleOrdinal <> Initializers(SymbolId).ModuleOrdinal Then Exit Do
            Initializers(SymbolId).MarkerSeen = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 OrElse WorkLeft < 0 Then FailureText = "shadow initializer marker is malformed": Return 0
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Expected(SymbolId) AndAlso (Initializers(SymbolId).PropertyRow = 0 OrElse Initializers(SymbolId).MarkerSeen = 0) Then
            FailureText = "shadow initializer coverage is incomplete": Return 0
        End If
    Next SymbolId
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            If .NestedShadow = 0 OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .PropertyRow = 0 Then Continue For
            If ExpandedBindings(.SymbolId) Then Continue For
            Dim As LongInt OldSymbol = .ShadowedSymbolId
            If OldSymbol < 1 OrElse (ContractSymbols(OldSymbol).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso ContractSymbols(OldSymbol).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM) Then Continue For
            Dim As Integer Category = 3
            If .InitializerKind >= 2 Then
                With Initializers(Inputs(Slot).SymbolId)
                    Dim As LongInt Root = .RootExpression
                    If Root = 0 AndAlso RootCandidates(Inputs(Slot).SymbolId) > 0 Then Root = RootCandidates(Inputs(Slot).SymbolId)
                    If Root AndAlso (Root < .FirstExpression OrElse Root > .LastExpression) Then
                        FailureText = "shadow initializer root is outside its parser interval": Return 0
                    End If
                    If Root > 0 AndAlso ShadowSame(Root, OldSymbol, WorkLeft) Then
                        Category = 1
                    Else
                        For Identity As LongInt = .FirstExpression To .LastExpression
                            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                            If Identity > 0 AndAlso ExpressionSymbols(Identity) = OldSymbol Then Category = 2: Exit For
                        Next Identity
                        If Category = 3 Then
                            For Identity As LongInt = .FirstBinding To .LastBinding
                                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                                If Identity > 0 AndAlso BindingSymbols(Identity) = OldSymbol Then Category = 2: Exit For
                            Next Identity
                        End If
                        If Category = 3 Then
                            For Identity As LongInt = .FirstDetail To .LastDetail
                                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                                If Identity > 0 AndAlso DetailSymbols(Identity) = OldSymbol Then Category = 2: Exit For
                            Next Identity
                        End If
                    End If
                End With
            End If
            .ShadowCategory = Category
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "shadow initializer traversal budget exceeded": Return 0
    Return -1
End Function

Private Function ShadowMessage(ByVal Category As Integer, ByRef NameText As String) As String
    Select Case Category
    Case 1: Return "Local '" + NameText + "' hides the nearest outer binding by rebinding it through only grouping or address/dereference changes. Consider a distinct name; no automatic rewrite."
    Case 2: Return "Local '" + NameText + "' hides the nearest outer binding while its initializer uses that binding. Consider a distinct name; no automatic rewrite."
    End Select
    Return "Local '" + NameText + "' hides the nearest outer binding without using it in the initializer. Consider a distinct name; no automatic rewrite."
End Function

#EndIf
' end of fb_linter_shadow_values.bi
