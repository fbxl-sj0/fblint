' Project: fb-linter regression tests
' File: test_nan_comparison_semantics.bas
' Purpose: Verify physical sites and selected CRT NaN call identities.
' Responsibilities: Macros, continuations, remapping and unrelated declarations.
' This file intentionally does NOT execute floating comparisons.
#lang "fb"
#include once "crt/math.bi"

#define DirectNan(value) ((value) = nan(""))

Namespace ForeignMath
    Declare Function OtherNaN Cdecl Alias "nan" (ByVal tag As ZString Ptr) As Double
End Namespace

Sub CheckPhysicalSites(ByVal value As Double)
    If DirectNan(value) Then Print "macro" ' EXPECT-COLUMN: 8
    If value _
        = nan("") Then Print "continuation" ' EXPECT-COLUMN: 9
#line 800 "virtual-nan-source.bas"
    If value > nan("") Then Print "nonphysical compiler location"
    If value = ForeignMath.OtherNaN("") Then Print "foreign declaration"
    Dim As Function(ByVal As ZString Ptr) As Double constructorPointer = @nan
    If value = constructorPointer("") Then Print "indirect call"
#if 0
    If value = nan("") Then Print "inactive source"
#endif
End Sub

' end of test_nan_comparison_semantics.bas
