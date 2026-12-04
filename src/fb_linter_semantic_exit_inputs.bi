' Project: fb-linter compiler exit input reader
' File: fb_linter_semantic_exit_inputs.bi
' Purpose: Validate accepted explicit routine exits and their actual targets.
' Responsibilities: Statement operations, routine exit labels and body counts.
' This file intentionally does NOT infer exits from source keywords.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXIT_INPUTS_BI
#Define FB_LINTER_SEMANTIC_EXIT_INPUTS_BI

Function IndexExplicitProcedureExits(Inputs() As Long) As Integer
    ReDim Inputs(0 To Schema27RowCount)
    Dim As Long Counts(), Operations()
    ReDim Counts(0 To Schema27RowCount), Operations(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("procedure-exit-input:")) = "procedure-exit-input:" Then
            Dim As LongInt StatementId, TargetId
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               AssignmentInputDecimal(Mid(KeyText, Len("procedure-exit-input:") + 1), 1, StatementId) = 0 OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 1, TargetId) = 0 Then Return 0
            Dim As String ProcedureText = Schema27Value(RowIndex, 2)
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt ExitRow = Schema27Alias(Schema27Key("procedure-exit-label", ProcedureText))
            If StatementRow = 0 OrElse ProcedureRow = 0 OrElse ExitRow = 0 Then Return 0
            If Inputs(StatementRow) <> 0 OrElse Schema27Value(StatementRow, 4) <> ProcedureText OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(ProcedureRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-exit-inputs"), 3) <> "available" OrElse _
               Schema27Number(ExitRow, 4) <> TargetId OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
            Inputs(StatementRow) = CLng(RowIndex): Counts(ProcedureRow) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "procedure-explicit-exit" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            If StatementRow = 0 Then Return 0
            If Inputs(StatementRow) = 0 OrElse Operations(StatementRow) <> 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Operations(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Inputs(Slot) > 0 AndAlso Operations(Slot) = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-exit-inputs"), 3) = "available" Then
            Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(RowIndex, 1))
            Dim As LongInt CountRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "procedure-exit-input-count")
            Dim As LongInt Expected
            If CountRow = 0 OrElse ProcedureRow = 0 Then Return 0
            If AssignmentInputDecimal(Schema27Value(CountRow, 4), 0, Expected) = 0 OrElse _
               Schema27Rows(CountRow).ModuleOrdinal <> ModuleOrdinal OrElse Counts(ProcedureRow) <> Expected Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateExplicitProcedureExits() As Integer
    Dim As Long Inputs()
    Return IndexExplicitProcedureExits(Inputs())
End Function

#EndIf
' end of fb_linter_semantic_exit_inputs.bi
