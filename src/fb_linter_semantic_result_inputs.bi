' Project: fb-linter compiler result input reader
' File: fb_linter_semantic_result_inputs.bi
' Purpose: Validate accepted function result writes before ABI lowering.
' Responsibilities: Statement ownership, input forms and per-body count closure.
' This file intentionally does NOT infer result writes from source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_RESULT_INPUTS_BI
#Define FB_LINTER_SEMANTIC_RESULT_INPUTS_BI

Const RESULT_INPUT_PREFIX As String = "function-result-input:"
Type FunctionResultInput
    PropertyRow As LongInt
    ProcedureId As LongInt
    StatementRow As LongInt
    ExpressionId As LongInt
    VariableId As LongInt
    StyleText As String
    ReferenceForm As String
End Type

' Read one already identified result property with the same ownership checks
' used by the full closure reader. Local policies can query actual result
' writes without allocating a string-bearing entry for every schema row.
Function ReadFunctionResultInput(ByVal RowIndex As LongInt, ByRef ResultInput As FunctionResultInput, _
    ByRef WorkLeft As LongInt) As Integer
    ResultInput.PropertyRow = 0
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "K" Then Return 0
    Dim As String KeyText = Schema27Value(RowIndex, 3)
    If Left(KeyText, Len(RESULT_INPUT_PREFIX)) <> RESULT_INPUT_PREFIX Then Return 0
    Dim As LongInt StatementId, ExpressionId, VariableId
    Dim As String Payload = Schema27Value(RowIndex, 4)
    Dim As LongInt Cost = CLngInt(Len(Payload)) + Len(KeyText)
    If WorkLeft < 0 Then Return 0
    If Cost > WorkLeft Then WorkLeft = -1: Return 0
    WorkLeft -= Cost
    If Schema27Value(RowIndex, 1) <> "symbol" OrElse FblintTsvFieldCount(Payload) <> 4 OrElse _
       AssignmentInputDecimal(Mid(KeyText, Len(RESULT_INPUT_PREFIX) + 1), 1, StatementId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, ExpressionId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 3), 0, VariableId) = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
    Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(RowIndex, 2))
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If StatementRow = 0 OrElse ProcedureRow = 0 Then Return 0
    If Schema27Value(StatementRow, 4) <> Schema27Value(RowIndex, 2) OrElse _
       Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(ProcedureRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "function-result-inputs"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
    With ResultInput
        .ProcedureId = Schema27Number(RowIndex, 2): .StatementRow = StatementRow
        .ExpressionId = ExpressionId: .VariableId = VariableId
        .StyleText = FblintTsvField(Payload, 0): .ReferenceForm = FblintTsvField(Payload, 1)
        If Schema20Choice(.StyleText, "|return|assignment|") = 0 OrElse _
           Schema20Choice(.ReferenceForm, "|value|reference|pointer|") = 0 Then Return 0
        If (Schema27Number(ProcedureRow, 6) = 0) <> (.ReferenceForm = "value") Then Return 0
        If .ExpressionId > 0 Then
            Dim As LongInt ExpressionRow = Schema27Subject("expression", LTrim(Str(.ExpressionId)))
            If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        End If
        If .VariableId > 0 Then
            Dim As LongInt VariableRow = Schema27Subject("symbol", LTrim(Str(.VariableId)))
            If VariableRow = 0 OrElse Schema27Number(VariableRow, 3) <> 1 OrElse _
               Schema27Rows(VariableRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        End If
    End With
    ResultInput.PropertyRow = RowIndex
    Return -1
End Function

Function IndexFunctionResultInputs(Inputs() As FunctionResultInput) As Integer
    ReDim Inputs(0 To Schema27RowCount)
    Dim As Long Counts(), Operations()
    ReDim Counts(0 To Schema27RowCount), Operations(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(RESULT_INPUT_PREFIX)) = RESULT_INPUT_PREFIX Then
            Dim As FunctionResultInput Current
            If ReadFunctionResultInput(RowIndex, Current, WorkLeft) = 0 Then Return 0
            If Inputs(Current.StatementRow).PropertyRow <> 0 Then Return 0
            Inputs(Current.StatementRow) = Current
            Counts(Schema27Find("F", LTrim(Str(Current.ProcedureId)))) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String OperationText = Schema27Value(RowIndex, 2)
        If Left(OperationText, Len("function-result-")) = "function-result-" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            If StatementRow = 0 Then Return 0
            If Inputs(StatementRow).PropertyRow = 0 OrElse Operations(StatementRow) <> 0 OrElse _
               OperationText <> "function-result-" + Inputs(StatementRow).StyleText OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then Return 0
            Operations(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Inputs(Slot).PropertyRow > 0 AndAlso Operations(Slot) = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "function-result-inputs"), 3) = "available" Then
            Dim As String ProcedureText = Schema27Value(RowIndex, 1)
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            Dim As LongInt CountRow = Schema27Find("K", "symbol", ProcedureText, "function-result-input-count")
            Dim As LongInt ExpectedCount
            If CountRow = 0 OrElse ProcedureRow = 0 Then Return 0
            If AssignmentInputDecimal(Schema27Value(CountRow, 4), 0, ExpectedCount) = 0 OrElse _
               Schema27Rows(CountRow).ModuleOrdinal <> ModuleOrdinal OrElse Counts(ProcedureRow) <> ExpectedCount Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateFunctionResultInputs() As Integer
    Dim As FunctionResultInput Inputs()
    Return IndexFunctionResultInputs(Inputs())
End Function

#EndIf
' end of fb_linter_semantic_result_inputs.bi
