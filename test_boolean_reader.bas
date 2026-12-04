' Project: fb-linter regression tests
' File: test_boolean_reader.bas
' Purpose: Exercise the production typed Boolean graph without source guesses.
' Responsibilities: Repeatability, unchanged records and bounded analysis.
' This file intentionally does NOT substitute its own expression analyzer.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const FBLINT_SEMANTIC_NODE_CLASS_CONST As LongInt = 16
Const FBLINT_SEMANTIC_NODE_CLASS_VAR As LongInt = 17
Const FBLINT_SEMANTIC_AST_CODES_VERSION As String = "1.20.4"
Const DECIMAL_RADIX As Integer = 10
Dim Shared As Integer FblintSemanticAuthoritative
Dim Shared As String FblintSemanticCompilerVersion
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_boolean_model.bi"

Dim As String ModelPath = Command(1)
Dim As String ModeText = Command(2)
Dim As String FailureText
Dim As String LatestTypes(), OriginalRows()
Dim As LongInt CanonicalIds(), FirstCount(), FirstValue(), FirstSafe()
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
' The production graph cache is eligible only for the accepted model epoch.
' Use the validated header rather than assuming that every producer matches.
FblintSemanticCompilerVersion = Schema27Value(Schema27First("FBCSEM"), 2)
FblintSemanticAuthoritative = -1
ReDim OriginalRows(0 To Schema27RowCount)
ReDim FirstCount(0 To Schema27RowCount)
ReDim FirstValue(0 To Schema27RowCount)
ReDim FirstSafe(0 To Schema27RowCount)
For RowIndex As LongInt = 1 To Schema27RowCount
    OriginalRows(RowIndex) = Schema27LineText(RowIndex)
Next RowIndex
If Len(ModeText) > 0 Then
    Select Case ModeText
    Case "expression-budget": Schema27TagCounts(Schema27Tag("E")) = BOOLEAN_MODEL_EXPRESSION_LIMIT + 1
    Case "operand-budget": Schema27TagCounts(Schema27Tag("EX")) = BOOLEAN_MODEL_EXPRESSION_LIMIT + 1
    Case "statement-budget": Schema27TagCounts(Schema27Tag("ST")) = BOOLEAN_MODEL_STATEMENT_LIMIT + 1
    Case "operator-budget": Schema27TagCounts(Schema27Tag("O")) = BOOLEAN_MODEL_EXPRESSION_LIMIT + 1
    Case Else: End 1
    End Select
    If IndexCompilerBooleanExpressions(FailureText) <> 0 OrElse Len(FailureText) = 0 Then End 1
    Print "Boolean graph budget rejected."
    End 0
End If
For Pass As Integer = 1 To 2
    If IndexCompilerBooleanExpressions(FailureText) = 0 Then Print FailureText: End 1
    For RowIndex As LongInt = 1 To Schema27RowCount
        If Schema27LineText(RowIndex) <> OriginalRows(RowIndex) Then End 1
        If Pass = 1 Then
            FirstCount(RowIndex) = Schema27Rows(RowIndex).WorkCount
            FirstValue(RowIndex) = Schema27Rows(RowIndex).WorkValue
            FirstSafe(RowIndex) = Schema27Rows(RowIndex).WorkOrdinal
        ElseIf FirstCount(RowIndex) <> Schema27Rows(RowIndex).WorkCount OrElse _
               FirstValue(RowIndex) <> Schema27Rows(RowIndex).WorkValue OrElse _
               FirstSafe(RowIndex) <> Schema27Rows(RowIndex).WorkOrdinal Then
            End 1
        End If
    Next RowIndex
Next Pass
Print "Repeated Boolean graph queries agree; raw records are unchanged."
End 0
' end of test_boolean_reader.bas
