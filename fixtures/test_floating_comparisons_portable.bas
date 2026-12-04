' Project: fb-linter floating comparison regression tests
' File: test_floating_comparisons_portable.bas
' Purpose: Cover common floating syntax in every FreeBASIC dialect and target.
' Responsibilities: Marked comparisons, owner conventions and integer controls.
' This file intentionally does NOT execute its fixture.
#Lang "fb"
#cmdline "-g"
Function Sequence(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    Sequence = (LeftValue = RightValue) ' EXPECT-FLOAT:=:2:3
End Function
Function eq_values(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    eq_values = (LeftValue <> RightValue) ' EXPECT-FLOAT:<>:1:2
End Function
Function values_eq(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    values_eq = (LeftValue = RightValue) ' EXPECT-FLOAT:=:2:2
End Function
Function NE(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    NE = (LeftValue <> RightValue) ' EXPECT-FLOAT:<>:1:2
End Function
Function is_nan(ByVal LeftValue As Double) As Integer
    is_nan = (LeftValue <> LeftValue) ' EXPECT-FLOAT:<>:1:2
End Function
Dim SmallValue As Single
Dim WideValue As Double
Dim Values(0 To 1) As Double
Const NamedValue = 0.1 + 0.2
Const ZeroValue = 2.0 - 2.0
Const InfinityValue = 1e400
Print SmallValue = WideValue ' EXPECT-FLOAT:=:1:3
Print Values(0) <> NamedValue ' EXPECT-FLOAT:<>:1:3
Print (SmallValue + SmallValue) _
    = CDbl(0.1) ' EXPECT-FLOAT:=:1:3
Print WideValue = ZeroValue ' EXPECT-FLOAT:=:1:2
Print SmallValue <> -0.0 ' EXPECT-FLOAT:<>:1:2
Print WideValue = InfinityValue ' EXPECT-FLOAT:=:1:2
Print SmallValue = 10 ' EXPECT-FLOAT:=:1:3
Print CDbl(Sgn(SmallValue)) = CDbl(Sgn(WideValue)) ' EXPECT-FLOAT:=:1:2
Print -CDbl(Sgn(SmallValue)) <> CDbl(Sgn(WideValue)) ' EXPECT-FLOAT:<>:1:2
Print 0.1 + 0.2 = 0.3 ' EXPECT-FLOAT:=:1:3
Print WideValue <> 0.0; SmallValue = 1.0 ' EXPECT-FLOAT:<>:1:2 EXPECT-FLOAT:=:1:3
Print Sgn(SmallValue) = Sgn(WideValue) ' EXPECT-FLOAT-ASM:=:1:2
Print Values(0) < Values(1)
Print 1 = 2
Print "0.1 = 0.2"
' end of test_floating_comparisons_portable.bas
