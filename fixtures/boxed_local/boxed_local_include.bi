'' Project: fb-linter boxed-local qualification
'' File: boxed_local_include.bi
'' Purpose: Exercise included and macro-expanded allocation ownership.
'' Responsibilities: Physical source attribution for FBL-PERF-004.
'' This file intentionally does NOT implement the lint rule.

#Ifndef BOXED_LOCAL_INCLUDE_BI
#Define BOXED_LOCAL_INCLUDE_BI

#Macro BoxedLocalCandidate(NameValue)
    Scope
        Dim NameValue As Long Ptr = New Long
        *NameValue = 1
        Delete NameValue
    End Scope
#EndMacro

Sub IncludedCandidate()
    Dim IncludedValue As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    *IncludedValue = 2
    Delete IncludedValue
End Sub

#EndIf
'' end of boxed_local_include.bi
