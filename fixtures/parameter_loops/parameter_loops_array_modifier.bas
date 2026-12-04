' Project: fb-linter native grammar probes
' File: parameter_loops_array_modifier.bas
' Purpose: Check the compiler's explicit descriptor-mode grammar.
' Responsibilities: Distinguish invalid syntax from semantic-policy failures.
' This file intentionally does NOT establish an accepted loop-policy case.
#Lang "fb"
Sub DescriptorMode(ByRef dataValues() As Long)
    For dataValues As Long = 1 To 0
    Next dataValues
End Sub
' end of parameter_loops_array_modifier.bas
