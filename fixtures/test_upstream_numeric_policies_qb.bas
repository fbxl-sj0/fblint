' Project: fb-linter upstream numeric fixtures
' File: test_upstream_numeric_policies_qb.bas
' Purpose: Check native policies in legacy dialects without modern declarations.
' Responsibilities: Width selection, continuation, compound and macro inputs.
' This file intentionally does NOT execute exceptional arithmetic.
#lang "qb"

#define ChangeSign(value) ((value) * -1.0)
#define DivideNumber(value) ((value) \ 2)
#define MakeNaN() (0.0 / 0.0)

Sub ReviewLegacy(ByVal Item As Integer, ByVal RealItem As Double)
    Dim NumberResult As Integer
    Dim RealResult As Double
    NumberResult = Item * -1 ' EXPECT: 036; AT: *
    RealResult = RealItem * -1.0 ' EXPECT: 036; AT: *
    RealResult = ChangeSign(RealItem) ' EXPECT: 036; AT: ChangeSign
    NumberResult = Item \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = Item Mod 2 ' EXPECT: 039; AT: Mod
    NumberResult = DivideNumber(Item) ' EXPECT: 027,039; AT: DivideNumber
    Item \= 2 ' EXPECT: 027,039; AT: \
    Item Mod= 2 ' EXPECT: 039; AT: Mod
    RealResult = MakeNaN() ' EXPECT: 032; AT: MakeNaN
    RealResult = 0.0 / 0.0 ' EXPECT: 032; AT: /
    RealResult = RealItem / 2.0
    NumberResult = __SizeOf(Item \ 2)
End Sub

' end of test_upstream_numeric_policies_qb.bas
