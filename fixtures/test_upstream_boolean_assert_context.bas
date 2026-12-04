' Project: fb-linter upstream comparison fixtures
' File: test_upstream_boolean_assert_context.bas
' Purpose: Distinguish source comparisons from compiler assertion machinery.
' Responsibilities: Active assertion operands, multiline arguments and macro calls.
' This file intentionally does NOT qualify disabled assertion argument recovery.
#lang "fb"
#cmdline "-eassert"

Dim As Boolean Flag = True
Assert(Flag)
AssertWarn(Flag)
Assert(Flag = True) ' EXPECT: 014
AssertWarn(Flag <> False) ' EXPECT: 014
Assert( _
    Flag = True) ' EXPECT: 014
#macro CheckFlag(Operand)
    Assert((Operand) = True)
#endmacro
CheckFlag(Flag) ' EXPECT: 014; ANCHOR
' end of test_upstream_boolean_assert_context.bas
