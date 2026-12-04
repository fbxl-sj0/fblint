'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: include_from_root.bas
'
' Purpose:
'
'     Verify relative example targets resolve project-root includes.
'
' Responsibilities:
'
'     - consume a constant from the project-root inc directory
'     - exercise intentional user-facing example output
'
' This file intentionally does NOT contain:
'
'     - production application behavior
'

#Include Once "project_symbol.bi"

Print "project symbol:"; PROJECT_ROOT_SYMBOL
Print "typed constant:"; PROJECT_TYPED_CONST
Print "tabbed define:"; PROJECT_TAB_DEFINE

' end of include_from_root.bas
