' Project: fb-linter method-shadowing tests
' File: test_method_shadowing.bas
' Purpose: Observe inherited static calls separately from virtual dispatch.
' Responsibilities: Complete method definitions and repeatable runtime output.
' This file intentionally does NOT implement or imitate the lint predicate.
#Lang "fb"
#Include Once "test_method_shadowing.bi"

Sub MethodBase.Reset(): This.Hit = 1: End Sub
Sub MethodDerived.Reset(): This.Hit = 2: End Sub
Sub MethodBase.Change(ByRef ValueText As Long): ValueText = 3: End Sub
Sub MethodDerived.Change(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodBase.AliasValue(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodDerived.AliasValue(ByVal ValueText As PayloadAlias): This.Hit = ValueText: End Sub
Sub MethodBase.Descriptor(Values(Any, Any) As Long): This.Hit = UBound(Values, 2): End Sub
Sub MethodDerived.Descriptor(Values(Any, Any) As Long): This.Hit = UBound(Values, 2): End Sub
Sub MethodBase.UnknownRank(Values() As Long): This.Hit = UBound(Values): End Sub
Sub MethodDerived.UnknownRank(Values(Any, Any) As Long): This.Hit = UBound(Values, 2): End Sub
Function MethodBase.Result(ByVal ValueText As Long) As Long: Return ValueText: End Function
Sub MethodDerived.Result(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Const Function MethodBase.View() As Long: Return This.Hit: End Function
Const Function MethodDerived.View() As Long: Return This.Hit: End Function
Function MethodBase.Dispatch() As Long: Return 10: End Function
Function MethodDerived.Dispatch() As Long: Return 20: End Function
Property MethodBase.Setting() As Long: Return This.Hit: End Property
Property MethodBase.Setting(ByVal ValueText As Long): This.Hit = ValueText: End Property
Property MethodDerived.Setting() As Long: Return This.Hit: End Property
Property MethodDerived.Setting(ByVal ValueText As Long): This.Hit = ValueText: End Property
Operator MethodBase.+=(ByVal ValueText As Long): This.Hit += ValueText: End Operator
Operator MethodDerived.+=(ByVal ValueText As Long): This.Hit += ValueText * 2: End Operator
Function MethodBase.SharedResult(ByVal ValueText As Long) As Long: Return ValueText: End Function
Function MethodDerived.SharedResult(ByVal ValueText As Long) As Long: Return This.Hit + ValueText: End Function
Sub MethodBase.Expanded(): This.Hit = 5: End Sub
Sub MethodDerived.Expanded(): This.Hit = 6: End Sub ' EXPECT: FBL-METH-003@Expanded
Function MethodBase.NewVirtual() As Long: Return 30: End Function
Function MethodDerived.NewVirtual() As Long: Return 40: End Function
Sub MethodBase.RankControl(Values(Any) As Long): This.Hit = UBound(Values): End Sub
Sub MethodDerived.RankControl(Values(Any, Any) As Long): This.Hit = UBound(Values, 2): End Sub
Sub MethodBase.ScalarControl(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodDerived.ScalarControl(Values(Any) As Long): This.Hit = UBound(Values): End Sub
Const Function MethodBase.ConstControl() As Long: Return This.Hit: End Function
Function MethodDerived.ConstControl() As Long: Return This.Hit: End Function
Sub MethodBase.ReferenceControl(ByRef ValueText As Const Long): This.Hit = ValueText: End Sub
Sub MethodDerived.ReferenceControl(ByRef ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodBase.TypeControl(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodDerived.TypeControl(ByVal ValueText As Double): This.Hit = CLng(ValueText): End Sub
Sub MethodBase.CountControl(): This.Hit = 0: End Sub
Sub MethodDerived.CountControl(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Function MethodBase.StaticControl() As Long: Return 50: End Function
Function MethodDerived.StaticControl() As Long: Return 60: End Function
Function MethodDerived.ResetStatic() As Long: Return 70: End Function
Sub MethodBase.PrivateDerivedControl(): This.Hit = 0: End Sub
Sub MethodDerived.PrivateDerivedControl(): This.Hit = 1: End Sub
Sub MethodBase.PrivateBaseControl(): This.Hit = 0: End Sub
Sub MethodDerived.PrivateBaseControl(): This.Hit = 1: End Sub
Property MethodBase.AccessorControl(ByVal IndexValue As Long) As Long: Return This.Hit + IndexValue: End Property
Property MethodDerived.AccessorControl(ByVal ValueText As Long): This.Hit = ValueText: End Property
Sub MethodBase.ResetOverload(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodBase.ResetOverload(ByVal ValueText As Double): This.Hit = CLng(ValueText): End Sub
Sub MethodDerived.ResetOverload(ByVal ValueText As Long): This.Hit = ValueText: End Sub
Sub MethodBase.ProtectedReset(): This.Hit = 0: End Sub
Sub MethodDerived.ProtectedReset(): This.Hit = 1: End Sub
Sub MethodLeaf.Reset(): This.Hit = 7: End Sub
Sub MethodSuppressed.Reset(): This.Hit = 8: End Sub

Dim As MethodDerived Item
Dim As MethodBase Ptr BaseView = @Item
Item.Reset(): Print "derived-reset="; Item.Hit
BaseView->Reset(): Print "base-reset="; Item.Hit
Print "virtual-base="; BaseView->Dispatch()
Print "new-virtual-base="; BaseView->NewVirtual()
Print "new-virtual-derived="; Item.NewVirtual()
Item.Hit = 0: Item += 3: Print "derived-operator="; Item.Hit
Item.Hit = 0: *BaseView += 3: Print "base-operator="; Item.Hit
Dim As Long ChangedValue = 8
BaseView->Change(ChangedValue): Print "byref="; ChangedValue
Item.Change(ChangedValue): Print "byval="; Item.Hit
' end of test_method_shadowing.bas
