' Project: fb-linter regression tests
' File: test_construct_nesting.bi
' Purpose: Supply an included routine with compiler-owned nesting.
' Responsibilities: Included-file ownership and physical reporting coordinates.
' This file intentionally does NOT define test runner state.
#Ifndef TEST_CONSTRUCT_NESTING_BI
#Define TEST_CONSTRUCT_NESTING_BI

Sub IncludedNesting(ByVal Value As Integer)
    While Value > 0
        Scope
            If Value = 1 Then ' EXPECT-NESTING-2: 3
                Print Value
            End If
        End Scope
        Value -= 1
    Wend
End Sub

#EndIf
' end of test_construct_nesting.bi
