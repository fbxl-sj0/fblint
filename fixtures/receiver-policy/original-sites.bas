' Project: fb-linter receiver policy fixtures
' File: original-sites.bas
' Purpose: Exercise original method locations and exact receiver ownership.
' Responsibilities: Macros, remapping, other objects and native quiet controls.
' This file intentionally does NOT rewrite a callable interface.

#Lang "fb"
Namespace ReceiverPolicies
Type Gadget
    StateValue As Long
    Declare Sub EmptyHook()
    Declare Function PlainMethod(ByVal InputValue As Long) As Long
    Declare Function GeneratedMethod(ByVal InputValue As Long) As Long
    Declare Function OtherObject(ByRef Other As Gadget) As Long
    Declare Function UsesReceiver() As Long
    Declare Function CompileTimeReceiver() As Long
    Declare Static Function StaticMethod(ByVal InputValue As Long) As Long
End Type

Sub Gadget.EmptyHook() ' EMPTY: EmptyHook
End Sub

Function Gadget.PlainMethod( _ ' EXPECT: PlainMethod
    ByVal InputValue As Long) As Long
    Return InputValue + 1
End Function

#Macro EMIT_METHOD()
    Function Gadget.GeneratedMethod(ByVal InputValue As Long) As Long
        Return InputValue + 2
    End Function
#EndMacro

EMIT_METHOD() ' EXPECT: EMIT_METHOD

#Line 500 "receiver-logical.bas"
Function Gadget.OtherObject(ByRef Other As Gadget) As Long ' EXPECT: OtherObject
    Return Other.StateValue
End Function

Function Gadget.UsesReceiver() As Long
    Return StateValue
End Function

Function Gadget.CompileTimeReceiver() As Long
    Return SizeOf(This)
End Function

Static Function Gadget.StaticMethod(ByVal InputValue As Long) As Long
    Return InputValue
End Function
End Namespace

' end of original-sites.bas
