' Project: fb-linter empty conditional qualification
' File: test_empty_if_qb_data.bas
' Purpose: Keep unrelated QB raw DATA out of conditional comment analysis.
' Responsibilities: Native DATA parsing and one independent bare IF site.
' This file intentionally does NOT read data or execute its condition.
#lang "qb"
Data He"llo, A/'B
' EMPTY: If
If 1 Then
End If
' end of test_empty_if_qb_data.bas
