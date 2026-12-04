' Project: fb-linter upstream audit
' File: parameter_types_probe.bas
' Purpose: Measure current native implicit formal type coverage.
' Responsibilities: Original declaration/definition roles and accepted grammar shapes.
' This file intentionally does NOT choose replacement types or modify an ABI.
#Lang "deprecated"

Declare Sub PrototypeOnly(ByVal proto_value)
Declare Sub DeclaredBody(ByVal proto_value)
Sub DeclaredBody(ByVal body_value)
End Sub

Sub PlainTypes(ByVal implicit_value, ByVal stated_value As Integer, ByVal suffixed_value%)
End Sub

Sub ArrayTypes(items(), ByVal default_value = 1)
End Sub

Sub ContinuedTypes( _
    ByVal first_value, _
    ByVal second_value As Double)
End Sub

Sub CallbackTypes(ByVal routine_value As Function(ByVal inner_value) As Integer, ByVal outer_value)
End Sub

' end of parameter_types_probe.bas
