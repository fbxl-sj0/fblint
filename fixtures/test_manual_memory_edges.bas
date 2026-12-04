' Project: fb-linter manual memory qualification
' File: test_manual_memory_edges.bas
' Purpose: Retain discarded, null and unreachable source calls without NEW helpers.
' Responsibilities: Explicit allocator/release calls and generated quiet controls.
' This file intentionally does NOT execute its allocations.
#lang "fb"
#include once "crt/stdlib.bi"
Allocate(16) ' MEMORY: Allocate,1
malloc(16) ' MEMORY: malloc,1
Deallocate(0) ' MEMORY: Deallocate,1
free(0) ' MEMORY: free,1
#Define GetRaw(n) Allocate(n)
GetRaw(16) ' MEMORY: GetRaw,1
#Define ReleaseRaw(v) Deallocate(v)
ReleaseRaw(0) ' MEMORY: ReleaseRaw,1
#Define NewOne() New Integer
Dim As Integer Ptr object_value = NewOne()
#Define DeleteOne(p) Delete p
DeleteOne(object_value)
If 0 Then
    Deallocate(0) ' MEMORY: Deallocate,1
    free(0) ' MEMORY: free,1
End If
' end of test_manual_memory_edges.bas
