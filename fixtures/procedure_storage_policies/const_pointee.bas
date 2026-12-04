' Project: fb-linter pointer parameter constness
' File: const_pointee.bas
' Purpose: Exercise pointee reads, writes, escapes and overload boundaries.
' Responsibilities: Exact formal names and semantic use controls.
' This file intentionally does NOT execute unsafe pointer accesses.
Declare Sub MutableUse(ByVal PointerValue As Integer Ptr)
Declare Sub ReadUse(ByVal PointerValue As Const Integer Ptr)
Sub ReadScalar(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Dim Value As Integer = *PointerValue
End Sub
Sub ReadIndex(ByVal PointerValue As Double Ptr) ' POINTEE: PointerValue
    Dim Value As Double = PointerValue[1]
End Sub
Sub ComparePointer(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    If PointerValue = 0 Then Exit Sub
End Sub
Sub WriteScalar(ByVal PointerValue As Integer Ptr)
    *PointerValue = 7
End Sub
Sub WriteIndex(ByVal PointerValue As Double Ptr)
    PointerValue[1] = 4.5
End Sub
Sub PassMutable(ByVal PointerValue As Integer Ptr)
    MutableUse(PointerValue)
End Sub
Sub PassReadOnly(ByVal PointerValue As Integer Ptr)
    ReadUse(PointerValue)
End Sub
Sub ReadDereferencedCall(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Print *PointerValue
End Sub
Sub MutableAlias(ByVal PointerValue As Integer Ptr)
    Dim LocalPointer As Integer Ptr = PointerValue
End Sub
Sub ReadOnlyAlias(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    Dim LocalPointer As Const Integer Ptr = PointerValue
End Sub
Sub MovePointer(ByVal PointerValue As Integer Ptr) ' POINTEE: PointerValue
    PointerValue += 1
    Dim Value As Integer = *PointerValue
End Sub
Sub UnusedPointer(ByVal PointerValue As Integer Ptr)
End Sub
Sub AlreadyConst(ByVal PointerValue As Const Integer Ptr)
    Dim Value As Integer = *PointerValue
End Sub
Sub PointerPointer(ByVal PointerValue As Integer Ptr Ptr)
    Dim Value As Integer = **PointerValue
End Sub
Function EscapeResult(ByVal PointerValue As Integer Ptr) As Integer Ptr
    Return PointerValue
End Function
Function ReturnScalar(ByVal PointerValue As Integer Ptr) As Integer ' POINTEE: PointerValue
    Return *PointerValue
End Function
' end of const_pointee.bas
