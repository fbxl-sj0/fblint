' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicit_function_result_fblite.bas
'
' Purpose:
'
'     Exercise compiler-backed result-type advice in the fblite dialect.
'
' Responsibilities:
'
'     - find omitted result types even when parameters have AS clauses
'     - preserve explicit AS and legacy function-name suffix results
'
' This file intentionally does NOT contain:
'
'     - project-wide type policy
'     - application behavior
'
#cmdline "-lang    fblite"

Function ImplicitWithTypedParameter(ByVal value As Integer) ' EXPECT: FBL-DECL-020
    Return value
End Function

Private Function PrivateImplicitResult() ' EXPECT: FBL-DECL-020
    Return 4
End Function

Function ExplicitAsResult() As Integer
    Return 5
End Function

Function ExplicitSuffixResult%(ByVal value As Integer)
    Return value
End Function

Print ImplicitWithTypedParameter(1), PrivateImplicitResult(), _
    ExplicitAsResult(), ExplicitSuffixResult(2)

' end of test_implicit_function_result_fblite.bas
