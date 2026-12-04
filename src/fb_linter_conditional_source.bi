' Project: fb-linter source presentation policies
' File: fb_linter_conditional_source.bi
' Purpose: Read verified physical spelling at compiler-provided token extents.
' Responsibilities: Bounded source revisions, encoding units and byte lookups.
' This file intentionally does NOT identify IIf or infer expression operands.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONDITIONAL_SOURCE_BI
#Define FB_LINTER_CONDITIONAL_SOURCE_BI
#Include Once "fb_linter_source_digest.bi"

Const CONDITIONAL_SOURCE_BYTE_LIMIT As LongInt = 16 * 1024 * 1024
Const CONDITIONAL_SOURCE_FILE_LIMIT As LongInt = 5000
Const CONDITIONAL_SOURCE_HASH_SIZE As LongInt = SCHEMA27_HASH_SIZE
Declare Function FixReadBytes(ByRef FilePath As String, ByRef RawText As String) As Integer

Type ConditionalSourceBytes
    FileRow As LongInt
    NextIndex As LongInt
    Text As String
    UnitBytes As Integer
    LittleEndian As Integer
End Type

' Branch-inversion presentation checks use this reader after the native model
' has proved the operator and IF ownership. ASCII spelling is checked within
' that exact token extent, with each UTF encoding retaining its byte offsets.
Function ConditionalAsciiAt(ByRef Source As ConditionalSourceBytes, ByVal ByteOffset As LongInt) As String
    If ByteOffset < 0 OrElse Source.UnitBytes < 1 OrElse _
       ByteOffset > Len(Source.Text) - Source.UnitBytes Then Return ""
    Dim As LongInt CharacterOffset = ByteOffset + 1
    If Source.LittleEndian = 0 Then CharacterOffset += Source.UnitBytes - 1
    Dim As Integer CharacterValue = Asc(Source.Text, CharacterOffset)
    If CharacterValue > 127 Then Return ""
    For Part As Integer = 0 To Source.UnitBytes - 1
        If ByteOffset + Part + 1 <> CharacterOffset AndAlso _
           Asc(Source.Text, ByteOffset + Part + 1) <> 0 Then Return ""
    Next Part
    Return Chr(CharacterValue)
End Function

Function ConditionalSourceSlot(ByVal FileRow As LongInt, _
    Sources() As ConditionalSourceBytes, SourceHeads() As LongInt, _
    ByRef SourceCount As LongInt, ByRef SourceBytes As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If FileRow < 1 OrElse FileRow > Schema27RowCount Then
        FailureText = "compiler conditional source file is missing": Return 0
    End If
    Dim As LongInt Bucket = FileRow Mod CONDITIONAL_SOURCE_HASH_SIZE
    Dim As LongInt Slot = SourceHeads(Bucket), Visits
    Do While Slot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Slot > SourceCount OrElse Visits > SourceCount Then
            FailureText = "compiler conditional source lookup budget exceeded": Return 0
        End If
        If Sources(Slot).FileRow = FileRow Then Return Slot
        Slot = Sources(Slot).NextIndex
    Loop
    Dim As LongInt FileBytes = Schema27Number(FileRow, 3)
    If SourceCount >= CONDITIONAL_SOURCE_FILE_LIMIT OrElse FileBytes < 0 OrElse _
       FileBytes > CONDITIONAL_SOURCE_BYTE_LIMIT - SourceBytes Then
        FailureText = "compiler conditional source input budget exceeded": Return 0
    End If
    SourceCount += 1: Slot = SourceCount
    If Slot > UBound(Sources) Then ReDim Preserve Sources(0 To (UBound(Sources) + 1) * 2)
    With Sources(Slot)
        .FileRow = FileRow: .NextIndex = SourceHeads(Bucket)
        Dim As String FilePath = Schema27Value(FileRow, 2)
        If FixReadBytes(FilePath, .Text) = 0 OrElse Len(.Text) <> FileBytes Then
            FailureText = "compiler conditional source bytes are unavailable": Return 0
        End If
        If SourceRevisionDigest(.Text) <> Schema27Value(FileRow, 4) Then
            FailureText = "compiler conditional source revision changed": Return 0
        End If
        SourceBytes += Len(.Text)
        .UnitBytes = 1: .LittleEndian = -1
        If Left(.Text, 4) = Chr(255, 254, 0, 0) Then
            .UnitBytes = 4
        ElseIf Left(.Text, 4) = Chr(0, 0, 254, 255) Then
            .UnitBytes = 4: .LittleEndian = 0
        ElseIf Left(.Text, 2) = Chr(255, 254) Then
            .UnitBytes = 2
        ElseIf Left(.Text, 2) = Chr(254, 255) Then
            .UnitBytes = 2: .LittleEndian = 0
        End If
    End With
    SourceHeads(Bucket) = Slot
    Return Slot
End Function

#EndIf
' end of fb_linter_conditional_source.bi
