' Project: fb-linter integer identity tests
' File: test_integer_identity_contexts.bas
' Purpose: Distinguish ordinary values from required reference-argument copies.
' Responsibilities: Storage, calls, conversions, overloads and effect controls.
' This file intentionally does NOT implement policy or return expired storage.
#lang "fb"
Dim Shared StoredNumber As Integer = 17
Dim Shared StoredUnsigned As UInteger = 17
Dim StoredArray(0 To 1) As Integer
Dim StoredPointer As Integer Ptr = @StoredNumber
Type StoredRecord
    Item As Integer
End Type
Dim RecordValue As StoredRecord
Sub ChangeNumber(ByRef Destination As Integer)
    Destination = 99
End Sub
Sub ChangeUnsigned(ByRef Destination As UInteger)
    Destination = 99
End Sub
Sub ChangeShort(ByRef Destination As Short)
    Destination = 99
End Sub
Sub ChangeDouble(ByRef Destination As Double)
    Destination = 99
End Sub
Sub ReadValue(ByVal InputValue As Integer)
    Print InputValue
End Sub
Function NextValue() As Integer
    Return 7
End Function
Function ReferenceValue() ByRef As Integer
    Return StoredNumber
End Function

' Removing these value operations would pass the original writable storage.
ChangeNumber StoredNumber + 0
ChangeNumber CInt(StoredNumber + 0)
ChangeNumber CInt(CInt((StoredNumber * 1)))
ChangeUnsigned CUnsg(StoredNumber Or 0)
ChangeNumber StoredArray(0) Xor 0
ChangeNumber *StoredPointer + 0
ChangeNumber RecordValue.Item Shl 0
ChangeNumber ReferenceValue() \ 1
ChangeNumber CInt(ReferenceValue() + 0)
ChangeNumber CInt(StoredUnsigned) + 0

' ByVal and real conversions retain the required materialization.
ReadValue StoredNumber + 0 ' EXPECT-IDENTITY@24
ChangeShort CShort(StoredNumber + 0) ' EXPECT-IDENTITY@33
ChangeDouble CDbl(StoredNumber * 1) ' EXPECT-IDENTITY@32
ChangeNumber NextValue() + 0 ' EXPECT-IDENTITY@26
ChangeNumber (StoredNumber + 2) * 1 ' EXPECT-IDENTITY@33
ChangeNumber CInt(CShort(StoredNumber)) + 0 ' EXPECT-IDENTITY@41
ChangeNumber IIf(StoredNumber = 17, StoredNumber, 0) + 0 ' EXPECT-IDENTITY@54
ChangeNumber CInt(7) Mod CInt(30) ' EXPECT-IDENTITY@22

' Neutral values computed by calls or conditional evaluation are not pure.
Print StoredNumber + (NextValue() * 0)
Print StoredNumber + IIf(NextValue(), 0, 0)
Print StoredNumber + (NextValue() And 0)

Type UserNumber
    Item As Integer
End Type
Operator +(ByRef LeftValue As UserNumber, ByVal RightValue As Integer) As Integer
    Return LeftValue.Item + RightValue
End Operator
Dim UserValue As UserNumber
Print UserValue + 0
Print StoredPointer + 0

' Equal widths do not make Long and native Integer interchangeable.
#ifdef __FB_64BIT__
Sub SelectValue Overload(ByVal InputValue As Long)
    Print InputValue
End Sub
Sub SelectValue Overload(ByVal InputValue As Integer)
    Print InputValue
End Sub
Dim LongValue As Long = 17
SelectValue LongValue + 0
#endif

#define VALUE_IDENTITY(value) ((value) + 0)
ChangeNumber VALUE_IDENTITY(StoredNumber)
ReadValue VALUE_IDENTITY(StoredNumber) ' EXPECT-IDENTITY@11
Print VALUE_IDENTITY(NextValue()) ' EXPECT-IDENTITY@7
#define ZERO_OPERAND (2 - 2)
Print StoredNumber + ZERO_OPERAND ' EXPECT-IDENTITY@20
' end of test_integer_identity_contexts.bas
