' Project: fb-linter regression tests
' File: test_enum_truth_inputs.bi
' Purpose: Define native enum domains and included Boolean conversion sites.
' Responsibilities: Alias identity, zero members, fields and included findings.
' This file intentionally does NOT implement a truth-test parser.
#Ifndef TEST_ENUM_TRUTH_INPUTS_BI
#Define TEST_ENUM_TRUTH_INPUTS_BI

Namespace TruthInputs
    Enum State
        Ready = 3
        Busy = 6
    End Enum
    Type StateAlias As State
    Enum ZeroState
        Idle = 0
        Active = 7
    End Enum
    Enum Flags
        FirstFlag = 1
        SecondFlag = 2
    End Enum
    Type Holder
        Flag As Boolean
    End Type
End Namespace

Dim Shared IncludedState As TruthInputs.State = TruthInputs.State.Ready
Dim As Boolean IncludedTruth = IncludedState ' EXPECT: IncludedState
#EndIf
' end of test_enum_truth_inputs.bi
