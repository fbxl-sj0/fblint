' Project: FBLint regression tests
' --------------------------------
'
' File: test_const_pointer_cast_include.bas
'
' Purpose:
'
'     Ensure included-file constness diagnostics stay attributed to the include.
'
' Responsibilities:
'
'     - include one module with a compiler-confirmed constness discard
'
' This file intentionally does NOT contain:
'
'     - a root-module pointer constness discard

#lang "fb"
#include "test_const_pointer_cast_include.bi"

' end of test_const_pointer_cast_include.bas
