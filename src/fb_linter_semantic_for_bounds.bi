' Project: fb-linter compiler integration
' File: fb_linter_semantic_for_bounds.bi
' Purpose: Validate original scalar FOR start and limit inputs.
' Responsibilities: Pair coverage, accepted counter ownership and module closure.
' This file intentionally does NOT compute ranges or reconstruct FOR headers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FOR_BOUNDS_BI
#Define FB_LINTER_SEMANTIC_FOR_BOUNDS_BI

Function Schema27ValidateForBound(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As String StatementText
    If Left(Fields(3), 21) = "for-start-expression:" Then
        StatementText = Mid(Fields(3), 22)
    ElseIf Left(Fields(3), 21) = "for-limit-expression:" Then
        StatementText = Mid(Fields(3), 22)
    Else
        Return 0
    End If
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As LongInt CounterRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If Fields(1) <> "symbol" OrElse Schema20Decimal(StatementText, 0) = 0 OrElse _
       Schema27ScalarForCounter(CounterRow) = 0 OrElse StatementRow = 0 OrElse _
       Schema27Number(StatementRow, 9) <> 281 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-bound-inputs"), 3) <> "available" Then Return 0
    Dim As LongInt OwnershipRow = Schema27Find("K", "symbol", Fields(2), "for-counter:" + StatementText)
    Dim As LongInt StartRow = Schema27Find("K", "symbol", Fields(2), "for-start-expression:" + StatementText)
    Dim As LongInt LimitRow = Schema27Find("K", "symbol", Fields(2), "for-limit-expression:" + StatementText)
    If OwnershipRow = 0 OrElse StartRow = 0 OrElse LimitRow = 0 Then Return 0
    If Schema27Rows(CounterRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(OwnershipRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StartRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(LimitRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(4))
    If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("OWN", "expression", Fields(4)), 3) <> StatementText Then Return 0
    Return -1
End Function

Function Schema27ValidateForStepSelection(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As String StatementText
    If Left(Fields(3), 24) = "for-step-selected-dtype:" Then
        StatementText = Mid(Fields(3), 25)
    ElseIf Left(Fields(3), 29) = "for-step-selected-expression:" Then
        StatementText = Mid(Fields(3), 30)
    Else
        Return 0
    End If
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As LongInt CounterRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If Fields(1) <> "symbol" OrElse Schema20Decimal(StatementText, 0) = 0 OrElse _
       Schema27ScalarForCounter(CounterRow) = 0 OrElse StatementRow = 0 OrElse _
       Schema27Number(StatementRow, 9) <> 281 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-selected-steps"), 3) <> "available" Then Return 0
    Dim As LongInt OwnershipRow = Schema27Find("K", "symbol", Fields(2), "for-counter:" + StatementText)
    Dim As LongInt TypeRow = Schema27Find("K", "symbol", Fields(2), "for-step-selected-dtype:" + StatementText)
    Dim As LongInt InputRow = Schema27Find("K", "symbol", Fields(2), "for-step-selected-expression:" + StatementText)
    If OwnershipRow = 0 OrElse TypeRow = 0 OrElse InputRow = 0 Then Return 0
    If Schema27Rows(CounterRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(OwnershipRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) Then Return 0
    Dim As String TypeText = Schema27Value(TypeRow, 4), InputText = Schema27Value(InputRow, 4)
    If Schema20Decimal(TypeText, 0) = 0 OrElse Schema20Decimal(InputText, 0) = 0 Then Return 0
    Dim As Integer PrimitiveClass = Schema27NumericPrimitiveClass(Schema27Number(TypeRow, 4), ModuleOrdinal)
    If PrimitiveClass <> 1 AndAlso PrimitiveClass <> 2 AndAlso (Schema27Number(TypeRow, 4) And &H1FF) <> 10 Then Return 0
    ' STEP keeps its input signedness while taking the counter's storage width.
    Dim As LongInt CounterWidthRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Schema27Number(CounterRow, 4) And &H1FF)))
    Dim As LongInt SelectedWidthRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Schema27Number(TypeRow, 4) And &H1FF)))
    If CounterWidthRow = 0 OrElse SelectedWidthRow = 0 OrElse _
       Schema27Value(CounterWidthRow, 4) <> Schema27Value(SelectedWidthRow, 4) Then Return 0
    Dim As String ExplicitText = Schema27Value(Schema27Find("K", "symbol", Fields(2), "for-step-explicit:" + StatementText), 4)
    If InputText = "0" Then
        ' Wide STEP conversion can lower to a runtime operation even when
        ' its original input is constant. The absent selected expression
        ' remains unknown; it does not establish an implicit value of one.
        If Schema27Number(SelectedWidthRow, 4) = 16 Then Return -1
        If ExplicitText <> "1" Then Return 0
        Dim As String OriginalText = Schema27Value(Schema27Find("K", "symbol", Fields(2), "for-step-expression:" + StatementText), 4)
        Return (Schema27Find("C", "expression", OriginalText) = 0)
    End If
    Dim As LongInt ExpressionRow = Schema27Subject("expression", InputText)
    If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Number(ExpressionRow, 8) <> 16 OrElse Schema27Value(ExpressionRow, 12) <> TypeText OrElse _
       Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", InputText)
    If Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|float64-bits|") = 0 Then Return 0
    If ExplicitText = "0" Then
        If Schema27Value(ValueRow, 3) = "float64-bits" Then
            If Schema27Value(ValueRow, 4) <> "0x3FF0000000000000" Then Return 0
        ElseIf Schema27Value(ValueRow, 4) <> "1" Then
            Return 0
        End If
    End If
    Return -1
End Function

Function Schema27ValidateForBoundCoverage() As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As String CounterText = Schema27Value(RowIndex, 2)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27ScalarForCounter(Schema27Subject("symbol", CounterText)) Then
                Dim As String StatementText = Mid(Schema27Value(RowIndex, 3), 13)
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-bound-inputs"), 3) = "available" Then
                    If Schema27Find("K", "symbol", CounterText, "for-start-expression:" + StatementText) = 0 OrElse _
                       Schema27Find("K", "symbol", CounterText, "for-limit-expression:" + StatementText) = 0 Then Return 0
                End If
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-selected-steps"), 3) = "available" Then
                    If Schema27Find("K", "symbol", CounterText, "for-step-selected-dtype:" + StatementText) = 0 OrElse _
                       Schema27Find("K", "symbol", CounterText, "for-step-selected-expression:" + StatementText) = 0 Then Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_for_bounds.bi
