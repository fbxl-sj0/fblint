' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_backward_goto_qb.bas
'
' Purpose:
'
'     Verify compiler-backed detection of numeric QB line-label back-edges.
'
' Responsibilities:
'
'     - detect a jump to an earlier numeric line label
'     - keep a forward numeric-label jump quiet
'
' This file intentionally does NOT contain:
'
'     - general control-flow or reachability analysis
'     - modern FreeBASIC label assumptions
'
#lang "qb"

10 PRINT "start"
20 GOTO 10 ' EXPECT: FBL101
30 GOTO 40
40 END

' end of test_backward_goto_qb.bas
