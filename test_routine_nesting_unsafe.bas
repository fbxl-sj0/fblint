/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_routine_nesting_unsafe.bas

    Purpose:

        Preserve the FBL114 diagnostic for nested FreeBASIC control blocks.

    Responsibilities:

        - exercise If, For, Do, While, With, Scope, and Select Case blocks
        - exceed a deliberately small configured nesting threshold

    This file intentionally does NOT contain:

        - conditional-compilation branches
        - macros or inline assembly
'/

#lang "fb"

Type NestingRecord
    value As Integer
End Type

Sub RoutineNestingUnsafe()
    Dim value As Integer = 1
    Dim counter As Integer
    Dim recordValue As NestingRecord

    If value > 0 Then
        For counter = 1 To 2
            Do While value > 0
                While value > 0 ' EXPECT: FBL114
                    With recordValue
                        Scope
                            Select Case value
                                Case 1
                                    value -= 1
                                    recordValue.value = counter
                            End Select
                        End Scope
                    End With
                Wend
            Loop
        Next
    End If
End Sub

' end of test_routine_nesting_unsafe.bas
