' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_small_loop_counter_safe.bas
'
' Purpose:
'
'     Verify that representable dynamic For bounds do not trigger the
'     too-small-counter warning.
'
' Responsibilities:
'
'     - cover bounds whose complete numeric ranges fit their counters
'     - use the compiler target width for Integer and UInteger bounds
'     - keep constant bounds outside the compiler-backed dynamic check
'
' This file intentionally does NOT contain:
'
'     - a known dynamic bound outside the loop counter's numeric range

#lang "fb"

Sub ExerciseRepresentableCounters(ByVal byteLimit As Byte, _
    ByVal unsignedByteLimit As UByte, ByVal wideLimit As Long, _
    ByVal targetSizedLimit As Integer, _
    ByVal unsignedTargetLimit As UInteger)

    For shortIndex As Short = 0 To byteLimit
        If shortIndex = 1 Then Exit For
    Next shortIndex

    For unsignedIndex As UShort = 0 To unsignedByteLimit
        If unsignedIndex = 1 Then Exit For
    Next unsignedIndex

    For constantIndex As Byte = 0 To 10
        If constantIndex = 1 Then Exit For
    Next constantIndex

    For wideIndex As Long = 0 To wideLimit
        If wideIndex = 1 Then Exit For
    Next wideIndex

    For integerIndex As Byte = 0 To targetSizedLimit ' EXPECT: FBL-LOOP-011
        If integerIndex = 1 Then Exit For
    Next integerIndex

    For unsignedIntegerIndex As UByte = 0 To unsignedTargetLimit ' EXPECT: FBL-LOOP-011
        If unsignedIntegerIndex = 1 Then Exit For
    Next unsignedIntegerIndex
End Sub

' end of test_small_loop_counter_safe.bas
