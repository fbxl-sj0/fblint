' Project: fb-linter original-name regression tests
' File: variadic-prototypes.bas
' Purpose: Keep named formals separate from nameless variadic markers.
' Responsibilities: Physical and generated variadic signatures.
' This file intentionally does NOT define or call the declared procedures.
#lang "fb"

' I is allowed by the default short-name list, but still visually ambiguous.
Declare Sub VariadicPrototype Cdecl(ByVal I As Long, ...) ' EXPECT: FBL-NAME-001@I

#macro DECLARE_VARIADIC
    Declare Sub ExpandedVariadic Cdecl(ByVal O As Long, ...)
#endmacro
DECLARE_VARIADIC ' EXPECT: FBL-NAME-001@DECLARE_VARIADIC; EXPECT: FBL-NAME-006@DECLARE_VARIADIC

' end of variadic-prototypes.bas
