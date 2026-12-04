' Project: fb-linter semantic model reader
' File: fb_linter_semantic_key.bi
' Purpose: Construct the exact length-delimited schema index keys.
' Responsibilities: Byte-preserving keys, bounded allocation and legacy fallback.
' This file intentionally does NOT decode fields or validate relationships.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_KEY_BI
#Define FB_LINTER_SEMANTIC_KEY_BI

' Ordinary identity keys fit well below one MiB. Larger caller-owned fields
' retain the original constructor rather than enlarge this temporary buffer.
Const SCHEMA27_DIRECT_KEY_LIMIT As Integer = 1024 * 1024

Function Schema27KeyPrevious(ByRef TagText As Const String, ByRef First As Const String = "", _
    ByRef Second As Const String = "", ByRef Third As Const String = "") As String
    ' Length prefixes keep names containing separators distinct. The index
    ' holds decoded bytes; it never performs a second percent-unescape pass.
    Return TagText + ":" + LTrim(Str(Len(First))) + ":" + First + _
        LTrim(Str(Len(Second))) + ":" + Second + LTrim(Str(Len(Third))) + ":" + Third
End Function

Private Function Schema27KeyLengthDigits(ByVal ValueLength As Integer) As Integer
    Dim As Integer Digits = 1
    Do While ValueLength >= 10
        ValueLength \= 10
        Digits += 1
    Loop
    Return Digits
End Function

Private Sub Schema27KeyCopyBytes(ByVal OutputBytes As UByte Ptr, ByRef Offset As Integer, _
    ByRef ValueText As Const String)
    ' Both buffers remain owned and fixed in size for this call. Empty fields
    ' perform no dereference, including when their string data pointer is null.
    Dim As Const UByte Ptr ValueBytes = StrPtr(ValueText)
    For ByteIndex As Integer = 0 To Len(ValueText) - 1
        OutputBytes[Offset + ByteIndex] = ValueBytes[ByteIndex]
    Next ByteIndex
    Offset += Len(ValueText)
End Sub

Private Sub Schema27KeyCopyLength(ByVal OutputBytes As UByte Ptr, ByRef Offset As Integer, _
    ByVal ValueLength As Integer, ByVal Digits As Integer)
    For ByteIndex As Integer = Offset + Digits - 1 To Offset Step -1
        OutputBytes[ByteIndex] = Asc("0") + ValueLength Mod 10
        ValueLength \= 10
    Next ByteIndex
    Offset += Digits
    OutputBytes[Offset] = Asc(":")
    Offset += 1
End Sub

Function Schema27Key(ByRef TagText As Const String, ByRef First As Const String = "", _
    ByRef Second As Const String = "", ByRef Third As Const String = "") As String
    Dim As Integer TagLength = Len(TagText), FirstLength = Len(First)
    Dim As Integer SecondLength = Len(Second), ThirdLength = Len(Third)
    If TagLength > SCHEMA27_DIRECT_KEY_LIMIT OrElse FirstLength > SCHEMA27_DIRECT_KEY_LIMIT OrElse _
       SecondLength > SCHEMA27_DIRECT_KEY_LIMIT OrElse ThirdLength > SCHEMA27_DIRECT_KEY_LIMIT Then _
        Return Schema27KeyPrevious(TagText, First, Second, Third)
    Dim As Integer FirstDigits = Schema27KeyLengthDigits(FirstLength)
    Dim As Integer SecondDigits = Schema27KeyLengthDigits(SecondLength)
    Dim As Integer ThirdDigits = Schema27KeyLengthDigits(ThirdLength)
    ' Four separator bytes delimit the tag and the three decimal lengths.
    ' Each component is bounded above, so this sum also fits a Win32 INTEGER.
    Dim As Integer TotalLength = TagLength + FirstLength + SecondLength + ThirdLength + _
        FirstDigits + SecondDigits + ThirdDigits + 4
    If TotalLength > SCHEMA27_DIRECT_KEY_LIMIT Then Return Schema27KeyPrevious(TagText, First, Second, Third)
    Dim As String KeyText = Space(TotalLength)
    If Len(KeyText) <> TotalLength Then Return Schema27KeyPrevious(TagText, First, Second, Third)
    Dim As UByte Ptr OutputBytes = StrPtr(KeyText)
    Dim As Integer Offset
    ' The key owns this one allocation. No helper resizes it or retains a
    ' borrowed input pointer, so concurrent callers share no mutable state.
    Schema27KeyCopyBytes OutputBytes, Offset, TagText
    OutputBytes[Offset] = Asc(":"): Offset += 1
    Schema27KeyCopyLength OutputBytes, Offset, FirstLength, FirstDigits
    Schema27KeyCopyBytes OutputBytes, Offset, First
    Schema27KeyCopyLength OutputBytes, Offset, SecondLength, SecondDigits
    Schema27KeyCopyBytes OutputBytes, Offset, Second
    Schema27KeyCopyLength OutputBytes, Offset, ThirdLength, ThirdDigits
    Schema27KeyCopyBytes OutputBytes, Offset, Third
    If Offset <> TotalLength Then Return Schema27KeyPrevious(TagText, First, Second, Third)
    Return KeyText
End Function

#EndIf
' end of fb_linter_semantic_key.bi
