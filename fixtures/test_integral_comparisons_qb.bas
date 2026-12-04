' Project: fb-linter integer comparison tests
' File: test_integral_comparisons_qb.bas
' Purpose: Verify actual QB Integer width and ordinary QB conversion syntax.
' Responsibilities: Short-to-Long bounds and meaningful negative controls.
' This file intentionally does NOT assume Integer has the host compiler width.
#lang "qb"
Dim NumberValue As Integer
Print CLng(NumberValue) > 32767 ' EXPECT:043=F
Print CLng(NumberValue) < -32768 ' EXPECT:043=F
Print CLng(NumberValue) <> 32768 ' EXPECT:043=T
Print CLng(NumberValue) > 0 ' UNKNOWN: both results are possible
Print NumberValue > 32767 ' EXPECT:020=F
Print NumberValue <= 32767 ' EXPECT:020=T
Print NumberValue >= 32767 ' EXPECT:020=E
Print NumberValue < -32768 ' EXPECT:020=F
Print NumberValue >= -32768 ' EXPECT:020=T
Print NumberValue <= -32768 ' EXPECT:020=E
' end of test_integral_comparisons_qb.bas
