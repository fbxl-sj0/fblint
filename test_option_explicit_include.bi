' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_include.bi
'
' Purpose:
'
'     Provide an included Option Explicit statement for FBL300 tests.
'
' Responsibilities:
'
'     - establish explicit variable checking in an included source file
'
' This file intentionally does NOT contain:
'
'     - declarations or executable statements
'
#Ifndef TEST_OPTION_EXPLICIT_INCLUDE_BI
#Define TEST_OPTION_EXPLICIT_INCLUDE_BI

' FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-001: the guard prevents duplicate application.
Option Explicit

#EndIf

' end of test_option_explicit_include.bi
