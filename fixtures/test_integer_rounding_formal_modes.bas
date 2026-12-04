' Project: fb-linter integer rounding tests
' File: test_integer_rounding_formal_modes.bas
' Purpose: Exercise native ByVal, ByRef, descriptor and variadic formal modes.
' Responsibilities: Valid declarations, original call inputs and one marked site.
' This file intentionally does NOT link external fixture procedures.
#lang "fb"
Declare Sub ArrayPolicy(Values() As Integer)
Declare Sub VariadicPolicy Cdecl(ByVal Count As Integer, ...)
Declare Sub ValuePolicy(ByVal Value As Integer)
Declare Sub ReferencePolicy(ByRef Value As Integer)
Dim Values(0 To 1) As Integer
ArrayPolicy Values()
VariadicPolicy 1, 2
ValuePolicy 1
ReferencePolicy Int(Values(0))
Print Int(1) ' EXPECT-INTEGER-ROUND@7
' end of test_integer_rounding_formal_modes.bas
