' Project: fb-linter assertion side-effect qualification
' File: assertion_enabled.bas
' Purpose: Separate removable evaluations from pure and unevaluated operands.
' Responsibilities: Native calls, overloads, methods, wrappers and exact sites.
' This file intentionally does NOT execute the assertions or allocate resources.
#lang "fb"
#cmdline "-eassert"

Dim Shared As Long EffectCount
Declare Function ExternalRand Cdecl Alias "rand"() As Long

Function Touch(ByVal value As Long) As Long
    EffectCount += 1
    Return value + 1
End Function

Function ForwardTouch() As Long
    Return Touch(1)
End Function

Function TouchRef(ByRef value As Long) As Long
    value += 1
    Return value
End Function

Function SelectedTouch Overload(ByVal value As Long) As Long
    Return Touch(value)
End Function

Function SelectedTouch Overload(ByRef value As String) As Long
    Return Touch(Len(value))
End Function

Type EffectObject
    Touches As Long
    Declare Function TouchValue() As Long
    Declare Property Number() As Long
    Declare Operator Cast() As Integer
End Type

Function EffectObject.TouchValue() As Long
    Touches += 1
    Return Touch(1)
End Function

Property EffectObject.Number() As Long
    Return Touch(1)
End Property

Operator EffectObject.Cast() As Integer
    Return Touch(1)
End Operator

Operator +(ByRef instance As EffectObject, ByVal offset As Long) As Long
    Return Touch(instance.Touches + offset)
End Operator

#define TransparentAssert(value) Assert(value)
#macro BlockAssert?(value)
    Assert(value)
#endmacro

Sub CheckEffects(ByVal runtime_value As Long)
    Dim instance As EffectObject
    Dim indirect As Function() As Long = @ForwardTouch
    Dim text_value As String = "one"
    Assert(Touch(1) > 0) ' EFFECT: Assert
    AssertWarn(ForwardTouch() > 0) ' EFFECT: AssertWarn
    Assert(SelectedTouch(1) > 0) ' EFFECT: Assert
    Assert(SelectedTouch(text_value) > 0) ' EFFECT: Assert
    Assert(instance.TouchValue() > 0) ' EFFECT: Assert
    Assert(instance.Number > 0) ' EFFECT: Assert
    Assert(CInt(instance) > 0) ' EFFECT: Assert
    Assert(instance + 1 > 0) ' EFFECT: Assert
    Assert(TouchRef(runtime_value) > 0) ' EFFECT: Assert
    Assert(ExternalRand() >= 0) ' EFFECT: Assert
    Assert(indirect() > 0) ' EFFECT: Assert
    Assert(Touch(1) + ForwardTouch() > 0) ' EFFECT: Assert
    Assert(IIf(runtime_value, ForwardTouch(), 1) > 0) ' EFFECT: Assert
    Assert( _ ' EFFECT: Assert
        ForwardTouch() > 0)
    TransparentAssert(ForwardTouch() > 0) ' EFFECT: TransparentAssert
    BlockAssert ForwardTouch() > 0 ' EFFECT: BlockAssert

    Assert(runtime_value = 1)
    ' BASIC parses these as adjacent unary signs, without increment/decrement.
    Assert(++runtime_value > 0)
    Assert(--runtime_value > 0)
    Assert(Abs(runtime_value) >= 0)
    ' LEN uses a runtime call without the compiler's clone-safe contract.
    ' The warning asks for review; it does not claim that LEN mutates the text.
    Assert(Len(text_value) >= 0) ' EFFECT: Assert
    Assert(Allocate(SizeOf(LongInt)) <> 0) ' EFFECT: Assert
    Assert(New Long <> 0) ' EFFECT: Assert
    ' fblint: disable-next-line FBL-TEST-001; verify an intentional site exemption
    Assert(Touch(1) > 0)
    Assert(SizeOf(ForwardTouch()) > 0)
    Assert(-1 OrElse ForwardTouch() > 0)
    Assert(IIf(-1, 1, ForwardTouch()) > 0)
    Assert(0 AndAlso ForwardTouch() > 0)
End Sub

#if 0
Assert(ForwardTouch() > 0)
#endif

' end of assertion_enabled.bas
