' Project: fb-linter null deletion qualification
' File: delete_null.bas
' Purpose: Exercise compiler-owned null tests and sole deletion statements.
' Responsibilities: Scalar/array deletes, exact member storage and IF arms.
' This file intentionally does NOT execute inspection procedures.
Type Holder
    Value As Long Ptr
End Type
Type OuterHolder
    Inner As Holder
End Type
Dim Shared As Long Count
Function FetchPointer() As Long Ptr
    Count += 1
    Return 0
End Function
#Define GuardDelete(Value) If Value Then Delete Value
#Define NestedGuard(Value) GuardDelete(Value)
#Define TypedNull CPtr(Long Ptr, 0)
#Define TypedGuard(Value) If CPtr(Any Ptr, 0) <> Value Then Delete Value
Sub InspectDelete(ByVal P As Long Ptr, ByVal Q As Long Ptr, ByRef A As Holder, ByRef B As Holder, _
    ByVal AP As Holder Ptr, ByRef OuterValue As OuterHolder, ByRef OtherOuter As OuterHolder, ByVal Mode As Long)
    If P Then Delete P ' DELETE-GUARD: If
    If P <> 0 Then ' DELETE-GUARD: If
        Delete P
    End If
    If 0 <> P Then Delete P ' DELETE-GUARD: If
    If (P) Then Delete P ' DELETE-GUARD: If
    If P = 0 Then Delete P ' DELETE-NULL: If
    If 0 = P Then Delete P ' DELETE-NULL: If
    If P Then Delete[] P ' DELETE-GUARD: If
    If A.Value Then Delete A.Value ' DELETE-GUARD: If
    If AP->Value Then Delete AP->Value ' DELETE-GUARD: If
    If OuterValue.Inner.Value Then Delete OuterValue.Inner.Value ' DELETE-GUARD: If
    If OuterValue.Inner.Value <> 0 Then Delete OuterValue.Inner.Value ' DELETE-GUARD: If
    If P <> CPtr(Long Ptr, 0) Then Delete P ' DELETE-GUARD: If
    If CPtr(Long Ptr, 0) = P Then Delete P ' DELETE-NULL: If
    If CPtr(Any Ptr, 0) <> P Then Delete P ' DELETE-GUARD: If
    If OuterValue.Inner.Value = CPtr(Long Ptr, 0) Then Delete OuterValue.Inner.Value ' DELETE-NULL: If
    If P <> TypedNull Then Delete P ' DELETE-GUARD: If
    If P Then ' DELETE-GUARD: If
        Delete P
    Else
        Count += 1
    End If
    If Mode Then
        Count += 1
    ElseIf P <> 0 Then ' DELETE-GUARD: ElseIf
        Delete P
    End If
    GuardDelete(P) ' DELETE-GUARD: GuardDelete
    NestedGuard(P) ' DELETE-GUARD: NestedGuard
    TypedGuard(P) ' DELETE-GUARD: TypedGuard
    If P Then Delete Q
    If A.Value Then Delete B.Value
    If OuterValue.Inner.Value Then Delete OtherOuter.Inner.Value
    If A.Value Then Delete P
    If FetchPointer() Then Delete P
    If P Then
        Count += 1
        Delete P
    End If
    If P < 0 Then Delete P
    If P <> CPtr(Long Ptr, 1) Then Delete P
    If CPtr(Long Ptr, 1) = P Then Delete P
    If P = Q Then Delete P
    If Mode Then Delete P
    Delete P
    If Mode Then Count += 1 Else Delete P
End Sub
' end of delete_null.bas
