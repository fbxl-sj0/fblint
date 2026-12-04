' Project: fb-linter floating comparison regression tests
' File: test_floating_comparisons_native.bas
' Purpose: Exercise real floating operands and distinct equality policies.
' Responsibilities: Marked source sites, compiler conversions and quiet controls.
' This file intentionally does NOT execute fixture pointers or apply repairs.
#Lang "fb"
#cmdline "-g"
Enum ReadingOrdinal
    FirstReading = 1
    EmptyReading = 0
End Enum
Type FloatAlias As Single
Type Reading
    Value As Double
    Declare Property Amount() As Double
End Type
Property Reading.Amount() As Double
    Return This.Value
End Property
Type NumericBox
    Value As Double
    Declare Operator Cast() As Double
End Type
Operator NumericBox.Cast() As Double
    Return This.Value
End Operator
Type ExactPair
    Value As Double
End Type
Declare Operator = (ByRef LeftPair As ExactPair, ByRef RightPair As ExactPair) As Integer
Operator = (ByRef LeftPair As ExactPair, ByRef RightPair As ExactPair) As Integer
    Return LeftPair.Value = RightPair.Value ' EXPECT-FLOAT:=:1:3
End Operator
Function Measure() As Double
    Return 0.1
End Function
Function Sequence(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    Return LeftValue = RightValue ' EXPECT-FLOAT:=:1:3
End Function
Function Eq_values(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    Return LeftValue <> RightValue ' EXPECT-FLOAT:<>:1:2
End Function
Function Values_eq(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    Return LeftValue = RightValue ' EXPECT-FLOAT:=:1:2
End Function
Function NE(ByVal LeftValue As Double, ByVal RightValue As Double) As Integer
    Return LeftValue <> RightValue ' EXPECT-FLOAT:<>:1:2
End Function
Function Is_nan(ByVal Value As Double) As Integer
    Return Value <> Value ' EXPECT-FLOAT:<>:1:2
End Function
Dim As Single SmallValue
Dim As Double WideValue
Dim As FloatAlias AliasValue
Dim As Reading Packet
Dim As NumericBox Box
Dim As ReadingOrdinal OrdinalValue = FirstReading
Dim As Double Values(0 To 1)
Dim As Double Ptr Address = @WideValue
Dim As ExactPair LeftPair, RightPair
Dim As Boolean TruthValue
Const NamedValue As Double = 0.1 + 0.2
Const ZeroValue As Double = 2.0 - 2.0
Const InfinityValue As Double = 1e400
Const NaNValue As Double = 1e400 - 1e400
#define EqualReading(value) ((value) = NamedValue)
#define ZeroReading(value) ((value) = 0.0)
Print SmallValue = WideValue ' EXPECT-FLOAT:=:1:3
Print Packet.Value <> NamedValue ' EXPECT-FLOAT:<>:1:3
Print Packet.Amount = Measure() ' EXPECT-FLOAT:=:1:3
Print *Address = Values(0) ' EXPECT-FLOAT:=:1:3
Print (AliasValue + SmallValue) _
    = CDbl(0.1) ' EXPECT-FLOAT:=:1:3
Print EqualReading(Measure()) ' EXPECT-FLOAT:EqualReading:1:3
Print WideValue = ZeroValue ' EXPECT-FLOAT:=:1:2
Print SmallValue <> -0.0 ' EXPECT-FLOAT:<>:1:2
Print WideValue = InfinityValue ' EXPECT-FLOAT:=:1:2
Print WideValue <> NaNValue ' EXPECT-FLOAT:<>:1:3
Print SmallValue = 10 ' EXPECT-FLOAT:=:1:3
Print OrdinalValue = WideValue ' EXPECT-FLOAT:=:1:3
Print Box = WideValue ' EXPECT-FLOAT:=:1:3
Print CDbl(Box) <> SmallValue ' EXPECT-FLOAT:<>:1:3
Print Sgn(SmallValue) = Sgn(WideValue) ' EXPECT-FLOAT-ASM:=:1:2
Print CDbl(Sgn(SmallValue)) = CDbl(Sgn(WideValue)) ' EXPECT-FLOAT:=:1:2
Print -CDbl(Sgn(SmallValue)) <> CDbl(Sgn(WideValue)) ' EXPECT-FLOAT:<>:1:2
Print CDbl(CUInt(Sgn(SmallValue))) = CDbl(Sgn(WideValue)) ' EXPECT-FLOAT:=:1:3
Assert(Measure() = NamedValue) ' EXPECT-FLOAT:Assert:1:3
Print FirstReading = 1.0 ' EXPECT-FLOAT:=:1:3
Print FirstReading <> NamedValue ' EXPECT-FLOAT:<>:1:3
Print EmptyReading = NamedValue ' EXPECT-FLOAT:=:1:2
Print WideValue = TruthValue ' EXPECT-FLOAT:=:1:3
Print TruthValue <> WideValue ' EXPECT-FLOAT:<>:1:3
Print SmallValue = CSng(1e40) ' EXPECT-FLOAT:=:1:2
Print SmallValue = CSng(1e-100) ' EXPECT-FLOAT:=:1:2
Print SmallValue = 1e40! ' EXPECT-FLOAT:=:1:2
Print SmallValue = 1e-100! ' EXPECT-FLOAT:=:1:2
Print "é"; WideValue = NamedValue ' EXPECT-FLOAT:=:1:3
Print WideValue = NamedValue; SmallValue <> 1.0 ' EXPECT-FLOAT:=:1:3 EXPECT-FLOAT:<>:1:3
Print ZeroReading(Measure()) ' EXPECT-FLOAT:ZeroReading:1:2
Print LeftPair = RightPair
Print Address = Address
Print Cast(Double Ptr, 0) = Cast(Double Ptr, 0)
Print Cast(Double Ptr, 0) <> 0
If Box = WideValue Then Print "box" ' EXPECT-FLOAT:=:1:3
While OrdinalValue <> WideValue ' EXPECT-FLOAT:<>:1:3
    Exit While
Wend
If Packet.Amount = Measure() Then Print "property" ' EXPECT-FLOAT:=:1:3
Print Values(0) < Values(1)
Print 1 = 2
Print "0.1 = 0.2"
Print WideValue = NamedValue ' fblint: disable-line FBL-NUM-013,FBL-NUM-044 EXPECT-FLOAT-SUPPRESSED:=:1:3
' end of test_floating_comparisons_native.bas
