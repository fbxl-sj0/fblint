' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_deftype_statement_fblite.bas
'
' Purpose:
'
'     Verify opt-in semantic recognition of FBC default-type directives in
'     the fblite dialect.
'
' Responsibilities:
'
'     - cover each supported DEFxxx keyword
'     - keep comments, strings, and inactive code quiet
'
' This file intentionally does NOT contain:
'
'     - declarations whose inferred types the rule attempts to reinterpret
'
#lang "fblite"

DEFBYTE A ' EXPECT: FBL-DECL-017
DEFUBYTE B ' EXPECT: FBL-DECL-017
DEFSHORT C ' EXPECT: FBL-DECL-017
DEFUSHORT D ' EXPECT: FBL-DECL-017
DEFINT E ' EXPECT: FBL-DECL-017
DEFUINT F ' EXPECT: FBL-DECL-017
DEFLNG G ' EXPECT: FBL-DECL-017
DEFULNG H ' EXPECT: FBL-DECL-017
DEFLONGINT I ' EXPECT: FBL-DECL-017
DEFULONGINT J ' EXPECT: FBL-DECL-017
DEFSNG K ' EXPECT: FBL-DECL-017
DEFDBL L ' EXPECT: FBL-DECL-017
DEFSTR M ' EXPECT: FBL-DECL-017

' DEFSTR N-Z
Dim messageText As String = "DEFINT N-Z"

#if 0
DEFSTR N-Z
#endif

Sub TestDefaultTypes()
    Print "default types"
End Sub

' end of test_deftype_statement_fblite.bas
