' Project: fb-linter regression tests
' File: test_fixture_semantic_timing.bi
' Purpose: Supply profiling state required by standalone production-reader tests.
' Responsibilities: Reader timing counters and the elapsed-clock adapter.
' This file intentionally does NOT publish timings or replace reader logic.
#Ifndef FBLINT_TEST_FIXTURE_SEMANTIC_TIMING_BI
#Define FBLINT_TEST_FIXTURE_SEMANTIC_TIMING_BI

' Production owns these counters in fb_linter.bas. Standalone reader fixtures
' own separate state because they compile the reader without the CLI prefix.
Dim Shared As Double TimingSemanticSchemaLoadSeconds
Dim Shared As Double TimingSemanticTokenizeSeconds
Dim Shared As Double TimingSemanticSchemaGraphSeconds
Dim Shared As Double TimingSemanticIdentitySeconds
Dim Shared As Double TimingSemanticGraphReferencesSeconds
Dim Shared As Double TimingSemanticGraphNodesSeconds
Dim Shared As Double TimingSemanticGraphFlowSeconds

Function ElapsedTimerSeconds(ByVal StartedAt As Double) As Double
    Dim As Double Result = Timer - StartedAt
    ' Timer wraps at local midnight; one day contains 86400 seconds.
    If Result < 0.0 Then Result += 86400.0
    Return Result
End Function

#EndIf
' end of test_fixture_semantic_timing.bi
