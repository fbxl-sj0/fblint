' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_small_loop_counter_unsafe.bas
'
' Purpose:
'
'     Exercise dynamic For bounds whose compiler-resolved value ranges do not
'     fit the narrow loop counter.
'
' Responsibilities:
'
'     - cover wider signed and unsigned dynamic bounds
'     - cover a signed bound that cannot fit an unsigned counter
'
' This file intentionally does NOT contain:
'
'     - constant bounds handled by the compiler warning
'     - function-call or compound-expression bounds

#lang "fb"

Sub ExerciseNarrowCounters(ByVal rowLimit As Long, _
    ByVal columnLimit As ULong, ByVal signedLimit As Byte, _
    ByVal sameTypeLimit As Byte)

    For rowIndex As Byte = 0 To rowLimit
        If rowIndex = 1 Then Exit For
    Next rowIndex

    For columnIndex As Short = 0 To columnLimit
        If columnIndex = 1 Then Exit For
    Next columnIndex

    For unsignedIndex As UShort = 0 To signedLimit
        If unsignedIndex = 1 Then Exit For
    Next unsignedIndex

    For sameTypeIndex As Byte = 0 To sameTypeLimit
        If sameTypeIndex = 1 Then Exit For
    Next sameTypeIndex
End Sub

' end of test_small_loop_counter_unsafe.bas
