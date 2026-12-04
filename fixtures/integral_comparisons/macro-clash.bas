' Project: fb-linter integer comparison tests
' File: macro-clash.bas
' Purpose: Verify that distinct macro comparisons can share one report anchor.
' Responsibilities: Opposite proven results in one genuine expansion.
' This file intentionally does NOT manufacture contradictory compiler snapshots.
#lang "fb"
Dim As UByte DataValue
#define MixedBounds(value) ((CLng(value) > 300) Or (CLng(value) < 300))
Print MixedBounds(DataValue) ' EXPECT:043=M; ANCHOR:MixedBounds
' end of macro-clash.bas
