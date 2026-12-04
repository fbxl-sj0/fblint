' Project: fb-linter regression tests
' File: test_dispatch_shapes.bas
' Purpose: Cover expanded declarations and nontrivial canonical signatures.
' Responsibilities: Macros, continuations, overloads, qualifiers and controls.
' This file intentionally does NOT approximate a compiler override relation.

#Lang "fb"
Type ShapePayload
    Value As Long
End Type
Type ShapeAlias As ShapePayload
Type ShapeOther
    Value As Long
End Type
Type ShapeCallback As Sub(ByVal As Long)
Type ShapeCallbackAlias As Sub(ByVal As Long)
Type ShapeCallbackOther As Sub(ByVal As Double)
Type ShapeVirtual Extends Object
    Declare Virtual Sub Payload(ByRef InputValue As ShapePayload)
    Declare Virtual Sub Callback(ByVal Handler As ShapeCallback)
    Declare Virtual Sub ValueConst(ByVal InputValue As Const Long)
    Declare Virtual Sub Pointee(ByVal InputValue As Const Long Ptr)
    Declare Virtual Sub PointerConst(ByVal InputValue As Long Const Ptr)
    Declare Virtual Sub Rank(InputValues(Any, Any) As Long)
    Declare Virtual Sub Mode(ByRef InputValue As Long)
    Declare Virtual Sub Run Overload(ByVal InputValue As Long)
    Declare Virtual Sub Run Overload(ByVal InputValue As Double)
    Declare Virtual Sub Only Cdecl()
    Declare Virtual Function Value() As Long
End Type
Sub ShapeVirtual.Payload(ByRef InputValue As ShapePayload): End Sub
Sub ShapeVirtual.Callback(ByVal Handler As ShapeCallback): End Sub
Sub ShapeVirtual.ValueConst(ByVal InputValue As Const Long): End Sub
Sub ShapeVirtual.Pointee(ByVal InputValue As Const Long Ptr): End Sub
Sub ShapeVirtual.PointerConst(ByVal InputValue As Long Const Ptr): End Sub
Sub ShapeVirtual.Rank(InputValues(Any, Any) As Long): End Sub
Sub ShapeVirtual.Mode(ByRef InputValue As Long): End Sub
Sub ShapeVirtual.Run(ByVal InputValue As Long): End Sub
Sub ShapeVirtual.Run(ByVal InputValue As Double): End Sub
Sub ShapeVirtual.Only Cdecl(): End Sub
Function ShapeVirtual.Value() As Long: Return 10: End Function
Type ShapeNear Extends ShapeVirtual
    Declare Sub Payloa(ByRef InputValue As ShapeAlias) ' EXPECT: FBL-METH-005
    Declare Sub Callbac(ByVal Handler As ShapeCallbackAlias) ' EXPECT: FBL-METH-005
    Declare Sub ValueCons(ByVal InputValue As Long) ' EXPECT: FBL-METH-005
    Declare Sub PointerCons(ByVal InputValue As Long Ptr) ' EXPECT: FBL-METH-005
    Declare Sub Pointe(ByVal InputValue As Long Ptr)
    Declare Sub Payloae(ByRef InputValue As ShapeOther)
    Declare Sub Callbacc(ByVal Handler As ShapeCallbackOther)
    Declare Sub Ran(InputValues(Any) As Long)
    Declare Sub Modee(ByVal InputValue As Long)
    Declare Sub Ru Overload(ByVal InputValue As Long) ' EXPECT: FBL-METH-005
    Declare Sub Ru Overload(ByVal InputValue As Double) ' EXPECT: FBL-METH-005
    Declare Sub Onl Stdcall()
    Declare Function _
        Valu() As Long ' EXPECT: FBL-METH-005
End Type
Sub ShapeNear.Payloa(ByRef InputValue As ShapeAlias): End Sub
Sub ShapeNear.Callbac(ByVal Handler As ShapeCallbackAlias): End Sub
Sub ShapeNear.ValueCons(ByVal InputValue As Long): End Sub
Sub ShapeNear.PointerCons(ByVal InputValue As Long Ptr): End Sub
Sub ShapeNear.Pointe(ByVal InputValue As Long Ptr): End Sub
Sub ShapeNear.Payloae(ByRef InputValue As ShapeOther): End Sub
Sub ShapeNear.Callbacc(ByVal Handler As ShapeCallbackOther): End Sub
Sub ShapeNear.Ran(InputValues(Any) As Long): End Sub
Sub ShapeNear.Modee(ByVal InputValue As Long): End Sub
Sub ShapeNear.Ru(ByVal InputValue As Long): End Sub
Sub ShapeNear.Ru(ByVal InputValue As Double): End Sub
Sub ShapeNear.Onl Stdcall(): End Sub
Function ShapeNear.Valu() As Long: Return 1: End Function

Type ShapeMiddle Extends ShapeVirtual
    Declare Virtual Function Value() As Long Override
End Type
Function ShapeMiddle.Value() As Long: Return 20: End Function
Type ContinuedLeaf Extends ShapeMiddle
    Declare Function Value() As Long Override
End Type
Function ContinuedLeaf. _ ' EXPECT: FBL-METH-004
    Value() As Long
    Return Base.Base.Value()
End Function
#Macro MakeDispatchBody(OwnerName)
Function OwnerName.Value() As Long
    Return Base.Base.Value()
End Function
#EndMacro
Type ExpandedBody Extends ShapeMiddle
    Declare Function Value() As Long Override
End Type
MakeDispatchBody(ExpandedBody) ' EXPECT: FBL-METH-004

#Macro MakeNearType(TypeName)
Type TypeName Extends ShapeVirtual
    Declare Function Valu() As Long
End Type
Function TypeName.Valu() As Long
    Return 1
End Function
#EndMacro
MakeNearType(ExpandedNear)

' Inactive spellings provide no compiler declarations or executable evidence.
#If 0
    Type InactiveNear Extends ShapeVirtual
        Declare Function Valu() As Long
    End Type
#EndIf

Dim NativeLeaf As ContinuedLeaf
If NativeLeaf.Value() <> 10 Then End 1
Print "continued="; NativeLeaf.Value()
' end of test_dispatch_shapes.bas
