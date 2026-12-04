' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_parameters.bas
'
' Purpose:
'
'     Verify the opt-in compiler-backed check for legacy implicit parameter
'     types, including safe typed and suffix-typed signatures.
'
' Responsibilities:
'
'     - report parameters without AS clauses or active type suffixes
'     - keep explicit types and supported suffixes quiet
'     - preserve compiler-less and default-profile behavior
'
' This file intentionally does NOT contain:
'
'     - a project-wide requirement for explicit parameter types
'     - procedure-body or call-site type checking
'
#lang "fblite"

DefInt A-Z

Sub TwoImplicitParameters(value, enabled) ' EXPECT: FBL-DECL-023 x2
    Print value, enabled
End Sub

Sub OneImplicitParameter(ByVal value As Integer, enabled) ' EXPECT: FBL-DECL-023
    Print value, enabled
End Sub

Sub DefaultTypedParameter(argument) ' EXPECT: FBL-DECL-023
    Print argument
End Sub

Sub ExplicitParameters(ByVal value As Integer, ByRef text As String)
    Print value, text
End Sub

Sub SuffixTypedParameters(value%, text$)
    Print value, text
End Sub

TwoImplicitParameters(1, True)
OneImplicitParameter(2, False)
DefaultTypedParameter(3)
ExplicitParameters(4, "typed")
SuffixTypedParameters(5, "suffix")

' end of test_implicitly_typed_parameters.bas
