' Project: fb-linter comparison fixtures
' File: test_comparison_policies.bas
' Purpose: Exercise compiler operands independently of source approximations.
' Responsibilities: Positive sites, continuations, effects, macros and exclusions.
' This file intentionally does NOT execute unchecked dereferences.
#Include Once "comparison_policies.bi"
#Macro ZeroComparison(Operand)
    ((Operand) <> 0)
#EndMacro
#Macro BooleanComparison(Operand)
    ((Operand) = True)
#EndMacro
#Macro LeftComparison(Operand)
    (8 <= (Operand))
#EndMacro
#Macro WholeComparison(Operand)
    Result = ((Operand) = 0)
#EndMacro

Const ZeroLimit As Integer = 3 - 3
Const LowLimit As Integer = 8
Const EnabledLiteral As Boolean = CBool(1)
' These counters expose evaluation effects to the compiler and native oracle.
Dim Shared As Integer CountCalls
Function NextInteger() As Integer
    CountCalls += 1
    Return 2
End Function
Function NextBoolean() As Boolean
    CountCalls += 1
    Return True
End Function

Type NumberBox
    Value As Integer
    Declare Operator Cast() As Integer
End Type
Operator NumberBox.Cast() As Integer
    Return This.Value
End Operator
Operator = (ByRef LeftValue As NumberBox, ByVal RightValue As Integer) As Integer
    Return LeftValue.Value = RightValue
End Operator

Dim As Integer Number = 2
Dim As Integer Result
Dim As ULongInt LargeValue = &hffffffffffffffffull
Dim As Boolean Flag = True, OtherFlag = False
Dim As Double FloatingValue = 1
Dim As Integer Ptr AddressValue = @Number
Dim As String MessageValue = "test"
Dim As WString * 8 WideValue = WStr("test")
Dim As NumberBox BoxValue
Dim As Integer Items(0 To 1) = {2, 4}

Result = LowLimit < Number ' EXPECT: 028
Result = 8 <= Number ' EXPECT: 028
Result = 8 > Number ' EXPECT: 028
Result = 8 >= Number ' EXPECT: 028
Result = 8 = Number ' EXPECT: 028
Result = 8 <> Number ' EXPECT: 028
Result = "test" = MessageValue ' EXPECT: 028
Result = WStr("test") <> WideValue ' EXPECT: 028
Result = 1.5 < FloatingValue ' EXPECT: 028
Result = LowLimit > NextInteger() ' EXPECT: 028
Result = Number <> ZeroLimit ' EXPECT: 029
Result = 0 = Number ' EXPECT: 028,029
Result = LargeValue <> CULngInt(0) ' EXPECT: 029
Result = (Number And 3) = 0 ' EXPECT: 029
Result = Items(0) <> 0 ' EXPECT: 029
Result = NextInteger() = 0 ' EXPECT: 029
Result = (Flag AndAlso OtherFlag) = EnabledLiteral ' EXPECT: 014
Result = (NextBoolean()) <> False ' EXPECT: 014
Result = CBool(Number) = False ' EXPECT: 014
Result = False <> Flag ' EXPECT: 014,028
Result = (Number < 5) = True ' EXPECT: 014
Result = Flag = CBool(1) ' EXPECT: 014
Result = Flag <> CBool(0) ' EXPECT: 014
Result = Number _
    <> ZeroLimit ' EXPECT: 029
Result = (Flag AndAlso _
    OtherFlag) = False ' EXPECT: 014
Result = LowLimit _
    < Number ' EXPECT: 028
Result = ZeroComparison(Number) ' EXPECT: 029; ANCHOR: ZeroComparison
Result = BooleanComparison(NextBoolean()) ' EXPECT: 014; ANCHOR: BooleanComparison
Result = LeftComparison(Number) ' EXPECT: 028; ANCHOR: LeftComparison
WholeComparison(Number) ' EXPECT: 029; ANCHOR

' None of these are the convention or type being diagnosed.
Result = Number < LowLimit
Result = Number = 1
Result = Number < 0
Result = FloatingValue = 0.0
Result = AddressValue = 0
Result = MessageValue = ""
Result = BoxValue = 0
Result = Flag = OtherFlag
Result = Number = LowLimit
Result = 0 = 0
Result = True = False ' EXPECT: 014
Result = CBool(1) = CBool(-1) ' EXPECT: 014
#Ifdef __FB_WIN32__
Result = 4 = Number ' EXPECT: 028; TARGET: windows
#Else
Result = Number <> 0 ' EXPECT: 029; TARGET: linux
#EndIf
IncludedComparisons Number, Flag
' end of test_comparison_policies.bas
