' Project: fb-linter arithmetic audit
' File: unused_rounding_probe_105.bas
' Purpose: Observe intrinsic rounding ownership before designing a consumer.
' Responsibilities: Literal, folded, named, typed and macro operand controls.
' This file intentionally does NOT execute statements or define lint expectations.

Function WholeValue() As Double
    WholeValue = 1.0
End Function
Const NamedFloat = 1.0
Print Int(1.0), Fix(1.0), Int(1.2), Fix(1.2), Int(1), Fix(1)
Print Int(NamedFloat), Fix(NamedFloat), Int(0.5 + 0.5)
Print Int((1.0)), Fix((1.0)), Int(-1.0), Fix(-1.0)
Print Int(1.00000001F), Fix(1.00000001F), Int(0.0), Fix(0.0)
Print Int(1E30), Fix(1E30), CInt(1.0), Int(WholeValue())
#Define WholeFloat 1.0
#Define RoundFloor(x) Int(x)
Print Int(WholeFloat), Fix(WholeFloat), RoundFloor(1.0)

' end of unused_rounding_probe_105.bas
