' Project: fb-linter native random policy fixtures
' File: test_native_random_dialect.bas
' Purpose: Qualify the same C and runtime contracts in all native dialects.
' Responsibilities: Explicit C ABI widths and independent generator selection.
' This file intentionally does NOT choose a module's automatic runtime algorithm.
Declare Function ForeignDraw Cdecl Alias "rand" () As Long
Dim As Long SampleValue
SampleValue = ForeignDraw() ' RANDOM:ForeignDraw:1
Randomize 123, 1 ' RANDOM:Randomize:1
Randomize 123, 5
Randomize
' end of test_native_random_dialect.bas
