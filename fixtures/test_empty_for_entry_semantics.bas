' Project: fb-linter regression fixtures
' File: test_empty_for_entry_semantics.bas
' Purpose: Exercise compiler-selected empty FOR ranges and conversion controls.
' Responsibilities: Constant entry decisions, continued headers and source remapping.
' This file intentionally does NOT execute its test routine or predict termination.
#Lang "fb"

Sub EmptyForEntryProof(ByVal runtimeValue As Long)
    For reversedValue As Long = 3 To 1
        Exit For
    Next
    For narrowedValue As Byte = 257 To 0
        Exit For
    Next
    For roundedValue As Single = 16777217 To 16777216
        Exit For
    Next
    For fractionalValue As Double = 1.5 To 3.25 Step -0.25
        Exit For
    Next
    For equalValue As Long = 1 To 1
        Exit For
    Next
    For dynamicValue As Long = runtimeValue To 1
        Exit For
    Next
    For continuedValue As Long = _
        3 To _
        1
        Exit For
    Next
#Line 900 "virtual-for.bas"
    For mappedValue As Long = 3 To 1
        Exit For
    Next
End Sub

' end of test_empty_for_entry_semantics.bas
