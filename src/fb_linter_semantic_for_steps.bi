' Project: fb-linter compiler integration
' File: fb_linter_semantic_for_steps.bi
' Purpose: Validate numerical FOR steps before counter conversion.
' Responsibilities: Complete pairs, counter ownership and original expression IDs.
' This file intentionally does NOT infer loop direction from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FOR_STEPS_BI
#Define FB_LINTER_SEMANTIC_FOR_STEPS_BI

' FBC symb.bi: the source counter is a variable, including lowered formals.
Const SCHEMA27_FOR_VARIABLE_CLASS As LongInt = 1
Const SCHEMA27_FOR_ENUM_CLASS As LongInt = 9

Function Schema27ScalarForCounter(ByVal SymbolRow As LongInt) As Integer
    If Schema27Number(SymbolRow, 3) <> SCHEMA27_FOR_VARIABLE_CLASS Then Return 0
    If (Schema27Number(SymbolRow, 4) And &H1FF) = 10 Then
        Return (Schema27Number(Schema27Subject("symbol", Schema27Value(SymbolRow, 5)), 3) = SCHEMA27_FOR_ENUM_CLASS)
    End If
    If Schema27Number(SymbolRow, 5) <> 0 Then Return 0
    Dim As Integer PrimitiveClass = Schema27NumericPrimitiveClass(Schema27Number(SymbolRow, 4), Schema27Rows(SymbolRow).ModuleOrdinal)
    Return (PrimitiveClass = 1 OrElse PrimitiveClass = 2)
End Function

Function Schema27ValidateForStep(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As String StatementText
    If Left(Fields(3), 18) = "for-step-explicit:" Then
        StatementText = Mid(Fields(3), 19)
    ElseIf Left(Fields(3), 20) = "for-step-expression:" Then
        StatementText = Mid(Fields(3), 21)
    Else
        Return 0
    End If
    Dim As LongInt SymbolRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If Fields(1) <> "symbol" OrElse Schema20Decimal(StatementText, 0) = 0 OrElse _
       Schema27ScalarForCounter(SymbolRow) = 0 OrElse StatementRow = 0 OrElse _
       Schema27Number(StatementRow, 9) <> 281 OrElse _
       Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    ' 281 is the producer's FB_TK_FOR. The counter receipt belongs to this
    ' accepted FOR statement, even when the same variable controls other loops.
    Dim As LongInt CounterRow = Schema27Find("K", "symbol", Fields(2), "for-counter:" + StatementText)
    Dim As LongInt FlagRow = Schema27Find("K", "symbol", Fields(2), "for-step-explicit:" + StatementText)
    Dim As LongInt InputRow = Schema27Find("K", "symbol", Fields(2), "for-step-expression:" + StatementText)
    If CounterRow = 0 OrElse FlagRow = 0 OrElse InputRow = 0 Then Return 0
    Dim As String ExplicitText = Schema27Value(FlagRow, 4)
    Dim As String InputText = Schema27Value(InputRow, 4)
    If Schema20Choice(ExplicitText, "|0|1|") = 0 OrElse Schema20Decimal(InputText, 0) = 0 Then Return 0
    If (ExplicitText = "0" AndAlso InputText <> "0") OrElse (ExplicitText = "1" AndAlso InputText = "0") Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If (Schema27Number(SymbolRow, 4) And &H1FF) = 10 AndAlso _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "enum-for-step-inputs"), 3) <> "available" Then Return 0
    If Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(CounterRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(FlagRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) Then Return 0
    If ExplicitText = "1" Then
        Dim As LongInt ExpressionRow = Schema27Subject("expression", InputText)
        If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        If Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
    End If
    Return -1
End Function

Function Schema27ValidateForStepCoverage() As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As String SymbolText = Schema27Value(RowIndex, 2)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt CounterRow = Schema27Subject("symbol", SymbolText)
            Dim As Integer HasEnumCoverage = (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "enum-for-step-inputs"), 3) = "available")
            If Schema27ScalarForCounter(CounterRow) AndAlso ((Schema27Number(CounterRow, 4) And &H1FF) <> 10 OrElse HasEnumCoverage) AndAlso _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-step-inputs"), 3) = "available" Then
                Dim As String StatementText = Mid(Schema27Value(RowIndex, 3), 13)
                If Schema27Find("K", "symbol", SymbolText, "for-step-explicit:" + StatementText) = 0 OrElse _
                   Schema27Find("K", "symbol", SymbolText, "for-step-expression:" + StatementText) = 0 Then Return 0
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-step-sites"), 3) = "available" Then
                    Dim As LongInt SiteRow = Schema27Find("LOC", "statement", StatementText, "for-step")
                    Dim As String ExplicitText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "for-step-explicit:" + StatementText), 4)
                    If ExplicitText = "1" Then
                        Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementText, "for-step")
                        If SiteRow = 0 AndAlso MacroRow = 0 Then Return 0
                        If SiteRow > 0 AndAlso Schema27Rows(SiteRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                        If MacroRow > 0 AndAlso Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                    ElseIf SiteRow > 0 OrElse Schema27Find("MR", "statement", StatementText, "for-step") > 0 Then
                        Return 0
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_for_steps.bi
