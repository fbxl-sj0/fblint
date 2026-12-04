' Project: fb-linter regression tests
' File: test_declaration_repeat_reader.bas
' Purpose: Exercise both rejection and retention in the production declaration reader.
' Responsibilities: Real models, repeatable indexing and runtime bounds checks.
' This file intentionally does NOT implement an alternate declaration parser.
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

Dim As String ModelPath = Command(1), ModeText = Command(2), LatestTypes()
Dim As LongInt CanonicalIds(), InputCount, RepeatedCount
Dim As DeclarationRepeatInput Inputs(), Repeated()
Dim As Integer Valid = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
If ModeText = "invalid" Then
    If Valid Then End 1
    Print "Malformed declaration repetition model rejected."
    End 0
End If
If Valid = 0 Then
    Print "Model rejected: "; Schema27Failure
    End 2
End If
If IndexDeclarationRepeats(Inputs(), InputCount) = 0 OrElse _
   IndexDeclarationRepeats(Repeated(), RepeatedCount) = 0 OrElse RepeatedCount <> InputCount Then End 1
For Slot As LongInt = 1 To InputCount
    If Inputs(Slot).PropertyRow <> Repeated(Slot).PropertyRow OrElse _
       Inputs(Slot).IsRepeated <> Repeated(Slot).IsRepeated Then End 1
Next Slot
Print "Declaration repetition reader accepted "; InputCount; " occurrences twice."
' end of test_declaration_repeat_reader.bas
