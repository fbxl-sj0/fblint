' Project: fb-linter shared default boundary fixtures
' File: default_boundaries.bas
' Purpose: Exercise aliases, prototypes, recursive effects and fresh values.
' Responsibilities: Exact identity, omitted calls and deliberately quiet cases.
' This file intentionally does NOT execute subject procedures.
#lang "fb"

Namespace Alpha
    Dim Shared As Long StateValue
End Namespace
Namespace Beta
    Dim Shared As Long StateValue
End Namespace

Sub AlphaDefault(ByRef Value As Long = Alpha.StateValue) ' DEFAULT: Alpha.StateValue
    Value += 1
End Sub
Sub BetaDefault(ByRef Value As Long = Beta.StateValue) ' DEFAULT: Beta.StateValue
    Value += 1
End Sub
Dim Shared ByRef As Long SharedAlias = Alpha.StateValue
Sub AliasDefault(ByRef Value As Long = SharedAlias) ' DEFAULT: SharedAlias
    Value += 1
End Sub

Declare Sub PrototypeDefault(ByRef As Long = Alpha.StateValue) ' DEFAULT: Alpha.StateValue
Sub PrototypeDefault(ByRef Value As Long)
    Value += 1
End Sub

#Define SHARED_DEFAULT_VALUE (Alpha.StateValue)
Sub MacroDefault(ByRef Value As Long = SHARED_DEFAULT_VALUE) ' DEFAULT: SHARED_DEFAULT_VALUE
    Value += 1
End Sub

Declare Sub CycleTail(ByRef As Long)
Sub CycleHead(ByRef Value As Long)
    CycleTail(Value)
End Sub
Sub CycleTail(ByRef Value As Long)
    If Value < 0 Then
        CycleHead(Value)
    Else
        Value += 1
    End If
End Sub
Sub CycleDefault(ByRef Value As Long = Alpha.StateValue) ' DEFAULT: Alpha.StateValue
    CycleHead(Value)
End Sub

Sub ClearPointer(ByRef Value As Long Ptr)
    Value = 0
End Sub
Sub ReboundThroughHelper(ByVal Value As Long Ptr = @Alpha.StateValue)
    ClearPointer(Value)
    If Value Then *Value += 1
End Sub

Sub PointerWriter(ByVal Value As Long Ptr)
    If Value Then *Value += 1
End Sub
Sub PointerForwardDefault(ByVal Value As Long Ptr = @Alpha.StateValue) ' DEFAULT: @Alpha.StateValue
    PointerWriter(Value)
End Sub

Const ConstantValue As Long = 7
Sub ConstantDefault(ByRef Value As Long = ConstantValue)
    Value += 1
End Sub
Sub ConstReferenceDefault(ByRef Value As Const Long = Alpha.StateValue)
    Dim As Long ObservedValue = Value
End Sub

Type FactoryValue
    Value As Long
End Type
Function MakeValue() As FactoryValue
    Dim As FactoryValue ResultValue
    ResultValue.Value = 7
    Return ResultValue
End Function
Sub FreshFactoryDefault(ByRef Value As FactoryValue = MakeValue())
    Value.Value += 1
End Sub

Sub IndirectDefault(ByVal Action As Sub(ByRef As Long), ByRef Value As Long = Alpha.StateValue)
    Action(Value)
End Sub
Sub OpaqueDefault(ByRef Value As Long = Alpha.StateValue)
    Asm Nop
    Value += 1
End Sub

Sub ExplicitArgument(ByRef Value As Long)
    Value += 1
End Sub

' A foreign procedure can use the RTL spelling and alias without acquiring
' the compiler's registered runtime identity or its writable contract.
Namespace Pretend
    Declare Sub fb_StrAssignMid Cdecl Alias "fb_StrAssignMid" (ByRef Destination As String, _
        ByVal StartValue As Const Integer, ByVal CountValue As Const Integer, ByRef Replacement As Const String)
    Dim Shared As String StateText
    Sub ForeignDefault(ByRef Value As String = StateText)
        fb_StrAssignMid(Value, 1, 1, "x")
    End Sub
End Namespace

AlphaDefault()
BetaDefault()
AliasDefault()
PrototypeDefault()
MacroDefault()
CycleDefault()
PointerForwardDefault()
' end of default_boundaries.bas
