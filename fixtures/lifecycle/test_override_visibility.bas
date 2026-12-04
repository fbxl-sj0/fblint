' Project: fb-linter regression fixtures
' File: test_override_visibility.bas
' Purpose: Cover configurable access policy on actual virtual overrides.
' Responsibilities: Directions, special members, qualified names and macros.
' This file intentionally does NOT invoke inaccessible or abstract methods.

#Lang "fb"
Namespace AccessPolicy
Type PolicyBase Extends Object
Public:
    Declare Virtual Function Narrowed() As Long
    Declare Virtual Function Unchanged() As Long
    Declare Virtual Property Setting() As Long
    Declare Virtual Destructor()
    Declare Virtual Operator Cast() As Long
Protected:
    Declare Virtual Function Widened() As Long
    Declare Virtual Property Setting(ByVal NewValue As Long)
Private:
    Declare Virtual Function Revealed() As Long
End Type
Type PolicyChild Extends PolicyBase ' SPECIAL: FBL-API-016
Protected:
    Declare Function Narrowed() As Long ' NARROW: FBL-API-016
    Declare Virtual Destructor() Override
Private:
    Declare Virtual Operator Cast() As Long Override
    Declare Virtual Property Setting() As Long Override ' NARROW: FBL-API-016
Public:
    Declare Function Widened() As Long ' WIDEN: FBL-API-016
    Declare Function Revealed() As Long ' WIDEN: FBL-API-016
    Declare Function Unchanged() As Long
    Declare Virtual Property Setting(ByVal NewValue As Long) Override ' WIDEN: FBL-API-016
End Type

#Macro DeclareAndImplementHidden()
    Type MacroPolicyChild Extends PolicyBase
    Private:
        Declare Function Narrowed() As Long
    End Type
    Function MacroPolicyChild.Narrowed() As Long
        Return 50
    End Function
#EndMacro
DeclareAndImplementHidden() ' ROOT: FBL-API-016@Narrowed

Type ContinuedPolicyChild Extends PolicyBase
Private:
    Declare _
        Function Narrowed() As Long ' NARROW: FBL-API-016
End Type
Function ContinuedPolicyChild.Narrowed() As Long
    Return 60
End Function
Function PolicyBase.Narrowed() As Long
    Return 10
End Function
Function PolicyBase.Unchanged() As Long
    Return 11
End Function
Function PolicyBase.Widened() As Long
    Return 12
End Function
Function PolicyBase.Revealed() As Long
    Return 13
End Function
Destructor PolicyBase()
End Destructor
Operator PolicyBase.Cast() As Long
    Return 14
End Operator
Property PolicyBase.Setting() As Long
    Return 15
End Property
Property PolicyBase.Setting(ByVal NewValue As Long)
End Property
Function PolicyChild.Narrowed() As Long
    Return 20
End Function
Function PolicyChild.Unchanged() As Long
    Return 21
End Function
Function PolicyChild.Widened() As Long
    Return 22
End Function
Function PolicyChild.Revealed() As Long
    Return 23
End Function
Destructor PolicyChild()
End Destructor
Operator PolicyChild.Cast() As Long
    Return 24
End Operator
Property PolicyChild.Setting() As Long
    Return 25
End Property
Property PolicyChild.Setting(ByVal NewValue As Long)
End Property
End Namespace
' end of test_override_visibility.bas
