' Project: fb-linter configured type policy
' File: test_primitive_keywords.bas
' Purpose: Cover every primitive keyword accepted by the observer.
' Responsibilities: Integer families, strings, fixed storage and ANY prototypes.
' This file intentionally does NOT execute the subject or use inferred types.
#lang "fb"
Dim boolean_value As Boolean ' TYPE: Boolean,1
Dim byte_value As Byte ' TYPE: Byte,1
Dim ubyte_value As UByte ' TYPE: UByte,1
Dim short_value As Short ' TYPE: Short,1
Dim ushort_value As UShort ' TYPE: UShort,1
Dim integer_value As Integer ' TYPE: Integer,1
Dim uinteger_value As UInteger ' TYPE: UInteger,1
Dim long_value As Long ' TYPE: Long,1
Dim ulong_value As ULong ' TYPE: ULong,1
Dim longint_value As LongInt ' TYPE: LongInt,1
Dim ulongint_value As ULongInt ' TYPE: ULongInt,1
Dim single_value As Single ' TYPE: Single,1
Dim double_value As Double ' TYPE: Double,1
Dim string_value As String ' TYPE: String,1
Dim ustring_value As UString ' TYPE: UString,1
Dim zstring_value As ZString * 8 ' TYPE: ZString,1
Dim wstring_value As WString * 8 ' TYPE: WString,1
Declare Sub accept_any(ByRef As Any) ' TYPE: Any,1
' end of test_primitive_keywords.bas
