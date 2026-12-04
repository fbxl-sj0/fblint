' Project: fb-linter native weak generator acceptance
' File: test_weak_random.bas
' Purpose: Exercise all ten actual C APIs without executing external functions.
' Responsibilities: Native C int/long widths and pointer/reference state ABIs.
' This file intentionally does NOT make claims about FreeBASIC Rnd global state.
#lang "fb"

#ifdef __FB_64BIT__
Type NativeCLong As LongInt
#else
Type NativeCLong As Long
#endif

Declare Function C_Rand Cdecl Alias "rand"() As Long
Declare Function C_RandR Cdecl Alias "rand_r"(ByVal state_value As ULong Ptr) As Long
Declare Function C_Random Cdecl Alias "random"() As NativeCLong
Declare Function C_Drand48 Cdecl Alias "drand48"() As Double
Declare Function C_Erand48 Cdecl Alias "erand48"(ByVal state_value As UShort Ptr) As Double
Declare Function C_Jrand48 Cdecl Alias "jrand48"(ByVal state_value As UShort Ptr) As NativeCLong
Declare Function C_Lrand48 Cdecl Alias "lrand48"() As NativeCLong
Declare Function C_Mrand48 Cdecl Alias "mrand48"() As NativeCLong
Declare Function C_Nrand48 Cdecl Alias "nrand48"(ByVal state_value As UShort Ptr) As NativeCLong
Declare Sub C_Lcong48 Cdecl Alias "lcong48"(ByRef state_value As UShort)

Sub ReviewGenerators()
    Dim state32 As ULong
    Dim state16(0 To 6) As UShort
    Print C_Rand() ' WEAKRNG: C_Rand
    Print C_RandR(@state32) ' WEAKRNG: C_RandR
    Print C_Random() ' WEAKRNG: C_Random
    Print C_Drand48() ' WEAKRNG: C_Drand48
    Print C_Erand48(@state16(0)) ' WEAKRNG: C_Erand48
    Print C_Jrand48(@state16(0)) ' WEAKRNG: C_Jrand48
    Print C_Lrand48() ' WEAKRNG: C_Lrand48
    Print C_Mrand48() ' WEAKRNG: C_Mrand48
    Print C_Nrand48(@state16(0)) ' WEAKRNG: C_Nrand48
    C_Lcong48(state16(0)) ' WEAKRNG: C_Lcong48
End Sub

' end of test_weak_random.bas
