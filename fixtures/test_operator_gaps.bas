' Project: fb-linter operator gap qualification
' File: test_operator_gaps.bas
' Purpose: Separate native operator roles from presentation and unrelated text.
' Responsibilities: Four gap policies, folding, assignments and syntax boundaries.
' This file intentionally does NOT rewrite spacing or evaluate test expressions.
#lang "fb"
Dim As Integer left_value, right_value, result_value
result_value = left_value  + right_value ' GAP: 027,before,+,1
result_value = left_value +  right_value ' GAP: 028,after,+,1
result_value = left_value	+ right_value ' GAP: 029,before,+,1
result_value = left_value +	right_value ' GAP: 030,after,+,1
result_value = left_value 	 + 	 right_value ' GAP: 029,before,+,1|030,after,+,1
result_value  =  left_value ' GAP: 027,before,=,1|028,after,=,1
result_value	=	left_value ' GAP: 029,before,=,1|030,after,=,1
result_value  +=  1 ' GAP: 027,before,+=,1|028,after,+=,1
result_value = -  2 ' GAP: 028,after,-,1
result_value = left_value  +  -  right_value ' GAP: 027,before,+,1|028,after,+,1|028,after,-,1
result_value = (left_value  <=  right_value) ' GAP: 027,before,<=,1|028,after,<=,1
result_value = left_value  And  right_value ' GAP: 027,before,And,1|028,after,And,1
result_value = Not  right_value ' GAP: 028,after,Not,1
result_value = 1  +  2 ' GAP: 027,before,+,1|028,after,+,1
Const fixed_value =  3 ' GAP: 028,after,=,1
Enum Values
    FirstValue =  4 ' GAP: 028,after,=,1
End Enum
Declare Sub OptionalValue(ByVal item As Integer =  5) ' GAP: 028,after,=,1
Sub OptionalValue(ByVal item As Integer)
End Sub
Function ResultValue() As Integer
    ResultValue  =  6 ' GAP: 027,before,=,1|028,after,=,1
End Function
Dim initialized_value As Integer =  7 ' GAP: 028,after,=,1
Const folded_value = 1  +  2 ' GAP: 027,before,+,1|028,after,+,1
Dim As Integer Ptr pointer_value = @  left_value ' GAP: 028,after,@,1
result_value = *  pointer_value ' GAP: 028,after,*,1
Dim As Integer Ptr Ptr pointer_chain = @pointer_value
result_value = *  *  pointer_chain ' GAP: 028,after,*,1|028,after,*,2
pointer_value = VarPtr(left_value)
result_value = CInt<32>(2.0)
result_value = left_value  ^  right_value ' GAP: 027,before,^,1|028,after,^,1
result_value = left_value  AndAlso  right_value ' GAP: 027,before,AndAlso,1|028,after,AndAlso,1
result_value = left_value  <>  right_value ' GAP: 027,before,<>,1|028,after,<>,1

' Operator overloading changes dispatch, not the original presentation role.
Type BoxedValue
    value As Integer
    Declare Property Item() As Integer
    Declare Property Item(ByVal replacement As Integer)
End Type
Property BoxedValue.Item() As Integer
    Return value
End Property
Property BoxedValue.Item(ByVal replacement As Integer)
    value = replacement
End Property
Operator +(ByRef first As BoxedValue, ByRef second As BoxedValue) As BoxedValue
    Return Type<BoxedValue>(first.value + second.value)
End Operator
Dim As BoxedValue first_box, second_box, total_box
total_box = first_box  +  second_box ' GAP: 027,before,+,1|028,after,+,1
total_box.Item  =  8 ' GAP: 027,before,=,1|028,after,=,1

' Comments, strings and discarded/inactive source cannot establish operators.
Dim As String text_value = "left  +  right"
result_value = left_value /'  +  '/ + right_value
result_value = left_value + /' gap comment '/ right_value
result_value = left_value + _
    right_value
result_value = left_value _
    + right_value
#If 0
result_value = nonexistent  +  nonexistent
#EndIf
' end of test_operator_gaps.bas
