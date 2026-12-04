' Project: fb-linter cognitive complexity qualification
' File: cognitive_complexity_include.bi
' Purpose: Prove physical reporting for an included routine.
' Responsibilities: One nested compiler-owned control-flow boundary.
' This file intentionally does NOT expose a reusable API.

Private Function IncludedComplexity(ByVal ValueNumber As LongInt) As LongInt
    While ValueNumber > 0
        If ValueNumber = 1 Then Exit While
        ValueNumber -= 1
    Wend
    Return ValueNumber
End Function

' end of cognitive_complexity_include.bi
