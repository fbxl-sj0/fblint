' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_const_cmdline_fblite.bas
'
' Purpose:
'
'     Confirm #cmdline dialect parsing handles whitespace while determining
'     whether type suffixes are active.
'
' Responsibilities:
'
'     - verify inferred and suffixed Const declarations under fblite mode
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond keeping the constants used
'     - compiler or linter implementation logic
'
#cmdline "-lang    fblite"
Const command_typed_integer% = 14
Const command_inferred_value = 15 ' EXPECT: FBL-DECL-018
Print command_typed_integer, command_inferred_value

' end of test_implicitly_typed_const_cmdline_fblite.bas
