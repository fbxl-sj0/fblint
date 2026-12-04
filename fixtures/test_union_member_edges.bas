' Project: fb-linter union-access policy
' File: test_union_member_edges.bas
' Purpose: Verify original member selections around macro arguments and queries.
' Responsibilities: Compiler-owned receiver kinds and physical diagnostic sites.
' This file intentionally does NOT execute its member calls.
#lang "fb"
Union EdgeOverlay
    value As Long
    Const constant_value = 3
    Enum ChoiceValue
        nested_constant = 4
    End Enum
    Declare Function read_value() As Long
End Union
Function EdgeOverlay.read_value() As Long
    Return value ' UNION: value,1
End Function
Dim object_value As EdgeOverlay
Dim object_array(0 To 1) As EdgeOverlay
Dim result_value As Long
#Define IDENTITY_VALUE(v) (v)
#Define DOUBLE_VALUE(v) (IDENTITY_VALUE(v)+IDENTITY_VALUE(v))
result_value = IDENTITY_VALUE(object_value.constant_value) ' UNION: IDENTITY_VALUE,1
result_value = DOUBLE_VALUE(object_value.constant_value) ' UNION: DOUBLE_VALUE,1
result_value = IDENTITY_VALUE(object_value.read_value()) ' UNION: IDENTITY_VALUE,1
result_value = IDENTITY_VALUE(EdgeOverlay.constant_value)
result_value = object_array(1).read_value() ' UNION: read_value,1
result_value = Len(object_value.constant_value) ' UNION: constant_value,1
result_value = Len(EdgeOverlay.constant_value)
result_value = object_value.ChoiceValue.nested_constant ' UNION: ChoiceValue,1|nested_constant,1
result_value = EdgeOverlay.ChoiceValue.nested_constant
Type EdgeRecord
    value As Long
    Static shared_value As Long
    Const constant_value = 2
    Enum ChoiceValue
        nested_constant = 5
    End Enum
    Declare Static Function read_value() As Long
End Type
Dim EdgeRecord.shared_value As Long
Function EdgeRecord.read_value() As Long
    Return EdgeRecord.constant_value
End Function
Dim record_value As EdgeRecord
result_value = record_value.shared_value
result_value = record_value.constant_value
result_value = record_value.read_value()
result_value = record_value.ChoiceValue.nested_constant
' end of test_union_member_edges.bas
