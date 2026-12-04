' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_const_fblite.bas
'
' Purpose:
'
'     Confirm that legacy type suffixes count as explicit types when FBC
'     enables them in the selected dialect.
'
' Responsibilities:
'
'     - exercise inferred and suffixed Const declarations in fblite mode
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond keeping the constants used
'     - compiler or linter implementation logic
'
#lang "fblite"
Const legacy_typed_integer% = 12
Const legacy_typed_string$ = "typed by suffix"
Const legacy_inferred_value = 13 ' EXPECT: FBL-DECL-018
Print legacy_typed_integer, legacy_typed_string, legacy_inferred_value

' end of test_implicitly_typed_const_fblite.bas
