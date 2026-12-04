' Project: fb-linter output parameter boundaries
' File: output_boundaries.bas
' Purpose: Exercise overloads, callbacks, ABI contracts and exact storage.
' Responsibilities: Independent positive sites and deliberately quiet forms.
' This file intentionally does NOT execute subject procedures.
#lang "fb"

Namespace FirstScope
    Sub Writer(ByRef ResultValue As Long) ' OUTPUT: Writer
        ResultValue = 7
    End Sub
End Namespace

Namespace SecondScope
    Sub Writer(ByRef ResultValue As Long)
        Dim As Long ObservedValue = ResultValue
    End Sub
End Namespace

Sub SelectedWriter(ByRef ResultValue As Long) ' OUTPUT: SelectedWriter
    FirstScope.Writer(ResultValue)
End Sub

Sub SelectedReader(ByRef ResultValue As Long)
    SecondScope.Writer(ResultValue)
End Sub

Sub ExplicitByVal(ByRef ResultValue As Long)
    FirstScope.Writer(ByVal @ResultValue)
End Sub

Sub PointerCast(ByRef ResultValue As Long)
    FirstScope.Writer(*CPtr(Long Ptr, @ResultValue))
End Sub

Sub Overloaded Overload(ByRef ResultValue As Long) ' OUTPUT: Overloaded
    ResultValue = 9
End Sub

Sub Overloaded Overload(ByRef ResultValue As Double)
    Dim As Double ObservedValue = ResultValue
End Sub

Sub BoundOverload(ByRef ResultValue As Long) ' OUTPUT: BoundOverload
    Overloaded(ResultValue)
End Sub

Sub QuietOverload(ByRef ResultValue As Double)
    Overloaded(ResultValue)
End Sub

Sub CallbackWriter(ByRef ResultValue As Long)
    ResultValue = 11
End Sub

Dim Shared As Sub(ByRef As Long) Callback = ProcPtr(CallbackWriter)

Sub FoldedCallback(ByRef ResultValue As Long)
    ResultValue = 12
End Sub
Dim As Integer SameAddress = (@FoldedCallback = @FoldedCallback)

Sub CallbackUse(ByRef ResultValue As Long)
    Callback(ResultValue)
End Sub

Sub ExportedWriter(ByRef ResultValue As Long) Export
    ResultValue = 13
End Sub

Declare Sub AliasWriter Alias "output_alias" (ByRef As Long)
Sub AliasWriter(ByRef ResultValue As Long)
    ResultValue = 15
End Sub

Type RootValue Extends Object
    Value As Long
    Declare Virtual Sub WriteValue(ByRef As Long)
End Type
Sub RootValue.WriteValue(ByRef ResultValue As Long)
    ResultValue = 17
End Sub

Type ChildValue Extends RootValue
    Declare Sub WriteValue(ByRef As Long) Override
End Type
Sub ChildValue.WriteValue(ByRef ResultValue As Long)
    ResultValue = 19
End Sub

Sub HasSideEffect(ByRef ResultValue As Long) ' OUTPUT: HasSideEffect
    Static As Long Counter
    Counter += 1
    ResultValue = Counter
End Sub

Sub SwapWrite(ByRef ResultValue As Long) ' OUTPUT: SwapWrite
    Dim As Long TemporaryValue = 23
    Swap ResultValue, TemporaryValue
End Sub

Sub DirectThroughTwoOutputs(ByRef OtherValue As Long, ByRef ResultValue As Long)
    ResultValue = OtherValue
End Sub
Sub ExactSecondOrdinal(ByVal InputValue As Long, ByRef ResultValue As Long) ' OUTPUT: ExactSecondOrdinal
    DirectThroughTwoOutputs(InputValue, ResultValue)
End Sub

' end of output_boundaries.bas
