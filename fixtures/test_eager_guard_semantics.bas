' Project: fb-linter regression tests
' File: test_eager_guard_semantics.bas
' Purpose: Exercise eager pointer and array guard relationships.
' Responsibilities: Exact storage, evaluation order and short-circuit controls.
' This file intentionally does NOT execute potentially invalid accesses.
#Lang "fb"

Type GuardHolder
    data_ptr As Long Ptr
    fixed_values(0 To 3) As Long
    dynamic_values(Any) As Long
End Type

Private Function GuardValue(ByVal value As Long) As Long
    Return value
End Function

Sub EagerPointerInputs(ByVal data_ptr As Long Ptr, ByVal other As Long Ptr, _
    ByVal twice As Long Ptr Ptr, ByVal index As Long, ByVal ready As Boolean, _
    ByRef first As GuardHolder, ByRef second As GuardHolder)
    If data_ptr <> 0 And *data_ptr > 0 Then ' pointer-and
        Print 1
    End If
    If data_ptr = 0 Or *data_ptr > 0 Then ' pointer-or
        Print 2
    End If
    If 0 <> data_ptr And data_ptr[index] > 0 Then ' pointer-index
        Print 3
    End If
    If 0 = data_ptr Or data_ptr[index] > 0 Then ' pointer-index-or
        Print 4
    End If
    If twice <> 0 And **twice > 0 Then ' multiple-dereferences
        Print 5
    End If
    If first.data_ptr <> 0 And *first.data_ptr > 0 Then ' same-field
        Print 6
    End If
    If data_ptr <> 0 And GuardValue(*data_ptr) > 0 Then ' argument-read
        Print 7
    End If
    If data_ptr <> 0 And (*data_ptr > 0 AndAlso ready) Then ' unrelated-short-circuit
        Print 8
    End If
    If data_ptr <> 0 And (ready AndAlso *data_ptr > 0) Then ' conditional-read
        Print 9
    End If
    ' Changing the token alone cannot repair these guards. Advice must also
    ' require the correct null polarity and put the check before the read.
    If data_ptr = 0 And *data_ptr > 0 Then ' wrong-and-polarity
        Print 10
    End If
    If data_ptr <> 0 Or *data_ptr > 0 Then ' wrong-or-polarity
        Print 11
    End If
    If *data_ptr > 0 And data_ptr <> 0 Then ' reversed-and
        Print 12
    End If
    If *data_ptr > 0 Or data_ptr = 0 Then ' reversed-or
        Print 13
    End If

    If data_ptr <> 0 AndAlso *data_ptr > 0 Then ' short-circuit-and
        Print 14
    End If
    If data_ptr = 0 OrElse *data_ptr > 0 Then ' short-circuit-or
        Print 15
    End If
    If data_ptr <> 0 And (data_ptr <> 0 AndAlso *data_ptr > 0) Then ' protected-inner-and
        Print 16
    End If
    If data_ptr = 0 Or (data_ptr = 0 OrElse *data_ptr > 0) Then ' protected-inner-or
        Print 17
    End If
    If data_ptr <> 0 And (False AndAlso *data_ptr > 0) Then ' skipped-inner-read
        Print 18
    End If
    If data_ptr <> 0 And *other > 0 Then ' different-pointer
        Print 19
    End If
    If first.data_ptr <> 0 And *second.data_ptr > 0 Then ' different-field-receiver
        Print 20
    End If
    If data_ptr <> 0 And @*data_ptr <> 0 Then ' pointer-address
        Print 21
    End If
    If data_ptr <> 0 And SizeOf(*data_ptr) > 0 Then ' pointer-size-query
        Print 22
    End If
    If data_ptr = 0 Or index * index > 0 Then ' multiplication
        Print 23
    End If
End Sub

Sub EagerArrayInputs(ByVal index As Long, ByVal other_index As Long, _
    ByRef first As GuardHolder, ByRef second As GuardHolder)
    Dim values(0 To 3) As Long
    Dim others(0 To 3) As Long
    Dim grid(0 To 3, 0 To 3) As Long
    If index <= UBound(values) And values(index) > 0 Then ' array-upper
        Print 1
    End If
    If UBound(values) >= index And values(index) > 0 Then ' reversed-bound-comparison
        Print 2
    End If
    If index >= LBound(values) And values(index) > 0 Then ' array-lower
        Print 3
    End If
    If index <= UBound(grid, 2) And grid(other_index, index) > 0 Then ' array-dimension
        Print 4
    End If
    If index <= UBound(first.dynamic_values) And first.dynamic_values(index) > 0 Then ' dynamic-same-receiver
        Print 5
    End If
    If index <= UBound(values) And (values(index) > 0 AndAlso other_index > 0) Then ' array-unrelated-short-circuit
        Print 6
    End If
    If values(index) > 0 And index <= UBound(values) Then ' reversed-array-guard
        Print 7
    End If
    If index > UBound(values) And values(index) > 0 Then ' wrong-array-polarity
        Print 8
    End If

    If index <= UBound(values) AndAlso values(index) > 0 Then ' array-short-circuit
        Print 9
    End If
    If index <= UBound(values) And (index <= UBound(values) AndAlso values(index) > 0) Then ' array-protected-inner
        Print 10
    End If
    If index <= UBound(values) And others(index) > 0 Then ' different-array
        Print 11
    End If
    If index <= UBound(values) And values(other_index) > 0 Then ' different-index
        Print 12
    End If
    If index <= UBound(first.dynamic_values) And second.dynamic_values(index) > 0 Then ' dynamic-different-receiver
        Print 13
    End If
    If index <= UBound(values) And values(CByte(index)) > 0 Then ' different-index-conversion
        Print 14
    End If
    If index <= UBound(values) And @values(index) <> 0 Then ' array-address
        Print 15
    End If
    If index <= UBound(values) And SizeOf(values(index)) > 0 Then ' array-size-query
        Print 16
    End If
    If index <= UBound(values) And other_index > 0 Then ' bound-query-without-access
        Print 17
    End If
End Sub

' end of test_eager_guard_semantics.bas
