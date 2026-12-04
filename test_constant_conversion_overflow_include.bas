' Project: FBLint regression tests
' --------------------------------
'
' File: test_constant_conversion_overflow_include.bas
'
' Purpose:
'
'     Ensure included-file compiler warnings are not attributed to the root.
'
' Responsibilities:
'
'     - include a module that has one compiler-confirmed conversion warning
'
' This file intentionally does NOT contain:
'
'     - a root-module constant conversion warning

#lang "fb"
#include "test_constant_conversion_overflow_include.bi"

Print includedNanValue

' end of test_constant_conversion_overflow_include.bas
