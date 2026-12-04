' Project: fb-linter regression tests
' File: test_array_range_semantics.bas
' Purpose: Verify resolved array bounds and selected subscript values.
' Responsibilities: Fields, scopes, macros, conversions, dimensions and query controls.
' This file intentionally does NOT execute unsafe array accesses.
#lang "fb"

Const outsideIndex = 3
Dim samples(-2 To 2) As Integer
Dim values(0 To 2000) As Integer
Dim mixed(-1 To 1, 1 To 3) As Integer
Dim As Integer varying = 1

Print samples(outsideIndex) ' EXPECT: FBL317 FBL-ARR-011
Print samples(1 + 2) ' EXPECT: FBL317 FBL-ARR-011
Print samples(&H3) ' EXPECT: FBL317 FBL-ARR-011
Print samples(-3) ' EXPECT: FBL317 FBL-ARR-011
samples(3) = 0 ' EXPECT: FBL317 FBL-ARR-011
Print mixed(2, varying) ' EXPECT: FBL317 FBL-ARR-011
Print mixed(varying, 4) ' EXPECT: FBL317 FBL-ARR-011
Print samples(2.6) ' EXPECT: FBL317 FBL-ARR-011
Print samples(2.4)
Print samples(-2)
Print samples(2)
Print values(999)
Print values(1000)
Print values(32767) ' EXPECT: FBL317 FBL-ARR-011
Print SizeOf(samples(999))
Print Len(samples(999))

#define READ_OUTSIDE(arrayValue) arrayValue(3)
#define WRITE_OUTSIDE(arrayValue) arrayValue(3) = 0
Print READ_OUTSIDE(samples) ' EXPECT: FBL317 FBL-ARR-011
WRITE_OUTSIDE(samples) ' EXPECT: FBL317 FBL-ARR-011
Print samples( _ ' EXPECT: FBL317 FBL-ARR-011
    3)

Type RangeBox
    samples(0 To 1) As Integer
    dynamicSamples(Any) As Integer
End Type
Dim box As RangeBox
Print box.samples(2) ' EXPECT: FBL317 FBL-ARR-011
box.samples(2) = 0 ' EXPECT: FBL317 FBL-ARR-011
Print box.samples(1)
ReDim box.dynamicSamples(0 To 4)
Print box.dynamicSamples(4)

Namespace RangeSpace
    Dim samples(0 To 1) As Integer
End Namespace
Print RangeSpace.samples(2) ' EXPECT: FBL317 FBL-ARR-011

Sub LocalBounds()
    Dim samples(0 To 5) As Integer
    Print samples(5)
    Print samples(6) ' EXPECT: FBL317 FBL-ARR-011
End Sub

Sub ParameterBounds(samples() As Integer)
    Print samples(999)
End Sub

Dim dynamicSamples() As Integer
ReDim dynamicSamples(0 To 999)
Print dynamicSamples(999)
Print SizeOf(UBound(dynamicSamples, box.samples(999)))
Print Len(UBound(dynamicSamples, box.samples(999)))

' end of test_array_range_semantics.bas
