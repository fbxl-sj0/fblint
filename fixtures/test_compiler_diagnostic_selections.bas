' Project: fb-linter regression fixtures
' File: test_compiler_diagnostic_selections.bas
' Purpose: Exercise typed compiler rejection without an accepted AST model.
' Responsibilities: Unknown buffer capacity and a bound, mismatched counter.
' This file intentionally does NOT execute input or loop operations.
#lang "fb"
Sub RejectedSelections(ByVal buffer As ZString Ptr)
    Line Input "prompt"; *buffer ' EXPECT: FBL-STR-003
    Dim other As Integer
    For counter As Integer = 1 To 2
        Print counter
    Next other ' EXPECT: FBL-LOOP-005
End Sub
' end of test_compiler_diagnostic_selections.bas
