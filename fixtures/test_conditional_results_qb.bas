' Project: fb-linter tests
' File: test_conditional_results_qb.bas
' Purpose: Exercise the compiler-owned QB conditional analogue.
' Responsibilities: Prefixed intrinsics, Boolean constants and native integer truth.
' This file intentionally does NOT replace QB bitwise truth with Boolean truth.
#Lang "qb"

Sub ConditionalQB(ByVal Flag As Integer)
    Dim Result As Integer
    Result = __IIf(Flag, __CBool(1), __CBool(0)) ' EXPECT: 024@__IIf
    Result = __IIf(Flag, 0, 1) ' EXPECT: 017@__IIf
    If Flag Then ' EXPECT: 015@statement
        Result = __CBool(1)
    Else
        Result = __CBool(0)
    End If
End Sub
' end of test_conditional_results_qb.bas
