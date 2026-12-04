' Project: fblint regression fixtures
' File: test_constant_output.bas
' Purpose: Observe actual folded values and selected IIf branch execution.
' Responsibilities: Safe native output, not source-derived expectations.
' This file intentionally does NOT use undefined behavior or endless loops.
#lang "fb"
Dim Shared As Long branchCalls
Private Function ReadBranch() As Long
    branchCalls += 1
    Return 9
End Function
Print Str(1 = 1); ","; Str(2 < 3); ","; Str(IIf(0, ReadBranch(), 8)); ","; Str(branchCalls)
Print Str(IIf(1, ReadBranch(), 8)); ","; Str(branchCalls)
' end of test_constant_output.bas
