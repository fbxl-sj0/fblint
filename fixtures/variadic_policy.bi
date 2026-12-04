' Project: fb-linter variadic policy fixtures
' File: variadic_policy.bi
' Purpose: Keep included definitions and suppression sites independent.
' Responsibilities: Header bodies and prototype-only counterexamples.
' This file intentionally does NOT call untyped arguments.
#Pragma Once

Function HeaderVariadic CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
' fblint: disable-next-line FBL-API-023 -- reviewed legacy entry point
Function HeaderSuppressed CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC-SUPPRESSED:Function
    Return fixedValue
End Function
Declare Function HeaderPrototype CDecl(ByVal fixedValue As Long, ...) As Long

' end of variadic_policy.bi
