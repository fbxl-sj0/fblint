/'
    Project: FBLint regression fixtures
    -----------------------------------

    File: test_bool_equivalent_branches.bas

    Purpose:

        Exercise compiler-selected same-statement inline If branches.

    Responsibilities:

        - mark exact same-statement branches that should report
        - keep different literals and multi-statement branches quiet

    This file intentionally does NOT contain:

        - multi-line branch examples
        - multi-statement equivalence proofs
'/

#lang "fb"

Dim condition As Integer = 1
Dim result As Integer

If condition Then result = 1 Else result = 1 ' EXPECT: FBL-BOOL-009
If condition Then Print "Else" Else Print "Else" ' EXPECT: FBL-BOOL-009
If condition Then Print "left:right" Else Print "left:right" ' EXPECT: FBL-BOOL-009
If condition Then result = 1 Else result = 1 ' EXPECT: FBL-BOOL-009

If condition Then Print "then" Else Print "else"
If condition Then result = 1 : result += 1 Else result = 1 : result += 1

/' end of test_bool_equivalent_branches.bas '/
