' Project: fb-linter regression tests
' File: test_enum_semantic_nonphysical.bas
' Purpose: Withhold enum diagnostics at macro and remapped source locations.
' Responsibilities: Confirm that complete metadata does not invent edit ranges.
' This file intentionally does NOT ask the linter to locate expanded source.

#Lang "fb"
Enum State Explicit
    Failed = -3
    Complete = 4
End Enum
#define GeneratedCast Cast(State, 7)
Dim As State GeneratedValue = GeneratedCast
#line 2000 "generated-enums.bas"
Dim As State RemappedValue = Cast(State, 8)
Dim As State RemappedDefault
Dim As Boolean RemappedTruth = CBool(RemappedValue)

' end of test_enum_semantic_nonphysical.bas
