' Project: fb-linter regression fixtures
' File: test_ancestor_depth.bas
' Purpose: Exercise actual compiler-resolved ancestry and runtime dispatch.
' Responsibilities: Exact positive locations and identity-based safe controls.
' This file intentionally does NOT use fixture names to determine ancestry.

#lang "fb"
#Include Once "test_ancestor_depth.bi"

Type AliasLeaf Extends AncestorFixture.Alias7 ' DEPTH: 8@AliasLeaf
End Type
Type ContinuedLeaf _
    Extends AliasLeaf ' DEPTH: 9@ContinuedLeaf
End Type
Type NarrowLeaf Extends ZString, AncestorFixture.Level7 ' DEPTH: 8@NarrowLeaf
End Type
Type WideLeaf Extends WString, AncestorFixture.Level7 ' DEPTH: 8@WideLeaf
End Type

' Intrinsic Object is compiler-origin, while this Object is source-origin.
Namespace UserTypes
    Type Object Extends AncestorFixture.Level7 ' DEPTH: 8@Object
    End Type
    Type Child Extends Object ' DEPTH: 9@Child
    End Type
End Namespace

Type VirtualRoot Extends Object
    Value As Integer
    Declare Virtual Function ReadValue() As Integer
End Type
Function VirtualRoot.ReadValue() As Integer
    Return This.Value
End Function
Type Virtual1 Extends VirtualRoot ' DEPTH: 1@Virtual1
End Type
Type Virtual2 Extends Virtual1 ' DEPTH: 2@Virtual2
End Type
Type Virtual3 Extends Virtual2 ' DEPTH: 3@Virtual3
End Type
Type Virtual4 Extends Virtual3 ' DEPTH: 4@Virtual4
End Type
Type Virtual5 Extends Virtual4 ' DEPTH: 5@Virtual5
End Type
Type Virtual6 Extends Virtual5 ' DEPTH: 6@Virtual6
End Type
Type Virtual7 Extends Virtual6 ' DEPTH: 7@Virtual7
End Type
Type Virtual8 Extends Virtual7 ' DEPTH: 8@Virtual8
    Declare Function ReadValue() As Integer Override
End Type
Function Virtual8.ReadValue() As Integer
    Return This.Value + 2
End Function

Type Container
    Value As Integer
    Type NestedLeaf Extends AncestorFixture.Level7 ' DEPTH: 8@NestedLeaf
    End Type
End Type

#Ifdef __FB_LINUX__
Type LinuxLeaf Extends AncestorFixture.Level7 ' LINUX-DEPTH: 8@LinuxLeaf
End Type
#EndIf
#If 0
Type InactiveLeaf Extends AncestorFixture.Level7
End Type
#EndIf

#Define GENERATED_TYPE Type MacroLeaf Extends AncestorFixture.Level7
GENERATED_TYPE
End Type

' The name contains no ancestry information; the compiler binds this alias.
Type ArbitraryAlias As Virtual8
Dim As ContinuedLeaf PlainValue
Dim As ArbitraryAlias VirtualValue
Dim As VirtualRoot Ptr BaseView = @VirtualValue
PlainValue.Value = 41
VirtualValue.Value = 41
Print "plain="; PlainValue.Value
Print "virtual="; BaseView->ReadValue()

' end of test_ancestor_depth.bas
