' Project: fb-linter method-shadowing tests
' File: test_method_shapes.bas
' Purpose: Exercise canonical UDT/procedure types and pointer qualifications.
' Responsibilities: Same-type aliases, distinct types, variadic and macro sites.
' This file intentionally does NOT supply a name-based lint approximation.
#Lang "fb"

Type ShapeOne
    Value As Long
End Type
Type ShapeTwo
    Value As Long
End Type
Type ShapeAlias As ShapeOne
Type CallbackOne As Sub(ByVal As Long)
Type CallbackAlias As Sub(ByVal As Long)
Type CallbackTwo As Sub(ByVal As Double)

Type ShapeBase Extends Object
    Value As Long
    Declare Sub Payload(ByRef Item As ShapeOne)
    Declare Sub AliasPayload(ByRef Item As ShapeOne)
    Declare Sub Callback(ByVal Handler As CallbackOne)
    Declare Sub CallbackControl(ByVal Handler As CallbackOne)
    Declare Sub PointeeControl(ByVal Item As Const Long Ptr)
    Declare Sub PointerTopConst(ByVal Item As Long Const Ptr)
    Declare Sub ValueConst(ByVal Item As Const Long)
    Declare Sub Variadic Cdecl(ByVal Item As Long, ...)
    Declare Sub FixedControl Cdecl(ByVal Item As Long)
End Type
Type ShapeDerived Extends ShapeBase
    Declare Sub Payload(ByRef Item As ShapeTwo)
    Declare Sub AliasPayload(ByRef Item As ShapeAlias) ' EXPECT: FBL-METH-003@AliasPayload
    Declare Sub Callback(ByVal Handler As CallbackAlias) ' EXPECT: FBL-METH-003@Callback
    Declare Sub CallbackControl(ByVal Handler As CallbackTwo)
    Declare Sub PointeeControl(ByVal Item As Long Ptr)
    Declare Sub PointerTopConst(ByVal Item As Long Ptr) ' EXPECT: FBL-METH-003@PointerTopConst
    Declare Sub ValueConst(ByVal Item As Long) ' EXPECT: FBL-METH-003@ValueConst
    Declare Sub Variadic Cdecl(ByVal Item As Long, ...) ' EXPECT: FBL-METH-003@Variadic
    Declare Sub FixedControl Cdecl(ByVal Item As Long, ...)
End Type

Sub ShapeBase.Payload(ByRef Item As ShapeOne): This.Value = Item.Value: End Sub
Sub ShapeDerived.Payload(ByRef Item As ShapeTwo): This.Value = Item.Value: End Sub
Sub ShapeBase.AliasPayload(ByRef Item As ShapeOne): This.Value = Item.Value: End Sub
Sub ShapeDerived.AliasPayload(ByRef Item As ShapeAlias): This.Value = Item.Value: End Sub
Sub ShapeBase.Callback(ByVal Handler As CallbackOne): Handler(This.Value): End Sub
Sub ShapeDerived.Callback(ByVal Handler As CallbackAlias): Handler(This.Value): End Sub
Sub ShapeBase.CallbackControl(ByVal Handler As CallbackOne): Handler(This.Value): End Sub
Sub ShapeDerived.CallbackControl(ByVal Handler As CallbackTwo): Handler(CDbl(This.Value)): End Sub
Sub ShapeBase.PointeeControl(ByVal Item As Const Long Ptr): This.Value = *Item: End Sub
Sub ShapeDerived.PointeeControl(ByVal Item As Long Ptr): This.Value = *Item: End Sub
Sub ShapeBase.PointerTopConst(ByVal Item As Long Const Ptr): This.Value = *Item: End Sub
Sub ShapeDerived.PointerTopConst(ByVal Item As Long Ptr): This.Value = *Item: End Sub
Sub ShapeBase.ValueConst(ByVal Item As Const Long): This.Value = Item: End Sub
Sub ShapeDerived.ValueConst(ByVal Item As Long): This.Value = Item: End Sub
Sub ShapeBase.Variadic Cdecl(ByVal Item As Long, ...): This.Value = Item: End Sub
Sub ShapeDerived.Variadic Cdecl(ByVal Item As Long, ...): This.Value = Item: End Sub
Sub ShapeBase.FixedControl Cdecl(ByVal Item As Long): This.Value = Item: End Sub
Sub ShapeDerived.FixedControl Cdecl(ByVal Item As Long, ...): This.Value = Item: End Sub

' No written method-name token exists here. The rule may anchor to a bound
' owning type, or emit an explicitly unlocated root finding for a whole type.
#Macro MAKE_METHOD_TYPE(TypeName, ParentName)
Type TypeName Extends ParentName
    Declare Sub Reset()
End Type
Sub TypeName.Reset()
End Sub
#EndMacro
Type MacroBase Extends Object
    Declare Sub Reset()
End Type
Sub MacroBase.Reset()
End Sub
MAKE_METHOD_TYPE(MacroDerived, MacroBase)
' end of test_method_shapes.bas
