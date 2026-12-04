'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_unbound_extern_unsafe.bas
'
' Purpose:
'
'     Call a native declaration whose object symbol has no definition.
'
' Responsibilities:
'
'     - require a typed unresolved-symbol finding for FBL-DECL-013
'
' This file intentionally does NOT contain:
'
'     - a LIB or ALIAS import binding
'     - a definition or native object providing the called procedure
'

#lang "fb"

declare function UnboundExternal ( byval value as integer ) as integer
print UnboundExternal( 23 )

' end of test_unbound_extern_unsafe.bas
