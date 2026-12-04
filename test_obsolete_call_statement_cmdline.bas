' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_call_statement_cmdline.bas
'
' Purpose:
'
'     Verify that CALL guidance uses the compiler-selected legacy dialect.
'
' Responsibilities:
'
'     - use a compiler command-line dialect without a #lang directive
'
' This file intentionally does NOT contain:
'
'     - an explicit #lang directive
'     - runtime test harness logic
'
#cmdline "-lang fblite"

Declare Sub ProcessValue(ByVal value As Integer)

Call ProcessValue(1) ' EXPECT: FBL-COMP-008

Sub ProcessValue(ByVal value As Integer)
    Print value
End Sub

' end of test_obsolete_call_statement_cmdline.bas
