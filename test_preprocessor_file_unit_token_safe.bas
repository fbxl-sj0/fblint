'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_preprocessor_file_unit_token_safe.bas
'
' Purpose:
'
'     Verify that a preprocessor token-paste expression containing `#0` is
'     not misidentified as a hard-coded FreeBASIC file unit.
'
' This file intentionally does NOT contain file I/O.
'

#Lang "fb"

#Define NTDDI_VERSION_FROM_WIN32_WINNT2(Version) Version##0000

' end of test_preprocessor_file_unit_token_safe.bas
