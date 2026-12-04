' Project: fb-linter regression tests
' File: test_secondary_semantic_query.bas
' Purpose: Verify that a secondary compiler query preserves its root index.
' Responsibilities: Accepted/rejected models, managed strings and derived state.
' This file intentionally does NOT implement another semantic-model validator.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
Sub TraceLog(ByRef Message As String)
End Sub
#Include Once "test_fixture_semantic_timing.bi"
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"

' The independent copy owns its managed strings. Every retained fact and
' scratch field is compared; row capacity remains an internal allocation detail.
Sub CaptureRoot(ByRef Expected As Schema27IndexSnapshot)
    Expected.RowCount = Schema27RowCount
    Expected.Capacity = Schema27Capacity
    Expected.FactsComplete = Schema27FactsComplete
    Expected.Failure = Schema27Failure
    Expected.StatementTop = Schema27StatementTop
    Expected.ConstructTop = Schema27ConstructTop
    Expected.ConditionalTop = Schema27ConditionalTop
    Expected.AliasCount = Schema27AliasCount
    Expected.AliasCapacity = Schema27AliasCapacity
    Expected.HashSize = Schema27HashSize
    Expected.LinePoolUsed = Schema27LinePoolUsed
    Expected.LinePool = Schema27LinePool
    ReDim Expected.Rows(0 To Schema27RowCount)
    ReDim Expected.Aliases(0 To Schema27AliasCount)
    ReDim Expected.HashHeads(0 To Expected.HashSize - 1)
    ReDim Expected.AliasHeads(0 To Expected.HashSize - 1)
    For RowIndex As LongInt = 1 To Schema27RowCount
        Expected.Rows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For AliasIndex As Long = 1 To Schema27AliasCount
        Expected.Aliases(AliasIndex) = Schema27Aliases(AliasIndex)
    Next AliasIndex
    For TagIndex As Integer = 0 To UBound(Schema27TagHeads)
        Expected.TagHeads(TagIndex) = Schema27TagHeads(TagIndex)
        Expected.TagTails(TagIndex) = Schema27TagTails(TagIndex)
        Expected.TagCounts(TagIndex) = Schema27TagCounts(TagIndex)
    Next TagIndex
    For Bucket As Integer = 0 To Expected.HashSize - 1
        Expected.HashHeads(Bucket) = Schema27HashHeads(Bucket)
        Expected.AliasHeads(Bucket) = Schema27AliasHeads(Bucket)
    Next Bucket
End Sub

Function RootMatches(ByRef Expected As Schema27IndexSnapshot) As Integer
    If Schema27HashSize <> Expected.HashSize OrElse _
       Schema27RowCount <> Expected.RowCount OrElse Schema27Capacity <= Schema27RowCount OrElse _
       Expected.Capacity <= Expected.RowCount OrElse _
       Schema27AliasCount <> Expected.AliasCount OrElse Schema27AliasCapacity <= Schema27AliasCount OrElse _
       Expected.AliasCapacity <= Expected.AliasCount OrElse _
       Schema27LinePoolUsed <> Expected.LinePoolUsed OrElse Schema27LinePool <> Expected.LinePool OrElse _
       Schema27FactsComplete <> Expected.FactsComplete OrElse Schema27Failure <> Expected.Failure OrElse _
       Schema27StatementTop <> Expected.StatementTop OrElse Schema27ConstructTop <> Expected.ConstructTop OrElse _
       Schema27ConditionalTop <> Expected.ConditionalTop Then Return 0
    For RowIndex As LongInt = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            If .LineOffset <> Expected.Rows(RowIndex).LineOffset OrElse _
               .LineLength <> Expected.Rows(RowIndex).LineLength OrElse _
               Schema27LineText(RowIndex) <> Mid$(Expected.LinePool, _
                   Expected.Rows(RowIndex).LineOffset + 1, Expected.Rows(RowIndex).LineLength) OrElse _
               .KeyText <> Expected.Rows(RowIndex).KeyText OrElse _
               .NextTag <> Expected.Rows(RowIndex).NextTag OrElse .NextHash <> Expected.Rows(RowIndex).NextHash OrElse _
               .AliasIndex <> Expected.Rows(RowIndex).AliasIndex OrElse _
               .ModuleOrdinal <> Expected.Rows(RowIndex).ModuleOrdinal OrElse .WorkCount <> Expected.Rows(RowIndex).WorkCount OrElse _
               .WorkValue <> Expected.Rows(RowIndex).WorkValue OrElse .WorkOrdinal <> Expected.Rows(RowIndex).WorkOrdinal Then Return 0
        End With
    Next RowIndex
    For AliasIndex As Long = 1 To Schema27AliasCount
        With Schema27Aliases(AliasIndex)
            If .KeyText <> Expected.Aliases(AliasIndex).KeyText OrElse _
               .RowIndex <> Expected.Aliases(AliasIndex).RowIndex OrElse _
               .NextHash <> Expected.Aliases(AliasIndex).NextHash Then Return 0
        End With
    Next AliasIndex
    For TagIndex As Integer = 0 To UBound(Schema27TagHeads)
        If Schema27TagHeads(TagIndex) <> Expected.TagHeads(TagIndex) OrElse _
           Schema27TagTails(TagIndex) <> Expected.TagTails(TagIndex) OrElse _
           Schema27TagCounts(TagIndex) <> Expected.TagCounts(TagIndex) Then Return 0
    Next TagIndex
    For Bucket As Integer = 0 To Expected.HashSize - 1
        If Schema27HashHeads(Bucket) <> Expected.HashHeads(Bucket) OrElse _
           Schema27AliasHeads(Bucket) <> Expected.AliasHeads(Bucket) Then Return 0
    Next Bucket
    Return -1
End Function

Dim As String RootPath = Command(1), BadPath = Command(2), SchemaText
Dim As String LatestTypes(), QueryTypes()
Dim As LongInt CanonicalIds(), QueryIds(), WorkLeft
Dim As Schema27IndexSnapshot Expected
If Len(RootPath) = 0 OrElse Len(BadPath) = 0 Then End 2
If FblintValidateSchema27Metadata(RootPath, LatestTypes(), CanonicalIds()) = 0 Then End 1
Dim As LongInt AliasRow = Schema27First("ST")
If AliasRow < 1 Then End 1
If Schema27AddAlias(AliasRow, "secondary-query-test") = 0 Then End 1
' Exercise a large root table across small accepted and rejected query models.
' Reindex the real producer keys; no synthetic compiler facts are introduced.
Schema27HashSize = SCHEMA27_MAX_HASH_SIZE
Erase Schema27HashHeads
Erase Schema27AliasHeads
' The test grows the active index beyond the loader's allocation. Keep both
' indexes dimensioned to that size before rebuilding their buckets.
ReDim Schema27HashHeads(0 To Schema27HashSize - 1)
ReDim Schema27AliasHeads(0 To Schema27HashSize - 1)
Schema27HashArraysAllocated = -1
For RowIndex As Long = 1 To Schema27RowCount
    If Schema27Bucket(Schema27Rows(RowIndex).KeyText) >= SCHEMA27_HASH_SIZE Then End 1
    Dim As Integer Bucket = Schema27IndexBucket(Schema27Rows(RowIndex).KeyText)
    Schema27Rows(RowIndex).NextHash = Schema27HashHeads(Bucket)
    Schema27HashHeads(Bucket) = RowIndex
Next RowIndex
For AliasIndex As Long = 1 To Schema27AliasCount
    Dim As Integer Bucket = Schema27IndexBucket(Schema27Aliases(AliasIndex).KeyText)
    Schema27Aliases(AliasIndex).NextHash = Schema27AliasHeads(Bucket)
    Schema27AliasHeads(Bucket) = AliasIndex
Next AliasIndex
Schema27Rows(AliasRow).WorkCount = 37
Schema27Rows(AliasRow).WorkValue = -9
Schema27Rows(AliasRow).WorkOrdinal = 11
Schema27Failure = "retained root scratch"
Schema27StatementTop = "retained statement top"
Schema27ConstructTop = "retained construct top"
Schema27ConditionalTop = "retained conditional top"
CaptureRoot Expected
For Iteration As Integer = 1 To 3
    WorkLeft = Schema27RowCount + Schema27HashSize * 2 + 1000000
    If FblintValidateSecondaryMetadata(RootPath, QueryTypes(), QueryIds(), SchemaText, WorkLeft) = 0 Then End 1
    If SchemaText <> "27" OrElse UBound(QueryTypes) < 1 OrElse RootMatches(Expected) = 0 Then End 1
    WorkLeft = Schema27RowCount + Schema27HashSize * 2 + 1000000
    If FblintValidateSecondaryMetadata(BadPath, QueryTypes(), QueryIds(), SchemaText, WorkLeft) <> 0 Then End 1
    If UBound(QueryTypes) >= 0 OrElse UBound(QueryIds) >= 0 OrElse RootMatches(Expected) = 0 Then End 1
Next Iteration
WorkLeft = 0
If FblintValidateSecondaryMetadata(RootPath, QueryTypes(), QueryIds(), SchemaText, WorkLeft) <> 0 Then End 1
If RootMatches(Expected) = 0 OrElse Schema27Alias("secondary-query-test") <> AliasRow Then End 1
Print "Secondary queries preserved every root index field."
End 0
' end of test_secondary_semantic_query.bas
