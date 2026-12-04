' Project: fb-linter field ownership probe
' File: field_name_probe.bas
' Purpose: Establish accepted complex, inherited and anonymous field owners.
' Responsibilities: Real compiler groups without guessed source parsing.
' This file intentionally does NOT instantiate types or call prototypes.
#Lang "fb"

Private Type FieldGroup
    As Long FieldGroupValue, FieldGroupCount
    FieldGroupNumbers(0 To 2) As Long
    FieldGroupCallback As Function(ByVal Value As Long) As Long
    Static FieldGroupCounter As Long
    Declare Sub FieldGroupMethod()
End Type

Private Type OuterFields
    OuterFieldsValue As Long
    Union
        OuterFieldsSmall As Byte
        OuterFieldsLarge As Long
        Type
            OuterFieldsInner As Long
        End Type
    End Union
End Type

Private Type BaseFields Extends Object
    BaseFieldsValue As Long
End Type
Private Type DerivedFields Extends BaseFields
    DerivedFieldsValue As Long
    DerivedFieldsCount As Long
    DerivedFieldsFlags As Long
End Type

Private Type DynamicFields
    DynamicFieldsValues(Any) As Long
    DynamicFieldsCounts(Any) As Long
    DynamicFieldsFlags(Any) As Long
End Type

' end of field_name_probe.bas
