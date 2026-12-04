' Project: fb-linter regression fixtures
' File: fixed_width_long.bas
' Purpose: Check FreeBASIC fixed widths without assuming the C long ABI.
' Responsibilities: Native widths, aliases, pointers and unrelated type names.
' This file intentionally does NOT declare a foreign C interface.
#Lang "fb"

#Assert SizeOf(Long) = 4
#Assert SizeOf(ULong) = 4
#Assert SizeOf(LongInt) = 8
#Assert SizeOf(ULongInt) = 8

Type LongAlias As LongInt
Type LongNamedString As String
Type BelongsToRecord
    Value As Long
End Type
#Assert SizeOf(LongAlias) = 8
#Assert SizeOf(BelongsToRecord) = 4

Dim As Long Signed32 = -1
Dim As ULong Unsigned32 = 1
Dim As LongInt Signed64 = -1
Dim As ULongInt Unsigned64 = 1
Dim As LongAlias AliasValue = -1
Dim As Long Ptr PointerValue = 0
Dim As LongNamedString TextValue = "ok"
Dim As BelongsToRecord RecordValue
RecordValue.Value = Signed32

#If Defined(FIXED_WIDTH_NATIVE_PROBE)
    Print SizeOf(Signed32)
    Print SizeOf(Unsigned32)
    Print SizeOf(Signed64)
    Print SizeOf(Unsigned64)
#EndIf

' Read the declarations without dereferencing or converting a pointer.
If RecordValue.Value <> Signed32 OrElse AliasValue <> Signed64 OrElse _
   Unsigned32 <> Unsigned64 OrElse PointerValue <> 0 OrElse TextValue <> "ok" Then End 1

' end of fixed_width_long.bas
