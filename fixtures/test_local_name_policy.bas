' Project: fb-linter naming regression fixtures
' File: test_local_name_policy.bas
' Purpose: Separate procedure-local naming from globals, fields and parameters.
' Responsibilities: Nested scopes, loop counters, inference and macro names.
' This file intentionally does NOT impose lowercase names on normal profiles.
#Lang "fb"

Dim Shared As Integer globalCase
Type RecordType
    memberCase As Integer
    Declare Sub work(ByVal parameterCase As Integer)
End Type

#Define EmitLocal Dim As Integer macroCase
#Define MakeLocal(variableName) Dim As Integer variableName
#Define PasteLocal(prefix) Dim As Integer prefix##Case

Sub RecordType.work(ByVal parameterCase As Integer)
    Dim As Integer LocalCase = parameterCase
    Dim As Integer lower_case, UPPER_CASE, _hiddenCase, __doubleCase
    Dim As Integer _123
    Static As Integer StaticCase
    Var inferredCase = 1
    ReDim redimCase(0 To 1) As Integer
    EmitLocal
    MakeLocal(argumentCase)
    PasteLocal(pasted)
    Scope
        Dim As Integer scopedCase
        For loopCase As Integer = 0 To 1
            scopedCase += loopCase
        Next loopCase
    End Scope
    For existing_counter As Integer = 0 To 1
    Next existing_counter
    Const constantCase = 1
    #If 0
        Dim As Integer inactiveCase
    #EndIf
    lower_case = LocalCase + StaticCase + inferredCase + constantCase
End Sub

Scope
    Dim As Integer moduleScopeCase
End Scope
For moduleCounterCase As Integer = 0 To 1
Next moduleCounterCase

' end of test_local_name_policy.bas
