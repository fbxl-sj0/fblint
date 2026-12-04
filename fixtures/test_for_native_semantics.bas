' Project: fb-linter regression fixtures
' File: test_for_native_semantics.bas
' Purpose: Exercise compiler-selected FOR counters, bounds and converted steps.
' Responsibilities: Enum, alias, macro, rounding and dynamic expression cases.
' This file intentionally does NOT execute any loop.
#lang "fb"

Type RealCounter As Double
Enum CounterKind
    FirstCounter
    LastCounter
End Enum
#define FLOAT_HEADER For expandedCounter As RealCounter = 0 To 1

Sub NativeForProof(ByVal dynamicLimit As Integer)
    For maximumCounter As UByte = 0 To 255
        Exit For
    Next
    For fractionalCounter As Integer = 0 To 1 Step 0.4
        Exit For
    Next
    For wrappedCounter As UByte = 0 To 1 Step 256u
        Exit For
    Next
    For reverseCounter As Byte = 0 To 1 Step 128
        Exit For
    Next
    For enumCounter As CounterKind = FirstCounter To LastCounter Step 0
        Exit For
    Next
    For computedCounter As Integer = 3 - 0 To 1 Step 1
        Exit For
    Next
    For narrowCounter As Byte = 0 To dynamicLimit + 1
        Exit For
    Next
    For realValue As RealCounter = 0 To 1 Step 0.1
        Exit For
    Next
    FLOAT_HEADER
        Exit For
    Next
    For equalCounter As Integer = 1 To 1 Step -1
        Exit For
    Next
    For suppressedCounter As Integer = 0 To 1 Step 0 ' fblint: disable-line FBL-LOOP-002 -- exercise independent suppression.
        Exit For
    Next
#if 0
    For inactiveCounter As Integer = 0 To 1 Step 0
    Next
#endif
End Sub

' end of test_for_native_semantics.bas
