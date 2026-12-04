' Project: fb-linter naming regression fixtures
' File: test_global_name_policy.bas
' Purpose: Distinguish actual module/namespace storage from other name kinds.
' Responsibilities: Original casing, scope, implicit names and macro declarations.
' This file intentionally does NOT impose a naming convention on ordinary builds.
#Lang "fb"

Dim As Integer mixedCase = 1
Dim Shared As Integer sharedCase
Dim As Integer snake_case, PascalCase, UPPER_CASE
Dim As Integer _hiddenCase, __doubleCase
Const constCase = 1

Type RecordType
    fieldCase As Integer
    Declare Sub methodCase(ByVal parameterCase As Integer)
End Type

Sub RecordType.methodCase(ByVal parameterCase As Integer)
    Dim As Integer localCase = parameterCase
    Static As Integer staticCase
    staticCase = localCase
End Sub

Namespace Example
    Dim As Integer namespaceCase
    Dim Shared As Integer sharedNamespaceCase
End Namespace

Sub worker(ByVal parameterCase As Integer)
    Dim As Integer localCase = parameterCase
    Static As Integer staticCase
    staticCase = localCase
End Sub

#Define EmitDeclaration Dim As Integer macroCase
EmitDeclaration
#Define MakeStorage(variableName) Dim As Integer variableName
MakeStorage(argumentCase)

Scope
    Dim As Integer scopeCase
End Scope
For forCounter As Integer = 1 To 1
Next forCounter

#If 0
    Dim As Integer inactiveCase
#EndIf
' end of test_global_name_policy.bas
