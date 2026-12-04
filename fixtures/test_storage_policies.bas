' Project: fb-linter native storage policy qualification
' File: test_storage_policies.bas
' Purpose: Distinguish explicit raw allocation and union access from ordinary code.
' Responsibilities: Native API identities, direct fields, pointers and quiet controls.
' This file intentionally does NOT execute allocation or union reads.
#lang "fb"
#include once "crt/stdlib.bi"
Dim As Any Ptr raw_value
raw_value = Allocate(16) ' MEMORY: Allocate,1
raw_value = Callocate(16) ' MEMORY: Callocate,1
raw_value = Reallocate(raw_value, 32) ' MEMORY: Reallocate,1
Deallocate(raw_value) ' MEMORY: Deallocate,1
raw_value = malloc(16) ' MEMORY: malloc,1
raw_value = calloc(2, 16) ' MEMORY: calloc,1
raw_value = realloc(raw_value, 32) ' MEMORY: realloc,1
free(raw_value) ' MEMORY: free,1
Declare Function native_malloc Cdecl Alias "malloc"(ByVal bytes As UInteger) As Any Ptr
raw_value = native_malloc(16) ' MEMORY: native_malloc,1
Declare Function wrong_malloc Cdecl Alias "malloc"(ByVal bytes As Double) As Any Ptr
raw_value = wrong_malloc(16)
Namespace OtherApi
    Declare Function malloc Cdecl Alias "different_allocator"(ByVal bytes As UInteger) As Any Ptr
End Namespace
raw_value = OtherApi.malloc(16)
Namespace LocalApi
    Function local_malloc Cdecl Alias "malloc"(ByVal bytes As UInteger) As Any Ptr
        Return 0
    End Function
End Namespace
raw_value = LocalApi.local_malloc(16)
Dim allocator As Function Cdecl(ByVal As UInteger) As Any Ptr = ProcPtr(malloc)
raw_value = allocator(16)
Dim As Any Ptr folded_away = IIf(0, Allocate(16), 0) ' MEMORY: Allocate,1
Dim As Integer unevaluated_size = SizeOf(malloc(16)) ' MEMORY: malloc,1
Dim As Integer Ptr object_value = New Integer
Delete object_value
Union OverlayValue
    integer_value As Integer
    floating_value As Double
End Union
Dim As OverlayValue overlay
overlay.integer_value = 1
Dim As Double observed_value = overlay.floating_value
Dim As Integer Ptr member_pointer = @overlay.integer_value
Dim As OverlayValue Ptr overlay_pointer = @overlay
overlay_pointer->integer_value = 2
With overlay
    .integer_value = 3
End With
Type OrdinaryValue
    integer_value As Integer
End Type
Dim As OrdinaryValue ordinary
ordinary.integer_value = 1
Type AnonymousValue
    Union
        first_value As Integer
        second_value As Double
    End Union
End Type
Dim As AnonymousValue anonymous_value
anonymous_value.first_value = 1
Union OuterOverlay
    nested_value As OrdinaryValue
    raw_value As Integer
End Union
Dim As OuterOverlay outer_value
outer_value.nested_value.integer_value = 1
Dim As Integer member_size = SizeOf(overlay.integer_value)
Dim As Integer member_offset = OffsetOf(OverlayValue, integer_value)
#Define ReadOverlay(v) ((v).floating_value)
observed_value = ReadOverlay(overlay)
#Define GetRaw(n) Allocate(n)
raw_value = GetRaw(16) ' MEMORY: GetRaw,1
#Define ReleaseRaw(v) Deallocate(v)
ReleaseRaw(raw_value) ' MEMORY: ReleaseRaw,1
' end of test_storage_policies.bas
