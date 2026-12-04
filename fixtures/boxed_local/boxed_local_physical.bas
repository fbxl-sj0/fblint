'' Project: fb-linter boxed-local qualification
'' File: boxed_local_physical.bas
'' Purpose: Drive included and macro-expanded boxed-local candidates.
'' Responsibilities: Root, include and expansion-site controls.
'' This file intentionally does NOT implement the lint rule.

#Lang "fb"
#Include Once "boxed_local_include.bi"

Sub RootCandidate()
    Dim RootValue As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    *RootValue = 3
    Delete RootValue
End Sub

Sub MacroCandidate()
    BoxedLocalCandidate(MacroValue)
End Sub

IncludedCandidate()
RootCandidate()
MacroCandidate()

'' end of boxed_local_physical.bas
