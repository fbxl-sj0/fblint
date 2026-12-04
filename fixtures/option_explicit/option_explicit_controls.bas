' Project: fb-linter legacy module fixtures
' File: option_explicit_controls.bas
' Purpose: Accept included, generated and repeated explicit-variable options.
' Responsibilities: Compiler-selected option state and native declared-variable behavior.
' This file intentionally does NOT rely on implicit variable declarations.
#Lang "fblite"
#Include "option_explicit_controls.bi"
#Macro EnableExplicitVariables()
    Option Explicit
#EndMacro
EnableExplicitVariables()
Option Explicit
Dim actualValue As Integer = 9
Print "explicit="; actualValue
#Line 100 "logical-option-module.bas"
Option Explicit
' end of option_explicit_controls.bas
