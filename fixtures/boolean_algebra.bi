' Project: fb-linter regression fixtures
' File: boolean_algebra.bi
' Purpose: Verify included Boolean algebra sites and macro invocation origins.
' Responsibilities: Header-owned bodies and independently selected policies.
' This file intentionally does NOT run the expressions or define a parser.
#Ifndef BOOLEAN_ALGEBRA_FIXTURE_BI
#Define BOOLEAN_ALGEBRA_FIXTURE_BI

Function HeaderNegation(ByVal LeftValue As Integer, ByVal RightValue As Integer) As Integer
    Return Not (LeftValue = RightValue) ' EXPECT:021@Not
End Function

Function HeaderDoubleNot(ByVal Ready As Boolean) As Boolean
    Return Not (Not Ready) ' EXPECT:030@Not
End Function

Function HeaderNeutral(ByVal Ready As Boolean) As Boolean
    Return Ready Or False ' EXPECT:020@Or
End Function

Function HeaderUnordered(ByVal Value As Single) As Integer
    Return Not (Value < 0.0) ' EXPECT:032@Not
End Function

#Define NestedDouble(value) DoubleNegate(value)
#EndIf
' end of boolean_algebra.bi
