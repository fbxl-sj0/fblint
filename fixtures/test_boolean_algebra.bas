' Project: fb-linter regression fixtures
' File: test_boolean_algebra.bas
' Purpose: Verify compiler-owned negation and Boolean algebra policies.
' Responsibilities: Values, bindings, contexts, effects and deliberate exclusions.
' This file intentionally does NOT execute unsafe accesses or infer expected sites.
#Lang "fb"
#Define DoubleNegate(value) (Not (Not (value)))
#Define NegatedComparison(left_value,right_value) (Not ((left_value) = (right_value)))
#Define NeutralValue(value) ((value) And True)
#Define FixedFalse(value) ((value) And False)
#Define NegatedPair(left_value,right_value) ((Not (left_value)) OrElse (Not (right_value)))
#Define UnorderedTest(value) (Not ((value) < 0.0))
#Include Once "boolean_algebra.bi"

Function ReadInteger(ByVal Value As Integer) As Integer
    Return Value
End Function

Function ReadBoolean(ByVal Value As Boolean) As Boolean
    Return Value
End Function

Type FlagHolder
    Ready As Boolean
    Declare Property Current() As Boolean
End Type

Property FlagHolder.Current() As Boolean
    Return Ready
End Property

Type NumberLike
    Value As Integer
End Type

Operator = (ByRef LeftValue As NumberLike, ByRef RightValue As NumberLike) As Boolean
    Return LeftValue.Value = RightValue.Value
End Operator

Operator Not (ByRef Value As NumberLike) As NumberLike
    Return Type<NumberLike>(Not Value.Value)
End Operator

Sub CheckAlgebra(ByVal Flag As Boolean, ByVal OtherFlag As Boolean, ByVal LeftValue As Integer, _
    ByVal RightValue As Integer, ByVal RealValue As Double, ByVal NarrowValue As Byte, _
    ByVal UnsignedValue As ULongInt, ByRef AliasedFlag As Boolean)
    Dim As Boolean Result, Flags(0 To 2)
    Dim As Integer Number, Values(0 To 2)
    Dim As FlagHolder Holder
    Dim As NumberLike FirstObject, SecondObject
    Dim As Integer Ptr FirstPointer, SecondPointer
    Dim As String FirstText, SecondText
    Dim As Boolean LocalFlag
    Static PersistentFlag As Boolean
    Const AlwaysTrue As Boolean = True
    Const AlwaysFalse As Boolean = False

    Result = Not (LeftValue = RightValue) ' EXPECT:021@Not
    Result = Not (LeftValue <> RightValue) ' EXPECT:021@Not
    Result = Not (LeftValue < RightValue) ' EXPECT:021@Not
    Result = Not (LeftValue > RightValue) ' EXPECT:021@Not
    Result = Not (LeftValue <= RightValue) ' EXPECT:021@Not
    Result = Not (LeftValue >= RightValue) ' EXPECT:021@Not
    Result = Not (ReadInteger(LeftValue) = Values(1)) ' EXPECT:021@Not
    Result = Not (UnsignedValue = CULngInt(LeftValue)) ' EXPECT:021@Not
    Result = Not (FirstPointer = SecondPointer) ' EXPECT:021@Not
    Result = Not (FirstText = SecondText) ' EXPECT:021@Not
    Result = Not (RealValue = 2.0) ' EXPECT:021@Not
    Result = Not (RealValue <> 2.0) ' EXPECT:021@Not
    Result = Not _
        (Values(1) >= ReadInteger(RightValue))
    ' EXPECT:021@Not; OFFSET:-2

    Result = Not (Not Flag) ' EXPECT:030@Not
    Result = Not Not ReadBoolean(Flag) ' EXPECT:030@Not
    Result = Not (Not Flags(1)) ' EXPECT:030@Not
    Result = Not (Not Holder.Current) ' EXPECT:030@Not
    Number = Not (Not NarrowValue) ' EXPECT:030@Not
    Number = Not (Not LeftValue) ' EXPECT:030@Not
    Number = Not (Not RealValue) ' EXPECT:030@Not
    Number = Not (Not (LeftValue < RightValue)) ' EXPECT:030@Not#1,021@Not#2
    Print Not (Not UnsignedValue) ' EXPECT:030@Not
    Result = Not (Not CBool(LeftValue)) ' EXPECT:030@Not
    Result = Not _
        (Not Flag)
    ' EXPECT:030@Not; OFFSET:-2

    Result = Flag And AlwaysTrue ' EXPECT:020@And
    Result = AlwaysTrue And Flag ' EXPECT:020@And
    Result = Flag AndAlso AlwaysTrue ' EXPECT:020@AndAlso
    Result = AlwaysTrue AndAlso ReadBoolean(Flag) ' EXPECT:020@AndAlso
    Result = Flag Or AlwaysFalse ' EXPECT:020@Or
    Result = AlwaysFalse Or Flag ' EXPECT:020@Or
    Result = Flag OrElse AlwaysFalse ' EXPECT:020@OrElse
    Result = AlwaysFalse OrElse ReadBoolean(Flag) ' EXPECT:020@OrElse
    Result = ReadBoolean(Flag) Xor AlwaysFalse ' EXPECT:020@Xor
    Result = AlwaysTrue Xor Flag ' EXPECT:020@Xor
    Result = Flag Eqv AlwaysTrue ' EXPECT:020@Eqv
    Result = AlwaysFalse Eqv Flag ' EXPECT:020@Eqv
    Result = AlwaysTrue Imp ReadBoolean(Flag) ' EXPECT:020@Imp
    Result = Flag Imp AlwaysFalse ' EXPECT:020@Imp
    Result = Flags(1) And CBool(1 + 2) ' EXPECT:020@And
    Result = Holder.Current Or False ' EXPECT:020@Or
    Result = (LeftValue < RightValue) And True ' EXPECT:020@And
    Number = LeftValue AndAlso True ' EXPECT:020@AndAlso
    Number = LeftValue OrElse False ' EXPECT:020@OrElse
    Number = FirstPointer OrElse False ' EXPECT:020@OrElse
    Number = RealValue AndAlso True ' EXPECT:020@AndAlso
    Number = LeftValue AndAlso 1 ' EXPECT:020@AndAlso
    Number = RealValue OrElse -0.0 ' EXPECT:020@OrElse
    Result = Flag And True Or False ' EXPECT:020@And,020@Or
    Result = Flag And _
        True
    ' EXPECT:020@And; OFFSET:-2
    Result = LocalFlag And LocalFlag ' EXPECT:020@And
    Result = LocalFlag OrElse LocalFlag ' EXPECT:020@OrElse
    Result = (Not LocalFlag) Or (Not LocalFlag) ' EXPECT:020@Or,031@Or

    Result = Flag And False ' EXPECT:023@And
    Result = False And Flag ' EXPECT:023@And
    Result = Flag Or True ' EXPECT:023@Or
    Result = True Or Flag ' EXPECT:023@Or
    Result = ReadBoolean(Flag) And False ' EXPECT:023@And
    Result = ReadBoolean(Flag) Or True ' EXPECT:023@Or
    Result = False AndAlso ReadBoolean(Flag) ' EXPECT:023@AndAlso
    Result = True OrElse ReadBoolean(Flag) ' EXPECT:023@OrElse
    Number = LeftValue AndAlso False ' EXPECT:023@AndAlso
    Number = RealValue OrElse True ' EXPECT:023@OrElse
    Number = FirstPointer OrElse True ' EXPECT:023@OrElse
    Number = LeftValue AndAlso -0.0 ' EXPECT:023@AndAlso
    Result = ReadBoolean(Flag) AndAlso False ' EXPECT:023@AndAlso
    Result = ReadBoolean(Flag) OrElse True ' EXPECT:023@OrElse
    Result = False Imp ReadBoolean(Flag) ' EXPECT:023@Imp
    Result = ReadBoolean(Flag) Imp True ' EXPECT:023@Imp
    Result = LocalFlag And Not LocalFlag ' EXPECT:023@And
    Result = (Not LocalFlag) Or LocalFlag ' EXPECT:023@Or
    Result = LocalFlag Xor LocalFlag ' EXPECT:023@Xor
    Result = LocalFlag Eqv LocalFlag ' EXPECT:023@Eqv
    Result = LocalFlag Imp LocalFlag ' EXPECT:023@Imp
    Result = LocalFlag AndAlso (Not LocalFlag) ' EXPECT:023@AndAlso
    Result = (Not LocalFlag) OrElse LocalFlag ' EXPECT:023@OrElse

    ' Folded constants still have source-owned parser operands.
    Result = AlwaysTrue And AlwaysFalse ' EXPECT:023@And
    Result = AlwaysFalse Or AlwaysTrue ' EXPECT:023@Or
    Result = AlwaysTrue Xor AlwaysFalse ' EXPECT:023@Xor
    Result = AlwaysTrue Eqv AlwaysFalse ' EXPECT:023@Eqv
    Result = AlwaysFalse Imp AlwaysTrue ' EXPECT:023@Imp
    Result = AlwaysTrue AndAlso AlwaysFalse ' EXPECT:023@AndAlso
    Result = AlwaysFalse OrElse AlwaysTrue ' EXPECT:023@OrElse
    Number = 1 AndAlso -0.0 ' EXPECT:023@AndAlso
    Number = -0.0 OrElse 2.0 ' EXPECT:023@OrElse
    Number = 3.5 AndAlso 2 ' EXPECT:023@AndAlso
    Number = -0.0 OrElse 0 ' EXPECT:023@OrElse

    Result = (Not Flag) And (Not OtherFlag) ' EXPECT:031@And
    Result = (Not Flag) Or (Not OtherFlag) ' EXPECT:031@Or
    Result = (Not ReadBoolean(Flag)) AndAlso (Not ReadBoolean(OtherFlag)) ' EXPECT:031@AndAlso
    Result = (Not ReadBoolean(Flag)) OrElse (Not ReadBoolean(OtherFlag)) ' EXPECT:031@OrElse
    Result = (Not (LeftValue = RightValue)) And (Not (RealValue = 2.0)) ' EXPECT:031@And,021@Not#1,021@Not#2
    Result = (Not Flag) AndAlso _
        (Not OtherFlag)
    ' EXPECT:031@AndAlso; OFFSET:-2

    Result = DoubleNegate(Flag) ' EXPECT:030@statement
    Result = NestedDouble(ReadBoolean(Flag)) ' EXPECT:030@statement
    Result = NegatedComparison(LeftValue, RightValue) ' EXPECT:021@statement
    Result = NeutralValue(Flag) ' EXPECT:020@statement
    Result = FixedFalse(ReadBoolean(Flag)) ' EXPECT:023@statement
    Result = NegatedPair(Flag, OtherFlag) ' EXPECT:031@statement
    Result = UnorderedTest(RealValue) ' EXPECT:032@statement
    #Ifdef __FB_WIN32__
        Result = Not (LeftValue = RightValue) ' EXPECT:021@Not; TARGET:windows
    #Else
        Result = Not (Not Flag) ' EXPECT:030@Not; TARGET:linux
    #EndIf

    ' Unordered comparisons have their own policy, not inverse advice.
    Result = Not (RealValue < 2.0) ' EXPECT:032@Not
    Result = Not (RealValue <= 2.0) ' EXPECT:032@Not
    Result = Not (RealValue > 2.0) ' EXPECT:032@Not
    Result = Not (RealValue >= 2.0) ' EXPECT:032@Not
    Result = Not (CSng(LeftValue) < RealValue) ' EXPECT:032@Not
    Result = Not _
        (RealValue >= CDbl(ReadInteger(RightValue)))
    ' EXPECT:032@Not; OFFSET:-2
    Result = Not (Not (RealValue < 2.0)) ' EXPECT:030@Not#1,032@Not#2

    ' Overloaded operators do not prove an inverse or floating ordering.
    ' Repeated effectful reads are not the same stable local Boolean atom.
    Result = Not (FirstObject = SecondObject)
    FirstObject = Not (Not FirstObject)
    Number = (Not LeftValue) And (Not RightValue)
    Number = 2 And 3
    Number = 1 Or 2
    Result = ReadBoolean(Flag) And ReadBoolean(Flag)
    Result = Holder.Current Or Holder.Current
    Result = AliasedFlag And Not AliasedFlag
    Result = PersistentFlag Or Not PersistentFlag
    Result = Flag And OtherFlag
End Sub

' end of test_boolean_algebra.bas
