' Project: fb-linter direct instance-field regressions
' File: instance_fields.bi
' Purpose: Check included, nested, inherited, expanded and overlaid field APIs.
' Responsibilities: Independent counts and deliberate negative cases.
' This file intentionally does NOT count bytes or parser-generated storage.
#Pragma Once
Namespace FieldBudgetTests

Type IncludedLarge ' EXPECT-FIELDS: 8
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
    Static As Integer staticValue
    Const fieldLimit = 7
    Declare Sub reset()
End Type
Dim As Integer IncludedLarge.staticValue
Sub IncludedLarge.reset()
    firstValue = 0
End Sub

Type IncludedBoundary ' EXPECT-FIELDS: 7
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue
End Type

Type BaseFields Extends Object ' EXPECT-FIELDS: 8
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
End Type
Type ChildFields Extends BaseFields ' EXPECT-FIELDS: 1
    ownValue As Integer
End Type
Type InheritedOnly Extends BaseFields ' EXPECT-FIELDS: 0
End Type

Type OuterFields ' EXPECT-FIELDS: 2
    ownValue As Integer
    Type NestedFields ' EXPECT-FIELDS: 8
        As Integer firstValue, secondValue, thirdValue, fourthValue
        As Integer fifthValue, sixthValue, seventhValue, eighthValue
    End Type
    storedNested As NestedFields
End Type

Union OverlaidFields ' EXPECT-FIELDS: 8
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
End Union

Type AnonymousFields ' EXPECT-FIELDS: 8
    beforeValue As Integer
    Union
        As Integer firstChoice, secondChoice, thirdChoice
        Type
            As Integer firstNested, secondNested, thirdNested
        End Type
    End Union
    afterValue As Integer
End Type

' FB-LINTER: DISABLE-NEXT-LINE FBL-DESIGN-004 -- explicit data-transfer layout
Type IncludedMuted ' SUPPRESSED-FIELDS: 8
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
End Type

#Macro DeclareFieldApi(typeName)
    Type typeName
        As Integer firstValue, secondValue, thirdValue, fourthValue
        As Integer fifthValue, sixthValue, seventhValue, eighthValue
    End Type
#EndMacro
DeclareFieldApi(ExpandedFields) ' EXPANDED-FIELDS: 8

#If 0
Type InactiveFields
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
End Type
#EndIf
End Namespace
' end of instance_fields.bi
