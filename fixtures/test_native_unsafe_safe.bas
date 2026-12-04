' Project: fb-linter native unsafe API tests
' File: test_native_unsafe_safe.bas
' Purpose: Keep API lookalikes and proven fixed copies free of false positives.
' Responsibilities: Bodies, receiver/ABI controls and fixed storage boundaries.
' This file intentionally does NOT call linked native libraries during testing.
#lang "fb"

Namespace Implemented
    Function ReadText Cdecl Alias "gets" (ByVal Buffer As ZString Ptr) As ZString Ptr
        Return Buffer
    End Function
End Namespace
Type ApiMember
    StateValue As Long
    Declare Function ReadText Cdecl Alias "gets" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function GenerateName Cdecl Alias "mktemp" (ByVal Buffer As ZString Ptr) As ZString Ptr
End Type
Type FixedRecord
    TextBytes As ZString * 16
End Type
Namespace Incompatible
    Extern "C"
        Declare Function WideInput Alias "gets" (ByVal Buffer As WString Ptr) As ZString Ptr
        Declare Function DeepInput Alias "gets" (ByVal Buffer As ZString Ptr Ptr) As ZString Ptr
        Declare Function Descriptor Alias "gets" (Buffer() As UByte) As ZString Ptr
        Declare Function BadReturn Alias "gets" (ByVal Buffer As ZString Ptr) As LongInt
        Declare Function WrongArity Alias "vfork" (ByVal Value As Long) As Long
        Declare Function WrongUid Alias "getpw" (ByVal UserId As ULongInt, ByVal Buffer As ZString Ptr) As Long
        Declare Function DifferentCase Alias "MKTEMP" (ByVal Buffer As ZString Ptr) As ZString Ptr
        Declare Function IndirectTarget Alias "mktemp" (ByVal Buffer As ZString Ptr) As ZString Ptr
        Declare Function WrongSize Alias "__strcpy_chk" (ByVal Destination As ZString Ptr, ByVal Source As ZString Ptr, ByVal Size As Long) As ZString Ptr
    End Extern
    Extern "C++"
        Declare Function Mangled Alias "gets" (ByVal Buffer As ZString Ptr) As ZString Ptr
    End Extern
End Namespace
Extern "C"
    Declare Function CopyText Alias "strcpy" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function CopyChecked Alias "__strcpy_chk" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, ByVal Size As UInteger) As ZString Ptr
    Declare Function CreateTemporary Alias "mkstemp" (ByVal Buffer As ZString Ptr) As Long
End Extern
Dim As ZString * 5 Buffer
Dim As ZString Ptr BufferPointer, ResultPointer
Dim As WString * 5 WideBuffer
Dim As UByte ByteBuffer(-2 To 5), Grid(1 To 2, -2 To 1)
Dim As FixedRecord RecordValue
Dim As ZString * 8 TextCells(0 To 1)
Dim As ApiMember MemberValue
Dim As Function Cdecl(ByVal As ZString Ptr) As ZString Ptr Callback = @Incompatible.IndirectTarget
Dim As Long StatusCode
Dim As LongInt WideCode
ResultPointer = Implemented.ReadText(Buffer)
ResultPointer = MemberValue.ReadText(Buffer)
ResultPointer = MemberValue.GenerateName(Buffer)
ResultPointer = Incompatible.WideInput(WideBuffer)
ResultPointer = Incompatible.DeepInput(@BufferPointer)
ResultPointer = Incompatible.Descriptor(ByteBuffer())
WideCode = Incompatible.BadReturn(Buffer)
StatusCode = Incompatible.WrongArity(0)
StatusCode = Incompatible.WrongUid(0, Buffer)
ResultPointer = Incompatible.DifferentCase(Buffer)
ResultPointer = Incompatible.Mangled(Buffer)
ResultPointer = Incompatible.WrongSize(Buffer, "text", 5)
ResultPointer = Callback(Buffer)
ResultPointer = CopyText(Buffer, "text")
ResultPointer = CopyText(@ByteBuffer(1), "text")
ResultPointer = CopyText(@Grid(1, -2), "text")
ResultPointer = CopyText(RecordValue.TextBytes, "text")
ResultPointer = CopyText(TextCells(0), "1234567")
ResultPointer = CopyText(@TextCells(1), "1234567")
ResultPointer = CopyText(Buffer, Chr(116, 101, 120, 116, 0, 120))
ResultPointer = CopyChecked(Buffer, !"text\0more", 5)
StatusCode = CreateTemporary("name-XXXXXX")
Print "gets(x), getpw(x), mktemp(x), vfork(), strcpy(x), strcat(x)"
System 0

' end of test_native_unsafe_safe.bas
