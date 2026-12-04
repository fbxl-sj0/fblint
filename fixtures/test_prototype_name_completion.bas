' Project: fb-linter naming regression tests
' File: test_prototype_name_completion.bas
' Purpose: Check completed names on expanded prototype-only formal slots.
' Responsibilities: Duplicate underscore names, short names and safe APIs.
' This file intentionally does NOT define or call these unimplemented APIs.
#Lang "fb"

#Macro DECLARE_PAIR(ProcName, FirstName, SecondName)
    Declare Sub ProcName(ByVal FirstName As Integer, ByVal SecondName As Integer)
#EndMacro

DECLARE_PAIR(ExpandedPrototype, amount, _amount)
DECLARE_PAIR(ExpandedReverse, _value, value)
DECLARE_PAIR(ExpandedSafe, amount, _other)
DECLARE_PAIR(ExpandedShort, q, zz)
DECLARE_PAIR(ExpandedUnnamed, , )

Type ExpandedInterface Extends Object
    DECLARE_PAIR(ExpandedMethod, amount, _amount)
    Declare Abstract Sub AbstractMember(ByVal q As Integer, ByVal zz As Integer)
    Declare Constructor(ByVal amount As Integer, ByVal _amount As Integer)
End Type

Extern "c"
    DECLARE_PAIR(ForeignInterface, q, _q)
End Extern

Print "prototype name fixture compiled"
' end of test_prototype_name_completion.bas
