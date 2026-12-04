' Project: fb-linter upstream numeric fixtures
' File: test_upstream_numeric_policies.bas
' Purpose: Cover complete native negation, division and NaN-construction policies.
' Responsibilities: Typed operations, original sites and quiet boundaries.
' This file intentionally does NOT execute exceptional or unchecked arithmetic.
#lang "fb"

Const NegativeUnit As Long = 2 - 3
Const FloatingUnit As Double = -1.0
Const FloatingZero As Double = 3.0 - 3.0

Type PolicyBox
    Item As Long
    RealItem As Double
    Declare Property Value() As Double
    Declare Property Value(ByVal NewValue As Double)
End Type
Property PolicyBox.Value() As Double
    Return RealItem
End Property
Property PolicyBox.Value(ByVal NewValue As Double)
    RealItem = NewValue
End Property

Function ReadNumber(ByVal Item As Long) As Long
    Return Item
End Function
Function ReadReal(ByVal Item As Double) As Double
    Return Item
End Function
Function NumberPlace(ByRef Item As Long) ByRef As Long
    Return Item
End Function

#define SignReal(value) ((value) * -1.0)
#define IntegerPart(value) ((value) \ 2)
#define RemainderPart(value) ((value) Mod 2)
#define InvalidRatio() (0.0 / 0.0)
#define NestedSign(value) SignReal(value)

Sub ReviewPolicy(ByVal Item As Long, ByVal WideItem As LongInt, ByVal SmallItem As Byte, _
    ByVal SingleItem As Single, ByVal RealItem As Double, ByVal UnsignedItem As ULong, _
    ByRef Box As PolicyBox, Items() As Long, ByVal ItemPointer As Long Ptr)
    Dim As Long NumberResult
    Dim As LongInt WideResult
    Dim As Double RealResult
    Dim As Single SingleResult

    NumberResult = Item * -1 ' EXPECT: 036; AT: *
    NumberResult = -1 * Item ' EXPECT: 036; AT: *
    NumberResult = (Item) * (-1) ' EXPECT: 036; AT: *
    NumberResult = SmallItem * -1 ' EXPECT: 036; AT: *
    WideResult = WideItem * -1 ' EXPECT: 036; AT: *
    NumberResult = ReadNumber(Item) * -1 ' EXPECT: 036; AT: *
    NumberResult = Box.Item * -1 ' EXPECT: 036; AT: *
    NumberResult = Items(0) * -1 ' EXPECT: 036; AT: *
    NumberResult = (*ItemPointer) * -1 ' EXPECT: 036; AT: *
    NumberResult = Item * NegativeUnit ' EXPECT: 036; AT: *
    NumberResult = Item * CLng(-1) ' EXPECT: 036; AT: *
    NumberResult = Item * (0 - 1) ' EXPECT: 036; AT: *
    RealResult = RealItem * -1.0 ' EXPECT: 036; AT: *
    RealResult = -1.0 * RealItem ' EXPECT: 036; AT: *
    SingleResult = SingleItem * -1.0F ' EXPECT: 036; AT: *
    RealResult = SingleItem * -1.0 ' EXPECT: 036; AT: *
    RealResult = RealItem * -1 ' EXPECT: 036; AT: *
    RealResult = ReadReal(RealItem) * FloatingUnit ' EXPECT: 036; AT: *
    RealResult = Box.Value * -1.0 ' EXPECT: 036; AT: *
    RealResult = 2.5 * -1.0 ' EXPECT: 036; AT: *
    NumberResult = 7 * -1 ' EXPECT: 036; AT: *
    RealResult = SignReal(RealItem) ' EXPECT: 036; AT: SignReal
    RealResult = NestedSign(RealItem) ' EXPECT: 036; AT: NestedSign
    RealResult = RealItem _
        * -1.0 ' EXPECT: 036; AT: *
    Box.Value = Box.Value * -1.0 ' EXPECT: 036; AT: *

    NumberResult = Item \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = 7 \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = ReadNumber(Item) \ 2 ' EXPECT: 027,039; AT: \
    WideResult = WideItem \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = UnsignedItem \ 2u ' EXPECT: 027,039; AT: \
    NumberResult = Box.Item \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = Items(0) \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = (*ItemPointer) \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = Item Mod 2 ' EXPECT: 039; AT: Mod
    NumberResult = 7 Mod 2 ' EXPECT: 039; AT: Mod
    WideResult = WideItem Mod 2 ' EXPECT: 039; AT: Mod
    NumberResult = UnsignedItem Mod 2u ' EXPECT: 039; AT: Mod
    NumberResult = Item \ 1 ' EXPECT: 027,039; AT: \
    NumberResult = IntegerPart(Item) ' EXPECT: 027,039; AT: IntegerPart
    NumberResult = RemainderPart(Item) ' EXPECT: 039; AT: RemainderPart
    Item \= 2 ' EXPECT: 027,039; AT: \
    Item Mod= 2 ' EXPECT: 039; AT: Mod
    Box.Item \= 2 ' EXPECT: 027,039; AT: \
    Items(ReadNumber(0)) \= 2 ' EXPECT: 027,039; AT: \
    *ItemPointer Mod= 2 ' EXPECT: 039; AT: Mod
    NumberPlace(Box.Item) \= 2 ' EXPECT: 027,039; AT: \
    NumberResult = Item _
        \ 2 ' EXPECT: 027,039; AT: \

    RealResult = 0.0 / 0.0 ' EXPECT: 032; AT: /
    SingleResult = 0.0F / 0.0F ' EXPECT: 032; AT: /
    RealResult = -0.0 / 0.0 ' EXPECT: 032; AT: /
    RealResult = 0.0 / -0.0 ' EXPECT: 032; AT: /
    RealResult = FloatingZero / FloatingZero ' EXPECT: 032; AT: /
    RealResult = (2.0 - 2.0) / (3.0 - 3.0) ' EXPECT: 032; AT: /
    RealResult = InvalidRatio() ' EXPECT: 032; AT: InvalidRatio
    RealResult = 0.0 _
        / 0.0 ' EXPECT: 032; AT: /

    ' These do not establish the selected operation or the required constants.
    NumberResult = Item * 1
    NumberResult = Item * -2
    RealResult = RealItem * -1.00000001
    RealResult = RealItem * SingleItem
    RealResult = Item / 2
    RealResult = RealItem / 2.0
    RealResult = RealItem / FloatingZero
    RealResult = ReadReal(0.0) / 0.0
    RealResult = 1.0 / 0.0
    NumberResult = SizeOf(Item * -1)
    NumberResult = SizeOf(RealItem * -1.0)
    NumberResult = SizeOf(Item \ 2)
    NumberResult = SizeOf(Item Mod 2)
    NumberResult = SizeOf(0.0 / 0.0)
#if 0
    RealResult = RealItem * -1.0
    NumberResult = Item \ 2
    RealResult = 0.0 / 0.0
#endif
End Sub

Type PolicyOverload
    Item As Long
End Type
Operator * (ByRef LeftItem As PolicyOverload, ByVal RightItem As Long) As Long
    Return LeftItem.Item + RightItem
End Operator
Operator \ (ByRef LeftItem As PolicyOverload, ByVal RightItem As Long) As Long
    Return LeftItem.Item + RightItem
End Operator
Operator Mod (ByRef LeftItem As PolicyOverload, ByVal RightItem As Long) As Long
    Return LeftItem.Item + RightItem
End Operator
Operator / (ByRef LeftItem As PolicyOverload, ByVal RightItem As Double) As Double
    Return LeftItem.Item + RightItem
End Operator
Sub ReviewOverloads(ByRef Item As PolicyOverload)
    Dim As Long NumberResult = Item * -1
    NumberResult = Item \ 2
    NumberResult = Item Mod 2
    Dim As Double RealResult = Item / 0.0
End Sub

' end of test_upstream_numeric_policies.bas
