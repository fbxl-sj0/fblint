' Project: fb-linter regression tests
' File: test_array_initializer_reader.bas
' Purpose: Exercise the production reader's original array input validation.
' Responsibilities: Accepted group counts and malformed native model rejection.
' This file intentionally does NOT duplicate the array input validator.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"

Dim As String LatestTypes()
Dim As LongInt CanonicalIds(), InputCount
If FblintValidateSchema27Metadata(Command(1), LatestTypes(), CanonicalIds()) = 0 Then
    Print "Original array inputs rejected: " + Schema27Failure
    End 2
End If
Dim As LongInt RowIndex = Schema27First("K")
Do While RowIndex > 0
    If Schema27Value(RowIndex, 3) = "array-initializer-symbol" Then InputCount += 1
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
Print "Original array inputs validated: " + LTrim(Str(InputCount))
End 0
' end of test_array_initializer_reader.bas
