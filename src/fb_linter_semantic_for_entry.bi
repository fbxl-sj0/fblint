' Project: fb-linter compiler integration
' File: fb_linter_semantic_for_entry.bi
' Purpose: Validate the compiler's selected scalar FOR entry decision.
' Responsibilities: Accepted counter ownership, module identity and full coverage.
' This file intentionally does NOT repeat counter conversions or comparisons.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FOR_ENTRY_BI
#Define FB_LINTER_SEMANTIC_FOR_ENTRY_BI

Function Schema27ValidateForEntry(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As String StatementText = Mid(Fields(3), 18)
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As LongInt CounterRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    Dim As LongInt OwnerRow = Schema27Find("K", "symbol", Fields(2), "for-counter:" + StatementText)
    If Fields(1) <> "symbol" OrElse Schema20Decimal(StatementText, 0) = 0 OrElse _
       Schema27ScalarForCounter(CounterRow) = 0 OrElse StatementRow = 0 OrElse OwnerRow = 0 OrElse _
       Schema27Number(StatementRow, 9) <> 281 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-entry-results"), 3) <> "available" Then Return 0
    If Fields(4) <> "skip" AndAlso Fields(4) <> "enter" AndAlso Fields(4) <> "unknown" Then Return 0
    If Schema27Rows(CounterRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) Then Return 0
    Dim As String InputPrefixes(0 To 2) = {"for-start-expression:", "for-limit-expression:", "for-step-selected-expression:"}
    Dim As Integer ConstantInputs = -1
    For InputIndex As Integer = 0 To 2
        Dim As String InputText = Schema27Value(Schema27Find("K", "symbol", Fields(2), InputPrefixes(InputIndex) + StatementText), 4)
        Dim As LongInt ValueRow = Schema27Find("C", "expression", InputText)
        If Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|float64-bits|") = 0 Then ConstantInputs = 0
    Next InputIndex
    If (Fields(4) <> "unknown") <> (ConstantInputs <> 0) Then Return 0
    Return -1
End Function

Function Schema27ValidateForEntryCoverage() As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As String CounterText = Schema27Value(RowIndex, 2)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27ScalarForCounter(Schema27Subject("symbol", CounterText)) AndAlso _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-entry-results"), 3) = "available" Then
                If Schema27Find("K", "symbol", CounterText, "for-entry-result:" + Mid(Schema27Value(RowIndex, 3), 13)) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_for_entry.bi
