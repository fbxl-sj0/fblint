' Project: fb-linter bidirectional macro fixtures
' File: test_bidi_macros.bas
' Purpose: Preserve physical macro invocation evidence without parsing expansion.
' Responsibilities: Compiler-valued macro literals and ordinary string constants.
' This file intentionally does NOT emulate the compiler preprocessor.
#Lang "fb"
#Define OpenDirection !"\u202e"
#Define ClosedDirection !"\u202e\u202c"
Print OpenDirection
Print ClosedDirection
Print OpenDirection + "tail"
Const OrdinaryAlias = !"\u202e"
Print OrdinaryAlias
' end of test_bidi_macros.bas
