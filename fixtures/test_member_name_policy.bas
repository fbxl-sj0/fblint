' Project: fb-linter optional member naming policy
' File: test_member_name_policy.bas
' Purpose: Exercise accepted TYPE/UNION member spellings and real ownership.
' Responsibilities: Instance/static storage, nested groups and generated inputs.
' This file intentionally does NOT call foreign functions or depend on linking.
#Lang "fb"

Dim moduleCase As Long
Type MemberNames
    instanceCase As Long
    As Long secondCase, snake_case, UPPER_CASE, ProperCase
    _privateCase As Long
    __quietCase As Long
    arrayCase(0 To 2) As Long
    bitsCase : 3 As UInteger
    dynamicCase(Any) As Long
    callbackCase As Function(ByVal ArgumentCase As Long) As Long
    Static staticCase As Long
    Const constantCase = 1
    Declare Sub methodCase(ByVal ParameterCase As Long)
    Union
        unionCase As Long
        lower_case As Byte
        Type
            promotedCase As Long
        End Type
    End Union
    Type NestedNames
        nestedCase As Long
    End Type
End Type

Type BaseNames Extends Object
    baseCase As Long
End Type
Type DerivedNames Extends BaseNames
    derivedCase As Long
End Type

Extern "C"
    Type ForeignNames Alias "foreign_names"
        apiCase As Long
        Static sharedApiCase As Long
    End Type
End Extern

#Macro MemberField(field_name)
    field_name As Long
#EndMacro
#Macro GeneratedMembers()
    Type GeneratedNames
        literalCase As Long
        quiet_case As Long
        Static generatedStaticCase As Long
    End Type
#EndMacro
#Define PastedField(prefix) prefix##Case As Long
Type ExpandedNames
    MemberField(argumentCase)
    PastedField(pasted)
End Type
GeneratedMembers()

Sub worker()
    Dim localCase As Long
End Sub

' end of test_member_name_policy.bas
