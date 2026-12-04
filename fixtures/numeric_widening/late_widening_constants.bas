' Project: fb-linter widening constant controls
' File: late_widening_constants.bas
' Purpose: Retain original arithmetic through constant initialization and folding.
' Responsibilities: Explicit and implicit late conversions and safe constants.
' This file intentionally does NOT execute overflowing expressions.
Const explicit_value As LongInt = CLngInt(&h7fffffff + 1)
Const implicit_value As LongInt = &h7fffffff + 1
Const safe_value As LongInt = CLngInt(2 * 3)
Const safe_zero As LongInt = CLngInt(123 Shl 32)
' end of late_widening_constants.bas
