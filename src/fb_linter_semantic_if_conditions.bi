' Project: fb-linter compiler integration
' File: fb_linter_semantic_if_conditions.bi
' Purpose: Validate original IF and ELSEIF condition observations.
' Responsibilities: Complete grammar coverage, exact roles and owner closure.
' This file intentionally does NOT recover predicates from source or branches.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_IF_CONDITIONS_BI
#Define FB_LINTER_SEMANTIC_IF_CONDITIONS_BI

' FBC 1.20.4 core/fbint.bi token identities, retained in accepted ST records.
Const SCHEMA27_IF_CONDITION_TOKEN As LongInt = 266
Const SCHEMA27_ELSEIF_CONDITION_TOKEN As LongInt = 269

Type IfConditionInput
    PropertyRow As LongInt
    StatementRow As LongInt
    ExpressionRow As LongInt
End Type

Function IndexIfConditionInputs(Inputs() As IfConditionInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    Dim As Long Slots()
    Dim As UByte Marked()
    ReDim Slots(0 To Schema27RowCount): ReDim Marked(0 To Schema27RowCount)
    ReDim Inputs(0 To Schema27Count("K"))
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 13) = "if-condition-" Then
            If Left(PropertyText, 24) <> "if-condition-expression:" Then Return 0
            Dim As String StatementText = Mid(PropertyText, 25)
            If Schema20Decimal(StatementText, 0) = 0 Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As String ExpressionText = Schema27Value(RowIndex, 4)
            If Schema20Decimal(ExpressionText, 0) = 0 Then Return 0
            Dim As LongInt ExpressionRow = Schema27Subject("expression", ExpressionText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse StatementRow = 0 OrElse OwnerRow = 0 OrElse ExpressionRow = 0 Then Return 0
            If Slots(StatementRow) <> 0 OrElse Schema27Number(OwnerRow, 3) <> 3 OrElse _
               Schema27Value(StatementRow, 4) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Dim As LongInt TokenValue = Schema27Number(StatementRow, 9)
            If TokenValue <> SCHEMA27_IF_CONDITION_TOKEN AndAlso TokenValue <> SCHEMA27_ELSEIF_CONDITION_TOKEN Then Return 0
            Dim As LongInt EndingRow = Schema27Find("STE", StatementText)
            If Schema27Value(EndingRow, 2) <> "compound" OrElse Schema27Value(EndingRow, 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("OWN", "expression", ExpressionText), 3) <> StatementText OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "if-condition-inputs"), 3) <> "available" Then Return 0
            InputCount += 1
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .StatementRow = StatementRow: .ExpressionRow = ExpressionRow
            End With
            Slots(StatementRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "if-condition" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 6))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse StatementRow = 0 Then Return 0
            If Slots(StatementRow) = 0 OrElse Marked(StatementRow) Then Return 0
            Dim As LongInt Slot = Slots(StatementRow)
            If Schema27Value(RowIndex, 2) <> Schema27Value(Inputs(Slot).PropertyRow, 2) OrElse _
               Schema27Value(RowIndex, 4) <> Schema27Value(Inputs(Slot).ExpressionRow, 1) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then Return 0
            Marked(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt TokenValue = Schema27Number(RowIndex, 9)
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If (TokenValue = SCHEMA27_IF_CONDITION_TOKEN OrElse TokenValue = SCHEMA27_ELSEIF_CONDITION_TOKEN) AndAlso _
           Schema27Value(EndingRow, 2) = "compound" AndAlso Schema27Value(EndingRow, 3) = "parsed" AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "if-condition-inputs"), 3) = "available" Then
            If Slots(RowIndex) = 0 OrElse Marked(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateIfConditions() As Integer
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    Return IndexIfConditionInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_if_conditions.bi
