' Project: Writable executable mapping qualification
' File: calls.bas
' Purpose: Exercise actual C mapping and protection interfaces without execution.
' Responsibilities: Typed aliases and native protection expressions.
' This file intentionally does NOT allocate or execute memory on this host.
#lang "fb"
Extern "C"
    Declare Function map_memory Alias "mmap"(ByVal address_hint As Any Ptr, ByVal count As UInteger, _
        ByVal protection As Long, ByVal flags As Long, ByVal descriptor As Long, ByVal offset As LongInt) As Any Ptr
    Declare Function protect_memory Alias "mprotect"(ByVal address_hint As Any Ptr, ByVal count As UInteger, ByVal protection As Long) As Long
End Extern
Const write_bit = 2, execute_bit = 4
Dim region As Any Ptr
region = map_memory(0, 4096, write_bit Or execute_bit, 0, -1, 0) ' EXPECT_WX write_bit
Dim status_code As Long = protect_memory(region, 4096, 7) ' EXPECT_WX 7
' end of calls.bas
