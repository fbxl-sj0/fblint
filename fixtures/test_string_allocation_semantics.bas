' Project: fb-linter regression fixtures
' File: test_string_allocation_semantics.bas
' Purpose: Distinguish character counts from typed narrow string capacity.
' Responsibilities: Runtime calls, aliases, folded inputs and quiet controls.
' This file intentionally does NOT execute allocation or pointer operations.
#lang "fb"
Type TextPointer As ZString Ptr
#define CHARACTER_COUNT(value) Len(value)

Sub ReviewAllocations(ByRef TextValue As String, ByVal Capacity As UInteger)
    Dim As TextPointer First = CAllocate(Len(TextValue), SizeOf(ZString))
    Dim As ZString Ptr Second = CAllocate((Len(TextValue)), 1)
    Dim As ZString Ptr Third = CAllocate(Len(TextValue) + 0, 1)
    Dim As ZString Ptr Fourth = CAllocate(0 + Len(TextValue), 1)
    Dim As ZString Ptr Fifth = CAllocate(Len(TextValue) - (2 - 2), 1)
    Dim As ZString Ptr Sixth = CAllocate(CHARACTER_COUNT(TextValue), 1)
    Dim As ZString Ptr Seventh = CAllocate(Len("text"), 1)
    Dim As ZString Ptr Eighth = CAllocate(Len(""), 1)
    Dim As ZString Ptr WithTerminator = CAllocate(Len(TextValue) + 1, 1)
    Dim As ZString Ptr WithMoreSpace = CAllocate(2 * Len(TextValue) + 1, 1)
    Dim As ZString Ptr LargerElements = CAllocate(Len(TextValue), 2)
    Dim As ZString Ptr ExternalCapacity = CAllocate(Capacity, 1)
    Dim As Any Ptr RawStorage = CAllocate(Len(TextValue), 1)
    Dim As WString Ptr WideStorage = CAllocate(Len(TextValue), 1)
    Dim As Integer Values(0 To 3)
    Dim As ZString Ptr ArrayStorage = CAllocate(Len(Values), 1)
    Dim As ZString Ptr PointerStorage = CAllocate(Len(First), 1)
    Dim As UInteger QueryOnly = SizeOf(CAllocate(Len(TextValue), 1))
End Sub

Namespace UserAllocator
    Function CAllocate(ByVal CountValue As UInteger, ByVal ElementBytes As UInteger) As ZString Ptr
        Return 0
    End Function
    Sub ReviewUserCall(ByRef TextValue As String)
        Dim As ZString Ptr UserStorage = CAllocate(Len(TextValue), 1)
    End Sub
End Namespace
' end of test_string_allocation_semantics.bas
