' Project: fb-linter integer rounding audit
' File: integer_rounding_probe_106.bas
' Purpose: Observe native rounding ownership for integer-typed operands.
' Responsibilities: Literal, runtime, computed, cast and macro controls.
' This file intentionally does NOT define lint expectations or execute code.
#lang "fb"

Function IntegerValue() As Integer
    IntegerValue = 1
End Function
Dim IntegerVariable As Integer
Dim LongVariable As Long
IntegerVariable = 1
LongVariable = 2
Const NamedInteger = 3

Print Int(1), Fix(1)
Print Int(IntegerVariable), Fix(IntegerVariable)
Print Int(LongVariable), Fix(LongVariable)
Print Int(IntegerValue()), Fix(IntegerValue())
Print Int(IntegerVariable + LongVariable), Fix(IntegerVariable + LongVariable)
Print Int((IntegerVariable)), Fix(-IntegerVariable)
Print Int(NamedInteger), Fix(NamedInteger)
Print Int(CInt(1.0)), Fix(CInt(1.0))
Print Int(1.0), Fix(1.0)

#define IntegerLiteral 1
#define IntegerFloor(x) Int(x)
#define IntegerTruncate(x) Fix(x)
#define IntegerIdentity(x) x
Print Int(IntegerLiteral), Fix(IntegerLiteral)
Print IntegerFloor(IntegerVariable), IntegerTruncate(IntegerVariable)
Print Int(IntegerIdentity(IntegerVariable)), Fix(IntegerIdentity(IntegerVariable))

' end of integer_rounding_probe_106.bas
