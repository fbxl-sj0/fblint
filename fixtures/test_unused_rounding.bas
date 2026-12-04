' Project: fb-linter numeric intrinsic tests
' File: test_unused_rounding.bas
' Purpose: Exercise direct floating literals and unrelated rounding operands.
' Responsibilities: Native literal, grouping and macro sites with negative controls.
' This file intentionally does NOT run as part of the test suite.
#lang "fb"

Function WholeValue() As Double
    WholeValue = 1.0
End Function
Const NamedFloat = 1.0
Dim VariableWhole As Double
VariableWhole = 1.0

Print Int(1.0) ' EXPECT-ROUND@7
Print Fix(1.0) ' EXPECT-ROUND@7
Print Int(0.0) ' EXPECT-ROUND@7
Print Fix(0.0) ' EXPECT-ROUND@7
Print Int(1E30) ' EXPECT-ROUND@7
Print Fix(1E30) ' EXPECT-ROUND@7
Print Int(1F) ' EXPECT-ROUND@7
Print Fix(1F) ' EXPECT-ROUND@7
Print Int(1!) ' EXPECT-ROUND@7
Print Fix(1#) ' EXPECT-ROUND@7
Print Int(1D0) ' EXPECT-ROUND@7
Print Fix(1D0) ' EXPECT-ROUND@7
Print Int(&H1!) ' EXPECT-ROUND@7
Print Fix(&O1#) ' EXPECT-ROUND@7
Print Int(1E) ' EXPECT-ROUND@7
Print Fix(1D+) ' EXPECT-ROUND@7
Print Int(1.00000000000000001) ' EXPECT-ROUND@7
Print Fix(1.00000000000000001) ' EXPECT-ROUND@7

Print Int(1), Fix(1)
Print Int(1.5), Fix(1.5)
Print Int(1.00000001F), Fix(1.00000001F)
Print Int(0.0000000001F), Fix(0.0000000001F)
Print Int(1E-320), Fix(1E-320)
Print Int(1E999), Fix(1E999)
Print Int(1E39F), Fix(1E39F)
Print Int(1E308#) ' EXPECT-ROUND@7
Print Fix(1E308#) ' EXPECT-ROUND@7
Print Int(1E-999), Fix(1E-999) ' EXPECT-ROUND@7 EXPECT-ROUND@20
Print Int(NamedFloat), Fix(NamedFloat)
Print Int(VariableWhole), Fix(VariableWhole)
Print Int(WholeValue()), Fix(WholeValue())
Print Int((1.0)), Fix((1.0)) ' EXPECT-ROUND@7 EXPECT-ROUND@19
Print Int(-1.0), Fix(-1.0)
Print Int(+1.0), Fix(+1.0)
Print Int(-0.0), Fix(-0.0)
Print Int(0.5 + 0.5), Fix(0.5 + 0.5)
Print Int(CDbl(1)), Fix(CDbl(1))
Print CInt(1.0), CLng(1.0), CSng(1.0)
Print Int(Fix(1.0)) ' EXPECT-ROUND@11
Print Fix(Int(1.0)) ' EXPECT-ROUND@11

#define WholeFloat 1.0
#define RoundFloor(x) Int(x)
#define RoundTruncate(x) Fix(x)
Print Int(WholeFloat), Fix(WholeFloat) ' EXPECT-ROUND@7 EXPECT-ROUND@24
Print RoundFloor(1.0), RoundTruncate(1.0) ' EXPECT-ROUND@7 EXPECT-ROUND@24
Print "Int(1.0) Fix(1.0)"
' Int(1.0) Fix(1.0)
/' Int(1.0) Fix(1.0) '/
#if 0
Print Int(1.0), Fix(1.0)
#endif

Print Int(2.0) ' fblint: disable-line FBL-NUM-041 -- test one suppression; EXPECT-ROUND-SUPPRESSED@7
' fblint: disable-next-line FBL-NUM-041 -- test the next physical line
Print Fix(3.0) ' EXPECT-ROUND-SUPPRESSED@7

' end of test_unused_rounding.bas
