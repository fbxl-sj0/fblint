' Project: fb-linter native widening destination qualification
' File: widening_destinations.bas
' Purpose: Exercise implicit widening into pointer offsets and 128-bit storage.
' Responsibilities: Native widths, explicit acknowledgements and early-widening controls.
' This file intentionally does NOT execute pointer arithmetic or subject products.
#lang "fb"
Sub Review(ByVal first As Long, ByVal second As Long, ByVal wide As LongInt, ByVal storage_pointer As Long Ptr)
    Dim extended As Integer<128> = wide * wide ' WIDE: *
    Dim unsigned_extended As UInteger<128> = wide * wide ' WIDE: *
    Dim result As Long Ptr
    result = storage_pointer + first * second ' Native arithmetic already uses the index width.
    result = first * second + storage_pointer ' Native arithmetic already uses the index width.
    result = storage_pointer - first * second ' Native arithmetic already uses the index width.
    Dim value As Long
    value = storage_pointer[first * second] ' Native arithmetic already uses the index width.
    Dim values(0 To 1) As Long
    value = values(first * second) ' Native arithmetic already uses the index width.
    extended = CLngInt(first) * second ' WIDE: *
    extended = Cast(Integer<128>, first) * second
    extended = Cast(Integer<128>, wide * wide)
    result = storage_pointer + CLngInt(first * second)
    result = storage_pointer + CLngInt(first) * second
    value = values(CLngInt(first * second))
    extended = wide * wide + Cast(Integer<128>, first) ' WIDE: *
    Dim ordinary As LongInt = (first * second) + 1
    ordinary = -(first * second)
End Sub
' end of widening_destinations.bas
