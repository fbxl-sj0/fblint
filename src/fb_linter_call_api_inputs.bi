' Project: fb-linter
' File: fb_linter_call_api_inputs.bi
' Purpose: Read compiler-selected calls and original positional inputs.
' Responsibilities: Formal ownership, original atoms and native report sites.
' This file intentionally does NOT parse caller text or infer argument order.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CALL_API_INPUTS_BI
#Define FB_LINTER_CALL_API_INPUTS_BI
#Include Once "fb_linter_parameter_api_index.bi"

' EX preserves operations already folded away. Parser predecessors describe
' provenance; inspect their operations before accepting a simple atom.
Private Function CallApiAtom(ByVal ExpressionRow As LongInt, ByVal AllowGroups As Integer, _
    PreviousRows() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt Visits
    Do While ExpressionRow > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > Schema27Count("E") OrElse ExpressionRow > Schema27RowCount Then
            FailureText = "API original input chain exceeds work budget": Return 0
        End If
        Dim As String Identity = Schema27Value(ExpressionRow, 1)
        Dim As LongInt Operands = Schema27Find("EX", Identity)
        If Operands > 0 Then
            If AllowGroups = 0 OrElse Schema27Value(Operands, 2) <> "group" Then Return 0
            ExpressionRow = Schema27Find("E", Schema27Value(Operands, 4))
            If ExpressionRow = 0 Then FailureText = "API grouped input is unavailable"
            Continue Do
        End If
        If PreviousRows(ExpressionRow) > 0 Then
            Dim As LongInt Previous = PreviousRows(ExpressionRow)
            If Previous = 0 Then FailureText = "API original input predecessor is unavailable": Return 0
            If Schema27Number(Previous, 1) >= Schema27Number(ExpressionRow, 1) Then
                FailureText = "API original input predecessor is cyclic": Return 0
            End If
            ExpressionRow = Previous
            Continue Do
        End If
        Return ExpressionRow
    Loop
    Return 0
End Function

Private Function CallApiInputName(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, PreviousRows() As LongInt) As String
    ExpressionRow = CallApiAtom(ExpressionRow, -1, PreviousRows(), WorkLeft, FailureText)
    If ExpressionRow = 0 Then Return ""
    Dim As String Identity = Schema27Value(ExpressionRow, 1)
    Dim As LongInt SymbolId, PropertyRow = Schema27Find("K", "expression", Identity, "bound-value-symbol")
    If PropertyRow = 0 Then
        If Schema27Value(Schema27Find("K", "expression", Identity, "constant-atom-kind"), 4) <> "named-constant" Then Return ""
        PropertyRow = Schema27Find("K", "expression", Identity, "constant-symbol")
    End If
    If PropertyRow = 0 Then FailureText = "API named input lacks its symbol receipt": Return ""
    SymbolId = Schema27Number(PropertyRow, 4)
    If SymbolId < 1 Then FailureText = "API original argument symbol identity is invalid": Return ""
    ' The original S receipt owns this resolved spelling. Constant names need
    ' not participate in the consumer's retained typed-storage symbol table.
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolRow = 0 Then FailureText = "API original argument symbol is unavailable": Return ""
    Return UCase(Schema27Value(SymbolRow, 2))
End Function

Private Function CallApiBooleanLiteral(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, PreviousRows() As LongInt) As LongInt
    ' FBC parses Probe(True) as a grouped sole SUB argument. Grouping preserves
    ' the literal's identity in both optional-call and explicit-group forms;
    ' casts and Boolean operations remain distinct parsed EX operations.
    ExpressionRow = CallApiAtom(ExpressionRow, -1, PreviousRows(), WorkLeft, FailureText)
    If ExpressionRow > 0 Then
        If Schema27Value(Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), _
            "constant-atom-kind"), 4) = "boolean-literal" Then Return ExpressionRow
    End If
    Return 0
End Function

' ARG chains follow the ABI, rather than source order. Every ARG names its
' selected formal. Hidden receivers, omitted/default inputs and the shared
' variadic tail marker are distinct compiler roles.
Private Function CallApiArguments(ByVal CallId As LongInt, ByVal ProcedureId As LongInt, _
    ByRef Context As ParameterApiIndex, Inputs() As LongInt, SourceInputs() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
    ReDim Inputs(0 To Count)
    ' Virtual pointer signatures pass the copied THIS slot explicitly at zero.
    ' The static method's own G interface identifies THIS as a hidden receiver.
    Dim As LongInt ActualProcedureId = ProcedureId, ReceiverOffset, SourceSlots()
    If ContractNodes(CallId).CallKind = "virtual" Then
        ActualProcedureId = ContractNodes(CallId).SymbolId
        If ActualProcedureId < 1 OrElse ActualProcedureId > UBound(ContractSymbols) Then
            FailureText = "API virtual signature identity is unavailable": Return 0
        End If
        If ContractSymbols(ProcedureId).ReceiverParameterId > 0 Then ReceiverOffset = 1
        If ReceiverOffset <> 1 OrElse ContractSymbols(ActualProcedureId).ProcedureKind <> "procedure-pointer" OrElse _
           ContractSymbols(ActualProcedureId).ExplicitCount <> Count + ReceiverOffset Then
            FailureText = "API virtual signature disagrees with its static interface": Return 0
        End If
        WorkLeft -= Count
        If WorkLeft < 0 Then FailureText = "API virtual interface exceeds work budget": Return 0
        ReDim SourceSlots(0 To Count)
        Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
        Do While Slot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "API virtual formal mapping exceeds work budget": Return 0
            SourceSlots(ContractParameters(Slot - 1).Ordinal) = Slot
            Slot = ContractParameters(Slot - 1).NextParameter
        Loop
    End If
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId, Visits
    Do While ArgumentId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse Visits > UBound(ContractNodes) Then
            FailureText = "API argument chain is invalid or exceeds work budget": Return 0
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 Then FailureText = "API call argument is not a compiler ARG": Return 0
            Dim As LongInt ParameterId = .SymbolId
            If ParameterId <> ContractSymbols(ProcedureId).ReceiverParameterId Then
                If ParameterId < 1 OrElse ParameterId > UBound(Context.Slots) Then
                    FailureText = "API selected formal identity is unavailable": Return 0
                End If
                Dim As LongInt Slot = Context.Slots(ParameterId)
                If Slot = 0 OrElse Context.Owners(ParameterId) <> ActualProcedureId Then
                    FailureText = "API argument disagrees with selected procedure": Return 0
                End If
                Dim As LongInt Ordinal = ContractParameters(Slot - 1).Ordinal - ReceiverOffset
                If ReceiverOffset Then
                    Dim As LongInt SourceParameterId = ContractSymbols(ProcedureId).ReceiverParameterId
                    Dim As String SourceMode = "byref"
                    If Ordinal >= 0 Then
                        If Ordinal >= Count OrElse SourceSlots(Ordinal) = 0 Then
                            FailureText = "API virtual explicit formal is unavailable": Return 0
                        End If
                        SourceParameterId = ContractParameters(SourceSlots(Ordinal) - 1).SymbolId
                        SourceMode = ContractParameters(SourceSlots(Ordinal) - 1).ModeText
                    End If
                    If ContractParameters(Slot - 1).ModeText <> SourceMode OrElse _
                       ContractSymbols(ParameterId).DataTypeId <> ContractSymbols(SourceParameterId).DataTypeId OrElse _
                       ContractSymbols(ParameterId).SubTypeId <> ContractSymbols(SourceParameterId).SubTypeId Then
                        FailureText = "API virtual formal type disagrees with static interface": Return 0
                    End If
                    If Ordinal < 0 Then ArgumentId = .RightId: Continue Do
                End If
                If ContractParameters(Slot - 1).ModeText <> "vararg" Then
                    If Ordinal < 0 OrElse Ordinal >= Count Then FailureText = "API explicit argument ordinal is invalid": Return 0
                    Dim As LongInt InputProperty = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression")
                    If InputProperty > 0 Then
                        If Inputs(Ordinal) > 0 Then FailureText = "API selected formal has repeated inputs": Return 0
                        Inputs(Ordinal) = Schema27Find("E", Schema27Value(InputProperty, 4))
                        If Inputs(Ordinal) = 0 Then FailureText = "API original call input is unavailable": Return 0
                    ElseIf SourceInputs(ArgumentId) Then
                        FailureText = "API original argument lacks its selected input receipt": Return 0
                    End If
                End If
            End If
            ArgumentId = .RightId
        End With
    Loop
    Return -1
End Function

Private Function CallApiCallSite(ByRef RootPath As String, ByVal CallId As LongInt, _
    Bindings() As LongInt, ByRef Site As FormalSpanFinding, ByRef FailureText As String) As Integer
    Site.Path = RootPath: Site.LineNumber = 0: Site.ColumnNumber = 1
    ' Written callees retain their selected binding range. Macro calls use
    ' native statement ownership and the macro invocation's physical anchor;
    ' the spelling at that anchor does not establish the selected callee.
    If Bindings(CallId) = 0 Then
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(CallId)))
        If OwnerRow = 0 Then Return 1
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow = 0 Then FailureText = "API source call owner is unavailable": Return 0
        EmptyBodyReportSite RootPath, StatementRow, Site.Path, Site.LineNumber, Site.ColumnNumber
        Return -1
    End If
    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(Bindings(CallId))), "range")
    If LocationRow = 0 Then
        FailureText = "API source call range is unavailable": Return 0
    End If
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value( _
        Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3))
    ' Logical remaps retain a selected call but do not establish physical
    ' coordinates. Keep its opened source owner and publish an unlocated site.
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        If FileRow > 0 Then Site.Path = Schema27Value(FileRow, 2)
        Return -1
    End If
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "API call reporting range is invalid": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

#EndIf
' end of fb_linter_call_api_inputs.bi
