'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_conditional_declarations_safe.bas
'
' Purpose:
'
'     Verify that declarations in mutually exclusive preprocessor branches do
'     not appear as simultaneous duplicate declarations.
'
' Responsibilities:
'
'     - retain A/W API alias declarations under a normal Unicode switch
'
' This file intentionally does NOT contain:
'
'     - an unguarded duplicate declaration
'     - an implementation for the imported declaration
'

#lang "fb"

#ifdef UNICODE
    declare function ConditionalApi alias "ConditionalApiW" ( byval text as const wstring ptr ) as long
#else
    declare function ConditionalApi alias "ConditionalApiA" ( byval text as const zstring ptr ) as long
#endif

' end of test_conditional_declarations_safe.bas
