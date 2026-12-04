' Project: fb-linter regression fixtures
' File: override_marker.bi
' Purpose: Exercise written and implicit override declarations independently.
' Responsibilities: Macro expansion, overloads, special members and source sites.
' This file intentionally does NOT contain method implementations.

#Define ExplicitMarker OVERRIDE
#Define EmptyMarker
#Define MissingHeader Declare Virtual Function ExpandedMissing() As Integer
#Define CheckedHeader Declare Virtual Function ExpandedChecked() As Integer ExplicitMarker

Namespace MarkerSpace
Type MarkerBase Extends Object
    Declare Virtual Function Missing() As Integer
    Declare Virtual Function Checked() As Integer
    Declare Virtual Function EmptyCheck() As Integer
    Declare Virtual Function Continued() As Integer
    Declare Virtual Function ExpandedMissing() As Integer
    Declare Virtual Function ExpandedChecked() As Integer
    Declare Virtual Function Overloaded(ByVal Amount As Integer) As Integer
    Declare Virtual Function Overloaded(ByVal Text As String) As Integer
    Declare Virtual Function Suppressed() As Integer
    Declare Virtual Property Value() As Integer
    Declare Virtual Property Value(ByVal NewValue As Integer)
    Declare Virtual Operator Cast() As Integer
    Declare Virtual Destructor()
End Type

Type MarkerChild Extends MarkerBase ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.EXPANDEDMISSING
    /' café 😀 '/ Declare Virtual Function Missing() As Integer ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.MISSING
    Declare Virtual Function Checked() As Integer ExplicitMarker
    Declare Virtual Function EmptyCheck() As Integer EmptyMarker ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.EMPTYCHECK
    Declare Virtual Function Continued() _
        As Integer ExplicitMarker
    MissingHeader
    CheckedHeader
    Declare Virtual Function Overloaded(ByVal Amount As Integer) As Integer ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.OVERLOADED
    Declare Virtual Function Overloaded(ByVal Text As String) As Integer ExplicitMarker
    ' fblint:disable-next-line FBL-METH-006 -- intentional missing-marker fixture
    Declare Virtual Function Suppressed() As Integer ' SUPPRESSED-OVERRIDE: MARKERSPACE.MARKERCHILD.SUPPRESSED
    Declare Virtual Property Value() As Integer ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.VALUE
    Declare Virtual Property Value(ByVal NewValue As Integer) ExplicitMarker
    Declare Virtual Operator Cast() As Integer ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.OPERATOR CAST
    Declare Virtual Destructor() ' EXPECT-OVERRIDE: MARKERSPACE.MARKERCHILD.DESTRUCTOR
    Declare Function NewMethod() As Integer
    Declare Static Function StaticMethod() As Integer
End Type

' A reused virtual slot does not imply a written VIRTUAL or OVERRIDE.
Type NonvirtualChild Extends MarkerBase
    Declare Function Missing() As Integer ' EXPECT-OVERRIDE: MARKERSPACE.NONVIRTUALCHILD.MISSING
    Declare Destructor() ExplicitMarker
End Type

Type AbstractBase Extends Object
    Declare Abstract Function ReadValue() As Integer
End Type
Type AbstractChild Extends AbstractBase
    Declare Abstract Function ReadValue() As Integer ' EXPECT-OVERRIDE: MARKERSPACE.ABSTRACTCHILD.READVALUE
End Type
Type AbstractChecked Extends AbstractBase
    Declare Abstract Function ReadValue() As Integer ExplicitMarker
End Type

Type PrivateBase Extends Object
Protected:
    Declare Virtual Sub Hidden()
End Type
Type PrivateChild Extends PrivateBase
Private:
    Declare Virtual Sub Hidden() ' EXPECT-OVERRIDE: MARKERSPACE.PRIVATECHILD.HIDDEN
End Type

#If 0
Type InactiveChild Extends MarkerBase
    Declare Function Missing() As Integer
End Type
#EndIf
End Namespace

' Wholly generated declarations have no editable name or owning-type token.
#Macro GeneratedChild()
Type ExpandedType Extends MarkerSpace.MarkerBase
    Declare Function Missing() As Integer
End Type
#EndMacro
GeneratedChild()

#Undef ExplicitMarker
#Undef EmptyMarker
#Undef MissingHeader
#Undef CheckedHeader
#Undef GeneratedChild
' end of override_marker.bi
