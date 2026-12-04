' Project: fb-linter regression tests
' File: test_if_chain_semantics.bas
' Purpose: Exercise successive compiler-owned IF chain conditions.
' Responsibilities: Stable comparisons, actual selected ranges and controls.
' This file intentionally does NOT execute its test procedures.
#Lang "fb"

Dim Shared shared_value As Long
Declare Function ChainValue(ByRef value As Long) As Long
Type ChainRecord
    value As Long
End Type

Sub ChainDuplicate(ByVal value As Long, ByVal other As Long, ByRef reference As Long)
    If value = 7 Then
        value += 1
    ElseIf (value) = (7) Then ' duplicate-grouped
        value += 2
    End If
    If value + 2 = other * 3 Then
        value += 1
    ElseIf value + 2 = other * 3 Then ' duplicate-compound
        value += 2
    End If
    If CByte(value) = 7 Then
        value += 1
    ElseIf CByte(value) = 7 Then ' duplicate-cast
        value += 2
    End If
    If value = _
       7 Then
        value += 1
    ElseIf value = _
           7 Then ' duplicate-continuation
        value += 2
    End If
    #Define CHAIN_SEVEN (7)
    If value = CHAIN_SEVEN Then
        value += 1
    ElseIf value = CHAIN_SEVEN Then ' duplicate-macro-operand
        value += 2
    End If
    If value = 7 Then
        If other = 8 Then
            value += 1
        ElseIf other = 9 Then
            value += 2
        End If
    ElseIf value = 7 Then ' duplicate-outer
        value += 3
    End If
    If value > 10 Then
        value += 1
    ElseIf value > 20 Then ' covered-upper
        value += 2
    End If
    If value < 20 Then
        value += 1
    ElseIf value < 10 Then ' covered-lower
        value += 2
    End If
    If value >= 7 Then
        value += 1
    ElseIf 10 <= value Then ' covered-reversed
        value += 2
    End If
    If value <> 7 Then
        value += 1
    ElseIf value = 8 Then ' covered-exclusion
        value += 2
    End If

    If value = 7 Then
        value += 1
    ElseIf other = 7 Then
        value += 2
    End If
    If value > 20 Then
        value += 1
    ElseIf value > 10 Then
        value += 2
    End If
    If value < 10 Then
        value += 1
    ElseIf value > 20 Then
        value += 2
    End If
    If reference = 7 Then
        value += 1
    ElseIf reference = 7 Then
        value += 2
    End If
    If shared_value = 7 Then
        value += 1
    ElseIf shared_value = 7 Then
        value += 2
    End If
    If ChainValue(reference) = 7 Then
        value += 1
    ElseIf ChainValue(reference) = 7 Then
        value += 2
    End If
    If value = 7 Then value += 1
    If value = 7 Then value += 2
End Sub

Sub ChainFloat(ByVal value As Double)
    If value < 1.5 Then
        Print 1
    ElseIf value < 1.5 Then ' duplicate-float
        Print 2
    End If
    If value < 20 Then
        Print 1
    ElseIf value < 10 Then
        Print 2
    End If
End Sub

Sub ChainFields(ByRef value As ChainRecord)
    If value.value = 7 Then
        Print 1
    ElseIf value.value = 7 Then
        Print 2
    End If
End Sub

Sub ChainSelectedConstants(ByVal value As Long)
    Const seven As Byte = 7
    If value = seven Then
        Print 1
    ElseIf 7 = value Then ' duplicate-selected-reversed
        Print 2
    End If
    If value <= seven Then
        Print 1
    ElseIf 7 >= value Then ' duplicate-selected-ordering
        Print 2
    End If
End Sub
' end of test_if_chain_semantics.bas
