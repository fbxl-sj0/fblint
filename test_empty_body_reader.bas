' Project: fb-linter regression tests
' File: test_empty_body_reader.bas
' Purpose: Exercise the production empty-body reader with real compiler facts.
' Responsibilities: Repeatability, alias preservation and bounded work checks.
' This file intentionally does NOT duplicate the production classification.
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
#Include "src/fb_linter_empty_bodies.bi"

Dim As String FailureText, LatestTypes(), ModelPath = Command(1), ModeText = Command(2)
Dim As LongInt CanonicalIds(), BodyCount, RepeatedCount
Dim As EmptyControlBody Bodies(), Repeated()
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
Select Case ModeText
Case "statement-budget"
    Schema27TagCounts(Schema27Tag("ST")) = EMPTY_BODY_STATEMENT_LIMIT + 1
Case "node-budget"
    Schema27TagCounts(Schema27Tag("N")) = EMPTY_BODY_NODE_LIMIT + 1
Case "block-budget"
    Schema27TagCounts(Schema27Tag("BLK")) = EMPTY_BODY_STATEMENT_LIMIT + 1
Case "relation-budget"
    Schema27TagCounts(Schema27Tag("H")) = EMPTY_BODY_NODE_LIMIT * 4 + 1
End Select
If Len(ModeText) > 0 Then
    If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) <> 0 OrElse _
       FailureText <> "compiler empty-body budget exceeded" Then End 1
    Print "Empty-body budget rejected before traversal."
    End 0
End If
Dim As LongInt SentinelRow = Schema27First("BLK")
If SentinelRow = 0 OrElse Schema27AddAlias(SentinelRow, "empty-reader-sentinel") = 0 Then End 1
If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) = 0 Then
    Print FailureText
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Schema27Rows(RowIndex).WorkOrdinal < 0 Then Print "UNRESOLVED|"; _
            Schema27Value(RowIndex, 1); "|"; Schema27Value(RowIndex, 13)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    End 1
End If
If CollectEmptyControlBodies(Repeated(), RepeatedCount, FailureText) = 0 Then End 1
If BodyCount < 1 OrElse RepeatedCount <> BodyCount Then End 1
For Slot As LongInt = 1 To BodyCount
    If Bodies(Slot).HeaderRow <> Repeated(Slot).HeaderRow OrElse _
       Bodies(Slot).BlockRow <> Repeated(Slot).BlockRow OrElse _
       Bodies(Slot).Kind <> Repeated(Slot).Kind OrElse _
       Bodies(Slot).HasBody <> Repeated(Slot).HasBody Then End 1
    If Bodies(Slot).HasBody = 0 Then Print "EMPTY|"; Bodies(Slot).Kind; "|"; _
        Schema27Value(Bodies(Slot).HeaderRow, 12); "|"; Schema27Number(Bodies(Slot).HeaderRow, 13)
Next Slot
If Schema27Alias("empty-reader-sentinel") <> SentinelRow Then End 1
Print "Repeated empty-body analysis preserved body facts and root aliases."
End 0
' end of test_empty_body_reader.bas
