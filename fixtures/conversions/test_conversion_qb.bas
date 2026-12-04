' Project: fb-linter numeric conversion regression
' File: test_conversion_qb.bas
' Purpose: Check actual QB Integer width and prefixed modern intrinsics.
' Responsibilities: Narrow casts and unchanged compiler types in QB mode.
' This file intentionally does NOT assume Integer has the host pointer width.
#lang "qb"
Sub DialectCasts(ByVal Small As Integer, ByVal Wide As Long)
    Print __CByte(Wide)
    Print CInt(Small)
    Print CInt<8>(Small)
    Print CLng(Wide)
End Sub
' end of test_conversion_qb.bas
