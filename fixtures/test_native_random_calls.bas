' Project: fb-linter native random policy fixtures
' File: test_native_random_calls.bas
' Purpose: Exercise bound C calls and independently proved CRT selections.
' Responsibilities: Macro, branch, repeated call, cast and unknown-mode controls.
' This file intentionally does NOT run the imported random generator.
#Lang "fb"
#Include Once "test_native_random_headers.bi"
Dim As Long SampleValue
SampleValue = LibraryDraw() ' RANDOM:LibraryDraw:1
SampleValue = LibraryDraw() + LibraryDraw() ' RANDOM:LibraryDraw:1 RANDOM:LibraryDraw:2
SampleValue = _
    LibraryDraw() ' RANDOM:LibraryDraw:1
If SampleValue Then SampleValue = LibraryDraw() ' RANDOM:LibraryDraw:1
SampleValue = LibraryDraw(): SampleValue = LibraryDraw() ' RANDOM:LibraryDraw:1 RANDOM:LibraryDraw:2
#Define DrawMacro() LibraryDraw()
SampleValue = DrawMacro() ' RANDOM:DrawMacro:1
#Define ConfigureCrt(SeedValue) Randomize SeedValue, CrtAlgorithm
ConfigureCrt(123) ' RANDOM:ConfigureCrt:1
Randomize , 1 ' RANDOM:Randomize:1
Randomize -1, CrtAlgorithm ' RANDOM:Randomize:1
Randomize 123, CLng(3 - 2) ' RANDOM:Randomize:1
Randomize 123, &H100000001ull ' RANDOM:Randomize:1
Randomize _
    Timer, 1 ' RANDOM-START:Randomize:1
Randomize 123, 2
Randomize 123, 3
Randomize 123, 4
Randomize 123, 5
Randomize 123, 0
Randomize
Dim As Double Fraction = Rnd
Sub ChooseRuntimeMode(ByVal AlgorithmValue As Long)
    Randomize Timer, AlgorithmValue
End Sub
#If 0
    SampleValue = LibraryDraw()
    Randomize , 1
#EndIf
' end of test_native_random_calls.bas
