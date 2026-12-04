' Project: fb-linter native regression tests
' File: test_boolean_algebra_native_qb.bas
' Purpose: Verify exact result-type preservation in the QB dialect.
' Responsibilities: Unpromoted integers, numeric conversions and QB casts.
' This file intentionally does NOT change dialect or assume modern CInt width.
#Lang "qb"
Dim Value As Integer
Dim NarrowValue As __Byte
Dim Original As __TypeOf(Not (Not NarrowValue))
Dim Rewritten As __TypeOf(Not (Not NarrowValue))
If __SizeOf(Not (Not NarrowValue)) <> __SizeOf(NarrowValue) Then End 1
For Value = -128 To 127
    NarrowValue = __CByte(Value)
    Original = Not (Not NarrowValue)
    Rewritten = __Cast(__TypeOf(Not (Not NarrowValue)), NarrowValue)
    If Original <> Rewritten Or Original <> Value Then End 1
    If __SizeOf(Original) <> __SizeOf(Not (Not NarrowValue)) Then End 1
Next Value
For Value = -39 To 39
    Dim RealValue As Double
    RealValue = Value / 10.0
    If (Not (Not RealValue)) <> __Cast(__TypeOf(Not (Not RealValue)), RealValue) Then End 1
Next Value
Print "Boolean algebra values, result types and evaluation counts match."
End 0
' end of test_boolean_algebra_native_qb.bas
