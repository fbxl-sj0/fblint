'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_private_constants.bas
'
' Purpose:
'
'     Exercise semantic dead-code checks for private module constants.
'
' Responsibilities:
'
'     - report unreferenced private constants in a compiled source module
'     - preserve constants referenced by routines or included source
'     - leave public, default-scope, disabled, and header constants alone
'
' This file intentionally does NOT contain:
'
'     - runtime test harness output
'     - production application behavior
'
#lang "fb"

Private Const unusedModuleConstant As Integer = 11 ' EXPECT: FBL-DATA-002
Private Const unusedFirstConstant As Integer = 13, unusedSecondConstant As Integer = 17 ' EXPECT: FBL-DATA-002 x2
Private Const usedPrivateConstant As Integer = 19
Private Const usedFromInclude As Integer = 23
Public Const unusedPublicConstant As Integer = 29
Const unusedDefaultScopeConstant As Integer = 31

#if 0
Private Const disabledPrivateConstant As Integer = 37
#endif

#include "fixtures/test_unused_private_constants.bi"

Sub ReadPrivateConstants()
    Print usedPrivateConstant
End Sub

' end of test_unused_private_constants.bas
