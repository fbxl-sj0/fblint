' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_preprocessor_expressions.bi
' Purpose: Identify compiler-owned directive evaluation expressions.
' Responsibilities: Matched branch/assertion intervals and a model-local row mask.
' This file intentionally does NOT infer ownership from source text or ST absence.
#Ifndef FB_LINTER_SEMANTIC_PREPROCESSOR_EXPRESSIONS_BI
#Define FB_LINTER_SEMANTIC_PREPROCESSOR_EXPRESSIONS_BI

Private Function PreprocessorExpressionNumber(ByRef Text As String, ByRef Value As LongInt) As Integer
    If Schema20Decimal(Text, 0) = 0 OrElse FblintParseSemanticInteger(Text, Value) = 0 Then Return 0
    Return Value >= 0 AndAlso Value <= Schema27RowCount AndAlso Text = LTrim(Str(Value))
End Function

' Directive tests can retain an enclosing language statement. Positive
' compiler evaluation boundaries distinguish them from the literal
' tokens belonging to that statement. The mask belongs to one accepted
' synchronous model and must not survive a model reset. Assertions have
' their own paired observations because they do not open a #if branch.
' Their checkpoints count preceding E records, so opaque identity remaps
' do not change their meaning. Closed module counts expose deleted scopes.
Function SemanticPreprocessorExpressions(PreprocessorExpressions() As UByte, _
    ByRef FailureText As String) As Integer
    ReDim PreprocessorExpressions(0 To Schema27RowCount)
    Const InputPrefix As String = "pp-assert-input:"
    Const EndPrefix As String = "pp-assert-end:"
    Const CountPrefix As String = "pp-assert-count:"
    Dim As LongInt ModuleCount = Schema27Count("M"), ExpressionCount
    Dim As LongInt Declared(), Observed(), Closed(), StackRows()
    ReDim Declared(0 To ModuleCount), Observed(0 To ModuleCount), Closed(0 To ModuleCount)
    ReDim StackRows(0 To 7)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Declared(ModuleOrdinal) = -1
    Next ModuleOrdinal
    Dim As LongInt Depth
    Dim As String ActiveBranch, TagText
    For RowIndex As LongInt = 1 To Schema27RowCount
        TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "PPB"
            If Len(ActiveBranch) > 0 Then
                FailureText = "compiler preprocessing evaluations overlap"
                Return 0
            End If
            ActiveBranch = Schema27Value(RowIndex, 1)
        Case "PPD"
            If ActiveBranch <> Schema27Value(RowIndex, 1) Then
                FailureText = "compiler preprocessing evaluation owner is incomplete"
                Return 0
            End If
            ActiveBranch = ""
        Case "E"
            ExpressionCount += 1
            If Len(ActiveBranch) > 0 OrElse Depth > 0 Then PreprocessorExpressions(RowIndex) = 1
        Case "K"
            Dim As String KeyText = Schema27Value(RowIndex, 3)
            If Left(KeyText, 10) <> "pp-assert-" Then Continue For
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                FailureText = "compiler assertion module is unavailable": Return 0
            End If
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt Value
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Schema27Rows(RowIndex).AliasIndex <> 0 OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
               Schema27Number(OwnerRow, 11) <> 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "counted-preprocessor-assertions"), 3) <> "available" OrElse _
               PreprocessorExpressionNumber(Payload, Value) = 0 Then
                FailureText = "compiler assertion observation is invalid": Return 0
            End If
            If Left(KeyText, Len(InputPrefix)) = InputPrefix Then
                If KeyText <> InputPrefix + ModuleText + ":" + LTrim(Str(Observed(ModuleOrdinal) + 1)) OrElse _
                   Value <> ExpressionCount OrElse Declared(ModuleOrdinal) >= 0 Then
                    FailureText = "compiler assertion input sequence is incomplete": Return 0
                End If
                If Depth > UBound(StackRows) Then ReDim Preserve StackRows(0 To (UBound(StackRows) + 1) * 2 - 1)
                StackRows(Depth) = RowIndex: Depth += 1: Observed(ModuleOrdinal) += 1
            ElseIf Left(KeyText, Len(EndPrefix)) = EndPrefix Then
                If Depth < 1 OrElse Value <> ExpressionCount Then
                    FailureText = "compiler assertion ending is incomplete": Return 0
                End If
                Dim As LongInt InputRow = StackRows(Depth - 1)
                If Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   KeyText <> EndPrefix + Mid(Schema27Value(InputRow, 3), Len(InputPrefix) + 1) OrElse _
                   Schema27Value(InputRow, 2) <> Schema27Value(RowIndex, 2) Then
                    FailureText = "compiler assertion ending selects another scope": Return 0
                End If
                Depth -= 1: Closed(ModuleOrdinal) += 1
            ElseIf KeyText = CountPrefix + ModuleText Then
                If Declared(ModuleOrdinal) >= 0 OrElse Depth <> 0 Then
                    FailureText = "compiler assertion closure is invalid": Return 0
                End If
                Declared(ModuleOrdinal) = Value
            Else
                FailureText = "compiler assertion observation key is invalid": Return 0
            End If
        End Select
    Next RowIndex
    If Len(ActiveBranch) > 0 OrElse Depth <> 0 Then
        FailureText = "compiler preprocessing evaluation is incomplete"
        Return 0
    End If
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "counted-preprocessor-assertions"), 3) = "available" Then
            If Declared(ModuleOrdinal) <> Observed(ModuleOrdinal) OrElse Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then
                FailureText = "compiler assertion observation coverage is incomplete": Return 0
            End If
        ElseIf Declared(ModuleOrdinal) >= 0 OrElse Observed(ModuleOrdinal) <> 0 Then
            FailureText = "compiler assertion capability is unavailable": Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Function Schema27ValidatePreprocessorExpressions() As Integer
    Dim As UByte PreprocessorExpressions()
    Dim As String FailureText
    If SemanticPreprocessorExpressions(PreprocessorExpressions(), FailureText) = 0 Then
        Schema27Failure = FailureText: Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_preprocessor_expressions.bi
