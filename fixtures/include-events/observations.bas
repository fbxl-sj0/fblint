' Project: fb-linter regression fixtures
' File: observations.bas
' Purpose: Exercise active include directives and actual file invocations.
' Responsibilities: Conditional, macro, alias, namespace and remap evidence.
' This file intentionally does NOT encode production rule predicates.
#Lang "fb"
#Include Once "leaf.bi"
#If 1
#Include Once "leaf.bi" ' EXPECT: FBL-INC-004@quote
#EndIf
#Define HeaderPath "repeatable.bi"
#Include HeaderPath
#Undef HeaderPath
#Include "./repeatable.bi" ' EXPECT: FBL-INC-012@quote
#Macro LoadAgain()
    #Include "repeatable.bi"
#EndMacro
LoadAgain() ' EXPECT: FBL-INC-012@LoadAgain
Namespace Isolated
    #Include "repeatable.bi" ' EXPECT: FBL-INC-012@quote
End Namespace
#Line 700
#Include Once "leaf.bi"
#Include Once "leaf.bi" ' EXPECT: FBL-INC-004@quote
' end of observations.bas
