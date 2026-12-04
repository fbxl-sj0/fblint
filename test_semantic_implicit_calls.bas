/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_semantic_implicit_calls.bas

    Purpose:

        Exercise versioned semantic facts for compiler-inserted calls.

    Responsibilities:

        - require the compiler to resolve a default constructor
        - require the compiler to resolve the matching destructor

    This file intentionally does NOT contain:

        - explicit constructor or destructor call syntax
        - production object-lifetime behavior
'/ ' End of header

#lang "fb"

Type SemanticLifetimeProbe
    Value As Integer
    Declare Constructor()
    Declare Destructor()
End Type

Constructor SemanticLifetimeProbe()
    This.Value = 1
End Constructor

Destructor SemanticLifetimeProbe()
    This.Value = 0
End Destructor

Sub ExerciseSemanticLifetime()
    Dim probe As SemanticLifetimeProbe
End Sub

ExerciseSemanticLifetime()

' end of test_semantic_implicit_calls.bas
