' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_variable_type_fblite.bas
'
' Purpose:
'
'     Verify the opt-in check for compiler-accepted legacy DIM declarations
'     whose variable type is supplied by the active dialect.
'
' Responsibilities:
'
'     - cover module and procedure-local untyped DIM scalars
'     - cover initialized, array and multi-symbol implicit declarations
'     - keep suffix and AS types quiet
'
' This file intentionally does NOT contain:
'
'     - QB-only or deprecated-only behavior
'     - compiler-incompatible type declarations

#lang "fblite"

Dim implicitModuleValue ' EXPECT: FBL-DECL-021
Dim explicitModuleValue As Integer
Dim suffixedModuleValue%
Dim initializedModuleValue = 5 ' EXPECT: FBL-DECL-021
Dim multipleModuleFirst, multipleModuleSecond ' EXPECT: FBL-DECL-021 x2
Dim arrayModuleValue(0 To 1) ' EXPECT: FBL-DECL-021

Sub CheckLocalValues()
    Dim implicitLocalValue ' EXPECT: FBL-DECL-021
    Dim explicitLocalValue As Integer
    Dim suffixedLocalValue%
    Dim initializedLocalValue = 7 ' EXPECT: FBL-DECL-021
    Dim multipleLocalFirst, multipleLocalSecond ' EXPECT: FBL-DECL-021 x2
    Dim arrayLocalValue(0 To 1) ' EXPECT: FBL-DECL-021

    Print implicitLocalValue, explicitLocalValue, suffixedLocalValue
    Print initializedLocalValue, multipleLocalFirst, multipleLocalSecond
    Print arrayLocalValue(0)
End Sub

CheckLocalValues()
Print implicitModuleValue, explicitModuleValue, suffixedModuleValue
Print initializedModuleValue, multipleModuleFirst, multipleModuleSecond
Print arrayModuleValue(0)

' end of test_implicit_variable_type_fblite.bas
