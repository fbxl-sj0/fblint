' Project: fb-linter regression fixtures
' File: test_pointer_lifetime_semantics.bas
' Purpose: Check addresses that outlive actual local storage owners.
' Responsibilities: Scalars, fields, arrays, aliases, joins, loops and quiet references.
' This file intentionally does NOT execute its unsafe functions.
#lang "fb"
Dim Shared longerLived As Long Ptr
Dim Shared stableValue As Long
Type LifetimeRecord
    value As Long
    pointerValue As Long Ptr
End Type
Dim Shared sharedRecord As LifetimeRecord
Declare Sub InspectPointer(ByVal value As Long Ptr)
Declare Sub ReplacePointer(ByRef value As Long Ptr)
Function local_scalar() As Long Ptr
    Dim value As Long
    Return @value ' EXPECT: FBL-PTR-012
End Function
Function local_field() As Long Ptr
    Dim record As LifetimeRecord
    Return @record.value ' EXPECT: FBL-PTR-012
End Function
Function local_array() As Long Ptr
    Dim values(0 To 3) As Long
    Return @values(1) ' EXPECT: FBL-PTR-012
End Function
Function copied_parameter(ByVal value As Long) As Long Ptr
    Return @value ' EXPECT: FBL-PTR-012
End Function
Function caller_reference(ByRef value As Long) As Long Ptr
    Return @value
End Function
Function caller_pointee(ByVal value As Long Ptr) As Long Ptr
    Return @*value
End Function
Function static_storage() As Long Ptr
    Static value As Long
    Return @value
End Function
Sub store_beyond_scope()
    Dim value As Long
    longerLived = @value ' EXPECT: FBL-PTR-011
    Dim outer As Long Ptr
    Scope
        Dim inner As Long
        outer = @inner ' EXPECT: FBL-PTR-011
    End Scope
    Dim sameScope As Long Ptr = @value
End Sub
Function shared_storage() As Long Ptr
    Return longerLived
End Function

' Alias flow is deliberately exercised separately from each direct address.
' A warning belongs at the longer-lived store or result assignment, not at the
' harmless local pointer initialization that first acquires the address.
Function alias_return() As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function alias_chain() As Long Ptr
    Dim value As Long
    Dim firstPointer As Long Ptr = @value
    Dim secondPointer As Long Ptr
    secondPointer = firstPointer
    Return secondPointer ' EXPECT: FBL-PTR-012
End Function

Function overwritten_alias() As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    pointerValue = @stableValue
    Return pointerValue
End Function

Function branch_alias(ByVal chooseLocal As Boolean) As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @stableValue
    If chooseLocal Then
        pointerValue = @value
    End If
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function loop_alias(ByVal repeatValue As Boolean) As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @stableValue
    While repeatValue
        pointerValue = @value
        repeatValue = False
    Wend
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function conditional_alias(ByVal chooseLocal As Boolean) As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = IIf(chooseLocal, @value, @stableValue)
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function constant_safe_alias() As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = IIf(False, @value, @stableValue)
    Return pointerValue
End Function

Function arithmetic_alias() As Long Ptr
    Dim values(0 To 2) As Long
    Dim pointerValue As Long Ptr = @values(0)
    Return pointerValue + 1 ' EXPECT: FBL-PTR-012
End Function

Function converted_alias() As Long Ptr
    Dim value As Long
    Dim pointerValue As Any Ptr = @value
    Return CPtr(Long Ptr, pointerValue) ' EXPECT: FBL-PTR-012
End Function

Function copied_parameter_alias(ByVal value As Long) As Long Ptr
    Dim pointerValue As Long Ptr = @value
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function caller_reference_alias(ByRef value As Long) As Long Ptr
    Dim pointerValue As Long Ptr = @value
    Return pointerValue
End Function

Function byvalue_call_preserves_alias() As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    InspectPointer(pointerValue)
    Return pointerValue ' EXPECT: FBL-PTR-012
End Function

Function byref_call_invalidates_alias() As Long Ptr
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    ReplacePointer(pointerValue)
    Return pointerValue
End Function

Sub store_in_caller_output(ByRef destination As Long Ptr)
    Dim value As Long
    destination = @value ' EXPECT: FBL-PTR-011
End Sub

Sub store_alias_in_caller_output(ByRef destination As Long Ptr)
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    destination = pointerValue ' EXPECT: FBL-PTR-011
End Sub

Sub store_in_caller_array(destination() As Long Ptr)
    Dim value As Long
    destination(LBound(destination)) = @value ' EXPECT: FBL-PTR-011
End Sub

Sub store_in_caller_record(ByRef destination As LifetimeRecord)
    Dim value As Long
    destination.pointerValue = @value ' EXPECT: FBL-PTR-011
End Sub

Sub store_through_caller_pointer(ByVal destination As Long Ptr Ptr)
    Dim value As Long
    *destination = @value ' EXPECT: FBL-PTR-011
End Sub

Sub store_caller_owned_address(ByRef destination As Long Ptr, ByRef value As Long)
    destination = @value
End Sub

Sub rebind_byvalue_pointer(ByVal destination As Long Ptr)
    Dim value As Long
    destination = @value
End Sub

Sub store_alias_globally()
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    longerLived = pointerValue ' EXPECT: FBL-PTR-011
End Sub

Sub store_alias_in_shared_field()
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    sharedRecord.pointerValue = pointerValue ' EXPECT: FBL-PTR-011
End Sub

Sub store_nested_alias()
    Dim outerPointer As Long Ptr
    Scope
        Dim innerValue As Long
        Dim innerPointer As Long Ptr = @innerValue
        outerPointer = innerPointer ' EXPECT: FBL-PTR-011
    End Scope
End Sub

Sub store_nested_alias_in_field()
    Dim outerRecord As LifetimeRecord
    Scope
        Dim innerValue As Long
        Dim innerPointer As Long Ptr = @innerValue
        outerRecord.pointerValue = innerPointer ' EXPECT: FBL-PTR-011
    End Scope
End Sub

Sub same_scope_alias()
    Dim value As Long
    Dim pointerValue As Long Ptr = @value
    Dim otherPointer As Long Ptr = pointerValue
    Dim record As LifetimeRecord
    record.pointerValue = otherPointer
End Sub
' end of test_pointer_lifetime_semantics.bas
