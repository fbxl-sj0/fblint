' Project: fb-linter regression tests
' File: test_iif_inputs_reader.bas
' Purpose: Exercise original IIf operands through the production native reader.
' Responsibilities: Complete indexing, missing evidence and source freshness.
' This file intentionally does NOT implement an alternate conditional analyzer.

Dim As String IifModelPath = Command(1), IifMode = Command(2), IifTypes(), IifFailureText
Dim As LongInt IifIds(), IifCount, IifExpected = ValLng(Command(3))
Dim As IifExpressionInput IifInputs()
InitializeOptions
If FblintValidateSchema27Metadata(IifModelPath, IifTypes(), IifIds()) = 0 Then
    If IifMode = "reject-model" Then Print "Original IIf reject-model passed": End 0
    Print "Original IIf model rejected: "; Schema27Failure: End 2
End If
If IifMode = "reject-model" Then Print "Original IIf malformed model accepted": End 1
If IndexIifExpressionInputs(IifInputs(), IifCount) = 0 Then End 2
If IifCount <> IifExpected Then Print "Original IIf unexpected count: "; IifCount: End 1
If IifMode = "valid" OrElse IifMode = "missing-capability" OrElse IifMode = "expression-budget" OrElse IifMode = "source-revision" Then
    Dim As CompilerConditionalFrame IifFrames()
    Dim As BooleanReplayStatement IifStatements()
    Dim As BooleanReplayNode IifNodes()
    Dim As LongInt IifStatementCount, IifNodeCount
    If IndexBooleanReplayFrame(IifStatements(), IifStatementCount, IifNodes(), IifNodeCount, IifFailureText, 0) = 0 Then End 2
    If IifMode = "missing-capability" Then
        Dim As LongInt CapabilityRow = Schema27Find("CAP", "1", "original-iif-inputs")
        If CapabilityRow = 0 Then End 1
        Schema27Rows(CapabilityRow).KeyText = "fixture-missing-capability"
    ElseIf IifMode = "expression-budget" Then
        Schema27TagCounts(Schema27Tag("E")) = BOOLEAN_MODEL_EXPRESSION_LIMIT + 1
    End If
    Dim As Integer IifIndexed = IndexCompilerConditionals(IifFrames(), IifStatements(), IifStatementCount, 0, IifFailureText)
    If IifMode = "valid" Then
        If IifIndexed = 0 Then Print IifFailureText: End 1
        Dim As LongInt IifIndexedCount
        For IifSlot As LongInt = 1 To IifCount
            With IifInputs(IifSlot)
                Dim As LongInt IifIdentity = Schema27Number(.ExpressionRow, 1)
                If IifFrames(IifIdentity).IsIIf Then
                    IifIndexedCount += 1
                    If IifFrames(IifIdentity).ArgumentCount <> 3 OrElse _
                       IifFrames(IifIdentity).ArgumentRows(2) <> .ConditionRow OrElse _
                       IifFrames(IifIdentity).ArgumentRows(1) <> .TrueRow OrElse _
                       IifFrames(IifIdentity).ArgumentRows(0) <> .FalseRow Then End 1
                ElseIf Schema27Value(Schema27Find("LOC", "expression", Schema27Value(.ExpressionRow, 1), "range"), 11) = "mapped" Then
                    End 1
                End If
            End With
        Next IifSlot
        If IifIndexedCount = 0 Then End 1
    Else
        If IifIndexed OrElse Len(IifFailureText) = 0 Then End 1
        If IifMode = "missing-capability" AndAlso InStr(IifFailureText, "unavailable") = 0 Then End 1
        If IifMode = "expression-budget" AndAlso InStr(IifFailureText, "budget exceeded") = 0 Then End 1
        If IifMode = "source-revision" AndAlso InStr(IifFailureText, "revision") = 0 Then End 1
    End If
End If
Print "Original IIf "; IifMode; " passed; inputs="; IifCount
End 0
' end of test_iif_inputs_reader.bas
