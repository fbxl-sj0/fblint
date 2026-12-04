' Project: fb-linter regression fixtures
' File: nested_conditionals_native.bas
' Purpose: Keep advice about nested conditions consistent with lazy arm evaluation.
' Responsibilities: Native result values and a deterministic side-effect count.
' This file intentionally does NOT hoist conditional arms into eager temporaries.
#Lang "fb"

Dim Shared As Integer Evaluations

Function ArmValue(ByVal Value As Integer) As Integer
    Evaluations += 1
    Return Value
End Function

Function NestedValue(ByVal FirstFlag As Boolean, ByVal SecondFlag As Boolean) As Integer
    Return IIf(FirstFlag, IIf(SecondFlag, ArmValue(2), ArmValue(3)), ArmValue(4))
End Function

Print NestedValue(True, False)
Print Evaluations
Print NestedValue(False, True)
Print Evaluations

' end of nested_conditionals_native.bas
