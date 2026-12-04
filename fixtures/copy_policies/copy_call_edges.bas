' Project: fb-linter native copy call qualification
' File: copy_call_edges.bas
' Purpose: Distinguish object mutation from pointer-field and virtual const use.
' Responsibilities: Independent expensive-parameter sites and compilable const contracts.
' This file intentionally does NOT execute calls or assume a const pointer has a const pointee.
#Lang "fb"

Type PointerValue
    Text As String
    Target As Long Ptr
End Type

Private Function WritePointee(ByVal Value As Long Ptr) As Long
    *Value = 7
    Return *Value
End Function

Private Function PointerFieldCall(ByVal Item As PointerValue) As Long ' COPY-PARAM: Item
    Return WritePointee(Item.Target)
End Function

Private Function PointerFieldConstContract(ByRef Item As Const PointerValue) As Long
    Return WritePointee(Item.Target)
End Function

Private Function PointeeWrite(ByVal Item As PointerValue) As Long ' COPY-PARAM: Item
    *Item.Target = 9
    Return *Item.Target
End Function

Private Function PointeeWriteConstContract(ByRef Item As Const PointerValue) As Long
    *Item.Target = 9
    Return *Item.Target
End Function

Type VirtualValue Extends Object
    Text As String
    Declare Const Virtual Function Size() As Long
    Declare Virtual Sub Change()
End Type

Const Function VirtualValue.Size() As Long
    Return Len(Text)
End Function

Sub VirtualValue.Change()
    Text += "changed"
End Sub

Private Function VirtualConstCall(ByVal Item As VirtualValue) As Long ' COPY-PARAM: Item
    Return Item.Size()
End Function

Private Function VirtualConstContract(ByRef Item As Const VirtualValue) As Long
    Return Item.Size()
End Function

Private Function VirtualMutableCall(ByVal Item As VirtualValue) As Long
    Item.Change()
    Return Len(Item.Text)
End Function

Private Sub ResetPointer(ByRef Value As Long Ptr)
    Value = 0
End Sub

Private Function PointerFieldReset(ByVal Item As PointerValue) As Long
    ResetPointer(Item.Target)
    Return Len(Item.Text)
End Function

Private Sub LocalPointerField()
    Dim Original As PointerValue
    Dim Copied As PointerValue = Original ' COPY-LOCAL: Copied
    Print WritePointee(Copied.Target)
End Sub

Private Sub LoopPointerField()
    Dim Items(0 To 2) As PointerValue
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As PointerValue = Items(IndexValue) ' COPY-LOOP: Item
        Print WritePointee(Item.Target)
    Next IndexValue
End Sub

' end of copy_call_edges.bas
