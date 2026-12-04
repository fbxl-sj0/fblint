' Project: fb-linter regression tests
' File: test_enum_cast_inputs.bi
' Purpose: Provide native member groups and an included enum cast.
' Responsibilities: Qualified values, aliases, flags and included locations.
' This file intentionally does NOT infer membership from namespace names.

Namespace CastInputs
    Enum State Explicit
        Failed = -3
        Complete = 4
    End Enum
    Enum Mask Explicit
        Empty = 0
        Readable = 1
        Writable = 2
        Executable = 4
    End Enum
    #define GapMacro 23
    Const As State IncludedGap = Cast(State, 10) ' EXPECT: 1
End Namespace

' end of test_enum_cast_inputs.bi
