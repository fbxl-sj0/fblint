' Project: fb-linter union-access policy
' File: test_union_members.bas
' Purpose: Check non-field union members against the whole upstream matcher.
' Responsibilities: Static data, constants and method selections versus fields.
' This file intentionally does NOT execute its member calls.
#lang "fb"
Union MemberOverlay
    value As Long
    Static shared_value As Long
    Const constant_value = 3
    Declare Function read_value() As Long
    Declare Function read_again() As Long
    Declare Static Function static_value() As Long
    Declare Function choose Overload(ByVal item As Long) As Long
    Declare Static Function choose Overload(ByVal item As Double) As Long
    Enum ChoiceValue
        nested_constant = 4
    End Enum
End Union
Dim MemberOverlay.shared_value As Long
Function MemberOverlay.read_value() As Long
    Return value + read_again() ' UNION: value,1|read_again,1
End Function
Function MemberOverlay.read_again() As Long
    Return constant_value
End Function
Function MemberOverlay.static_value() As Long
    Return MemberOverlay.constant_value
End Function
Function MemberOverlay.choose(ByVal item As Long) As Long
    Return item
End Function
Function MemberOverlay.choose(ByVal item As Double) As Long
    Return CInt(item)
End Function
Dim object_value As MemberOverlay
Dim result_value As Long = object_value.read_value() ' UNION: read_value,1
object_value.shared_value = 1 ' UNION: shared_value,1
result_value = object_value.constant_value ' UNION: constant_value,1
MemberOverlay.shared_value = 2
result_value = MemberOverlay.constant_value
result_value = object_value.static_value() ' UNION: static_value,1
result_value = MemberOverlay.static_value()
result_value = object_value.choose(CLng(1)) ' UNION: choose,1
result_value = object_value.choose(CDbl(1)) ' UNION: choose,1
result_value = MemberOverlay.choose(CDbl(1))
result_value = SizeOf(object_value.shared_value) ' UNION: shared_value,1
result_value = SizeOf(MemberOverlay.shared_value)
result_value = SizeOf(MemberOverlay.read_value)
Dim inferred As TypeOf(object_value.constant_value) ' UNION: constant_value,1
With object_value
    result_value = .read_value() ' UNION: read_value,1
    result_value = .constant_value ' UNION: constant_value,1
End With
Dim object_ptr As MemberOverlay Ptr = @object_value
result_value = object_ptr->static_value() ' UNION: static_value,1
result_value = object_value.nested_constant ' UNION: nested_constant,1
result_value = MemberOverlay.nested_constant
' Keep real type qualification beside object selection of the same symbols.
' FB-LINTER: DISABLE-NEXT-LINE FBL-PP-001
#Define MIXED_DATA(v,t) ((v).shared_value+t.shared_value+(v).constant_value+t.constant_value)
' FB-LINTER: DISABLE-NEXT-LINE FBL-PP-001
#Define MIXED_CALL(v,t) ((v).static_value()+t.static_value())
#Define WRAPPED_CALL(v,t) MIXED_CALL(v,t)
#Define NESTED_CALL(v,t) ((v).choose(CLng(t.static_value())))
result_value = MIXED_DATA(object_value,MemberOverlay) ' UNION: MIXED_DATA,1
result_value = MIXED_CALL(object_value,MemberOverlay) ' UNION: MIXED_CALL,1
result_value = WRAPPED_CALL(object_value,MemberOverlay) ' UNION: WRAPPED_CALL,1
result_value = NESTED_CALL(object_value,MemberOverlay) ' UNION: NESTED_CALL,1
Type PlainRecord
    value As Long
    Enum ChoiceValue
        nested_constant = 2
    End Enum
    Declare Function read_value() As Long
End Type
Function PlainRecord.read_value() As Long
    Return value
End Function
Dim record_value As PlainRecord
result_value = record_value.read_value()
result_value = record_value.nested_constant
' end of test_union_members.bas
