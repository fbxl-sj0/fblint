' Project: fb-linter native FOR ownership
' File: fb_linter_semantic_for_counters.bi
' Purpose: Associate each accepted FOR statement with its actual counter symbol.
' Responsibilities: Complete observations, sparse identities and bounded lookups.
' This file intentionally does NOT parse headers, evaluate steps or infer termination.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FOR_COUNTERS_BI
#Define FB_LINTER_SEMANTIC_FOR_COUNTERS_BI
#Include Once "fb_linter_semantic_native_comparisons.bi"

Const SEMANTIC_FOR_TOKEN As LongInt = 281 ' FB_TK_FOR in the accepted compiler grammar.

Function SemanticForCounterBuild(Counters() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByRef MissingCapabilities As Integer) As Integer
    MissingCapabilities = 0
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse _
       Schema27RowCount > SEMANTIC_COMPARISON_ROW_LIMIT OrElse _
       Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT Then
        FailureText = "FOR counter ownership is unavailable or exceeds its limit": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("M")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "FOR capability budget exceeded", FailureText) = 0 Then Return 0
        Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "for-counter-identities"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "statement-opening-tokens"), 3) <> "available" Then
            MissingCapabilities = -1
            FailureText = "FOR counter and opening-token capabilities are required": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Index accepted rows, not the sparse compiler identity space. The array
    ' belongs to this synchronous query and cannot survive a reader reset.
    ReDim Counters(0 To Schema27RowCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "FOR observation budget exceeded", FailureText) = 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 12) = "for-counter:" Then
            Dim As String StatementText = Mid(KeyText, 13), KindText = Schema27Value(RowIndex, 4)
            Dim As LongInt StatementId, CounterId = Schema27Number(RowIndex, 2)
            If FblintParseSemanticInteger(StatementText, StatementId) = 0 OrElse StatementId < 1 OrElse _
               StatementText <> LTrim(Str(StatementId)) OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               (KindText <> "local" AndAlso KindText <> "existing") Then
                FailureText = "FOR counter observation is invalid": Return 0
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt CounterRow = Schema27Subject("symbol", LTrim(Str(CounterId)))
            If StatementRow = 0 OrElse CounterRow = 0 OrElse _
               Schema27Number(StatementRow, 9) <> SEMANTIC_FOR_TOKEN OrElse _
               Schema27Number(CounterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "FOR counter lacks native variable and statement ownership": Return 0
            End If
            If Counters(StatementRow) <> 0 Then FailureText = "FOR counter observation is not unique": Return 0
            Counters(StatementRow) = CounterId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "FOR completeness budget exceeded", FailureText) = 0 Then Return 0
        ' FOR is also accepted as an aggregate member name. Only a compound
        ' parser dispatch owns loop execution and needs a counter observation.
        If Schema27Number(RowIndex, 9) = SEMANTIC_FOR_TOKEN AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "compound" Then
            Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
            If Counters(RowIndex) = 0 OrElse Schema27Value(EndRow, 3) <> "parsed" OrElse _
               Schema27Value(EndRow, 2) <> "compound" Then
                FailureText = "accepted FOR lacks its complete counter observation": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_for_counters.bi
