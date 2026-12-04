' Project: fb-linter procedure-use policy
' File: test_single_use.bas
' Purpose: Separate single bound procedure values from calls and declarations.
' Responsibilities: Direct/address/recursive/macro uses and independent overloads.
' This file intentionally does NOT execute the recursive or callback examples.
#lang "fb"
Private Function once_value() As Long ' SINGLE: once_value,1
    Return 1
End Function
Private Sub twice_value()
End Sub
Private Function result_assignment() As Long ' SINGLE: result_assignment,1
    result_assignment = 3
End Function
Private Sub address_value() ' SINGLE: address_value,1
End Sub
Private Sub recurse_value() ' SINGLE: recurse_value,1
    recurse_value()
End Sub
Private Sub never_value()
End Sub
Function public_value() As Long
    Return 4
End Function
Private Function choose_value Overload(ByVal item As Long) As Long
    Return item
End Function
Private Function choose_value Overload(ByVal item As Double) As Long ' SINGLE: choose_value,1
    Return CInt(item)
End Function
Private Function macro_value() As Long ' SINGLE: macro_value,1
    Return 5
End Function
Private Function macro_twice() As Long
    Return 6
End Function
Private Function argument_value() As Long ' SINGLE: argument_value,1
    Return 7
End Function
Private Function argument_twice() As Long
    Return 8
End Function
Private Function queried_value() As Long ' SINGLE: queried_value,1
    Return 9
End Function
Private Function queried_and_called() As Long
    Return 10
End Function
Dim result_value As Long
result_value = once_value()
twice_value()
twice_value()
result_value = result_assignment()
Dim callback_value As Sub() = @address_value
result_value = public_value()
result_value = choose_value(CDbl(1))
#Define READ_ONCE() macro_value()
#Define READ_TWICE() (macro_twice()+macro_twice())
result_value = READ_ONCE()
result_value = READ_TWICE()
' The argument is a procedure identifier, not an arbitrary expression.
' FB-LINTER: DISABLE-NEXT-LINE FBL-PP-001
#Define READ_ARGUMENT(f) (f())
' This macro also accepts an identifier which must remain callable.
' FB-LINTER: DISABLE-NEXT-LINE FBL-PP-001
#Define READ_ARGUMENT_TWICE(f) (f()+f())
result_value = READ_ARGUMENT(argument_value)
result_value = READ_ARGUMENT_TWICE(argument_twice)
result_value = SizeOf(queried_value)
result_value = SizeOf(queried_and_called)
result_value = queried_and_called()
' end of test_single_use.bas
