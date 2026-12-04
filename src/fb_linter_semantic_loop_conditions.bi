' Project: fb-linter compiler integration
' File: fb_linter_semantic_loop_conditions.bi
' Purpose: Validate original WHILE and DO/LOOP condition observations.
' Responsibilities: Complete grammar receipts, owner closure and folded inputs.
' This file intentionally does NOT reconstruct predicates from branch nodes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_LOOP_CONDITIONS_BI
#Define FB_LINTER_SEMANTIC_LOOP_CONDITIONS_BI

' FBC 1.20.4 core/fbint.bi lexer identities, also retained in accepted ST.
Const SCHEMA27_LOOP_WHILE_TOKEN As LongInt = 273
Const SCHEMA27_LOOP_DO_TOKEN As LongInt = 278
Const SCHEMA27_LOOP_END_TOKEN As LongInt = 279

Function Schema27LoopConditionStatement(ByRef PropertyText As String) As String
    If Left(PropertyText, 20) = "loop-condition-kind:" Then Return Mid(PropertyText, 21)
    If Left(PropertyText, 26) = "loop-condition-expression:" Then Return Mid(PropertyText, 27)
    Return ""
End Function

Function Schema27ValidateLoopCondition(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "symbol" Then Return 0
    Dim As String StatementText = Schema27LoopConditionStatement(Fields(3))
    If Len(StatementText) = 0 OrElse Schema20Decimal(StatementText, 0) = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    Dim As LongInt OwnerRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt KindRow = Schema27Find("K", "symbol", Fields(2), "loop-condition-kind:" + StatementText)
    Dim As LongInt InputRow = Schema27Find("K", "symbol", Fields(2), "loop-condition-expression:" + StatementText)
    If StatementRow = 0 OrElse OwnerRow = 0 OrElse KindRow = 0 OrElse InputRow = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Number(OwnerRow, 3) <> 3 OrElse Schema27Value(StatementRow, 4) <> Fields(2) OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(KindRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" Then Return 0
    Dim As LongInt EndingRow = Schema27Find("STE", StatementText)
    If Schema27Value(EndingRow, 2) <> "compound" OrElse Schema27Value(EndingRow, 3) <> "parsed" Then Return 0
    Dim As String KindText = Schema27Value(KindRow, 4)
    Dim As LongInt TokenValue
    Select Case KindText
    Case "while": TokenValue = SCHEMA27_LOOP_WHILE_TOKEN
    Case "do", "do-while", "do-until": TokenValue = SCHEMA27_LOOP_DO_TOKEN
    Case "loop", "loop-while", "loop-until": TokenValue = SCHEMA27_LOOP_END_TOKEN
    Case Else: Return 0
    End Select
    If Schema27Number(StatementRow, 9) <> TokenValue Then Return 0
    Dim As String ExpressionText = Schema27Value(InputRow, 4)
    If Schema20Decimal(ExpressionText, 0) = 0 Then Return 0
    If KindText = "do" OrElse KindText = "loop" Then Return (ExpressionText = "0")
    Dim As LongInt ExpressionRow = Schema27Subject("expression", ExpressionText)
    If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("OWN", "expression", ExpressionText), 3) <> StatementText Then Return 0
    Return -1
End Function

Function Schema27ValidateLoopConditionCoverage() As Integer
    Dim As UByte Marked()
    Dim As LongInt OpeningBlocks(), ClosingBlocks()
    ReDim Marked(0 To Schema27RowCount)
    ReDim OpeningBlocks(0 To Schema27RowCount): ReDim ClosingBlocks(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If KindText = "while" OrElse KindText = "do" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If StatementRow = 0 OrElse OpeningBlocks(StatementRow) <> 0 Then Return 0
            OpeningBlocks(StatementRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 5) = "do" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If StatementRow = 0 OrElse ClosingBlocks(StatementRow) <> 0 Then Return 0
            ClosingBlocks(StatementRow) = BlockRow
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "loop-condition" Then
            Dim As String StatementText = Schema27Value(RowIndex, 6)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt InputRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "loop-condition-expression:" + StatementText)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               StatementRow = 0 OrElse InputRow = 0 OrElse Marked(StatementRow) Then Return 0
            If Schema27Value(InputRow, 4) <> Schema27Value(RowIndex, 4) OrElse Schema27Value(InputRow, 4) = "0" OrElse _
               Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Dim As LongInt TokenValue = Schema27Number(RowIndex, 9)
        Dim As String StatementText = Schema27Value(RowIndex, 1), OwnerText = Schema27Value(RowIndex, 4)
        Dim As LongInt EndingRow = Schema27Find("STE", StatementText)
        If (TokenValue = SCHEMA27_LOOP_WHILE_TOKEN OrElse TokenValue = SCHEMA27_LOOP_DO_TOKEN OrElse TokenValue = SCHEMA27_LOOP_END_TOKEN) AndAlso _
           Schema27Value(EndingRow, 2) = "compound" AndAlso Schema27Value(EndingRow, 3) = "parsed" AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "loop-condition-inputs"), 3) = "available" Then
            Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-expression:" + StatementText)
            Dim As LongInt KindRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-kind:" + StatementText)
            If InputRow = 0 OrElse KindRow = 0 Then Return 0
            If Marked(RowIndex) <> Abs(Schema27Value(InputRow, 4) <> "0") Then Return 0
            Dim As LongInt BlockRow = IIf(TokenValue = SCHEMA27_LOOP_END_TOKEN, ClosingBlocks(RowIndex), OpeningBlocks(RowIndex))
            If BlockRow = 0 OrElse Schema27Value(BlockRow, 4) <> OwnerText Then Return 0
            If TokenValue = SCHEMA27_LOOP_WHILE_TOKEN Then
                If Schema27Value(BlockRow, 5) <> "while" Then Return 0
            ElseIf Schema27Value(BlockRow, 5) <> "do" Then
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_loop_conditions.bi
