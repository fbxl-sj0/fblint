' Project: fb-linter integer erasing tests
' File: test_integer_erasing_qb.bas
' Purpose: Exercise actual QB declarations and 16-bit integer operands.
' Responsibilities: Legacy grammar, selected values and explicit division caveats.
' This file intentionally does NOT run potentially trapping operations.
#lang "qb"
Dim NumberValue As Integer
Dim LongValue As Long
Dim RealValue As Double
Dim RuntimeZero As Integer
Const ZeroValue = 0
Print NumberValue * 0 ' EXPECT-ERASING@19
Print 0 * NumberValue ' EXPECT-ERASING@9
Print NumberValue And 0 ' EXPECT-ERASING@19
Print 0 And NumberValue ' EXPECT-ERASING@9
Print 0 \ NumberValue ' EXPECT-ERASING@9
Print LongValue * 0 ' EXPECT-ERASING@17
Print LongValue And ZeroValue ' EXPECT-ERASING@17
Print NumberValue And (2 - 2) ' EXPECT-ERASING@19
Print 0.4 \ NumberValue ' EXPECT-ERASING@11
Print 1 + (NumberValue * 0) ' EXPECT-ERASING@24
Print NumberValue * 1, NumberValue \ RuntimeZero, RealValue * 0
Print NumberValue * 0 ' fblint: disable-line FBL-NUM-031 -- QB source; EXPECT-ERASING-SUPPRESSED@19
' end of test_integer_erasing_qb.bas
