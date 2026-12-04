' Project: fb-linter configured type policy
' File: test_disallowed_types.bas
' Purpose: Establish compiler observations for explicit named and primitive types.
' Responsibilities: Aliases, aggregates, enums, qualifiers, queries and macros.
' This file intentionally does NOT run the subject or guess type identities.
#lang "fb"
Namespace Forbidden
    Type RecordType
        item As Long
    End Type
    Enum EnumType
        FirstValue
    End Enum
    Type AliasType As RecordType ' TYPE: RecordType,1
    Type NumberType As Long
End Namespace
Namespace Allowed
    Type RecordType
        item As Long
    End Type
End Namespace
Dim named_value As Forbidden.RecordType ' TYPE: RecordType,1
Dim alias_value As Forbidden.AliasType ' TYPE: AliasType,1
Dim primitive_value As Double
Dim enum_value As Forbidden.EnumType ' TYPE: EnumType,1
Dim number_value As Forbidden.NumberType ' TYPE: NumberType,1
Dim pointer_value As Const Forbidden.RecordType Ptr ' TYPE: RecordType,1
Type CallbackType As Function(ByRef As Forbidden.RecordType) As Forbidden.RecordType ' TYPE: RecordType,1;RecordType,2
Declare Function read_value(ByRef As Forbidden.RecordType) As Forbidden.RecordType ' TYPE: RecordType,1;RecordType,2
Type HolderType
    member As Forbidden.RecordType ' TYPE: RecordType,1
End Type
Dim allowed_value As Allowed.RecordType
Dim cast_value As Any Ptr = CPtr(Forbidden.RecordType Ptr, 0) ' TYPE: RecordType,1
Dim query_size As UInteger = SizeOf(Forbidden.RecordType) ' TYPE: RecordType,1
Dim query_type As TypeOf(named_value)
#Define DECLARE_BAD(item) Dim item As Forbidden.RecordType
DECLARE_BAD(macro_value) ' TYPE: DECLARE_BAD,1
' end of test_disallowed_types.bas
