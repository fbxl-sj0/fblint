' Project: fb-linter regression fixtures
' File: ancestor_policy.bas
' Purpose: Exercise qualified parent exclusions without source-name inference.
' Responsibilities: Namespace, nested, aliased, local and expanded parent edges.
' This file intentionally does NOT decide which ancestors the linter counts.

#Lang "fb"

Namespace Framework
    Type Seed
        Payload As Integer
    End Type
    Type Root Extends Seed
    End Type
    Type Branch Extends Root
    End Type
    Type Leaf Extends Branch
    End Type
End Namespace

Namespace Other
    /' café 😀 '/ Type Root Extends Framework.Root
    End Type
    Type Leaf Extends Root
    End Type
    Type Object Extends Framework.Root
    End Type
    Type ObjectLeaf Extends Object
    End Type
End Namespace

Type Holder
    Payload As Integer
    Type NestedRoot Extends Framework.Root
    End Type
    Type NestedLeaf Extends NestedRoot
    End Type
End Type

Type RootAlias As Framework.Root
Type AliasedLeaf Extends RootAlias
End Type

Sub LocalTypes()
    Type LocalRoot Extends Framework.Root
    End Type
    Type LocalLeaf Extends LocalRoot
    End Type
    Dim As LocalLeaf Value
    Value.Payload = 19
    Print "local="; Value.Payload
End Sub

#Define EXPANDED_ANCESTOR Type ExpandedLeaf Extends Framework.Leaf
EXPANDED_ANCESTOR
End Type

#If 0
Type InactiveLeaf Extends Framework.Leaf
End Type
#EndIf

Dim As AliasedLeaf Value
Value.Payload = 23
Print "alias="; Value.Payload
LocalTypes()

' end of ancestor_policy.bas
