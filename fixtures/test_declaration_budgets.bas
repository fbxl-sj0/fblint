' Project: fb-linter regression fixtures
' File: test_declaration_budgets.bas
' Purpose: Keep fixed, filtered and positional argument policies independent.
' Responsibilities: Boundaries, prototypes, body renames and constrained APIs.
' This file intentionally does NOT call unresolved prototype-only routines.
#lang "fb"

Declare Sub PrototypeEight(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer) ' EXPECT-HEADER: FBL-API-004,FBL-API-017,FBL-API-018@PrototypeEight
Declare Sub IgnoredPrototype(ByVal _a As Integer, ByVal ignored_b As Integer, ByVal unused_c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer) ' EXPECT-HEADER: FBL-API-004@IgnoredPrototype
Declare Sub FixedVariadic Cdecl(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ...)
Declare Sub ForeignEight Cdecl Alias "foreign_eight" (ByVal a As Integer, ByVal b As Integer, _
    ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer)

Type ConstructorOwner ' EXPECT-HEADER: FBL-API-004,FBL-API-017,FBL-API-018@ConstructorOwner EXPECT-HEADER: FBL-API-004,FBL-API-017,FBL-API-018@ConstructorOwner
    state As Integer
    Declare Constructor(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer)
    Declare Constructor(ByVal a As Double, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer)
End Type

Sub Five(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer)
End Sub
Sub Six(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer) ' EXPECT-HEADER: FBL-API-017,FBL-API-018@BODY
End Sub
Sub Eight(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer) ' EXPECT-HEADER: FBL-API-004,FBL-API-017,FBL-API-018@BODY
End Sub
Sub IgnoredEight(ByVal _a As Integer, ByVal IGNORED_b As Integer, ByVal UNUSED_c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer) ' EXPECT-HEADER: FBL-API-004@BODY
End Sub
Sub OptionalAndArray(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer = 6, values() As Integer) ' EXPECT-HEADER: FBL-API-017,FBL-API-018@BODY
End Sub
Sub NestedCallback(ByVal callback As Function(ByVal a As Integer, ByVal b As Integer, _
    ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
    ByVal g As Integer, ByVal h As Integer) As Integer)
End Sub

Type MethodOwner
    state As Integer
    Declare Sub Five(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer)
    Declare Sub Six(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer)
End Type
Sub MethodOwner.Five(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer)
End Sub
Sub MethodOwner.Six(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer) ' EXPECT-HEADER: FBL-API-017,FBL-API-018@BODY
End Sub

Type AbstractOwner Extends Object
    Declare Abstract Sub Eight(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
        ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, _
        ByVal g As Integer, ByVal h As Integer) ' EXPECT-HEADER: FBL-API-004,FBL-API-017,FBL-API-018@Eight
End Type
Type OverrideOwner Extends AbstractOwner
    Declare Sub Eight(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
        ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer) Override
End Type
Sub OverrideOwner.Eight(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer)
End Sub

Declare Sub BodyNames(ByVal _a As Integer, ByVal _b As Integer, ByVal _c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer)
Sub BodyNames(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal f As Integer) ' EXPECT-HEADER: FBL-API-017,FBL-API-018@BODY
End Sub
' end of test_declaration_budgets.bas
