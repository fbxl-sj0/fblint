' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_const_deprecated.bas
'
' Purpose:
'
'     Verify that deprecated mode treats supported type suffixes as explicit
'     constant types while still recognizing initializer-based inference.
'
' Responsibilities:
'
'     - exercise inferred and suffixed Const declarations in deprecated mode
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond keeping the constants used
'     - compiler or linter implementation logic
'
#lang "deprecated"
Const deprecated_typed_integer% = 16
Const deprecated_typed_string$ = "typed by suffix"
Const deprecated_inferred_value = 17 ' EXPECT: FBL-DECL-018
Print deprecated_typed_integer, deprecated_typed_string
Print deprecated_inferred_value

' end of test_implicitly_typed_const_deprecated.bas
