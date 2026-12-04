' Project: fb-linter regression tests
' File: test_enum_default_inputs.bi
' Purpose: Define enum domains and record initialization controls.
' Responsibilities: Native member values, field defaults and constructor choices.
' This file intentionally does NOT predict user constructor effects.

#Pragma Once
Namespace DefaultInputs
    Enum State Explicit
        Started = 3
        Ready = 6
        Finished = 9
    End Enum
    Enum ZeroState Explicit
        Empty = 0
        Ready = 6
    End Enum
    Type StateAlias As State
    Type Plain
        Current As State
    End Type
    Type Nested
        Inner As Plain
    End Type
    Union Variant
        Number As LongInt
        Current As State
    End Union
    Type Automatic
        Missing As State ' EXPECT: Missing
        Supplied As State = State.Ready
    End Type
    Type ExplicitField
        Current As State = State.Ready
    End Type
    Type Handmade
        Current As State
        Declare Constructor()
    End Type
    Extern DeferredGlobal As State
End Namespace

' end of test_enum_default_inputs.bi
