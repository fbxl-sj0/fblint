' Project: fb-linter pointee constness boundary controls
' File: pointee_boundaries.bas
' Purpose: Distinguish body data access from pointer binding and ABI choices.
' Responsibilities: Aliases, references, overloads, methods and opaque code.
' This file intentionally does NOT execute pointer accesses or change signatures.
Declare Sub TouchValue(ByRef Value As Integer)
Declare Sub ReadValue(ByRef Value As Const Integer)
Declare Sub PointerSlot(ByVal Value As Integer Ptr Ptr)
Declare Sub AddressUse(ByVal Value As Integer Ptr)
Declare Sub WrittenPrototype(ByVal EarlierName As Integer Ptr)
Sub MutableReference(ByVal PointerValue As Integer Ptr)
    TouchValue(*PointerValue)
End Sub
Sub ConstReference(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    ReadValue(*PointerValue)
End Sub
Sub ExposeSlot(ByVal PointerValue As Integer Ptr)
    PointerSlot(@PointerValue)
End Sub
Sub ExposeCanceledAddress(ByVal PointerValue As Integer Ptr)
    AddressUse(@*PointerValue)
End Sub
Sub PointeeCompound(ByVal PointerValue As Integer Ptr)
    *PointerValue += 1
End Sub
Sub PointerRebind(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    PointerValue = 0
    If PointerValue <> 0 Then Print *PointerValue
End Sub
Sub PointerAssignmentArithmetic(ByVal PointerValue As Integer Ptr)
    PointerValue = PointerValue + 1
    Print *PointerValue
End Sub
Sub MutableRefAlias(ByVal PointerValue As Integer Ptr)
    Dim ByRef AliasValue As Integer = *PointerValue
    AliasValue = 3
End Sub
Sub ConstRefAlias(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Dim ByRef AliasValue As Const Integer = *PointerValue
    Print AliasValue
End Sub
Sub ByteRead(ByVal PointerValue As UByte Ptr) ' POINTEE: PointerValue
    Dim Value As UByte = *PointerValue
End Sub
Sub FloatRead(ByVal PointerValue As Single Ptr) ' POINTEE: PointerValue
    Dim Value As Single = *PointerValue
End Sub
Sub BooleanRead(ByVal PointerValue As Boolean Ptr) ' POINTEE: PointerValue
    Dim Value As Boolean = *PointerValue
End Sub
Sub ByReferencePointer(ByRef PointerValue As Integer Ptr)
    Print *PointerValue
End Sub
Type ObjectValue
    FieldValue As Integer
End Type
Sub AggregatePointer(ByVal PointerValue As ObjectValue Ptr)
    Print PointerValue->FieldValue
End Sub
Sub Collision Overload(ByVal PointerValue As Integer Ptr)
    Dim Value As Integer = *PointerValue
End Sub
Sub Collision Overload(ByVal PointerValue As Const Integer Ptr)
    Dim Value As Integer = *PointerValue
End Sub
Sub Distinct Overload(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Dim Value As Integer = *PointerValue
End Sub
Sub Distinct Overload(ByVal PointerValue As Const Double Ptr)
    Dim Value As Double = *PointerValue
End Sub
Sub WrittenPrototype(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Dim Value As Integer = *PointerValue
End Sub
Type ClassValue Extends Object
    Declare Virtual Sub VirtualRead(ByVal PointerValue As Integer Ptr)
    Declare Sub NormalRead(ByVal PointerValue As Integer Ptr)
End Type
Sub ClassValue.VirtualRead(ByVal PointerValue As Integer Ptr)
    Print *PointerValue
End Sub
Sub ClassValue.NormalRead(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Print *PointerValue
End Sub
Sub OpaqueBody(ByVal PointerValue As Integer Ptr)
    Asm
        nop
    End Asm
    Print *PointerValue
End Sub
Function ConstPointerResult(ByVal PointerValue As Integer Ptr) As Const Integer Ptr ' POINTEE: PointerValue
    Return PointerValue
End Function
Function MutableReferenceResult(ByVal PointerValue As Integer Ptr) ByRef As Integer
    Return *PointerValue
End Function
Function ConstReferenceResult(ByVal PointerValue As Integer Ptr) ByRef As Const Integer ' POINTEE: PointerValue
    Return *PointerValue
End Function
Operator +(ByRef Item As ObjectValue, ByVal PointerValue As Integer Ptr) As Integer ' POINTEE: PointerValue
    Return Item.FieldValue + *PointerValue
End Operator
Operator -(ByRef Item As ObjectValue, ByVal PointerValue As Const Integer Ptr) As Integer
    Return Item.FieldValue - *PointerValue
End Operator
' end of pointee_boundaries.bas
