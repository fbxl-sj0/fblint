' Project: fb-linter external allocator regression
' File: c_allocators.bas
' Purpose: Check exact imported C allocator identities and type-sized arguments.
' Responsibilities: Three allocator families, typed destinations and identity refusals.
' This file intentionally does NOT link or execute allocation calls.

Extern "C"
    Declare Function RawMalloc Alias "malloc" (ByVal Bytes As UInteger) As Any Ptr
    Declare Function RawCalloc Alias "calloc" (ByVal Count As UInteger, ByVal Bytes As UInteger) As Any Ptr
    Declare Function RawRealloc Alias "realloc" (ByVal Value As Any Ptr, ByVal Bytes As UInteger) As Any Ptr
End Extern

Sub AllocationSites()
    Dim As Long Ptr A = CPtr(Long Ptr, RawMalloc(SizeOf(Byte))) ' EXPECT: FBL-PTR-048
    Dim As Long Ptr B = CPtr(Long Ptr, RawCalloc(2, SizeOf(Byte))) ' EXPECT: FBL-PTR-048
    Dim As Long Ptr C = CPtr(Long Ptr, RawRealloc(0, SizeOf(Byte))) ' EXPECT: FBL-PTR-048
    Dim As Long Ptr Exact = CPtr(Long Ptr, RawMalloc(SizeOf(Long)))
    Dim As Any Ptr Untyped = RawMalloc(SizeOf(Byte))
    Dim As Byte Ptr Bytes = CPtr(Byte Ptr, RawMalloc(SizeOf(Long)))
End Sub

Type Holder
    Value As Long Ptr
End Type

Sub DestinationSites(ByRef Item As Holder)
    Item.Value = CPtr(Long Ptr, RawMalloc(SizeOf(Byte))) ' EXPECT: FBL-PTR-048
End Sub

Function ReturnedStorage() As Long Ptr
    Return CPtr(Long Ptr, RawMalloc(SizeOf(Byte))) ' EXPECT: FBL-PTR-048
End Function

Namespace WrongSignature
    Extern "C"
        Declare Function SignedSize Alias "malloc" (ByVal Bytes As Integer) As Any Ptr
        Declare Function WrongResult Alias "malloc" (ByVal Bytes As UInteger) As Long
        Declare Function WrongCount Alias "malloc" (ByVal A As UInteger, ByVal B As UInteger) As Any Ptr
    End Extern
    Sub QuietSites()
        Dim As Long Ptr A = CPtr(Long Ptr, SignedSize(SizeOf(Byte)))
        Dim As Long Ptr B = CPtr(Long Ptr, CUInt(WrongResult(SizeOf(Byte))))
        Dim As Long Ptr C = CPtr(Long Ptr, WrongCount(SizeOf(Byte), 0))
    End Sub
End Namespace

Namespace BodyIdentity
    Function LocalAllocator CDecl Alias "malloc" (ByVal Bytes As UInteger) As Any Ptr
        Return 0
    End Function
    Sub QuietSite()
        Dim As Long Ptr Value = CPtr(Long Ptr, LocalAllocator(SizeOf(Byte)))
    End Sub
End Namespace

' end of c_allocators.bas
