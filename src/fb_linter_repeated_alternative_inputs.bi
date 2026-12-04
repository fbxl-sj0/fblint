' Project: fb-linter repeated comparison alternatives
' File: fb_linter_repeated_alternative_inputs.bi
' Purpose: Compare original bound operands of repeated built-in comparisons.
' Responsibilities: Storage identities, call barriers and eager evaluation limits.
' This file intentionally does NOT parse names or invent a membership operator.
#Ifndef FB_LINTER_REPEATED_ALTERNATIVE_INPUTS_BI
#Define FB_LINTER_REPEATED_ALTERNATIVE_INPUTS_BI

Const REPEATED_ALTERNATIVE_WORK_LIMIT As LongInt = 64000000
Const REPEATED_ALTERNATIVE_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const REPEATED_ALTERNATIVE_KEY_LIMIT As LongInt = 16 * 1024 * 1024
Const REPEATED_ALTERNATIVE_FINDING_LIMIT As LongInt = 100000

Type RepeatedAlternativeComparison
    LeftKey As String
    RightKey As String
    LeftStorage As Integer
    RightStorage As Integer
    SafeEager As Integer
    Builtin As Integer
End Type

Type RepeatedAlternativeGroup
    FirstKey As String
    SecondKey As String
    StatementRow As LongInt
    LeafCount As LongInt
    IsNegative As Integer
    HasEager As Integer
    SafeEager As Integer
End Type

' The accepted model's primitive names classify native forest types. Numeric
' positions are not a stable ABI when a producer adds wide integer types.
Private Function RepeatedAlternativeTextType(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If (Dtype And &H1E0) <> 0 Then Return 0
    Return Schema20Choice(Schema27PrimitiveName(Dtype, ModuleOrdinal), "|zstring|wstring|string|fixed-string|ustring|") <> 0
End Function

Private Function RepeatedAlternativeScalarType(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If (Dtype And &H1E0) <> 0 Then Return -1
    Return Schema20Choice(Schema27PrimitiveName(Dtype, ModuleOrdinal), _
        "|boolean|byte|ubyte|short|ushort|integer|uinteger|enum|long|ulong|longint|ulongint|integer128|uinteger128|single|double|") <> 0
End Function

' The forest was captured before conversions and string lowering. A source
' call, overloaded operation or opaque path is not a stable repeated read.
' Eager operators additionally need operands with no skipped work or traps.
Private Function RepeatedAlternativePure(ByRef Storage As AssignmentStorage, NodeRows() As Long, _
    ByRef SafeEager As Integer, ByRef WorkLeft As LongInt) As Integer
    SafeEager = -1
    For Identity As LongInt = 1 To Storage.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + Identity), 4)
        WorkLeft -= Len(Payload): If WorkLeft < 0 Then Return 0
        If FblintTsvField(Payload, 15) <> "complete" Then Return 0
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        Dim As LongInt Dtype = ValLng(FblintTsvField(Payload, 1))
        If RepeatedAlternativeTextType(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal) OrElse Schema20Choice(Schema27PrimitiveName(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal), "|single|double|") <> 0 Then SafeEager = 0
        Select Case ClassId
        Case 16
        Case 17
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
            If SymbolId < 1 Then Return 0
            With ContractSymbols(SymbolId)
                If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return 0
                If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                   (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then SafeEager = 0
                If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) Then SafeEager = 0
            End With
        Case 3 To 6, 18 To 20, 23
            ' Arithmetic, conversions and indirect/field reads can have work
            ' which a CASE match would skip. Short-circuit groups retain it.
            SafeEager = 0
        Case 9
            ' FBC represents the built-in power operator as a selected RTL
            ' call. Its complete forest distinguishes it from a source call.
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
            If FblintTsvField(Payload, 4) <> "power" OrElse ProcedureId < 1 OrElse _
               ContractSymbols(ProcedureId).OriginText <> "runtime" Then Return 0
            SafeEager = 0
        Case Else: Return 0
        End Select
    Next Identity
    Return -1
End Function

Private Function RepeatedAlternativeStorage(ByRef Storage As AssignmentStorage, ByVal RootId As LongInt, _
    NodeRows() As Long, Keys() As String, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse RootId < 1 Then Return 0
        Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + RootId), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        Dim As LongInt Dtype = ValLng(FblintTsvField(Payload, 1))
        If RepeatedAlternativeScalarType(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal) = 0 AndAlso RepeatedAlternativeTextType(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal) = 0 Then Return 0
        If ClassId = 5 Then
            Dim As LongInt Child = ValLng(FblintTsvField(Payload, 13))
            If Keys(RootId) <> Keys(Child) Then Return 0
            RootId = Child: Continue For
        End If
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        Select Case ClassId
        Case 17
            If SymbolId < 1 Then Return 0
            Dim As String ObservedType = SelfAssignmentType(Dtype, ValLng(FblintTsvField(Payload, 2)), Schema27Rows(Storage.PropertyRow).ModuleOrdinal)
            Dim As String DeclaredType = SelfAssignmentType(ContractSymbols(SymbolId).DataTypeId, ContractSymbols(SymbolId).SubTypeId, _
                Schema27Rows(Storage.PropertyRow).ModuleOrdinal)
            If ObservedType <> DeclaredType Then Return 0
            Return (ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                ContractSymbols(SymbolId).OriginText = "source")
        Case 19
            ' Capturing a managed field can introduce allocation. A direct
            ' named string uses SELECT's effective-VAR reuse path instead.
            If RepeatedAlternativeTextType(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal) Then Return 0
            Return -1
        Case 20
            If RepeatedAlternativeTextType(Dtype, Schema27Rows(Storage.PropertyRow).ModuleOrdinal) Then Return 0
            Dim As LongInt Child = ValLng(FblintTsvField(Payload, 13))
            Dim As String ChildPayload = Schema27Value(NodeRows(Storage.NodeBase + Child), 4)
            If ValLng(FblintTsvField(ChildPayload, 0)) <> 17 Then Return 0
            SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(ChildPayload, 3)))
            If SymbolId < 1 Then Return 0
            Return ((ContractSymbols(SymbolId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF)) <> 0)
        End Select
        Return 0
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function RepeatedAlternativeViews(Stores() As LogicalStorage, ByVal StoreCount As LongInt, _
    NodeRows() As Long, Views() As RepeatedAlternativeComparison, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Views(0 To StoreCount)
    Dim As LongInt KeyBytes
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ExpressionRow = Stores(Slot).ExpressionRow
        If Schema27Value(ExpressionRow, 11) <> "builtin" Then Continue For
        Dim As AssignmentStorage Storage = Stores(Slot).InputStorage
        Dim As Integer SafeEager
        If RepeatedAlternativePure(Storage, NodeRows(), SafeEager, WorkLeft) = 0 Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
           SemanticExpressionGetOperation(Fact, Operation) = 0 Then
            FailureText = "repeated alternative comparison operands are unavailable": Return 0
        End If
        If Fact.StatementRow > 0 AndAlso (Operation.OriginalLeft.StatementRow <> Fact.StatementRow OrElse _
           Operation.OriginalRight.StatementRow <> Fact.StatementRow) Then
            FailureText = "repeated alternative operand ownership is unavailable": Return 0
        End If
        If RepeatedAlternativeScalarType(Operation.OriginalLeft.Dtype, Operation.OriginalLeft.ModuleOrdinal) AndAlso _
           RepeatedAlternativeScalarType(Operation.OriginalRight.Dtype, Operation.OriginalRight.ModuleOrdinal) Then
            ' Use the shared contract boundary: pointer and nominal enum
            ' comparisons retain typed forests, not numeric-selection receipts.
            If SemanticExpressionIsNumeric(Operation.OriginalLeft) AndAlso SemanticExpressionIsNumeric(Operation.OriginalRight) AndAlso _
               Operation.HasSelectedOperands = 0 Then
                FailureText = "repeated alternative selected comparison operands are unavailable at expression " + LTrim(Str(Fact.Identity)): Return 0
            End If
        ElseIf RepeatedAlternativeTextType(Operation.OriginalLeft.Dtype, Operation.OriginalLeft.ModuleOrdinal) = 0 OrElse _
               RepeatedAlternativeTextType(Operation.OriginalRight.Dtype, Operation.OriginalRight.ModuleOrdinal) = 0 Then
            Continue For
        End If
        Dim As String Keys()
        If SelfAssignmentKeys(Storage, NodeRows(), Keys(), WorkLeft, FailureText) = 0 Then Return 0
        If Len(Keys(Storage.LeftRoot)) = 0 OrElse Len(Keys(Storage.RightRoot)) = 0 Then Continue For
        With Views(Slot)
            .LeftKey = Keys(Storage.LeftRoot): .RightKey = Keys(Storage.RightRoot)
            .LeftStorage = RepeatedAlternativeStorage(Storage, Storage.LeftRoot, NodeRows(), Keys(), WorkLeft)
            .RightStorage = RepeatedAlternativeStorage(Storage, Storage.RightRoot, NodeRows(), Keys(), WorkLeft)
            .SafeEager = SafeEager: .Builtin = -1
            KeyBytes += Len(.LeftKey) + Len(.RightKey)
            If KeyBytes > REPEATED_ALTERNATIVE_KEY_LIMIT Then
                FailureText = "repeated alternative storage-key budget exceeded": Return 0
            End If
        End With
    Next Slot
    Return -1
End Function

Private Function RepeatedAlternativeScopes(HeaderBlocks() As Long, Hazards() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim HeaderBlocks(0 To Schema27RowCount): ReDim Hazards(0 To Schema27RowCount)
    Dim As Long EndBlocks(), LabelBlocks(), RootStatements(), CurrentArms(), PreviousArms(), StatementArms()
    Dim As UByte ActiveNodes(), ClosedSelects()
    ReDim ClosedSelects(0 To Schema27RowCount)
    ReDim EndBlocks(0 To Schema27RowCount)
    ReDim CurrentArms(0 To Schema27RowCount): ReDim PreviousArms(0 To Schema27RowCount)
    ReDim StatementArms(0 To Schema27RowCount)
    Dim As LongInt BlockRow = Schema27First("BLK"), SelectCount
    Do While BlockRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KindText = Schema27Value(BlockRow, 5)
        If KindText = "if" OrElse KindText = "select" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            Dim As LongInt EndRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(BlockRow, 1)), 2))
            If HeaderRow = 0 OrElse EndRow = 0 Then FailureText = "repeated alternative block closure is unavailable": Return 0
            If KindText = "if" Then
                HeaderBlocks(HeaderRow) = CLng(BlockRow)
                CurrentArms(BlockRow) = CLng(HeaderRow)
            Else
                EndBlocks(EndRow) = CLng(BlockRow): SelectCount += 1
            End If
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
        If Schema27Value(BlockRow, 5) = "if" Then
            Select Case Schema27Number(StatementRow, 9)
            Case 268, 269
                PreviousArms(StatementRow) = CurrentArms(BlockRow): CurrentArms(BlockRow) = CLng(StatementRow)
            End Select
            StatementArms(StatementRow) = CurrentArms(BlockRow)
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    If SelectCount = 0 Then Return -1
    ReDim LabelBlocks(0 To UBound(ContractSymbols))
    ReDim RootStatements(0 To UBound(ContractNodes)): ReDim ActiveNodes(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("PH", Schema27Value(RowIndex, 2)), 3) = "pre-load" Then _
            ActiveNodes(Schema27Number(RowIndex, 1)) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ActiveNodes(NodeId) = 0 OrElse ContractNodes(NodeId).ParentId > 0 Then Continue For
        StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        RootStatements(NodeId) = CLng(StatementRow)
        If ContractNodes(NodeId).ClassId = 21 AndAlso EndBlocks(StatementRow) > 0 Then
            LabelBlocks(EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)) = EndBlocks(StatementRow)
            ClosedSelects(EndBlocks(StatementRow)) = 1
        End If
    Next NodeId
    BlockRow = Schema27First("BLK")
    Do While BlockRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(BlockRow, 5) = "select" AndAlso ClosedSelects(BlockRow) = 0 Then
            FailureText = "repeated alternative SELECT closing label is unavailable": Return 0
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ActiveNodes(NodeId) = 0 OrElse ContractNodes(NodeId).ClassId <> 7 Then Continue For
        StatementRow = RootStatements(ContractNodes(NodeId).RootId)
        If Schema27Number(StatementRow, 9) <> 277 Then Continue For
        If ContractNodes(NodeId).BranchKind <> "unconditional" OrElse ContractNodes(NodeId).BranchTargetId < 1 Then
            FailureText = "repeated alternative EXIT target is unavailable": Return 0
        End If
        Dim As LongInt TargetBlock = LabelBlocks(EnumCanonicalSymbolId(ContractNodes(NodeId).BranchTargetId))
        If TargetBlock = 0 Then Continue For
        BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If BlockRow = TargetBlock Then Exit For
            If BlockRow = 0 Then FailureText = "repeated alternative exit target is outside source ancestry": Return 0
            ' A new SELECT around this IF would intercept or deepen an EXIT
            ' crossing the IF. Exits to an already nested SELECT remain local.
            If Schema27Value(BlockRow, 5) = "if" Then
                Dim As LongInt ArmRow = StatementArms(StatementRow)
                Do While ArmRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    If Hazards(ArmRow) Then Exit Do
                    Hazards(ArmRow) = 1: ArmRow = PreviousArms(ArmRow)
                Loop
            End If
            StatementRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
        Next Depth
        If BlockRow <> TargetBlock Then WorkLeft = -1: Return 0
    Next NodeId
    Return -1
End Function

Private Function RepeatedAlternativeCollect(ByRef Fact As SemanticExpressionFact, ByRef Group As RepeatedAlternativeGroup, _
    Views() As RepeatedAlternativeComparison, Slots() As Long, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Fact.StatementRow <> Group.StatementRow Then
        FailureText = "repeated alternative predicate ownership is unavailable": Return 0
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 Then Return 0
    If Operation.Family = "group" Then _
        Return RepeatedAlternativeCollect(Operation.OriginalLeft, Group, Views(), Slots(), WorkLeft, FailureText, Depth + 1)
    If Operation.Family <> "binary" Then Return 0
    Dim As String ShortOperator = IIf(Group.IsNegative, "logical-and", "logical-or")
    Dim As String EagerOperator = IIf(Group.IsNegative, "and", "or")
    If Operation.OperatorText = ShortOperator OrElse Operation.OperatorText = EagerOperator Then
        If Schema27Value(Fact.RowIndex, 11) <> "builtin" Then Return 0
        If Operation.OperatorText = EagerOperator Then Group.HasEager = -1
        If RepeatedAlternativeCollect(Operation.OriginalLeft, Group, Views(), Slots(), WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return RepeatedAlternativeCollect(Operation.OriginalRight, Group, Views(), Slots(), WorkLeft, FailureText, Depth + 1)
    End If
    If Operation.OperatorText <> IIf(Group.IsNegative, "not-equal", "equal") Then Return 0
    Dim As LongInt Slot = Slots(Fact.RowIndex)
    If Slot < 1 OrElse Views(Slot).Builtin = 0 Then Return 0
    With Views(Slot)
        If Group.LeafCount = 0 Then
            If .LeftStorage Then Group.FirstKey = .LeftKey
            If .RightStorage AndAlso .RightKey <> Group.FirstKey Then Group.SecondKey = .RightKey
        Else
            If Group.FirstKey <> .LeftKey AndAlso Group.FirstKey <> .RightKey Then Group.FirstKey = ""
            If Group.SecondKey <> .LeftKey AndAlso Group.SecondKey <> .RightKey Then Group.SecondKey = ""
        End If
        If .SafeEager = 0 Then Group.SafeEager = 0
    End With
    Group.LeafCount += 1
    Return (Len(Group.FirstKey) > 0 OrElse Len(Group.SecondKey) > 0)
End Function

#EndIf
' end of fb_linter_repeated_alternative_inputs.bi
