' Project: fb-linter regression fixtures
' File: test_arithmetic_output.bas
' Purpose: Observe safe runtime division, remainder and counter behavior.
' Responsibilities: Rounding, signed remainder and operand side effects.
' This file intentionally does NOT execute division by zero or signed overflow.

Dim Shared Calls As Integer
Function ReadInteger() As Integer
    Calls += 1
    Return 7
End Function
Const UnitValue As Integer = 2 - 1
Dim As Double RealValue = 5.5
Dim As Integer ResultValue = RealValue \ 2
Print LTrim(Str(ResultValue)); ","; LTrim(Str(-7 Mod 3)); ","; LTrim(Str(7 Mod -3))
ResultValue = ReadInteger() Mod UnitValue
Print LTrim(Str(ResultValue)); ","; LTrim(Str(Calls))
Dim As Integer Iterations
For Counter As Integer = 1 To 3 Step UnitValue
    Iterations += 1
Next
Print LTrim(Str(Iterations))

' end of test_arithmetic_output.bas
