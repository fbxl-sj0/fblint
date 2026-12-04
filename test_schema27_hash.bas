' Project: fb-linter regression tests
' File: test_schema27_hash.bas
' Purpose: Check byte hashing and sparse semantic identity distribution.
' Responsibilities: Native vectors, structured keys and bounded bucket chains.
' This file intentionally does NOT replace model or graph validation tests.
#Lang "fb"

' This standalone fixture uses the reader without the application's trace sink.
Sub TraceLog(ByRef MessageText As String)
End Sub

Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = FBLINT_TEST_MODEL_IDENTITY_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = FBLINT_TEST_VARIABLE_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = FBLINT_TEST_CONSTANT_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = FBLINT_TEST_PROC_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = FBLINT_TEST_FIELD_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = FBLINT_TEST_ENUM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = FBLINT_TEST_STRUCT_CLASS
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As LongInt = FBLINT_TEST_DATATYPE_ENUM
Const DECIMAL_RADIX As Integer = 10
#Include Once "test_fixture_semantic_timing.bi"
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"

Function ReferenceHash(ByRef KeyText As String) As ULong
    ' Retain the previous indexed string read as an independent byte oracle.
    Dim As ULong HashValue = SCHEMA27_FNV_OFFSET
    For I As Integer = 1 To Len(KeyText)
        HashValue = (HashValue Xor CULng(Asc(KeyText, I))) * SCHEMA27_FNV_PRIME
    Next I
    Return HashValue
End Function

Sub CheckHashBytes()
    Dim As String AllBytes, KeyText, OriginalText
    For ByteValue As Integer = 0 To 255
        AllBytes += Chr(ByteValue)
        KeyText = Schema27Key("K", "expression", AllBytes, Chr(ByteValue))
        OriginalText = KeyText
        If Schema27Hash(KeyText) <> ReferenceHash(KeyText) OrElse _
           KeyText <> OriginalText Then End 1
    Next ByteValue
    Print "Full hash parity passed for all 256 bytes, including embedded NULs."
End Sub

Sub ProfileHash()
    ' Keep the sample bounded. Both paths borrow the same key; the checksums
    ' deliberately retain the wire hash's unsigned 32-bit wrap.
    Const READ_COUNT As Integer = 200000
    Dim As String KeyText = Schema27Key("K", "expression", "4294967295", _
        "numeric-literal-digits") + Chr(0) + Chr(255)
    Dim As ULong ReferenceSum, DirectSum
    Dim As Double StartedAt = Timer
    For I As Integer = 1 To READ_COUNT
        ReferenceSum += ReferenceHash(KeyText)
    Next I
    Dim As Double ReferenceSeconds = ElapsedTimerSeconds(StartedAt)
    StartedAt = Timer
    For I As Integer = 1 To READ_COUNT
        DirectSum += Schema27Hash(KeyText)
    Next I
    Dim As Double DirectSeconds = ElapsedTimerSeconds(StartedAt)
    If DirectSum <> ReferenceSum Then End 1
    Print "Hash seconds: indexed="; ReferenceSeconds; " direct="; DirectSeconds
End Sub

Sub RequireHash(ByVal KeyText As String, ByVal Expected As Integer)
    If Schema27Bucket(KeyText) <> Expected Then
        Print "Hash vector failed, bytes="; Len(KeyText)
        End 1
    End If
End Sub

Sub CheckIdentityDistribution(ByVal TagText As String, ByVal DomainText As String = "")
    ' Four thousand IDs are sparse in this table. Large chains here expose
    ' systematic loss of the numeric suffix rather than a full-table load.
    Const SAMPLE_COUNT As Integer = 4096
    Const MIN_USED_BUCKETS As Integer = 3000
    Const MAX_CHAIN_LENGTH As Integer = 16
    Dim As Integer BucketCounts(0 To SCHEMA27_HASH_SIZE - 1)
    Dim As Integer UsedBuckets, LongestChain
    Dim As String IdentityText, KeyText
    For I As Integer = 1 To SAMPLE_COUNT
        IdentityText = LTrim(Str(I))
        If Len(DomainText) > 0 Then
            KeyText = Schema27Key(TagText, DomainText, IdentityText, "value")
        Else
            KeyText = Schema27Key(TagText, IdentityText)
        End If
        BucketCounts(Schema27Bucket(KeyText)) += 1
    Next I
    For I As Integer = 0 To UBound(BucketCounts)
        If BucketCounts(I) > 0 Then UsedBuckets += 1
        If BucketCounts(I) > LongestChain Then LongestChain = BucketCounts(I)
    Next I
    Print "Hash distribution "; TagText; " "; DomainText; ": used="; UsedBuckets; ", longest="; LongestChain
    If UsedBuckets < MIN_USED_BUCKETS OrElse LongestChain > MAX_CHAIN_LENGTH Then End 1
End Sub

Sub CheckTagOrdinals()
    Dim As String TagText
    Dim As Integer ExpectedOrdinal
    ' Reset is per model; the vocabulary cache is immutable across roots.
    For Pass As Integer = 1 To 2
        ResetSchema27Facts
        ExpectedOrdinal = 0
        TagText = ""
        For I As Integer = 1 To Len(SCHEMA27_TAGS)
            If Asc(SCHEMA27_TAGS, I) = Asc("|") Then
                If Len(TagText) > 0 Then
                    If Schema27Tag(TagText) <> ExpectedOrdinal Then End 1
                    ExpectedOrdinal += 1
                    TagText = ""
                End If
            Else
                TagText += Chr(Asc(SCHEMA27_TAGS, I))
            End If
        Next I
        If ExpectedOrdinal < 1 OrElse Schema27Tag("") <> -1 OrElse _
           Schema27Tag("unknown-record") <> -1 Then End 1
    Next Pass
    Print "Schema-27 tag ordinal and reset contracts passed."
End Sub

' Known FNV-1a vectors, reduced to the table's low sixteen bits.
RequireHash "", &h9DC5
RequireHash "a", &h292C
RequireHash "foobar", &hF968
CheckHashBytes
CheckTagOrdinals
CheckIdentityDistribution "S"
CheckIdentityDistribution "N"
CheckIdentityDistribution "NT", "symbol"
CheckIdentityDistribution "NT", "node"
If Command(1) = "profile" Then ProfileHash
Print "Schema-27 hash contracts passed."
End 0
' end of test_schema27_hash.bas
