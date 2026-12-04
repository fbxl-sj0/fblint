' Project: fb-linter regression tests
' File: test_assignment_input_reader.bas
' Purpose: Exercise the production assignment input contract and private index.
' Responsibilities: Reviewed counts, immutable rows and incomplete live inputs.
' This file intentionally does NOT infer expected operands from source text.

Sub RunAssignmentInputReader()
    Dim As String ModelPath = Command(1), Mode = Mid(Command(2), 8), Types()
    Dim As LongInt Ids(), ExpectedInputs = ValLng(Command(3)), ExpectedStatements = ValLng(Command(4))
    InitializeOptions
    FblintSemanticAuthoritative = -1
    FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
    FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
    If FblintValidateSchema27Metadata(ModelPath, Types(), Ids()) = 0 Then
        If Mode = "reject-model" Then Print "Assignment input reject-model passed": End 0
        Print "Assignment input model rejected: "; Schema27Failure: End 2
    End If
    If Mode = "reject-model" Then Print "Assignment input malformed model accepted": End 1
    Schema27FieldCacheBudget = 0
    Dim As Integer Failure = (Mode <> "valid" AndAlso Mode <> "repeat")
    If Left(Mode, 8) = "missing-" Then
        Dim As String Prefix
        Select Case Mode
        Case "missing-input", "missing-input-pair": Prefix = "assignment-input:"
        Case "missing-count", "missing-zero-count": Prefix = "assignment-count:"
        End Select
        Dim As LongInt RowIndex
        If Len(Prefix) Then
            RowIndex = Schema27First("K")
            Do While RowIndex > 0
                If Left(Schema27Value(RowIndex, 3), Len(Prefix)) = Prefix AndAlso _
                   (Mode <> "missing-zero-count" OrElse Schema27Value(RowIndex, 4) = "0") Then Exit Do
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
            If RowIndex = 0 Then End 1
            Dim As String Statement = FblintTsvField(Schema27Value(RowIndex, 3), 0)
            Statement = Mid(Statement, Len(Prefix) + 1)
            If Mode = "missing-input-pair" Then
                Dim As Integer Separator = Instr(Statement, ":")
                Statement = Left(Statement, Separator - 1)
                Dim As LongInt MarkerRow = Schema27First("H")
                Do While MarkerRow > 0
                    If Schema27Value(MarkerRow, 5) = "assignment-input:1" AndAlso Schema27Value(MarkerRow, 6) = Statement Then Exit Do
                    MarkerRow = Schema27Rows(MarkerRow).NextTag
                Loop
                If MarkerRow = 0 Then End 1
                Schema27Rows(MarkerRow).LineLength = 0
            End If
        ElseIf Mode = "missing-left" OrElse Mode = "missing-right" OrElse Mode = "missing-owner" Then
            Dim As LongInt InputRow = Schema27First("K")
            Do While InputRow > 0
                If Left(Schema27Value(InputRow, 3), 17) = "assignment-input:" Then Exit Do
                InputRow = Schema27Rows(InputRow).NextTag
            Loop
            If InputRow = 0 Then End 1
            Dim As String ExpressionId = FblintTsvField(Schema27Value(InputRow, 4), IIf(Mode = "missing-right", 1, 0))
            RowIndex = Schema27Find("E", ExpressionId)
            If Mode = "missing-owner" Then RowIndex = Schema27Find("OWN", "expression", ExpressionId)
        ElseIf Mode = "missing-origin" Then
            RowIndex = Schema27First("LOC")
            Do While RowIndex > 0
                If Schema27Value(RowIndex, 1) = "statement" AndAlso Schema27Value(RowIndex, 3) = "assignment-operator:1" Then Exit Do
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
        Else
            End 1
        End If
        If RowIndex = 0 Then End 1
        Schema27Rows(RowIndex).LineLength = 0
    End If
    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount), SavedAliases(0 To Schema27AliasCount)
    For RowIndex As LongInt = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = RowIndex Mod 17
        Schema27Rows(RowIndex).WorkValue = RowIndex Mod 19
        Schema27Rows(RowIndex).WorkOrdinal = RowIndex Mod 23
        SavedRows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        SavedAliases(RowIndex) = Schema27Aliases(RowIndex)
    Next RowIndex
    Dim As String SavedPool = Schema27LinePool
    Dim As AssignmentInput Inputs()
    Dim As LongInt Count, StatementCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Left(Schema27Value(RowIndex, 3), 17) = "assignment-count:" Then StatementCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer Accepted
    If Mode = "budget" Then Accepted = IndexAssignmentInputs(Inputs(), Count, 0) Else Accepted = IndexAssignmentInputs(Inputs(), Count)
    If Failure Then
        If Accepted Then Print "Assignment input incomplete index accepted: "; Mode: End 1
    Else
        If Accepted = 0 OrElse Count <> ExpectedInputs OrElse StatementCount <> ExpectedStatements Then
            Print "Assignment input unexpected count: "; Count; " statements="; StatementCount: End 1
        End If
        If Mode = "repeat" Then
            If IndexAssignmentInputs(Inputs(), Count) = 0 OrElse Count <> ExpectedInputs Then End 1
        End If
    End If
    If SavedPool <> Schema27LinePool Then End 1
    For RowIndex = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            If .LineOffset <> SavedRows(RowIndex).LineOffset OrElse .LineLength <> SavedRows(RowIndex).LineLength OrElse _
               .KeyText <> SavedRows(RowIndex).KeyText OrElse .NextTag <> SavedRows(RowIndex).NextTag OrElse _
               .NextHash <> SavedRows(RowIndex).NextHash OrElse .AliasIndex <> SavedRows(RowIndex).AliasIndex OrElse _
               .ModuleOrdinal <> SavedRows(RowIndex).ModuleOrdinal OrElse .WorkCount <> SavedRows(RowIndex).WorkCount OrElse _
               .WorkValue <> SavedRows(RowIndex).WorkValue OrElse .WorkOrdinal <> SavedRows(RowIndex).WorkOrdinal Then End 1
        End With
    Next RowIndex
    For RowIndex = 1 To Schema27AliasCount
        With Schema27Aliases(RowIndex)
            If .KeyText <> SavedAliases(RowIndex).KeyText OrElse .RowIndex <> SavedAliases(RowIndex).RowIndex OrElse _
               .NextHash <> SavedAliases(RowIndex).NextHash Then End 1
        End With
    Next RowIndex
    Print "Assignment input "; Mode; " passed"
    End 0
End Sub
' end of test_assignment_input_reader.bas
