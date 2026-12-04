' Project: fb-linter native copy access qualification
' File: copy_access_boundaries.bas
' Purpose: Retain ordinary calls, mutable paths and native copy sources.
' Responsibilities: Independent positive sites and mutation/escape controls.
' This file intentionally does NOT execute its diagnostic procedures.
#Lang "fb"

Private Function ScalarIdentity(ByVal Value As Long) As Long
    Return Value
End Function

Private Function ReadConst(ByRef Value As Const String) As Long
    Return Len(Value)
End Function

Private Function ReadValue(ByVal Value As String) As Long ' COPY-PARAM: Value
    Return Len(Value)
End Function

Private Sub WriteValue(ByRef Value As String)
    Value += "changed"
End Sub

Private Function NestedCall(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return ScalarIdentity(Len(Text))
End Function

Private Function ConstCall(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return ReadConst(Text)
End Function

Private Function ValueCall(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return ReadValue(Text)
End Function

Private Function MutableCall(ByVal Text As String) As Long
    WriteValue(Text)
    Return Len(Text)
End Function

Function PublicRead(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return Len(Text)
End Function

Declare Function PrototypeRead(ByVal OtherName As String) As Long
Function PrototypeRead(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return Len(Text)
End Function

Type ManagedValue
    Text As String
    Declare Const Function Size() As Long
    Declare Sub Change()
    Declare Function ReadParameter(ByVal Argument As String) As Long
End Type

Const Function ManagedValue.Size() As Long
    Return Len(Text)
End Function

Sub ManagedValue.Change()
    Text += "changed"
End Sub

Function ManagedValue.ReadParameter(ByVal Argument As String) As Long ' COPY-PARAM: Argument
    Text = "unrelated receiver change"
    Return Len(Argument)
End Function

Private Function ConstMember(ByVal Item As ManagedValue) As Long ' COPY-PARAM: Item
    Return Item.Size()
End Function

Private Function MutableMember(ByVal Item As ManagedValue) As Long
    Item.Change()
    Return Len(Item.Text)
End Function

Private Function FieldMutation(ByVal Item As ManagedValue) As Long
    Item.Text += "changed"
    Return Len(Item.Text)
End Function

Private Function FieldConstCall(ByVal Item As ManagedValue) As Long ' COPY-PARAM: Item
    Return ReadConst(Item.Text)
End Function

Private Function FieldMutableCall(ByVal Item As ManagedValue) As Long
    WriteValue(Item.Text)
    Return Len(Item.Text)
End Function

Private Sub FormalSources(ByRef Original As Const String)
    Dim Copied As String = Original ' COPY-LOCAL: Copied
    Print ReadConst(Copied)
End Sub

Private Sub ValueFormalSource(ByVal Original As String) ' COPY-PARAM: Original
    Dim Copied As String = Original ' COPY-LOCAL: Copied
    Print Copied
End Sub

Private Sub MutableFormalSource(ByRef Original As String)
    Dim Copied As String = Original
    Original += "changed"
    Print Copied
End Sub

Private Sub LocalConstCall()
    Dim Original As String = "original"
    Dim Copied As String = Original ' COPY-LOCAL: Copied
    Print ReadConst(Copied)
End Sub

Private Sub LocalMutableCall()
    Dim Original As String = "original"
    Dim Copied As String = Original
    WriteValue(Copied)
    Print Copied
End Sub

Private Sub DynamicTraversal()
    Dim Items() As String
    ReDim Items(0 To 2)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue) ' COPY-LOOP: Item
        Print ReadConst(Item)
    Next IndexValue
End Sub

Private Sub DynamicResize()
    Dim Items() As String
    ReDim Items(0 To 2)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue)
        ReDim Preserve Items(0 To 3)
        Print Item
    Next IndexValue
End Sub

Private Sub DynamicErase()
    Dim Items() As String
    ReDim Items(0 To 2)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue)
        Erase Items
        Print Item
    Next IndexValue
End Sub

Private Sub FixedConstMember()
    Dim Items(0 To 2) As ManagedValue
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As ManagedValue = Items(IndexValue) ' COPY-LOOP: Item
        Print Item.Size()
    Next IndexValue
End Sub

Private Sub FixedMutableMember()
    Dim Items(0 To 2) As ManagedValue
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As ManagedValue = Items(IndexValue)
        Item.Change()
    Next IndexValue
End Sub

Private Sub LocalMutableMember()
    Dim Original As ManagedValue
    Dim Copied As ManagedValue = Original
    Copied.Change()
End Sub

Private Sub LocalFieldMutation()
    Dim Original As ManagedValue
    Dim Copied As ManagedValue = Original
    Copied.Text += "changed"
    Print Copied.Text
End Sub

Private Function PointerEscape(ByVal Text As String) As Long
    Dim Escaped As String Ptr = @Text
    *Escaped = "changed"
    Return Len(Text)
End Function

Private Function OptionalRead(ByVal Text As String = "default") As Long ' COPY-PARAM: Text
    Return Len(Text)
End Function

Private Function UnusedCopy(ByVal Text As String) As Long ' COPY-PARAM: Text
    Return 0
End Function

Type ConstructedInput
    Text As String
    Declare Constructor(ByVal InputText As String)
End Type

Constructor ConstructedInput(ByVal InputText As String) ' COPY-PARAM: InputText
    Text = InputText
End Constructor

Type OverloadedInput
    Text As String
    Declare Operator Let(ByVal InputText As String)
End Type

Operator OverloadedInput.Let(ByVal InputText As String) ' COPY-PARAM: InputText
    Text = InputText
End Operator

' end of copy_access_boundaries.bas
