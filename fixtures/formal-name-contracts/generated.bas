' Project: fb-linter formal name regressions
' File: generated.bas
' Purpose: Verify introducing expansion sites for generated formals.
' Responsibilities: Declaration and override name policies remain independent.
' This file intentionally does NOT use logical #line paths as physical paths.
#Lang "fb"
#Macro Prototype(ProcedureName, ParameterName)
    Declare Sub ProcedureName(ByVal ParameterName As Long)
#EndMacro
Prototype(ExpandedNames, OriginalValue) ' MACRO: FBL-API-012@Prototype
Sub ExpandedNames(ByVal DifferentValue As Long)
End Sub
Type ExpandedBase Extends Object
    Declare Abstract Sub Work(ByVal OriginalValue As Long)
End Type
#Macro ChildDeclaration(ParameterName)
    Declare Abstract Sub Work(ByVal ParameterName As Long) Override
#EndMacro
Type ExpandedChild Extends ExpandedBase
    ChildDeclaration(DifferentValue) ' EXPECT: FBL-API-015@ChildDeclaration
End Type
' end of generated.bas
