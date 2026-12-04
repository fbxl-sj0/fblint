' Project: fb-linter regression tests
' File: test_boolean_range_semantics.bas
' Purpose: Verify selected integer interval contradictions and implication.
' Responsibilities: Domain extrema, excluded points, macros and binding stability.
' This file intentionally does NOT execute its review procedures.
#lang "fb"
#Define Disjoint(Subject) (Subject < 0) AndAlso (Subject >= 0)
Function ReadLimit() As Long
    Return 10
End Function
Sub SignedRanges(ByVal status As Long, ByVal otherStatus As Long)
    If status <= 400 AndAlso status > 500 Then Print "disjoint" ' EXPECT: FBL-BOOL-018
    If 400 >= status And status > 500 Then Print "reversed" ' EXPECT: FBL-BOOL-018
    If status = 4 AndAlso status <> 4 Then Print "excluded singleton" ' EXPECT: FBL-BOOL-018
    If status > 4 AndAlso status < 5 Then Print "integer gap" ' EXPECT: FBL-BOOL-018
    If -5 > status AndAlso status >= -5 Then Print "negative edge" ' EXPECT: FBL-BOOL-018
    If Disjoint(status) Then Print "macro" ' EXPECT: FBL-BOOL-018
    If status <= 400 AndAlso status < 500 Then Print "stronger left" ' EXPECT: FBL-BOOL-019
    If status = 4 And status >= 4 Then Print "singleton implication" ' EXPECT: FBL-BOOL-019
    If status > 500 OrElse status > 400 Then Print "weaker right" ' EXPECT: FBL-BOOL-019
    If status < -10 Or status <= -5 Then Print "negative union" ' EXPECT: FBL-BOOL-019
    If status > 4 AndAlso status > 4 Then Print "same set" ' EXPECT: FBL-BOOL-019
    If 400 >= status And status < 500 Then Print "reversed implication" ' EXPECT: FBL-BOOL-019
    If status <> 5 OrElse status > 5 Then Print "hole implication" ' EXPECT: FBL-BOOL-019
    If status >= 300 AndAlso status <= 400 Then Print "nonempty interval"
    If status < 100 OrElse status > 500 Then Print "disjoint union"
    If status <> 4 AndAlso status <> 5 Then Print "different holes"
    If status <= 400 AndAlso otherStatus > 500 Then Print "different subjects"
    If status > ReadLimit() AndAlso status < 5 Then Print "call bound"
End Sub
Sub UnsignedRanges(ByVal status As ULongInt)
    If status < 100ULL AndAlso status > 400ULL Then Print "unsigned disjoint" ' EXPECT: FBL-BOOL-018
    If status <= 400ULL AndAlso status < 500ULL Then Print "unsigned implication" ' EXPECT: FBL-BOOL-019
    If status > &HFFFFFFFFFFFFFFFFULL AndAlso status > 0ULL Then Print "maximum strict bound" ' EXPECT: FBL-BOOL-018
    If status < 0ULL And status <> 2ULL Then Print "minimum strict bound" ' EXPECT: FBL-BOOL-018
    If status = &HFFFFFFFFFFFFFFFFULL AndAlso status <> &HFFFFFFFFFFFFFFFFULL Then Print "maximum hole" ' EXPECT: FBL-BOOL-018
    If status <> 0ULL AndAlso status > 0ULL Then Print "minimum excluded" ' EXPECT: FBL-BOOL-019
    If status <> &HFFFFFFFFFFFFFFFFULL OrElse status < &HFFFFFFFFFFFFFFFFULL Then Print "maximum excluded" ' EXPECT: FBL-BOOL-019
    If status >= 0ULL AndAlso status <= &HFFFFFFFFFFFFFFFFULL Then Print "full range" ' EXPECT: FBL-BOOL-019
    If status > 0ULL AndAlso status < &HFFFFFFFFFFFFFFFFULL Then Print "interior range"
End Sub
Sub SignedExtrema(ByVal status As LongInt)
    If status < (-9223372036854775807LL - 1LL) AndAlso status < 0LL Then Print "minimum strict bound" ' EXPECT: FBL-BOOL-018
    If status > 9223372036854775807LL AndAlso status > 0LL Then Print "maximum strict bound" ' EXPECT: FBL-BOOL-018
    If status = (-9223372036854775807LL - 1LL) AndAlso status <> (-9223372036854775807LL - 1LL) Then Print "minimum hole" ' EXPECT: FBL-BOOL-018
    If status <> (-9223372036854775807LL - 1LL) AndAlso status > (-9223372036854775807LL - 1LL) Then Print "minimum excluded" ' EXPECT: FBL-BOOL-019
    If status <> 9223372036854775807LL OrElse status < 9223372036854775807LL Then Print "maximum excluded" ' EXPECT: FBL-BOOL-019
    If status >= (-9223372036854775807LL - 1LL) AndAlso status <= 9223372036854775807LL Then Print "full range" ' EXPECT: FBL-BOOL-019
End Sub
Sub ConvertedBounds(ByVal status As ULong)
    If status = CULng(-1) AndAlso status <> CULng(-1) Then Print "selected equal hole" ' EXPECT: FBL-BOOL-018
    If status = CULng(-1) AndAlso status = CULng(1) Then Print "selected different values" ' EXPECT: FBL-BOOL-018
    If status = CULng(-1) AndAlso status >= CULng(-1) Then Print "selected implication" ' EXPECT: FBL-BOOL-019
    If status = CULng(-1) AndAlso status = CULng(-1) Then Print "selected identical values" ' EXPECT: FBL-BOOL-019
    If status = -1LL AndAlso status = 1ULL Then Print "different selected promotions"
End Sub
Sub ExcludedDomains(ByVal firstFloat As Double, ByVal firstFlag As Boolean, ByRef aliasValue As Long)
    If firstFloat <= 400 AndAlso firstFloat > 500 Then Print "floating" ' EXPECT: FBL-BOOL-018
    If firstFlag = True AndAlso firstFlag <> True Then Print "Boolean" ' EXPECT: FBL-BOOL-018
    If aliasValue <= 400 AndAlso aliasValue > 500 Then Print "reference"
End Sub
Dim Shared sharedValue As Long
Sub ExcludedStorage()
    Static staticValue As Long
    If sharedValue <= 400 AndAlso sharedValue > 500 Then Print "shared"
    If staticValue <= 400 AndAlso staticValue > 500 Then Print "static"
    Dim items(0 To 2) As Long
    If items(0) <= 400 AndAlso items(0) > 500 Then Print "indexed" ' EXPECT: FBL-BOOL-018
End Sub
#If 0
    If undeclaredValue < 0 AndAlso undeclaredValue >= 0 Then Print "inactive"
#EndIf
' end of test_boolean_range_semantics.bas
