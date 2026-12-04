' Project: fb-linter required operator qualification
' File: test_required_operators.bas
' Purpose: Distinguish native operator roles from tightly written unrelated syntax.
' Responsibilities: Assignments, comparisons, Boolean/UDT operations and quiet bounds.
' This file intentionally does NOT evaluate its expressions or rewrite source.
#lang "fb"
Dim As Integer left_value, right_value, result_value
left_value=1 ' REQUIRED: =,1
result_value= left_value ' REQUIRED: =,1
result_value =left_value ' REQUIRED: =,1
result_value+=1 ' REQUIRED: +=,1
result_value -=1 ' REQUIRED: -=,1
result_value*= 2 ' REQUIRED: *=,1
result_value\=2 ' REQUIRED: \=,1
result_value/=2 ' REQUIRED: /=,1
result_value^=2 ' REQUIRED: ^=,1
result_value And=1 ' REQUIRED: And=,1
result_value Or=1 ' REQUIRED: Or=,1
result_value Xor=1 ' REQUIRED: Xor=,1
result_value Eqv=1 ' REQUIRED: Eqv=,1
result_value Imp=1 ' REQUIRED: Imp=,1
result_value Shl=1 ' REQUIRED: Shl=,1
result_value Shr=1 ' REQUIRED: Shr=,1
result_value Mod=2 ' REQUIRED: Mod=,1
result_value = left_value=right_value ' REQUIRED: =,2
result_value = left_value<>right_value ' REQUIRED: <>,1
result_value = left_value<right_value ' REQUIRED: <,1
result_value = left_value>right_value ' REQUIRED: >,1
result_value = left_value<=right_value ' REQUIRED: <=,1
result_value = left_value>=right_value ' REQUIRED: >=,1
result_value = (left_value)AndAlso(right_value) ' REQUIRED: AndAlso,1
result_value = (left_value)OrElse(right_value) ' REQUIRED: OrElse,1
result_value = 1=2 ' REQUIRED: =,2
Const fixed_value=3 ' REQUIRED: =,1
Enum NativeValues
    FirstValue=4 ' REQUIRED: =,1
End Enum
Declare Sub OptionalValue(ByVal item As Integer=5) ' REQUIRED: =,1
Sub OptionalValue(ByVal item As Integer)
End Sub
Dim As Integer initialized_value=>6 ' REQUIRED: =>,1
Dim aggregate_values(0 To 1) As Integer={1, 2} ' REQUIRED: =,1
Dim uninitialized_value As Integer=Any ' REQUIRED: =,1
Declare Sub DescriptorValue(values() As Integer=Any) ' REQUIRED: =,1
Sub DescriptorValue(values() As Integer)
End Sub
Dim As Integer first_value=1, second_value=2 ' REQUIRED: =,1|=,2
Dim bounded_values(0 To (1=1) + 2) As Integer ' REQUIRED: =,1
' Supplementary-text coordinate control, independently checked in six encodings.
' FB-LINTER: DISABLE-NEXT-LINE FBL004
Dim comment_value /' = ) supplementary: 😀 '/ As Integer=1 ' REQUIRED: =,2
Dim multiline_values _
    (0 To 1) _
    As Integer _
    ={1, 2} ' REQUIRED: =,1
Extern alias_value Alias "a=b)" As Integer
Function ResultValue() As Integer
    ResultValue=7 ' REQUIRED: =,1
End Function
Dim As String text_value
text_value = "a"&"b" ' REQUIRED: &,1
text_value &="c" ' REQUIRED: &=,1
Type BoxedValue
    value As Integer
    Declare Property Item() As Integer
    Declare Property Item(ByVal replacement As Integer)
End Type
Type FieldValue
    field_value As Integer=1 ' REQUIRED: =,1
End Type
Property BoxedValue.Item() As Integer
    Return value
End Property
Property BoxedValue.Item(ByVal replacement As Integer)
    value = replacement
End Property
Operator =(ByRef first As BoxedValue, ByRef second As BoxedValue) As Integer
    Return first.value = second.value
End Operator
Dim As BoxedValue first_box, second_box
Dim positional_box As BoxedValue=(1) ' REQUIRED: =,1
result_value = first_box=second_box ' REQUIRED: =,2
first_box.Item=8 ' REQUIRED: =,1
Type DerivedValue Extends Object
End Type
Dim As DerivedValue instance
Dim As Object Ptr base_pointer = @instance
result_value = (*base_pointer)Is DerivedValue ' REQUIRED: Is,1

' These roles belong to other rules, not to the generic required operator rule.
result_value = left_value+right_value
result_value = (left_value)And(right_value)
result_value = left_value Mod(right_value)
result_value = -right_value
result_value = Not(right_value)
Dim As Integer Ptr pointer_value = @left_value
result_value = *pointer_value
result_value = CInt<32>(2.0)
Dim As Integer<32> narrow_value
Declare Sub TypedValue(ByVal item As Integer<32>)
Sub TypedValue(ByVal item As Integer<32>)
End Sub
' A block comment or explicit continuation already separates the tokens.
result_value = left_value/'comment'/=/'comment'/right_value
result_value = left_value _
    = right_value
result_value = left_value =_
    right_value
text_value = "a=b<>c&d"
#Define HiddenOperation(a, b) ((a)=(b))
result_value = HiddenOperation(left_value, right_value)
#Define NamedDeclaration(n) Dim n As Integer
NamedDeclaration(macro_value)
#If 0
unresolved=other
#EndIf
Declare Sub UnnamedDescriptor(() As Integer=Any) ' REQUIRED: =,1
Declare Sub SpacedUnnamedDescriptor(() As Integer = Any)
' end of test_required_operators.bas
