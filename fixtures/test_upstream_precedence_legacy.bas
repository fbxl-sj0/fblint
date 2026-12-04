' Project: fb-linter upstream audit
' File: test_upstream_precedence_legacy.bas
' Purpose: Verify native mixed operators in legacy dialects.
' Responsibilities: QB keyword aliases, grouping and original constant folding.
' This file intentionally does NOT require FB namespaces or UDT overloads.
#lang "qb"
Dim Value As Integer, Other As Integer, Count As Integer, Result As Integer
Result = Value + Other __Shl Count ' EXPECT: +
Result = Value __Shl Count + Other ' EXPECT: +
Result = Value * Other __Shl Count ' EXPECT: __Shl
Result = Value __Shl Count And Other ' EXPECT: And
Result = 1 + 2 __Shl 1 ' EXPECT: +
Result = Value ^ Other And Count ' EXPECT: And
Result = (Value + Other) __Shl Count
Result = Value + (Other __Shl Count)
Result = Value And Other Or Result
' end of test_upstream_precedence_legacy.bas
