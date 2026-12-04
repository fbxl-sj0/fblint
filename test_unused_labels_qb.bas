' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_labels_qb.bas
'
' Purpose:
'
'     Verify unused numeric-label detection in the QB dialect.
'
' Responsibilities:
'
'     - distinguish referenced and unreferenced numeric labels
'     - cover old-style numeric line labels without a colon
'
' This file intentionally does NOT contain:
'
'     - compiler semantic-model implementation
'     - modern-dialect label assumptions
'
#lang "qb"

GOTO 100
100 PRINT "targeted numeric line label"
200: ' EXPECT: FBL-CF-002 200
PRINT "unused numeric label"
300 PRINT "unused old-style line number" ' EXPECT: FBL-CF-002 300
END

' end of test_unused_labels_qb.bas
