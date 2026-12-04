' Project: fb-linter procedure-use policy
' File: test_single_use_edges.bas
' Purpose: Exercise definition identity, linkage, callbacks and generated bodies.
' Responsibilities: Forward declarations, namespace binding and macro use counts.
' This file intentionally does NOT execute callbacks or generated helpers.
#lang "fb"
#pragma private
Declare Function forward_once() As Long
Function forward_once() As Long ' SINGLE: forward_once,1
    Return 1
End Function
#pragma private = 0
Namespace ClosedSpace
    Private Function selected_once() As Long ' SINGLE: selected_once,1
        Return 2
    End Function
End Namespace
Private Function callback_once(ByVal item As Long) As Long ' SINGLE: callback_once,1
    Return item
End Function
Private Function twice_expanded() As Long
    Return 3
End Function
#macro DEFINE_HELPER()
    Private Function generated_once() As Long
        Return 4
    End Function
#endmacro
DEFINE_HELPER() ' SINGLE: DEFINE_HELPER,1
Dim result_value As Long
result_value = forward_once() + ClosedSpace.selected_once()
Dim handler As Function(ByVal As Long) As Long = @callback_once
result_value = handler(1) + handler(2)
result_value = generated_once()
#Define TWICE() (twice_expanded()+twice_expanded())
result_value = TWICE()
Private Sub address_twice()
End Sub
#Define READ_ADDRESS_TWICE() IIf(@address_twice = @address_twice, 1, 0)
result_value = READ_ADDRESS_TWICE()
Private Sub address_group() ' SINGLE: address_group,1
End Sub
Type CallbackType As Sub()
Dim grouped_handler As CallbackType = CPtr(CallbackType, (@address_group))
#macro DEFINE_RECURSIVE_HELPERS()
    Private Sub recursive_macro_once()
        recursive_macro_once()
    End Sub
    Private Sub recursive_macro_twice()
        recursive_macro_twice()
        recursive_macro_twice()
    End Sub
#endmacro
DEFINE_RECURSIVE_HELPERS() ' SINGLE: DEFINE_RECURSIVE_HELPERS,1
Type ExportedHolder
    value As Long
    Declare Function driver() As Long
    Private:
    Declare Function member_helper() As Long
End Type
Function ExportedHolder.member_helper() As Long
    Return value
End Function
Function ExportedHolder.driver() As Long
    Return member_helper()
End Function
Dim exported_value As ExportedHolder
result_value = exported_value.driver()
Declare Function imported_value Alias "outside_value"() As Long
result_value = imported_value()
' end of test_single_use_edges.bas
