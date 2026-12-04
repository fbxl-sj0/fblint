' Project: fb-linter regression tests
' File: test_array_guard_boundaries.bas
' Purpose: Exercise exact array guards and conditional element reads.
' Responsibilities: Storage owners, dimensions, index expressions and controls.
' This file intentionally does NOT execute potentially invalid array accesses.
#Lang "fb"

Type ArrayGuardHolder
    values(0 To 3) As Long
    dynamic_values(Any) As Long
End Type
Type ArrayGuardOuter
    item As ArrayGuardHolder
End Type
Type ArrayGuardValue
    value As Long
End Type
Declare Function ArrayGuardChoose(ByRef item As ArrayGuardHolder) As ArrayGuardHolder Ptr
Private Function ArrayGuardTake(ByVal value As Long) As Long
    Return value
End Function

Sub ArrayGuardBoundaryInputs(ByVal index As Long, ByVal other_index As Long, ByVal ready As Boolean, _
    ByRef item As ArrayGuardHolder, ByRef other As ArrayGuardHolder, ByRef outer As ArrayGuardOuter, _
    ByVal holder_ptr As ArrayGuardHolder Ptr)
    Dim values(0 To 3) As Long, grid(0 To 3, 0 To 3) As Long
    Dim holders(0 To 1) As ArrayGuardHolder, records(0 To 3) As ArrayGuardValue
    #Define ARRAY_GUARD_BOUND UBound(values)
    #Define ARRAY_GUARD_READ values(index)
    If (index) <= UBound(values) And values((index)) > 0 Then Print 1 ' grouped
    If index + 1 <= UBound(values) And values(index + 1) > 0 Then Print 2 ' compound-index
    If CByte(index) <= UBound(values) And values(CByte(index)) > 0 Then Print 3 ' matching-conversion
    If index <= UBound(item.values) And item.values(index) > 0 Then Print 4 ' fixed-field
    If index <= UBound(item.dynamic_values) And item.dynamic_values(index) > 0 Then Print 5 ' dynamic-field
    If index <= UBound(holder_ptr->values) And holder_ptr->values(index) > 0 Then Print 6 ' pointer-receiver
    If index <= UBound(outer.item.values) And outer.item.values(index) > 0 Then Print 7 ' nested-receiver
    If index <= UBound(holders(other_index).values) And holders(other_index).values(index) > 0 Then Print 8 ' indexed-receiver
    If index <= UBound(values) And ArrayGuardTake(values(index)) > 0 Then Print 9 ' argument-read
    If index <= ARRAY_GUARD_BOUND And ARRAY_GUARD_READ > 0 Then Print 10 ' macros
    If index = UBound(values) And values(index) > 0 Then Print 11 ' equality
    If values(index) > 0 And index >= LBound(values) Then Print 12 ' reversed-lower
    If index < LBound(values) And values(index) > 0 Then Print 13 ' wrong-lower-polarity
    If index >= LBound(values) And index <= UBound(values) And values(index) > 0 Then Print 14 ' two-bounds
    If index <= UBound(records) And records(index).value > 0 Then Print 15 ' record-member-read
    If index <= UBound(grid, 2) And grid(other_index, index) > 0 Then Print 16 ' second-dimension
    If index <= UBound(values) And (ready AndAlso values(index) > 0) Then Print 17 ' conditional-read
    If ready Then
        Print 0
    ElseIf index <= UBound(values) And values(index) > 0 Then ' elseif
        Print 18
    End If
    If index <= UBound(values) _
       And values(index) > 0 Then Print 19 ' continuation

    If index <= UBound(values) AndAlso values(index) > 0 Then Print 20 ' short-circuit
    If index <= UBound(values) And (index <= UBound(values) AndAlso values(index) > 0) Then Print 21 ' protected-inner
    If index <= UBound(values) AndAlso (index <= UBound(values) And values(index) > 0) Then Print 22 ' protected-outer
    If index > UBound(values) OrElse (index <= UBound(values) And values(index) > 0) Then Print 23 ' protected-or-else
    If index <= UBound(values) And (False AndAlso values(index) > 0) Then Print 24 ' skipped-read
    If False AndAlso (index <= UBound(values) And values(index) > 0) Then Print 25 ' skipped-candidate
    If index <= UBound(values) And values(CByte(index)) > 0 Then Print 26 ' different-conversion
    If index <= UBound(item.values) And other.values(index) > 0 Then Print 27 ' different-receiver
    If index <= UBound(holders(index).values) And holders(other_index).values(index) > 0 Then Print 28 ' different-receiver-index
    If index <= UBound(grid, 2) And grid(index, other_index) > 0 Then Print 29 ' different-dimension-index
    If index <= UBound(values) And @values(index) <> 0 Then Print 30 ' fixed-address
    If index <= UBound(item.dynamic_values) And @item.dynamic_values(index) <> 0 Then Print 31 ' dynamic-address
    If index <= UBound(records) And @records(index).value <> 0 Then Print 32 ' member-address
    If index <= UBound(values) And SizeOf(values(index)) > 0 Then Print 33 ' fixed-size-query
    If index <= UBound(item.dynamic_values) And SizeOf(item.dynamic_values(index)) > 0 Then Print 34 ' dynamic-size-query
    If index <= UBound(ArrayGuardChoose(item)->values()) And ArrayGuardChoose(item)->values(index) > 0 Then Print 35 ' opaque-receiver
    If index <= UBound(values) And ArrayGuardTake(index) > 0 Then Print 36 ' no-array-read
End Sub

Sub ArrayGuardFormalInputs(values() As Long, ByVal index As Long)
    If index <= UBound(values) And values(index) > 0 Then Print 1 ' bydesc
End Sub

Sub ArrayGuardGroupedBounds(ByVal index As Long)
    Dim values(0 To 3) As Long
    If index <= (UBound(values)) And values(index) > 0 Then Print 1 ' grouped-bound
    If index >= ((LBound(values))) And values(index) > 0 Then Print 2 ' grouped-lower-bound
    If index <= CLngInt(UBound(values)) And values(index) > 0 Then Print 3 ' widened-bound
    If index <= CByte(UBound(values)) And values(index) > 0 Then Print 4 ' narrowed-bound
    If index <= UBound(values, 0) And values(index) > 0 Then Print 5 ' rank-query
    If index <= UBound(values, index) And values(index) > 0 Then Print 6 ' unknown-dimension
End Sub

Sub ArrayGuardUnsignedBounds(ByVal index As ULongInt)
    Dim dynamic_values(Any) As Long, fixed_values(0 To 3) As Long
    ReDim dynamic_values(-3 To -1)
    If index <= UBound(dynamic_values) And dynamic_values(index) > 0 Then Print 1 ' unsigned-bound
    If index <= UBound(dynamic_values) AndAlso (index <= UBound(dynamic_values) And dynamic_values(index) > 0) Then Print 2 ' wrapped-outer-bound
    If index <= UBound(fixed_values) AndAlso (index <= UBound(fixed_values) And fixed_values(index) > 0) Then Print 3 ' preserved-constant-bound
End Sub
' end of test_array_guard_boundaries.bas
