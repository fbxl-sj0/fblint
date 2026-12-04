' Project: fb-linter native random policy fixtures
' File: test_native_random_safe.bas
' Purpose: Keep local lookalikes and incompatible native prototypes quiet.
' Responsibilities: Hidden receivers, indirect calls, C++ linkage and RTL impostors.
' This file intentionally does NOT claim that arbitrary generators are secure.
#Lang "fb"
Namespace UserCode
    Function rand() As Long
        Return 0
    End Function
    Sub Randomize(ByVal SeedValue As Double, ByVal AlgorithmValue As Long)
    End Sub
End Namespace
Dim As Long SampleValue = UserCode.rand()
UserCode.Randomize(123, 1)
Declare Function WrongFloat Cdecl Alias "rand" () As Double
Declare Function WrongUnsigned Cdecl Alias "rand" () As ULong
Declare Function WrongArity Cdecl Alias "rand" (ByVal DummyValue As Long = 0) As Long
Declare Function WrongReference Cdecl Alias "rand" () ByRef As Long
Declare Sub ImportedRuntime Cdecl Alias "fb_Randomize" (ByVal SeedValue As Double, ByVal AlgorithmValue As Long)
Dim As Double FloatValue = WrongFloat()
Dim As ULong UnsignedValue = WrongUnsigned()
SampleValue = WrongArity()
SampleValue = WrongReference()
ImportedRuntime(123, 1)
Extern "c++"
    Declare Function CppDraw Cdecl Alias "rand" () As Long
End Extern
SampleValue = CppDraw()
Type LocalGenerator
    StateValue As Long
    Declare Function Draw Cdecl Alias "rand" () As Long
End Type
Function LocalGenerator.Draw Cdecl() As Long
    Return StateValue
End Function
Dim As LocalGenerator GeneratorValue
SampleValue = GeneratorValue.Draw()
Dim As Function Cdecl() As Long DrawPointer = ProcPtr(UserCode.rand)
SampleValue = DrawPointer()
' end of test_native_random_safe.bas
