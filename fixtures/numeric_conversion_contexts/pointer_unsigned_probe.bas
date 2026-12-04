' Project: fb-linter unsigned pointer offset qualification
' File: pointer_unsigned_probe.bas
' Purpose: Check independent numeric policy selection on a native offset.
' Responsibilities: Unknown unsigned offset and an actual pointer result.
' This file intentionally does NOT execute pointer arithmetic.
#lang "fb"
Sub Review(ByVal count_value As UInteger, ByVal base_pointer As Long Ptr)
    Dim answer As Long Ptr = base_pointer + count_value
End Sub
' end of pointer_unsigned_probe.bas
