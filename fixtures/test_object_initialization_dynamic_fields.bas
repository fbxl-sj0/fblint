' Project: fb-linter regression tests
' File: test_object_initialization_dynamic_fields.bas
' Purpose: Keep compiler descriptors outside source-field checks.
' Responsibilities: Conservative dynamic-array cases and a plain-field positive.
' This file intentionally does NOT construct incomplete objects or widen receiver flow.
#Lang "fb"

Type DynamicFieldWitness
    Values(Any) As Integer
    MissingValue As Integer = Any
    Declare Constructor()
End Type

' Array initialization uses whole-object addresses. The existing receiver
' guard conservatively skips this constructor rather than guessing aliases.
Constructor DynamicFieldWitness()
End Constructor

Type InitializedDynamicField
    Values(Any) As Integer
    ReadyValue As Integer = Any
    Declare Constructor()
End Type

Constructor InitializedDynamicField()
    ReadyValue = 1
End Constructor

Type NestedField
    Value As Integer = Any
End Type

Type UnsupportedDynamicField
    Values(Any) As Integer
    Child As NestedField = Any
    MissingValue As Integer = Any
    Declare Constructor()
End Type

Constructor UnsupportedDynamicField()
End Constructor

Type PlainFieldWitness
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
End Type

Constructor PlainFieldWitness() ' EXPECT: FBL-INIT-002=MISSINGVALUE
End Constructor

' end of test_object_initialization_dynamic_fields.bas
