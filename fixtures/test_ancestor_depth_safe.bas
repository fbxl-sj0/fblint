' Project: fb-linter regression fixtures
' File: test_ancestor_depth_safe.bas
' Purpose: Reject guesses from identical names, comments and string literals.
' Responsibilities: Independent namespaces, aliases and intrinsic-root control.
' This file intentionally does NOT contain a deep inheritance chain.

#lang "fb"
Namespace FirstTypes
    Type Level9
        Value As Integer
    End Type
    Type Child Extends Level9
    End Type
End Namespace
Namespace SecondTypes
    Type Level9
        Value As Integer
    End Type
    Type Child Extends Level9
    End Type
End Namespace
Type Rooted Extends Object
End Type
Type AliasName As FirstTypes.Child
Dim As AliasName Value
Value.Value = 7
Print "safe="; Value.Value
Print "Type Fake Extends FirstTypes.Child"
' Type Fake Extends SecondTypes.Child

' end of test_ancestor_depth_safe.bas
