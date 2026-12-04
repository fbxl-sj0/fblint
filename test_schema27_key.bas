' Project: fb-linter regression tests
' File: test_schema27_key.bas
' Purpose: Verify exact binary key construction and its legacy fallback.
' Responsibilities: Caller ownership, independent byte output and equal-input timing.
' This file intentionally does NOT validate compiler graph relationships.
#Lang "fb"
#Ifdef TEST_SCHEMA27_KEY_ALLOC_FAILURE
#Include "key-allocation-failure.bi"
#Else
#Include "src/fb_linter_semantic_key.bi"
#EndIf

If Command(1) = "benchmark" Then
    Dim As LongInt PreviousSum, CurrentSum
    Dim As String KeyText
    Dim As Double StartedAt = Timer
    For PassIndex As Integer = 1 To 200000
        KeyText = Schema27KeyPrevious("S", "123456")
        PreviousSum += Len(KeyText)
        KeyText = Schema27KeyPrevious("K", "symbol", "123456", "procedure-abi-input:7")
        PreviousSum += Len(KeyText)
    Next PassIndex
    Dim As Double PreviousSeconds = Timer - StartedAt
    If PreviousSeconds < 0 Then PreviousSeconds += 86400
    StartedAt = Timer
    For PassIndex As Integer = 1 To 200000
        KeyText = Schema27Key("S", "123456")
        CurrentSum += Len(KeyText)
        KeyText = Schema27Key("K", "symbol", "123456", "procedure-abi-input:7")
        CurrentSum += Len(KeyText)
    Next PassIndex
    Dim As Double CurrentSeconds = Timer - StartedAt
    If CurrentSeconds < 0 Then CurrentSeconds += 86400
    If PreviousSum <> CurrentSum Then End 1
    Print "KEY_BENCHMARK previous="; PreviousSeconds; " current="; CurrentSeconds; " bytes="; CurrentSum
    End 0
End If

Dim As String Fields(0 To 3), Saved(0 To 3)
Dim As Integer Handle = FreeFile
If Open(Command(1) For Binary Access Read As #Handle) <> 0 Then End 2
For Slot As Integer = 0 To 3
    Dim As ULong FieldLength
    If Loc(Handle) + Sizeof(FieldLength) > Lof(Handle) Then Close #Handle: End 2
    Get #Handle, , FieldLength
    ' This fixture format has four little-endian 32-bit byte lengths. Keep
    ' native diagnostics within four MiB per field and the actual file extent.
    If FieldLength > 4 * 1024 * 1024 OrElse Loc(Handle) + FieldLength > Lof(Handle) Then Close #Handle: End 2
    Fields(Slot) = Space(FieldLength)
    If FieldLength > 0 Then Get #Handle, , Fields(Slot)
    Saved(Slot) = Fields(Slot)
Next Slot
If Loc(Handle) <> Lof(Handle) Then Close #Handle: End 2
Close #Handle
Dim As String Actual = Schema27Key(Fields(0), Fields(1), Fields(2), Fields(3))
Dim As String Previous = Schema27KeyPrevious(Fields(0), Fields(1), Fields(2), Fields(3))
If Actual <> Previous Then End 1
For Slot As Integer = 0 To 3
    If Fields(Slot) <> Saved(Slot) Then End 1
Next Slot
' Output carries raw key bytes, including NULs; the Python oracle supplies
' expected decimal lengths and delimiters independently of either function.
Handle = FreeFile
If Open(Command(2) For Binary Access Write As #Handle) <> 0 Then End 2
Put #Handle, , Actual
Close #Handle
End 0
' end of test_schema27_key.bas
