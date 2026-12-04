' Project: fb-linter element-count qualification
' File: element_count.bas
' Purpose: Exercise byte-size factors at compiler-scaled pointer operations.
' Responsibilities: Independent positive sites and unit-correct counterexamples.
' This file intentionally does NOT execute pointer accesses.
#lang "fb"

Type PairValue
    FirstValue As Long
    SecondValue As Long
End Type
Type SamePair As PairValue

Sub ReviewCounts(ByVal Items As Long Ptr, ByVal CountValue As Integer, _
    ByVal PairItems As PairValue Ptr, ByVal PointerItems As Long Ptr Ptr)
    Dim As Long Ptr ResultValue
    ResultValue = Items + SizeOf(Long) ' ELEMENT: SizeOf
    ResultValue = Items - SizeOf(*Items) ' ELEMENT: SizeOf
    ResultValue = Items + CountValue * SizeOf(Long) ' ELEMENT: CountValue
    ResultValue = SizeOf(Long) * CountValue + Items ' ELEMENT: SizeOf
    ResultValue = Items + CInt(SizeOf(Long)) ' ELEMENT: CInt
    ResultValue = Items + Len(Long) ' ELEMENT: Len
    ResultValue = Items + Len(*Items) ' ELEMENT: Len
    Items += SizeOf(Long) ' ELEMENT: SizeOf
    Items -= SizeOf(Long) ' ELEMENT: SizeOf
    Dim As Long LoadedValue = Items[SizeOf(Long)] ' ELEMENT: SizeOf
    Items[CountValue * SizeOf(*Items)] = LoadedValue ' ELEMENT: CountValue
    Dim As PairValue Ptr PairResult = PairItems + SizeOf(SamePair) ' ELEMENT: SizeOf
    Dim As Long Ptr Ptr PointerResult = PointerItems + SizeOf(Long Ptr) ' ELEMENT: SizeOf

    ResultValue = Items + CountValue
    ResultValue = Items + CountValue \ SizeOf(Long)
    ResultValue = Items + SizeOf(Short)
    ResultValue = Items + SizeOf(Integer)
    ResultValue = Items + (SizeOf(Long) - 1)
    ResultValue = Items + (SizeOf(Long) + CountValue)
    ResultValue = Items + Abs(SizeOf(Long))
    Dim As Integer DistanceValue = Items - ResultValue
    Dim As UByte Ptr ByteItems
    ByteItems += SizeOf(UByte)
    Dim As Byte Ptr SignedBytes
    SignedBytes += SizeOf(Byte)
    Dim As Any Ptr UntypedItems
    UntypedItems += SizeOf(Long)
    Print ResultValue, PairResult, PointerResult, LoadedValue, DistanceValue
End Sub

' end of element_count.bas
