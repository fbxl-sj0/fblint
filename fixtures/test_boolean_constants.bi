' Project: fb-linter regression tests
' File: test_boolean_constants.bi
' Purpose: Supply included constant-expression tests with independent sites.
' Responsibilities: Physical header and macro condition coverage.
' This file intentionally does NOT alter root constants or compiler options.
#Ifndef TEST_BOOLEAN_CONSTANTS_BI
#Define TEST_BOOLEAN_CONSTANTS_BI

Sub IncludedConstants(ByVal InputValue As Integer)
    Dim As Boolean ResultValue = (3 < 4) ' EXPECT-COMPARISONS: 1
    If FixedTest Then Print "included macro" ' EXPECT-TEST; EXPECT-COMPARISONS: 1; EXPECT-ANCHOR
    ResultValue = InputValue < 4
    Print ResultValue
End Sub

#EndIf
' end of test_boolean_constants.bi
