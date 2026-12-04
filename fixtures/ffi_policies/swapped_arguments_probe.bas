' Project: fb-linter swapped-argument semantic probe
' File: swapped_arguments_probe.bas
' Purpose: Exercise compiler-selected calls and adjacent implicit conversions.
' Responsibilities: Provide exact positive and negative rule controls.
' This file intentionally does NOT execute the calls or depend on runtime I/O.
' Targets: Native FreeBASIC semantic-model generation.

#Lang "fb"

' -------------------------------------------------------------------------
' Selected call interfaces
' -------------------------------------------------------------------------

Private Type BoxedDouble
    Value As Double
    Declare Constructor(ByVal InitialValue As Double)
    Declare Operator Cast() As Double
End Type

Private Constructor BoxedDouble(ByVal InitialValue As Double)
    This.Value = InitialValue
End Constructor

Private Operator BoxedDouble.Cast() As Double
    Return This.Value
End Operator

Private Sub TakesBoxAndDouble(ByVal BoxValue As BoxedDouble, ByVal ScalarValue As Double)
End Sub

Private Sub TakesIntegerDouble(ByVal Whole As LongInt, ByVal Fraction As Double)
End Sub

Private Sub TakesShortSingle(ByVal Whole As Short, ByVal Fraction As Single)
End Sub

Private Sub TakesBooleanShort(ByVal Enabled As Boolean, ByVal Count As Short)
End Sub

Private Sub TakesBooleanSingle(ByVal Enabled As Boolean, ByVal Ratio As Single)
End Sub

Private Sub TakesTwoIntegers(ByVal SmallValue As Short, ByVal LargeValue As LongInt)
End Sub

Private Sub TakesTwoFloats(ByVal NarrowValue As Single, ByVal WideValue As Double)
End Sub

Private Sub TakesTwoDoubles(ByVal LeftValue As Double, ByVal RightValue As Double)
End Sub

Private Sub TakesOptional(ByVal Whole As LongInt, ByVal Fraction As Double = 1.0)
End Sub

Private Sub TakesVariadic Cdecl(ByVal Whole As LongInt, ...)
End Sub

Private Type Receiver
    Value As LongInt
    Declare Sub Apply(ByVal Whole As LongInt, ByVal Fraction As Double)
End Type

Private Sub Receiver.Apply(ByVal Whole As LongInt, ByVal Fraction As Double)
End Sub

' -------------------------------------------------------------------------
' Calls are kept unreachable so qualification never executes user code
' -------------------------------------------------------------------------

Private Sub ExerciseCalls()
    Dim As LongInt Whole = 3
    Dim As Short SmallValue = 2
    Dim As ULongInt UnsignedValue = 4
    Dim As Single NarrowValue = 1.25
    Dim As Double Fraction = 2.5
    Dim As Boolean Enabled = True
    Dim As Receiver Target
    Dim As BoxedDouble BoxedValue = BoxedDouble(3.5)

    TakesBoxAndDouble(Fraction, BoxedValue)     ' user-defined finding
    TakesIntegerDouble(Fraction, Whole)       ' finding
    TakesShortSingle(Fraction, UnsignedValue) ' finding
    TakesBooleanShort(UnsignedValue, Enabled) ' finding
    TakesBooleanSingle(Fraction, Enabled)     ' finding
    Target.Apply(Fraction, Whole)             ' finding

    TakesIntegerDouble(Whole, Fraction)       ' correct order
    TakesIntegerDouble(Fraction, NarrowValue) ' same source type family
    TakesTwoDoubles(Whole, SmallValue)         ' same destination type
    TakesTwoIntegers(Whole, UnsignedValue)     ' integral family only
    TakesTwoFloats(Fraction, NarrowValue)      ' floating family only
    TakesIntegerDouble(CLng(Fraction), CDbl(Whole)) ' explicit intent
    TakesOptional(Fraction)                    ' omitted optional input
    TakesVariadic(Fraction, Whole)             ' variadic tail
End Sub

If 0 Then ExerciseCalls()

' end of swapped_arguments_probe.bas
