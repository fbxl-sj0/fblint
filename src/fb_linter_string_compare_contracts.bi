' Project: fb-linter configured comparison contracts
' File: fb_linter_string_compare_contracts.bi
' Purpose: Review Compare calls with compiler-selected equality replacements.
' Responsibilities: Wire validation, exact API contracts, parameter domains,
' stable persistent operands and original binding ownership.
' This file intentionally does NOT infer effects/equality from method names.
#Ifndef FB_LINTER_STRING_COMPARE_CONTRACTS_BI
#Define FB_LINTER_STRING_COMPARE_CONTRACTS_BI

Type UdtCompareBinding
    Values(0 To 13) As LongInt
    StatusText As String
    ModeText As String
    BindingId As LongInt
End Type

Type UdtCompareIndex
    PropertyRows(Any) As LongInt
    Receivers(Any) As LongInt
    Arguments(Any) As LongInt
    SourceBindings(Any) As LongInt
    SourceNodes(Any) As LongInt
    NativeProcedures(Any) As LongInt
    NativeReceivers(Any) As LongInt
    NativeArguments(Any) As LongInt
End Type

Private Function UdtCompareRead(ByVal RowIndex As LongInt, ByRef Binding As UdtCompareBinding, _
    ByRef Index As UdtCompareIndex, ByRef FailureText As String) As Integer
    Dim As String Prefix = "string-compare-contract:", PropertyName = Schema27Value(RowIndex, 3)
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Left(PropertyName, Len(Prefix)) <> Prefix OrElse _
       FblintParseSemanticInteger(Mid(PropertyName, Len(Prefix) + 1), Binding.BindingId) = 0 OrElse _
       Binding.BindingId < 1 OrElse Binding.BindingId > UBound(Index.PropertyRows) Then
        FailureText = "UDT comparison binding identity is invalid": Return 0
    End If
    Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
    If Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "UDT comparison payload is invalid": Return 0
    End If
    Dim As Integer StartPosition = 1
    For Position As Integer = 0 To 13
        Dim As Integer EndPosition = InStr(StartPosition, Payload, Chr(9))
        If Position = 13 Then
            If EndPosition Then FailureText = "UDT comparison has extra fields": Return 0
            EndPosition = Len(Payload) + 1
        ElseIf EndPosition = 0 Then
            FailureText = "UDT comparison is incomplete": Return 0
        End If
        Dim As String FieldText = Mid(Payload, StartPosition, EndPosition - StartPosition)
        Select Case Position
        Case 9: Binding.StatusText = FieldText
        Case 13: Binding.ModeText = FieldText
        Case Else
            If FblintParseSemanticInteger(FieldText, Binding.Values(Position)) = 0 OrElse Binding.Values(Position) < 0 Then
                FailureText = "UDT comparison integer is invalid": Return 0
            End If
        End Select
        StartPosition = EndPosition + 1
    Next Position
    If Binding.Values(0) <> 1 OrElse Binding.Values(1) = 0 OrElse Binding.Values(2) = 0 OrElse Binding.Values(4) = 0 OrElse _
       Binding.Values(7) = 0 OrElse Binding.Values(11) > 1 OrElse Binding.Values(12) > 1 OrElse _
       Schema20Choice(Binding.StatusText, "|selected|inaccessible|no-overload|no-match|ambiguous|") = 0 OrElse _
       Schema20Choice(Binding.ModeText, "|default|byval|byref|bydesc|other|") = 0 Then
        FailureText = "UDT comparison contract is invalid": Return 0
    End If
    Dim As SemanticExpressionFact ReceiverFact, ArgumentFact
    Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Binding.BindingId)))
    If SemanticExpressionRead(Binding.Values(1), ReceiverFact) = 0 OrElse SemanticExpressionRead(Binding.Values(2), ArgumentFact) = 0 OrElse _
       ReceiverFact.Identity <> Schema27Number(RowIndex, 2) OrElse ReceiverFact.Dtype <> Binding.Values(3) OrElse _
       ReceiverFact.SubtypeId <> Binding.Values(4) OrElse ReceiverFact.PointerDepth <> 0 OrElse ReceiverFact.Primitive <> "type" OrElse _
       ArgumentFact.Dtype <> Binding.Values(5) OrElse ArgumentFact.SubtypeId <> Binding.Values(6) OrElse _
       ReceiverFact.ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse ArgumentFact.ModuleOrdinal <> ReceiverFact.ModuleOrdinal OrElse _
       Schema27Rows(BindingRow).ModuleOrdinal <> ReceiverFact.ModuleOrdinal OrElse Schema27Number(BindingRow, 1) <> Binding.Values(7) OrElse _
       Index.Receivers(Binding.BindingId) <> Binding.Values(1) OrElse Index.Arguments(Binding.BindingId) <> Binding.Values(2) Then
        FailureText = "UDT comparison source ownership is invalid": Return 0
    End If
    Dim As String CompareText = LTrim(Str(Binding.Values(7))), EqualityText = LTrim(Str(Binding.Values(8)))
    If UCase(Schema27Value(Schema27Find("T", CompareText), 2)) <> "COMPARE" OrElse _
       Schema27Number(Schema27Find("F", CompareText), 4) <> 1 OrElse Schema27Find("G", CompareText, "-1") = 0 Then
        FailureText = "UDT comparison method signature is invalid": Return 0
    End If
    If Binding.Values(8) = 0 Then
        If Binding.StatusText = "selected" OrElse Binding.StatusText = "inaccessible" OrElse Binding.Values(11) OrElse Binding.Values(12) Then
            FailureText = "UDT comparison failure carries a selected operator": Return 0
        End If
    Else
        Dim As LongInt FunctionRow = Schema27Find("F", EqualityText)
        If (Binding.StatusText <> "selected" AndAlso Binding.StatusText <> "inaccessible") OrElse _
           Schema27Value(FunctionRow, 2) <> "operator" OrElse Schema27Value(FunctionRow, 10) <> "equal" OrElse _
           Schema27Number(FunctionRow, 4) <> 2 OrElse Schema27Find("G", EqualityText, "-1") Then
            FailureText = "UDT comparison equality signature is invalid": Return 0
        End If
    End If
    Return -1
End Function

Private Function UdtCompareBuild(ByRef Index As UdtCompareIndex, ByRef Calls As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), ModuleCount = Schema27Count("M")
    If BindingCount > 1000000 OrElse ModuleCount > 4096 Then FailureText = "UDT comparison identity budget exceeded": Return 0
    ReDim Index.PropertyRows(0 To BindingCount): ReDim Index.Receivers(0 To BindingCount): ReDim Index.Arguments(0 To BindingCount)
    ReDim Index.NativeProcedures(0 To BindingCount)
    ReDim Index.NativeReceivers(0 To BindingCount): ReDim Index.NativeArguments(0 To BindingCount)
    ReDim Index.SourceBindings(0 To Schema27RowCount): ReDim Index.SourceNodes(0 To Schema27RowCount)
    Dim As LongInt NativeBindings()
    ReDim NativeBindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Schema27Value(RowIndex, 3) = "binding" Then
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If BindingId < 1 OrElse BindingId > BindingCount Then FailureText = "UDT comparison edge binding is invalid": Return 0
            If RoleText = "source-binding" AndAlso Schema27Value(RowIndex, 1) = "node" Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                If NodeId < 1 OrElse NodeId > UBound(NativeBindings) OrElse NativeBindings(NodeId) Then
                    FailureText = "UDT comparison native binding is duplicated": Return 0
                End If
                NativeBindings(NodeId) = BindingId
                If ContractNodes(NodeId).ClassId = 9 Then
                    Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
                    Index.NativeProcedures(BindingId) = ProcedureId
                    Dim As String ProcedureText = LTrim(Str(ProcedureId))
                    Dim As LongInt ThisFormal = Schema27Find("G", ProcedureText, "-1"), OtherFormal
                    If ThisFormal > 0 Then
                        OtherFormal = Schema27Find("G", ProcedureText, "0")
                    Else
                        ThisFormal = Schema27Find("G", ProcedureText, "0")
                        OtherFormal = Schema27Find("G", ProcedureText, "1")
                    End If
                    Dim As LongInt ArgumentNode = ContractNodes(NodeId).RightId
                    For Position As Integer = 0 To 1
                        If ArgumentNode <= 0 Then Exit For
                        If ContractNodes(ArgumentNode).ClassId <> 22 Then Exit For
                        If ContractNodes(ArgumentNode).SymbolId = Schema27Number(ThisFormal, 2) Then Index.NativeReceivers(BindingId) = ArgumentNode
                        If ContractNodes(ArgumentNode).SymbolId = Schema27Number(OtherFormal, 2) Then Index.NativeArguments(BindingId) = ArgumentNode
                        ArgumentNode = ContractNodes(ArgumentNode).RightId
                    Next Position
                    If ArgumentNode <> 0 Then Index.NativeReceivers(BindingId) = 0: Index.NativeArguments(BindingId) = 0
                End If
            ElseIf RoleText = "string-compare-receiver" OrElse RoleText = "string-compare-argument" Then
                If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Number(RowIndex, 6) <> 0 Then
                    FailureText = "UDT comparison original edge is invalid": Return 0
                End If
                If RoleText = "string-compare-receiver" Then
                    If Index.Receivers(BindingId) Then FailureText = "UDT comparison receiver edge is duplicated": Return 0
                    Index.Receivers(BindingId) = Schema27Number(RowIndex, 2)
                Else
                    If Index.Arguments(BindingId) Then FailureText = "UDT comparison argument edge is duplicated": Return 0
                    Index.Arguments(BindingId) = Schema27Number(RowIndex, 2)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt PreviousNode = Index.SourceNodes(ExpressionRow)
            Dim As Integer NewArgument = (ContractNodes(NodeId).ClassId = 22), PreviousArgument
            If PreviousNode > 0 Then PreviousArgument = (ContractNodes(PreviousNode).ClassId = 22)
            If PreviousNode = 0 OrElse PreviousNode = NodeId OrElse (NewArgument AndAlso PreviousArgument = 0) Then
                Index.SourceNodes(ExpressionRow) = NodeId
            ElseIf PreviousArgument = 0 OrElse NewArgument Then
                Index.SourceNodes(ExpressionRow) = -1
            End If
            Dim As LongInt Slot = Calls.RowToNode(Schema27Find("N", LTrim(Str(NodeId))))
            For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
                WorkLeft -= 1
                If WorkLeft < 0 OrElse Slot = 0 Then Exit For
                Dim As LongInt ClassId = Schema27Number(Calls.Nodes(Slot).RowIndex, 4)
                If ClassId = 9 Then Exit For
                If ClassId <> 5 AndAlso ClassId <> 20 Then Slot = 0: Exit For
                Slot = Calls.Nodes(Slot).LeftSlot
                If Depth = SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1
            Next Depth
            If Slot > 0 Then
                Dim As LongInt CallNode = Schema27Number(Calls.Nodes(Slot).RowIndex, 1), BindingId = NativeBindings(CallNode)
                If BindingId > 0 Then
                    If Index.SourceBindings(ExpressionRow) = 0 OrElse Index.SourceBindings(ExpressionRow) = BindingId Then
                        Index.SourceBindings(ExpressionRow) = BindingId
                    Else
                        Index.SourceBindings(ExpressionRow) = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt DeclaredCounts(), ActualCounts()
    Dim As UByte CountSeen()
    ReDim DeclaredCounts(0 To ModuleCount): ReDim ActualCounts(0 To ModuleCount): ReDim CountSeen(0 To ModuleCount)
    Dim As String CountPrefix = "string-compare-contract-count:", Prefix = "string-compare-contract:"
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(PropertyName, Len(Prefix)) = Prefix Then
            Dim As UdtCompareBinding Binding
            If UdtCompareRead(RowIndex, Binding, Index, FailureText) = 0 Then Return 0
            If Index.PropertyRows(Binding.BindingId) Then FailureText = "UDT comparison property is duplicated": Return 0
            Index.PropertyRows(Binding.BindingId) = RowIndex: ActualCounts(ModuleOrdinal) += 1
        ElseIf Left(PropertyName, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt RecordedModule
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse CountSeen(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Mid(PropertyName, Len(CountPrefix) + 1), RecordedModule) = 0 OrElse RecordedModule <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), DeclaredCounts(ModuleOrdinal)) = 0 OrElse _
               DeclaredCounts(ModuleOrdinal) < 0 OrElse DeclaredCounts(ModuleOrdinal) > 1000000 Then
                FailureText = "UDT comparison module count is invalid": Return 0
            End If
            CountSeen(ModuleOrdinal) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "string-compare-contract-inputs") = 0 OrElse _
           CountSeen(ModuleOrdinal) = 0 OrElse DeclaredCounts(ModuleOrdinal) <> ActualCounts(ModuleOrdinal) Then
            FailureText = "UDT comparison observation coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        If (Index.Receivers(BindingId) OrElse Index.Arguments(BindingId)) AndAlso Index.PropertyRows(BindingId) = 0 Then
            FailureText = "UDT comparison source edge has no observation": Return 0
        End If
    Next BindingId
    Return (WorkLeft >= 0)
End Function

Private Function UdtCompareParameterMatch(ByVal FirstRow As LongInt, ByVal SecondRow As LongInt) As Integer
    If FirstRow = 0 OrElse SecondRow = 0 Then Return 0
    Dim As LongInt FirstType = Schema27Find("T", Schema27Value(FirstRow, 2)), SecondType = Schema27Find("T", Schema27Value(SecondRow, 2))
    ' Const qualification changes only the view. Matching base datatype,
    ' nominal subtype and passing mode avoids introducing other conversions,
    ' object copies, constructor selections or narrowed numeric domains.
    Return ((Schema27Number(FirstType, 6) And &H1FF) = (Schema27Number(SecondType, 6) And &H1FF) AndAlso _
        Schema27Number(FirstType, 7) = Schema27Number(SecondType, 7) AndAlso Schema27Value(FirstRow, 4) = Schema27Value(SecondRow, 4))
End Function

Private Function UdtCompareStable(ByVal ExpressionId As LongInt, ByVal FormalId As LongInt, ByVal ArgumentNode As LongInt, ByRef Index As UdtCompareIndex, _
    ByRef Values As RepeatedValueContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    Dim As String SourceKey = RepeatedSourceKey(ExpressionRow, Values, WorkLeft)
    ' Scalar value inputs can use the source purity proof. An aggregate also
    ' needs persistent native storage, even when all IIf arms are pure.
    If Len(SourceKey) AndAlso Schema27Number(ExpressionRow, 14) = 0 Then Return -1
    ' The physical binding owns the final formal arguments. This also covers
    ' defaults and inherited virtual THIS conversions, whose original E need
    ' not survive as a generic source-expression link after lowering.
    Dim As LongInt NodeId = ArgumentNode
    If NodeId <= 0 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId = 22 Then
        If ContractNodes(NodeId).SymbolId <> FormalId Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    End If
    If NodeId <= 0 Then Return 0
    If ContainerSubscriptPersistentReceiver(NodeId, WorkLeft) = 0 Then Return 0
    If Len(SourceKey) Then Return -1
    Dim As String NativeKey = ArrayGuardReceiverKey(NodeId, WorkLeft)
    If Len(NativeKey) = 0 OrElse ContainerSubscriptPersistentReceiver(NodeId, WorkLeft) = 0 Then Return 0
    Return -1
End Function

Private Function UdtCompareClassify(ByRef InputFact As SemanticExpressionFact, ByRef Index As UdtCompareIndex, _
    ByRef Values As RepeatedValueContext, ByRef CallFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If StringCompareOriginal(InputFact, CallFact, WorkLeft) = 0 Then Return 0
    If CallFact.PointerDepth OrElse CallFact.SubtypeId Then Return 0
    Dim As String Primitive = CallFact.Primitive
    If Primitive <> "boolean" AndAlso ContainerSubscriptIntegerKind(Primitive) = 0 Then Return 0
    Dim As LongInt BindingId = Index.SourceBindings(CallFact.RowIndex)
    If BindingId <= 0 Then Return 0
    Dim As LongInt PropertyRow = Index.PropertyRows(BindingId)
    If PropertyRow = 0 Then Return 0
    Dim As UdtCompareBinding Binding
    If UdtCompareRead(PropertyRow, Binding, Index, FailureText) = 0 Then Return 0
    ' A BYREF result is a scalar dereference with no callee symbol on E.
    ' Its native CALL retains the physical binding checked by the index.
    If CallFact.SymbolId <> Binding.Values(7) Then
        If CallFact.SymbolId <> 0 OrElse CallFact.ClassId <> 20 Then Return 0
    End If
    Dim As LongInt CompareResult = Schema27Find("NT", "symbol", LTrim(Str(Binding.Values(7))), "value")
    If CompareResult = 0 OrElse Schema27Number(CompareResult, 6) OrElse Schema27Number(CompareResult, 5) OrElse _
       Schema27Value(CompareResult, 4) <> CallFact.Primitive Then Return 0
    If Binding.StatusText <> "selected" OrElse Binding.Values(11) = 0 OrElse Binding.Values(12) = 0 OrElse Binding.ModeText <> "default" Then Return 0
    Dim As String QualifiedName
    If DeniedTypeQualifiedName(Binding.Values(4), QualifiedName, WorkLeft) = 0 Then Return 0
    If InStr(";" + Options.CompareEqualityEquivalentTypes + ";", ";" + QualifiedName + ";") = 0 Then Return 0
    Dim As String CompareText = LTrim(Str(Binding.Values(7))), EqualityText = LTrim(Str(Binding.Values(8)))
    Dim As LongInt CompareThis = Schema27Find("G", CompareText, "-1"), CompareArgument = Schema27Find("G", CompareText, "0")
    If Schema27Value(CompareThis, 4) <> "byref" OrElse _
       UdtCompareParameterMatch(CompareThis, Schema27Find("G", EqualityText, "0")) = 0 OrElse _
       UdtCompareParameterMatch(CompareArgument, Schema27Find("G", EqualityText, "1")) = 0 Then Return 0
    Dim As LongInt NativeProcedure = Index.NativeProcedures(BindingId)
    If NativeProcedure <> Binding.Values(7) Then
        ' Virtual dispatch uses a compiler procedure-pointer prototype. Its
        ' explicit first formal is THIS; validate both formal contracts before
        ' accepting its ARG identities as the original method's inputs.
        Dim As String NativeText = LTrim(Str(NativeProcedure))
        Dim As LongInt NativeThis = Schema27Find("G", NativeText, "0"), NativeArgument = Schema27Find("G", NativeText, "1")
        If Schema27Value(Schema27Find("F", NativeText), 2) <> "procedure-pointer" OrElse _
           UdtCompareParameterMatch(CompareThis, NativeThis) = 0 OrElse _
           UdtCompareParameterMatch(CompareArgument, NativeArgument) = 0 Then Return 0
        CompareThis = NativeThis: CompareArgument = NativeArgument
    End If
    Dim As LongInt ResultType = Schema27Find("NT", "symbol", EqualityText, "value")
    Primitive = Schema27Value(ResultType, 4)
    If ResultType = 0 OrElse Schema27Number(ResultType, 6) OrElse Schema27Number(ResultType, 5) OrElse _
       (Primitive <> "boolean" AndAlso ContainerSubscriptIntegerKind(Primitive) = 0) Then Return 0
    If UdtCompareStable(Binding.Values(1), Schema27Number(CompareThis, 2), Index.NativeReceivers(BindingId), Index, Values, WorkLeft) = 0 OrElse _
       UdtCompareStable(Binding.Values(2), Schema27Number(CompareArgument, 2), Index.NativeArguments(BindingId), Index, Values, WorkLeft) = 0 Then Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_string_compare_contracts.bi
