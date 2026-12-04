' Project: fb-linter regression tests
' File: test_pointer_guard_boundaries.bas
' Purpose: Exercise pointer guard binding, conversions and nested read paths.
' Responsibilities: Independently reviewed hazards and protected controls.
' This file intentionally does NOT execute its potentially invalid accesses.
#Lang "fb"

#Define GUARD_READ(value) *value
Const GuardZero As Long = 0

Namespace GuardGlobal
    Dim Shared data_ptr As Long Ptr
End Namespace

Type GuardRecord
    data_ptr As Long Ptr
    value As Long
End Type

Type GuardProbe
    value As Long
End Type

Private Function GuardProbeValue(ByVal value As Long) As GuardProbe
    Dim result As GuardProbe
    result.value = value
    Return result
End Function

Operator >(ByRef first As GuardProbe, ByRef second As GuardProbe) As Boolean
    Return first.value > second.value
End Operator

Sub PointerBoundaries(ByVal data_ptr As Long Ptr, ByVal twice As Long Ptr Ptr, _
    ByVal ready As Boolean, ByRef first As GuardRecord, ByRef second As GuardRecord)
    If (data_ptr) <> GuardZero And *(data_ptr) > 0 Then ' grouped-pointer
        Print 1
    End If
    If data_ptr <> 0 And GUARD_READ(data_ptr) > 0 Then ' macro-read
        Print 2
    End If
    If data_ptr <> 0 And *CPtr(Byte Ptr, data_ptr) > 0 Then ' pointer-reinterpretation
        Print 3
    End If
    If CPtr(Byte Ptr, data_ptr) <> 0 And *data_ptr > 0 Then ' reinterpreted-guard
        Print 4
    End If
    If *twice <> 0 And **twice > 0 Then ' intermediate-pointer
        Print 5
    End If
    If *twice <> 0 And *(*twice) > 0 Then ' grouped-intermediate-pointer
        Print 6
    End If
    If data_ptr <> 0 And GuardProbeValue(*data_ptr) > GuardProbeValue(0) Then ' overloaded-read
        Print 7
    End If
    If first.data_ptr <> 0 And *first.data_ptr > 0 Then ' record-pointer
        Print 8
    End If
    If ready Then
        Print 9
    ElseIf data_ptr <> 0 And *data_ptr > 0 Then ' elseif-read
        Print 10
    End If
    If data_ptr <> 0 And _
       *data_ptr > 0 Then ' continued-read
        Print 11
    End If

    If data_ptr <> 0 AndAlso (data_ptr <> 0 And *data_ptr > 0) Then ' outer-protected-and
        Print 12
    End If
    If data_ptr = 0 OrElse (data_ptr = 0 Or *data_ptr > 0) Then ' outer-protected-or
        Print 13
    End If
    If False AndAlso (data_ptr <> 0 And *data_ptr > 0) Then ' unreachable-guard
        Print 14
    End If
    If data_ptr <> 0 And GuardGlobal.data_ptr[0] > 0 Then ' same-spelling-other-binding
        Print 15
    End If
    If first.data_ptr <> 0 And *second.data_ptr > 0 Then ' other-record-pointer
        Print 16
    End If
    If data_ptr <> 0 And @(*CPtr(GuardRecord Ptr, data_ptr)).value <> 0 Then ' record-field-address
        Print 17
    End If
    If data_ptr <> 0 And SizeOf(GUARD_READ(data_ptr)) > 0 Then ' macro-size-query
        Print 18
    End If
    If data_ptr <> 0 And *CPtr(Byte Ptr, CUInt(CByte(CUInt(data_ptr)))) > 0 Then ' truncated-other-pointer
        Print 19
    End If
    If *twice <> 0 And @**twice <> 0 Then ' intermediate-address
        Print 20
    End If
    If twice <> 0 And @**twice <> 0 Then ' address-input-read
        Print 21
    End If
    If data_ptr <> 0 And *CPtr(Long Ptr, CUInt(data_ptr)) > 0 Then ' integer-round-trip
        Print 22
    End If
    If data_ptr <> 0 And *CPtr(Long Ptr, CUInt(CByte(CUInt(data_ptr)))) > 0 Then ' same-type-truncated-pointer
        Print 23
    End If
End Sub

Sub PointerArrayBoundaries(ByVal index As Integer, ByVal other_index As Integer)
    Dim values(0 To 1) As Long Ptr
    If values(0) <> 0 And *values(0) > 0 Then ' same-array-pointer
        Print 1
    End If
    If values(index) <> 0 And *values(index) > 0 Then ' same-indexed-pointer
        Print 2
    End If
    If values(0) <> 0 And *values(1) > 0 Then ' other-array-pointer
        Print 3
    End If
    If values(index) <> 0 And *values(other_index) > 0 Then ' other-indexed-pointer
        Print 4
    End If
End Sub

' end of test_pointer_guard_boundaries.bas
