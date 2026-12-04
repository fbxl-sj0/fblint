' Project: fb-linter collection emptiness inputs
' File: fb_linter_collection_empty_inputs.bi
' Purpose: Join accessor lookup observations to their original call bindings.
' Responsibilities: Complete query sets, receiver identity and native arguments.
' This file intentionally does NOT assert a library's emptiness semantics.
#Ifndef FB_LINTER_COLLECTION_EMPTY_INPUTS_BI
#Define FB_LINTER_COLLECTION_EMPTY_INPUTS_BI

' FB_PROCATTRIB_RETURNBYREF in exported procedure attributes.
Const COLLECTION_EMPTY_PROC_BYREF As LongInt = &H800

Type CollectionEmptyQuery
    Values(0 To 11) As LongInt
    StatusText As String
    BindingId As LongInt
    GetterOrdinal As Integer
End Type

Type CollectionEmptyIndex
    Properties(Any) As LongInt
    Receivers(Any) As LongInt
    SourceBindings(Any) As LongInt
    ByrefResults(Any) As UByte
    NativeProcedures(Any) As LongInt
    NativeReceivers(Any) As LongInt
End Type

Private Function CollectionEmptyName(ByVal Ordinal As Integer) As String
    Select Case Ordinal
    Case 0: Return "EMPTY"
    Case 1: Return "ISEMPTY"
    Case 2: Return "IS_EMPTY"
    End Select
    Return ""
End Function

Private Function CollectionEmptyArgumentFact(ByVal ArgumentNode As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef FailureText As String) As Integer
    Dim As String NodeText = LTrim(Str(ArgumentNode))
    Dim As LongInt PropertyRow = Schema27Find("K", "node", NodeText, "call-argument-expression")
    If PropertyRow = 0 Then Return 0
    Dim As LongInt ExpressionId
    If FblintParseSemanticInteger(Schema27Value(PropertyRow, 4), ExpressionId) = 0 OrElse ExpressionId <= 0 OrElse _
       SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       Fact.ModuleOrdinal <> Schema27Rows(PropertyRow).ModuleOrdinal Then
        FailureText = "collection argument source receipt is invalid": Return 0
    End If
    Return -1
End Function

Private Function CollectionEmptyPayloadRead(ByVal RowIndex As LongInt, ByRef Query As CollectionEmptyQuery, _
    ByRef FailureText As String) As Integer
    Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
    If Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "collection emptiness payload is invalid": Return 0
    End If
    Dim As Integer StartPosition = 1
    For Position As Integer = 0 To 11
        Dim As Integer EndPosition = InStr(StartPosition, Payload, Chr(9))
        If Position = 11 Then
            If EndPosition Then FailureText = "collection emptiness has extra fields": Return 0
            EndPosition = Len(Payload) + 1
        ElseIf EndPosition = 0 Then
            FailureText = "collection emptiness payload is incomplete": Return 0
        End If
        Dim As String FieldText = Mid(Payload, StartPosition, EndPosition - StartPosition)
        If Position = 6 Then
            Query.StatusText = FieldText
        ElseIf FblintParseSemanticInteger(FieldText, Query.Values(Position)) = 0 OrElse Query.Values(Position) < 0 Then
            FailureText = "collection emptiness integer is invalid": Return 0
        End If
        StartPosition = EndPosition + 1
    Next Position
    If Query.Values(0) <> 1 OrElse Query.Values(1) = 0 OrElse Query.Values(2) = 0 OrElse Query.Values(4) = 0 OrElse _
       Query.Values(8) > 1 OrElse Query.Values(11) > 1 OrElse _
       Schema20Choice(Query.StatusText, "|selected|inaccessible|no-member|lookup-ambiguous|not-callable|ambiguous|no-match|") = 0 Then
        FailureText = "collection emptiness query values are invalid": Return 0
    End If
    Return -1
End Function

Private Function CollectionEmptyQueryRead(ByVal RowIndex As LongInt, ByRef Query As CollectionEmptyQuery, _
    ByRef Index As CollectionEmptyIndex, ByRef FailureText As String) As Integer
    Dim As String Prefix = "collection-empty-method:", PropertyName = Schema27Value(RowIndex, 3)
    Dim As Integer Separator = InStr(Len(Prefix) + 1, PropertyName, ":")
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Left(PropertyName, Len(Prefix)) <> Prefix OrElse Separator = 0 Then
        FailureText = "collection emptiness query key is invalid": Return 0
    End If
    If FblintParseSemanticInteger(Mid(PropertyName, Len(Prefix) + 1, Separator - Len(Prefix) - 1), Query.BindingId) = 0 OrElse _
       Query.BindingId < 1 OrElse Query.BindingId > UBound(Index.Receivers) Then
        FailureText = "collection emptiness binding is invalid": Return 0
    End If
    Query.GetterOrdinal = -1
    For Ordinal As Integer = 0 To 2
        If Mid(PropertyName, Separator + 1) = CollectionEmptyName(Ordinal) Then Query.GetterOrdinal = Ordinal
    Next Ordinal
    If Query.GetterOrdinal < 0 Then FailureText = "collection emptiness getter name is invalid": Return 0
    If CollectionEmptyPayloadRead(RowIndex, Query, FailureText) = 0 Then Return 0
    Dim As SemanticExpressionFact Receiver
    Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Query.BindingId)))
    If SemanticExpressionRead(Query.Values(1), Receiver) = 0 OrElse Receiver.Identity <> Schema27Number(RowIndex, 2) OrElse _
       Receiver.Dtype <> Query.Values(3) OrElse Receiver.SubtypeId <> Query.Values(2) OrElse _
       Receiver.PointerDepth <> 0 OrElse Receiver.Primitive <> "type" OrElse _
       Receiver.ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Rows(BindingRow).ModuleOrdinal <> Receiver.ModuleOrdinal OrElse Schema27Number(BindingRow, 1) <> Query.Values(4) OrElse _
       Index.Receivers(Query.BindingId) <> Receiver.Identity Then
        FailureText = "collection emptiness receiver ownership is invalid": Return 0
    End If
    Dim As String CalleeText = LTrim(Str(Query.Values(4))), GetterText = LTrim(Str(Query.Values(5)))
    Dim As String CalleeName = UCase(Schema27Value(Schema27Find("T", CalleeText), 2))
    Dim As LongInt CalleeRow = Schema27Find("F", CalleeText)
    If Schema27Value(CalleeRow, 2) = "operator" AndAlso Schema27Value(CalleeRow, 10) = "length" Then
        If Schema27Number(CalleeRow, 4) <> 1 OrElse Schema27Find("G", CalleeText, "0") = 0 OrElse Schema27Find("G", CalleeText, "-1") Then
            FailureText = "collection emptiness LEN signature is invalid": Return 0
        End If
    ElseIf Schema20Choice(CalleeName, "|SIZE|LENGTH|LEN|COUNT|") = 0 OrElse _
           Schema27Number(CalleeRow, 4) <> 0 OrElse Schema27Find("G", CalleeText, "-1") = 0 Then
        FailureText = "collection emptiness size signature is invalid": Return 0
    End If
    If Query.Values(5) = 0 Then
        If Query.StatusText = "selected" OrElse Query.StatusText = "inaccessible" OrElse Query.Values(8) OrElse _
           Query.Values(9) OrElse Query.Values(10) OrElse Query.Values(11) Then
            FailureText = "collection emptiness failure carries a getter": Return 0
        End If
    Else
        Dim As LongInt FunctionRow = Schema27Find("F", GetterText)
        Dim As LongInt GetterSymbol = Schema27Find("T", GetterText)
        If (Query.StatusText <> "selected" AndAlso Query.StatusText <> "inaccessible") OrElse _
           UCase(Schema27Value(GetterSymbol, 2)) <> CollectionEmptyName(Query.GetterOrdinal) OrElse _
           FunctionRow = 0 OrElse Schema27Number(GetterSymbol, 6) <> Query.Values(9) OrElse Schema27Number(GetterSymbol, 7) <> Query.Values(10) OrElse _
           Query.Values(11) <> IIf((Schema27Number(GetterSymbol, 11) And COLLECTION_EMPTY_PROC_BYREF) <> 0, 1, 0) Then
            FailureText = "collection emptiness getter identity is invalid": Return 0
        End If
    End If
    Return -1
End Function

Private Function CollectionEmptyIndexBuild(ByRef Index As CollectionEmptyIndex, ByRef Calls As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), ModuleCount = Schema27Count("M")
    If BindingCount > 250000 OrElse ModuleCount > 4096 Then FailureText = "collection emptiness identity budget exceeded": Return 0
    ReDim Index.Properties(0 To BindingCount * 3 + 2): ReDim Index.Receivers(0 To BindingCount)
    ReDim Index.NativeProcedures(0 To BindingCount): ReDim Index.NativeReceivers(0 To BindingCount)
    ReDim Index.SourceBindings(0 To Schema27RowCount): ReDim Index.ByrefResults(0 To Schema27RowCount)
    Dim As LongInt NativeBindings()
    ReDim NativeBindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "binding" Then
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If BindingId < 1 OrElse BindingId > BindingCount Then FailureText = "collection emptiness edge binding is invalid": Return 0
            Dim As String RoleText = Schema27Value(RowIndex, 5)
            If RoleText = "source-binding" AndAlso Schema27Value(RowIndex, 1) = "node" Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                If NodeId < 1 OrElse NodeId > UBound(NativeBindings) OrElse NativeBindings(NodeId) Then
                    FailureText = "collection emptiness native binding is duplicated": Return 0
                End If
                NativeBindings(NodeId) = BindingId
                If ContractNodes(NodeId).ClassId = 9 Then
                    Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
                    Index.NativeProcedures(BindingId) = ProcedureId
                    Dim As String ProcedureText = LTrim(Str(ProcedureId))
                    Dim As LongInt ThisFormal = Schema27Find("G", ProcedureText, "-1")
                    If ThisFormal = 0 Then ThisFormal = Schema27Find("G", ProcedureText, "0")
                    Dim As LongInt ArgumentNode = ContractNodes(NodeId).RightId
                    If ArgumentNode > 0 Then
                        If ContractNodes(ArgumentNode).ClassId = 22 AndAlso ContractNodes(ArgumentNode).RightId = 0 AndAlso _
                           ContractNodes(ArgumentNode).SymbolId = Schema27Number(ThisFormal, 2) Then Index.NativeReceivers(BindingId) = ArgumentNode
                    End If
                End If
            ElseIf RoleText = "collection-size-receiver" Then
                If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Number(RowIndex, 6) <> 0 OrElse Index.Receivers(BindingId) Then
                    FailureText = "collection emptiness receiver edge is invalid": Return 0
                End If
                Index.Receivers(BindingId) = Schema27Number(RowIndex, 2)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt Slot = Calls.RowToNode(Schema27Find("N", Schema27Value(RowIndex, 2)))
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
                Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1), BindingId = NativeBindings(NodeId)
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

    ' The producer records BYREF result bindings before the optimizer can
    ' discard the dereference. Check the selected procedure and ownership
    ' before using that relationship as a source call.
    Dim As UByte SeenByref()
    ReDim SeenByref(0 To Schema27RowCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "byref-result-binding" Then
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "binding" OrElse _
               Schema27Number(RowIndex, 6) <> 0 Then
                FailureText = "collection BYREF result edge is malformed": Return 0
            End If
            Dim As String RefExpression = Schema27Value(RowIndex, 2), RefBinding = Schema27Value(RowIndex, 4)
            Dim As LongInt RefExpressionRow = Schema27Find("E", RefExpression), RefBindingRow = Schema27Find("B", RefBinding)
            Dim As LongInt RefId = ValLng(RefBinding)
            If RefId <= 0 OrElse RefId > BindingCount OrElse RefExpressionRow = 0 OrElse RefBindingRow = 0 Then
                FailureText = "collection BYREF result binding is invalid": Return 0
            End If
            If SeenByref(RefExpressionRow) Then
                FailureText = "collection BYREF result edge is duplicated": Return 0
            End If
            SeenByref(RefExpressionRow) = 1
            If Index.Receivers(RefId) > 0 Then
                Dim As String RefSymbol = Schema27Value(RefBindingRow, 1)
                Dim As LongInt RefProcedure = Schema27Find("F", RefSymbol), RefSymbolRow = Schema27Find("T", RefSymbol)
                Dim As LongInt RefExpressionOwner = Schema27Find("OWN", "expression", RefExpression)
                Dim As LongInt RefBindingOwner = Schema27Find("OWN", "binding", RefBinding)
                If RefProcedure = 0 OrElse RefSymbolRow = 0 OrElse RefExpressionOwner = 0 OrElse RefBindingOwner = 0 Then
                    FailureText = "collection BYREF result metadata is incomplete": Return 0
                End If
                If Schema27Rows(RefExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Rows(RefBindingRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Value(RefExpressionRow, 10) <> "dereference" OrElse _
                   Schema27Value(RefExpressionRow, 11) <> "builtin" OrElse _
                   Schema27Number(RefProcedure, 6) <> 1 OrElse _
                   Schema27Number(RefExpressionRow, 12) <> Schema27Number(RefSymbolRow, 6) OrElse _
                   Schema27Value(RefExpressionOwner, 3) <> Schema27Value(RefBindingOwner, 3) OrElse _
                   Schema27Value(RefExpressionRow, 3) <> Schema27Value(RefBindingRow, 4) OrElse _
                   Schema27Number(RefBindingRow, 5) < Schema27Number(RefExpressionRow, 4) OrElse _
                   Schema27Number(RefBindingRow, 7) > Schema27Number(RefExpressionRow, 6) Then
                    FailureText = "collection BYREF result provenance is invalid": Return 0
                End If
                If Schema27Number(RefBindingRow, 5) = Schema27Number(RefExpressionRow, 4) AndAlso _
                   Schema27Number(RefBindingRow, 6) < Schema27Number(RefExpressionRow, 5) Then
                    FailureText = "collection BYREF result begins outside its expression": Return 0
                End If
                If Schema27Number(RefBindingRow, 7) = Schema27Number(RefExpressionRow, 6) AndAlso _
                   Schema27Number(RefBindingRow, 8) > Schema27Number(RefExpressionRow, 7) Then
                    FailureText = "collection BYREF result ends outside its expression": Return 0
                End If
                If Index.SourceBindings(RefExpressionRow) = 0 OrElse Index.SourceBindings(RefExpressionRow) = RefId Then
                    Index.SourceBindings(RefExpressionRow) = RefId
                    Index.ByrefResults(RefExpressionRow) = 1
                Else
                    Index.SourceBindings(RefExpressionRow) = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt DeclaredCounts(), ActualCounts()
    Dim As UByte CountSeen()
    ReDim DeclaredCounts(0 To ModuleCount): ReDim ActualCounts(0 To ModuleCount): ReDim CountSeen(0 To ModuleCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3), CountPrefix = "collection-empty-query-count:"
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(PropertyName, 24) = "collection-empty-method:" Then
            Dim As CollectionEmptyQuery Query
            If CollectionEmptyQueryRead(RowIndex, Query, Index, FailureText) = 0 Then Return 0
            Dim As LongInt PropertySlot = Query.BindingId * 3 + Query.GetterOrdinal
            If Index.Properties(PropertySlot) Then FailureText = "collection emptiness query is duplicated": Return 0
            Index.Properties(PropertySlot) = RowIndex: ActualCounts(ModuleOrdinal) += 1
        ElseIf Left(PropertyName, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt RecordedModule
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse CountSeen(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Mid(PropertyName, Len(CountPrefix) + 1), RecordedModule) = 0 OrElse RecordedModule <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), DeclaredCounts(ModuleOrdinal)) = 0 OrElse _
               DeclaredCounts(ModuleOrdinal) < 0 OrElse DeclaredCounts(ModuleOrdinal) > 1000000 Then
                FailureText = "collection emptiness module count is invalid": Return 0
            End If
            CountSeen(ModuleOrdinal) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "collection-empty-method-inputs") = 0 OrElse CountSeen(ModuleOrdinal) = 0 OrElse _
           DeclaredCounts(ModuleOrdinal) <> ActualCounts(ModuleOrdinal) Then
            FailureText = "collection emptiness observation coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        For Ordinal As Integer = 0 To 2
            If (Index.Properties(BindingId * 3 + Ordinal) > 0) <> (Index.Receivers(BindingId) > 0) Then
                FailureText = "collection emptiness receiver query set is incomplete": Return 0
            End If
        Next Ordinal
    Next BindingId
    Return (WorkLeft >= 0)
End Function

#EndIf
' end of fb_linter_collection_empty_inputs.bi
