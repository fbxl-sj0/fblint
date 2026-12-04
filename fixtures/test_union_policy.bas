' Project: fb-linter union-access policy
' File: test_union_policy.bas
' Purpose: Separate actual object selections from type/offset member queries.
' Responsibilities: Native receivers, anonymous storage and per-occurrence macros.
' This file intentionally does NOT execute any union reads or writes.
#lang "fb"
Type PlainValue
    number As Integer
End Type
Union OverlayValue
    number As Integer
    nested_value As PlainValue
End Union
Type AnonymousValue
    Union
        first_value As Integer
        second_value As Double
    End Union
End Type
Union AnonymousRecord
    Type
        first_value As Integer
        second_value As Integer
    End Type
    raw_value As LongInt
End Union
Dim overlay As OverlayValue, ordinary As PlainValue, anonymous As AnonymousValue
overlay.number = 1 ' UNION: number,1
overlay.nested_value.number = 2 ' UNION: nested_value,1
ordinary.number = 1
Dim ptr_value As OverlayValue Ptr = @overlay
ptr_value->number = 3 ' UNION: number,1
With overlay
    .number = 4 ' UNION: number,1
End With
anonymous.first_value = 5 ' UNION: first_value,1
Dim anonymous_record As AnonymousRecord
anonymous_record.first_value = 6 ' UNION: first_value,1
Dim expression_query As Integer = SizeOf(overlay.number) ' UNION: number,1
Dim type_query As Integer = SizeOf(OverlayValue.number)
Dim nested_type_query As Integer = SizeOf(OverlayValue.nested_value.number)
Dim len_type_query As Integer = Len(OverlayValue.number)
Dim type_of_expression As TypeOf(overlay.number) ' UNION: number,1
Dim type_of_type As TypeOf(OverlayValue.number)
Dim nested_query As Integer = SizeOf(TypeOf(overlay.number)) ' UNION: number,1
Dim address_value As Integer Ptr = @overlay.number ' UNION: number,1
#Define MIXED_MEMBER(v,t) (SizeOf(t.number)+(v).number)
Dim mixed_result As Integer = MIXED_MEMBER(overlay,OverlayValue) ' UNION: MIXED_MEMBER,1
#Define READ_NESTED(v) ((v).nested_value.number)
Dim nested_result As Integer = READ_NESTED(overlay) ' UNION: READ_NESTED,1
#Define WRAPPED_MEMBER(v,t) MIXED_MEMBER(v,t)
Dim wrapped_result As Integer = WRAPPED_MEMBER(overlay,OverlayValue) ' UNION: WRAPPED_MEMBER,1
#Define QUERY_MEMBER(t) SizeOf(t.nested_value.number)
Dim macro_type_query As Integer = QUERY_MEMBER(OverlayValue)
Dim offset_result As Integer = OffsetOf(OverlayValue,number)
#Undef OffsetOf
#Define OffsetOf(t,f) overlay.f
Dim source_offset As Integer = OffsetOf(OverlayValue,number) ' UNION: OffsetOf,1
' FB-LINTER: DISABLE-NEXT-LINE FBL-DESIGN-015
overlay.number = 7
' end of test_union_policy.bas
