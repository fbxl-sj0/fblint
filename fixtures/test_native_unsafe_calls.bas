' Project: fb-linter native unsafe API tests
' File: test_native_unsafe_calls.bas
' Purpose: Exercise compiler-bound unbounded and temporary-name APIs.
' Responsibilities: Decoded aliases, original arguments and independent sites.
' This file intentionally does NOT execute the external calls during testing.
#lang "fb"

Extern "C"
    Declare Function ReadUnbounded Alias !"g\x65ts" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function CopyUnbounded Alias "strcpy" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function AppendUnbounded Alias "strcat" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function CopyChecked Alias "__strcpy_chk" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, ByVal Size As UInteger) As ZString Ptr
    Declare Function AppendChecked Alias "__strcat_chk" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, ByVal Size As UInteger) As ZString Ptr
    Declare Function ReadPassword Alias "getpw" (ByVal UserId As ULong, ByVal Buffer As ZString Ptr) As Long
    Declare Function TemporaryName Alias !"mk\x74emp" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function WindowsTemporaryName Alias "_mktemp" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function WideTemporaryName Alias "_wmktemp" (ByVal Buffer As WString Ptr) As WString Ptr
    Declare Function NameInStaticBuffer Alias "tmpnam" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function WideNameInStaticBuffer Alias "_wtmpnam" (ByVal Buffer As WString Ptr) As WString Ptr
    Declare Function AllocateName Alias "tempnam" (ByVal Directory As Const ZString Ptr, ByVal Prefix As Const ZString Ptr) As ZString Ptr
    Declare Function AllocateWindowsName Alias "_tempnam" (ByVal Directory As Const ZString Ptr, ByVal Prefix As Const ZString Ptr) As ZString Ptr
    Declare Function AllocateWideName Alias "_wtempnam" (ByVal Directory As Const WString Ptr, ByVal Prefix As Const WString Ptr) As WString Ptr
    Declare Function CheckedName Alias "_mktemp_s" (ByVal Buffer As ZString Ptr, ByVal Size As UInteger) As Long
    Declare Function CheckedWideName Alias "_wmktemp_s" (ByVal Buffer As WString Ptr, ByVal Size As UInteger) As Long
    Declare Function CheckedStaticName Alias "tmpnam_s" (ByVal Buffer As ZString Ptr, ByVal Size As UInteger) As Long
    Declare Function CheckedWideStaticName Alias "_wtmpnam_s" (ByVal Buffer As WString Ptr, ByVal Size As UInteger) As Long
    Declare Function SpawnShared Alias "vfork" () As Long
    Declare Function CreateTemporary Alias "mkstemp" (ByVal Buffer As ZString Ptr) As Long
    Declare Function CreateDirectory Alias "mkdtemp" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function CreateWithSuffix Alias "mkstemps" (ByVal Buffer As ZString Ptr, ByVal SuffixLength As Long) As Long
End Extern

Dim As ZString * 8 SmallBuffer
Dim As ZString * 64 LargeBuffer
Dim As ZString Ptr UnknownBuffer, ResultPointer
Dim As WString * 64 WideBuffer
Dim As WString Ptr WidePointer
Dim As Long StatusCode
Dim As UByte ByteBuffer(0 To 7)
Dim As UByte Grid(1 To 2, -2 To 1)
Dim As ZString * 8 TextCells(0 To 1)

ResultPointer = ReadUnbounded(SmallBuffer) ' UNSAFE:FBL-SEC-011:ReadUnbounded:1
ReadUnbounded _
    (SmallBuffer) ' UNSAFE-START:FBL-SEC-011:ReadUnbounded:1
#define READ_UNBOUNDED(p) ReadUnbounded(p)
ResultPointer = READ_UNBOUNDED(SmallBuffer) ' UNSAFE:FBL-SEC-011:READ_UNBOUNDED:1
If StatusCode = 0 Then ReadUnbounded(SmallBuffer) Else ReadUnbounded(LargeBuffer) ' UNSAFE:FBL-SEC-011:ReadUnbounded:1 UNSAFE:FBL-SEC-011:ReadUnbounded:2
ResultPointer = CopyUnbounded(UnknownBuffer, "text") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(SmallBuffer, "too much text") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(SmallBuffer, UnknownBuffer) ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(LargeBuffer, "text")
ResultPointer = CopyUnbounded(@ByteBuffer(0), "text")
ResultPointer = CopyUnbounded(@ByteBuffer(4), "text") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(@Grid(2, 0), "text") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(TextCells(0), "12345678") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(@TextCells(0), "12345678") ' UNSAFE:FBL-SEC-012:CopyUnbounded:1
ResultPointer = CopyUnbounded(SmallBuffer, !"text\0ignored trailing bytes")
ResultPointer = CopyChecked(UnknownBuffer, "text", 64) ' UNSAFE:FBL-SEC-012:CopyChecked:1
ResultPointer = CopyChecked(LargeBuffer, "text", 64)
ResultPointer = CopyChecked(LargeBuffer, "text", 4) ' UNSAFE:FBL-SEC-012:CopyChecked:1
ResultPointer = CopyChecked(LargeBuffer, "text", StatusCode) ' UNSAFE:FBL-SEC-012:CopyChecked:1
ResultPointer = AppendUnbounded(LargeBuffer, "text") ' UNSAFE:FBL-SEC-012:AppendUnbounded:1
ResultPointer = AppendChecked(LargeBuffer, "text", 64) ' UNSAFE:FBL-SEC-012:AppendChecked:1
StatusCode = ReadPassword(0, LargeBuffer) ' UNSAFE:FBL-SEC-020:ReadPassword:1
ResultPointer = TemporaryName(LargeBuffer) ' UNSAFE:FBL-SEC-019:TemporaryName:1
ResultPointer = WindowsTemporaryName(LargeBuffer) ' UNSAFE:FBL-SEC-019:WindowsTemporaryName:1
WidePointer = WideTemporaryName(WideBuffer) ' UNSAFE:FBL-SEC-019:WideTemporaryName:1
ResultPointer = NameInStaticBuffer(0) ' UNSAFE:FBL-SEC-019:NameInStaticBuffer:1
WidePointer = WideNameInStaticBuffer(WideBuffer) ' UNSAFE:FBL-SEC-019:WideNameInStaticBuffer:1
ResultPointer = AllocateName(".", "test") ' UNSAFE:FBL-SEC-019:AllocateName:1
ResultPointer = AllocateWindowsName(".", "test") ' UNSAFE:FBL-SEC-019:AllocateWindowsName:1
WidePointer = AllocateWideName(WStr("."), WStr("test")) ' UNSAFE:FBL-SEC-019:AllocateWideName:1
StatusCode = CheckedName(LargeBuffer, 64) ' UNSAFE:FBL-SEC-019:CheckedName:1
StatusCode = CheckedWideName(WideBuffer, 64) ' UNSAFE:FBL-SEC-019:CheckedWideName:1
StatusCode = CheckedStaticName(LargeBuffer, 64) ' UNSAFE:FBL-SEC-019:CheckedStaticName:1
StatusCode = CheckedWideStaticName(WideBuffer, 64) ' UNSAFE:FBL-SEC-019:CheckedWideStaticName:1
StatusCode = SpawnShared() ' UNSAFE:FBL-SEC-021:SpawnShared:1
SpawnShared() ' UNSAFE:FBL-SEC-021:SpawnShared:1
StatusCode = CreateTemporary("tmp-XXXXX") ' UNSAFE:FBL-SEC-022:CreateTemporary:1
StatusCode = CreateTemporary("tmp-XXXXXX")
StatusCode = CreateTemporary("XX-XX-XX") ' UNSAFE:FBL-SEC-022:CreateTemporary:1
StatusCode = CreateTemporary(!"tmp-XX\0XXXXXX") ' UNSAFE:FBL-SEC-022:CreateTemporary:1
ResultPointer = CreateDirectory("directory-XX") ' UNSAFE:FBL-SEC-022:CreateDirectory:1
ResultPointer = CreateDirectory("directory-XXXXXX")
StatusCode = CreateWithSuffix("tmp-XXXXX.txt", 4) ' UNSAFE:FBL-SEC-022:CreateWithSuffix:1
StatusCode = CreateWithSuffix("tmp-XXXXXX.txt", 4)
StatusCode = CreateWithSuffix("tmp-XXXXXX.txt", 5) ' UNSAFE:FBL-SEC-022:CreateWithSuffix:1
StatusCode = CreateWithSuffix("tmp-XXXXXX.txt", -1) ' UNSAFE:FBL-SEC-022:CreateWithSuffix:1
StatusCode = CreateWithSuffix("tmp-XXXXXX.txt", StatusCode)
StatusCode = CreateTemporary(UnknownBuffer)

' end of test_native_unsafe_calls.bas
