' Project: fb-linter explicit visibility qualification
' File: visibility.bas
' Purpose: Cover actual module, namespace and TYPE access choices.
' Responsibilities: Routine headers, named aggregates and explicit access sections.
' This file intentionally does NOT assert that annotations create module privacy.
#Lang "fb"

Sub implicit_sub()
End Sub
Function implicit_function() As Integer
    Return 1
End Function
Private Sub private_sub()
End Sub
Public Sub public_sub()
End Sub

Enum ImplicitEnum
    ImplicitElement
End Enum
Private Enum PrivateEnum
    PrivateElement
End Enum
Public Enum PublicEnum
    PublicElement
End Enum

Type ImplicitType
    field_value As Integer
    Declare Sub implicit_method()
    Declare Property implicit_property() As Integer
    Type NestedImplicit
        nested_value As Integer
    End Type
    Enum NestedEnum
        NestedElement
    End Enum
Public:
    Declare Sub public_method()
    Type NestedExplicit
        nested_value As Integer
    End Type
Private:
    Declare Sub private_method()
End Type
Sub ImplicitType.implicit_method()
End Sub
Property ImplicitType.implicit_property() As Integer
    Return field_value
End Property
Sub ImplicitType.public_method()
End Sub
Sub ImplicitType.private_method()
End Sub

Private Type PrivateType
    field_value As Integer
End Type
Public Type PublicType
    field_value As Integer
End Type
Union ImplicitUnion
    integer_value As Integer
    real_value As Double
End Union

Namespace Sample
    Sub namespace_sub()
    End Sub
    Type NamespaceType
        field_value As Integer
    End Type
End Namespace

Declare Sub external_prototype()
Sub local_type_owner()
    Type LocalType
        field_value As Integer
    End Type
End Sub

#Macro DeclarePublicDefaults()
    Sub macro_sub()
    End Sub
    Type MacroType
        field_value As Integer
    End Type
#EndMacro
DeclarePublicDefaults()

' end of visibility.bas
