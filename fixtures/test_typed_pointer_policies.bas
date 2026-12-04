' Project: fb-linter typed pointer policy tests
' File: test_typed_pointer_policies.bas
' Purpose: Exercise native Boolean pointer conditions and object pointer strides.
' Responsibilities: Positive sites and compiler-resolved exclusion boundaries.
' This file intentionally does NOT execute invalid pointers or prove allocation bounds.
#Lang "fb"

Type BaseItem Extends Object
    Value As Long
    Declare Virtual Function ReadValue() As Long
End Type
Function BaseItem.ReadValue() As Long
    Return Value
End Function
Type ChildItem Extends BaseItem
    Padding As LongInt
End Type
Type OwnChild Extends BaseItem
    Declare Virtual Function ExtraValue() As Long
End Type
Function OwnChild.ExtraValue() As Long
    Return Value
End Function
Type PlainItem
    Value As Long
End Type
Type AbstractItem Extends Object
    Declare Abstract Function ReadAbstract() As Long
End Type
Type AbstractChild Extends AbstractItem
End Type
Type ConcreteChild Extends AbstractChild
    Declare Function ReadAbstract() As Long Override
End Type
Function ConcreteChild.ReadAbstract() As Long
    Return 0
End Function
Type ConcreteGrandchild Extends ConcreteChild
End Type
Type FlagHolder
    Flag As Boolean Ptr
End Type

Private Sub ConsumeFlag(ByVal Flag As Boolean Ptr)
End Sub

Private Sub CheckFlags(ByVal Flag As Boolean Ptr, ByRef Holder As FlagHolder, ByVal Other As Boolean)
    If Flag Then Print "pointer instead of value" ' EXPECT-BOOL:Flag
    If Holder.Flag Then Print "member pointer" ' EXPECT-BOOL:Holder.Flag
    If (Flag) AndAlso Other Then Print "logical input" ' EXPECT-BOOL:Flag
    If Flag <> 0 Then Print "explicit presence"
    If Flag Then Print *Flag
    If Flag Then Print Flag[0]
    If Flag Then ConsumeFlag(Flag)
    If Flag Then Delete Flag
    If Flag Then
        Print "guard"
    Else
        Print *Flag
    End If
    If *Flag Then Print "value"
    If CBool(CInt(Flag)) Then Print "explicit address conversion"
    If Not (Flag <> 0) Then Print "explicit negation"
    If (Flag) OrElse Other Then Print "logical alternative" ' EXPECT-BOOL:Flag
    If Not (Flag AndAlso Other) Then Print "nested logical negation" ' EXPECT-BOOL:Flag
    If (Flag AndAlso Other) = Other Then Print "nested logical comparison" ' EXPECT-BOOL:Flag
    If IIf(Flag, Other, False) Then Print "conditional input" ' EXPECT-BOOL:Flag
    If (Flag + 1) <> 0 Then Print "computed pointer presence"
    Dim As Boolean Ptr Unrelated
    If Flag Then ConsumeFlag(Unrelated) ' EXPECT-BOOL:Flag
    If Other Then
        Print *Flag
    ElseIf Flag Then ' EXPECT-BOOL:Flag
        Print "earlier arm cannot excuse this guard"
    End If
    If Flag Then
        Print "remaining tail guard"
    ElseIf Other Then
        Print *Flag
    End If
    Dim As FlagHolder AnotherHolder
    If Holder.Flag Then Print *AnotherHolder.Flag
    Dim As Const Boolean Ptr ConstFlag
    If ConstFlag Then Print "const pointed value" ' EXPECT-BOOL:ConstFlag
    Dim As Boolean Ptr Ptr IndirectFlag
    If IndirectFlag Then Print "pointer to pointer"
    Dim As Integer Ptr IntegerFlag
    If IntegerFlag Then Print "non-Boolean pointer"
    While Flag
        Exit While
    Wend
    #Define FLAG_ALIAS Flag
    If FLAG_ALIAS Then Print "macro guard"
End Sub

Private Sub CheckStrides(ByVal Items As BaseItem Ptr, ByVal Child As ChildItem Ptr, _
    ByVal Own As OwnChild Ptr, ByVal Plain As PlainItem Ptr, ByVal AbstractItems As AbstractChild Ptr, _
    ByVal ConcreteItems As ConcreteGrandchild Ptr, ByVal Offset As Integer)
    Dim As BaseItem Ptr Shifted = Items + Offset ' EXPECT-PTR:Items
    Shifted = Offset + Items ' EXPECT-PTR:Items
    Shifted = Items - Offset ' EXPECT-PTR:Items
    Shifted += Offset ' EXPECT-PTR:+=
    Shifted -= Offset ' EXPECT-PTR:-=
    Dim As Integer Distance = Items - Shifted ' EXPECT-PTR:Items
    Dim As Long ResultValue = Items[Offset].Value ' EXPECT-PTR:Items
    Dim As ChildItem Ptr NextChild = Child + Offset ' INHERITED-EXPECT-PTR:Child
    Dim As OwnChild Ptr NextOwn = Own + Offset ' EXPECT-PTR:Own
    Dim As PlainItem Ptr NextPlain = Plain + Offset
    Dim As UByte Ptr Bytes = CPtr(UByte Ptr, CPtr(Any Ptr, Items)) + Offset
    Dim As BaseItem Ptr Unchanged = Items
    Dim As BaseItem Ptr ZeroStep = Items + 0 ' EXPECT-PTR:Items
    Dim As AbstractChild Ptr AbstractStep = AbstractItems + Offset ' EXPECT-PTR:AbstractItems
    Dim As ConcreteGrandchild Ptr ConcreteStep = ConcreteItems + Offset ' INHERITED-EXPECT-PTR:ConcreteItems
    Dim As Integer TypeSize = SizeOf(*(Items + Offset))
End Sub

' end of test_typed_pointer_policies.bas
