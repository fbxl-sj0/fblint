' Project: fb-linter native QB conversion tests
' File: test_unnecessary_cast_qb.bas
' Purpose: Use actual QB widths and extended conversion keywords.
' Responsibilities: Native short/long types, exact literals and necessary casts.
' This file intentionally does NOT assume QB Integer has the host width.
#lang "qb"
Dim NumberValue As Integer
Dim LongValue As Long
Dim RealValue As Double
Print CInt(NumberValue) ' EXPECT-CAST@7
Print CLng(LongValue) ' EXPECT-CAST@7
Print CDbl(RealValue) ' EXPECT-CAST@7
Print CInt(NumberValue + 1) ' EXPECT-CAST@7
Print CInt(1) ' EXPECT-CAST@7
' A sized Short conversion can differ from QB Integer despite equal width.
Print __CInt<16>(NumberValue)
Print CInt(LongValue)
Print CLng(NumberValue)
Print CInt(RealValue)
Print __SizeOf(CInt(NumberValue)) ' EXPECT-CAST@16
' end of test_unnecessary_cast_qb.bas
