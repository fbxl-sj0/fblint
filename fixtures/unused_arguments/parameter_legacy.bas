' Project: fb-linter unused-argument regression work
' File: parameter_legacy.bas
' Purpose: Keep written type suffixes separate from compiler parameter identity.
' Responsibilities: Legacy dialect and suffixed, renamed definition parameters.
' This file intentionally does NOT infer symbol identity from written spelling.
#Lang "fblite"

Declare Sub suffixed(ByVal prototypeValue As Integer, ByVal prototypeSpare As Integer)
Sub suffixed(ByVal liveValue%, ByVal spareValue%) ' EXPECT-ARG: spareValue%
    Print liveValue%
End Sub

suffixed 27, 28
End 0
' end of parameter_legacy.bas
