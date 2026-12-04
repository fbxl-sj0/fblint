' Project: fb-linter integer rounding tests
' File: test_integer_rounding_cast_contexts.bas
' Purpose: Exercise nested storage wrappers and real value conversions.
' Responsibilities: Independently marked safe simplifications and copy barriers.
' This file intentionally does NOT implement lint decisions or return dead storage.
#lang "fb"
Dim Shared StoredNumber As Integer = 17
Dim Shared StoredUnsigned As UInteger = 17
Dim Shared StoredBoolean As Boolean = True
Dim Shared StoredReal As Double = 1.25
Dim NumberArray(0 To 1) As Integer
Dim NumberPointer As Integer Ptr = @StoredNumber
Type NumberRecord
    Item As Integer
End Type
Dim RecordValue As NumberRecord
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
Sub ChangeSingle(ByRef Destination As Single)
    Destination = 99
End Sub
Sub ChangeBoolean(ByRef Destination As Boolean)
    Destination = False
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

' Transparent outer wrappers must not hide the required original value copy.
ChangeNumber CInt(Int(StoredNumber))
ChangeNumber CInt((Fix(StoredNumber)))
ChangeNumber CInt(CInt(Int(StoredNumber)))
ChangeNumber CInt(Int(ReferenceValue()))
ChangeNumber CInt(Int(NumberArray(0)))
ChangeNumber CInt(Int(*NumberPointer))
ChangeNumber CInt(Int(RecordValue.Item))
ChangeNumber CSign(Int(StoredUnsigned))
ChangeUnsigned CUnsg(Fix(StoredNumber))

' Real outer conversions preserve the copy even after removing the rounding.
ChangeShort CShort(Int(StoredNumber)) ' EXPECT-INTEGER-ROUND@20
ChangeDouble CDbl(Int(StoredNumber)) ' EXPECT-INTEGER-ROUND@19
ChangeSingle CSng(Int(StoredNumber)) ' EXPECT-INTEGER-ROUND@19
ChangeBoolean CBool(Int(StoredNumber)) ' EXPECT-INTEGER-ROUND@21
ReadValue CInt(Int(StoredNumber)) ' EXPECT-INTEGER-ROUND@16

' An already-materialized replacement is safe in a selected ByRef context.
ChangeNumber CInt(Int(NextValue())) ' EXPECT-INTEGER-ROUND@19
ChangeNumber Int(CInt(StoredNumber + 1)) ' EXPECT-INTEGER-ROUND@14
ChangeNumber Int(CInt(NextValue())) ' EXPECT-INTEGER-ROUND@14
ChangeNumber CInt(Int(IIf(StoredNumber = 17, StoredNumber, 0))) ' EXPECT-INTEGER-ROUND@19
ChangeNumber Int(CInt(StoredBoolean)) ' EXPECT-INTEGER-ROUND@14
ChangeNumber Int(CInt(StoredReal)) ' EXPECT-INTEGER-ROUND@14
ChangeNumber CInt(Int(CInt(CShort(StoredNumber)))) ' EXPECT-INTEGER-ROUND@19
ChangeNumber CInt(Int(1)) ' EXPECT-INTEGER-ROUND@19

' Inner no-conversion casts can also expose storage if rounding is removed.
ChangeNumber Int(CInt(StoredNumber))
ChangeNumber Int(CInt(ReferenceValue()))
ChangeNumber Int(CSign(StoredUnsigned))
Print Int(CSign(StoredUnsigned)) ' EXPECT-INTEGER-ROUND@7
#define ROUND_NUMBER(value) CInt(Int(value))
ChangeNumber ROUND_NUMBER(StoredNumber)
ReadValue ROUND_NUMBER(StoredNumber) ' EXPECT-INTEGER-ROUND@11
' end of test_integer_rounding_cast_contexts.bas
