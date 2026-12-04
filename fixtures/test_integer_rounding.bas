' Project: fb-linter integer rounding tests
' File: test_integer_rounding.bas
' Purpose: Exercise actual integer operands, promotions and ByRef temporaries.
' Responsibilities: Independent positive sites and semantic negative controls.
' This file intentionally does NOT implement the diagnostic or run in the test suite.
#lang "fb"

Function NextNumber() As Integer
    Return 7
End Function
Sub Mutate(ByRef Destination As Integer)
    Destination = 99
End Sub
Dim NumberValue As Integer = 17
Dim LongValue As Long = 11
Dim FractionValue As Double = 1.5
Dim Numbers(0 To 1) As Integer
Numbers(0) = 19
Const WholeNumber = 23

Print Int(1), Fix(1) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@15
Print Int(NumberValue), Fix(NumberValue) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@25
Print Int(NextNumber()), Fix(NextNumber()) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@26
Print Int(NumberValue + 1), Fix(NumberValue + 1) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@29
Print Int((NumberValue)), Fix(-NumberValue) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@27
Print Int(WholeNumber), Fix(WholeNumber) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@25
Print Int(CInt(1.5)), Fix(CInt(1.5)) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@23
Print Int(Numbers(0)), Fix(Numbers(0)) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@24
Print Int(Fix(NumberValue)) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@11
Print Int(1.0), Fix(1.5), Int(FractionValue), Fix(FractionValue)
Print Int(LongValue), Fix(LongValue)

Mutate Int(NumberValue)
Mutate (Fix(NumberValue))
Mutate Int(1) ' EXPECT-INTEGER-ROUND@8
Mutate Fix(NumberValue + 1) ' EXPECT-INTEGER-ROUND@8

#define IntegralOperand NumberValue
#define IntegerFloor(x) Int(x)
#define IntegerTruncate(x) Fix(x)
#define RoundTwice(x) IntegerFloor(IntegerTruncate(x))
Print Int(IntegralOperand), Fix(IntegralOperand) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@29
Print IntegerFloor(NumberValue), IntegerTruncate(NumberValue) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@34
Print RoundTwice(NumberValue) ' EXPECT-INTEGER-ROUND@7
Mutate IntegerFloor(NumberValue)

Print Int(2) ' fblint: disable-line FBL-NUM-042 -- verify exact site; EXPECT-INTEGER-ROUND-SUPPRESSED@7
' fblint: disable-next-line FBL-NUM-042 -- verify next physical line
Print Fix(3) ' EXPECT-INTEGER-ROUND-SUPPRESSED@7
Print "Int(NumberValue) Fix(NumberValue)"
' Int(NumberValue) Fix(NumberValue)
/' Int(NumberValue) Fix(NumberValue) '/
#if 0
Print Int(NumberValue), Fix(NumberValue)
#endif
' end of test_integer_rounding.bas
