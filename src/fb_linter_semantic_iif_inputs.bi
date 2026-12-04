' Project: fb-linter compiler integration
' File: fb_linter_semantic_iif_inputs.bi
' Purpose: Validate original compiler-owned IIf condition and result arms.
' Responsibilities: Complete occurrences, ordered identities and module closure.
' This file intentionally does NOT recover argument roles from source spans.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_IIF_INPUTS_BI
#Define FB_LINTER_SEMANTIC_IIF_INPUTS_BI

Type IifExpressionInput
    PropertyRow As LongInt
    ExpressionRow As LongInt
    ConditionRow As LongInt
    TrueRow As LongInt
    FalseRow As LongInt
End Type

Function IifExpressionInputsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-iif-inputs"), 3) = "available"
End Function

' A separate occurrence marker keeps a missing operand property observable,
' even when folding turns the completed IIf into an ordinary constant.
Function IndexIifExpressionInputs(Inputs() As IifExpressionInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    Dim As Long Slots()
    Dim As UByte Marked()
    ReDim Slots(0 To Schema27RowCount): ReDim Marked(0 To Schema27RowCount)
    ReDim Inputs(0 To Schema27Count("K"))
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "original-iif-inputs" Then
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Slots(ExpressionRow) <> 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               IifExpressionInputsAvailable(ModuleOrdinal) = 0 OrElse FblintTsvFieldCount(Payload) <> 3 Then Return 0
            Dim As String StatementId = Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 2)), 3)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementId)
            If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("STE", StatementId), 3) <> "parsed" Then Return 0
            Dim As LongInt ArgumentRows(0 To 2), PreviousId
            For Ordinal As Integer = 0 To 2
                Dim As String ArgumentText = FblintTsvField(Payload, Ordinal)
                Dim As LongInt ArgumentId
                If Schema20Decimal(ArgumentText, 0) = 0 OrElse FblintParseSemanticInteger(ArgumentText, ArgumentId) = 0 Then Return 0
                If ArgumentId <= PreviousId OrElse ArgumentId >= Schema27Number(ExpressionRow, 1) Then Return 0
                ArgumentRows(Ordinal) = Schema27Subject("expression", ArgumentText)
                If ArgumentRows(Ordinal) = 0 OrElse Schema27Rows(ArgumentRows(Ordinal)).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("OWN", "expression", ArgumentText), 3) <> StatementId Then Return 0
                PreviousId = ArgumentId
            Next Ordinal
            InputCount += 1
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .ExpressionRow = ExpressionRow
                .ConditionRow = ArgumentRows(0): .TrueRow = ArgumentRows(1): .FalseRow = ArgumentRows(2)
            End With
            Slots(ExpressionRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "parsed-iif" Then
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse OwnerRow = 0 OrElse ExpressionRow = 0 Then Return 0
            If Schema27Number(OwnerRow, 3) <> 8 OrElse Slots(ExpressionRow) = 0 OrElse Marked(ExpressionRow) OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        If Marked(Inputs(Slot).ExpressionRow) = 0 Then Return 0
    Next Slot
    Return -1
End Function

Function Schema27ValidateIifInputs() As Integer
    Dim As IifExpressionInput Inputs()
    Dim As LongInt InputCount
    Return IndexIifExpressionInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_iif_inputs.bi
