' Project: fb-linter tests
' File: conditional_results.bi
' Purpose: Exercise included and expanded conditional results.
' Responsibilities: Compiler-owned constants, macros and included branch arms.
' This file intentionally does NOT provide runtime oracles.
#Ifndef TEST_CONDITIONAL_RESULTS_BI
#Define TEST_CONDITIONAL_RESULTS_BI
#Define CONDITIONAL_BOOLEAN(Test) IIf(Test, True, False)
#Define CONDITIONAL_INTEGER(Test) IIf(Test, CULngInt(0), CULngInt(1))
#Define CONDITIONAL_ARMS True, False

Private Function IncludedBoolean(ByVal Ready As Integer) As Boolean
    If Ready Then ' EXPECT: 015@statement
        Return True
    Else
        Return False
    End If
End Function

#EndIf
' end of conditional_results.bi
