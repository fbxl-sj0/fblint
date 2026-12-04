' Project: fb-linter regression fixtures
' File: override_marker.bas
' Purpose: Prove marker advice does not alter real FreeBASIC dispatch.
' Responsibilities: Bodies, special-member slots and native base-view calls.
' This file intentionally does NOT provide declaration-policy expectations.

#Include Once "override_marker.bi"

Function MarkerSpace.MarkerBase.Missing() As Integer
    Return 10
End Function
Function MarkerSpace.MarkerBase.Checked() As Integer
    Return 11
End Function
Function MarkerSpace.MarkerBase.EmptyCheck() As Integer
    Return 12
End Function
Function MarkerSpace.MarkerBase.Continued() As Integer
    Return 13
End Function
Function MarkerSpace.MarkerBase.ExpandedMissing() As Integer
    Return 14
End Function
Function MarkerSpace.MarkerBase.ExpandedChecked() As Integer
    Return 15
End Function
Function MarkerSpace.MarkerBase.Overloaded(ByVal Amount As Integer) As Integer
    Return Amount + 10
End Function
Function MarkerSpace.MarkerBase.Overloaded(ByVal Text As String) As Integer
    Return Len(Text) + 10
End Function
Function MarkerSpace.MarkerBase.Suppressed() As Integer
    Return 16
End Function
Property MarkerSpace.MarkerBase.Value() As Integer
    Return 17
End Property
Property MarkerSpace.MarkerBase.Value(ByVal NewValue As Integer)
End Property
Operator MarkerSpace.MarkerBase.Cast() As Integer
    Return 18
End Operator
Destructor MarkerSpace.MarkerBase()
End Destructor

Function MarkerSpace.MarkerChild.Missing() As Integer
    Return 20
End Function
Function MarkerSpace.MarkerChild.Checked() As Integer
    Return 21
End Function
Function MarkerSpace.MarkerChild.EmptyCheck() As Integer
    Return 22
End Function
Function MarkerSpace.MarkerChild.Continued() As Integer
    Return 23
End Function
Function MarkerSpace.MarkerChild.ExpandedMissing() As Integer
    Return 24
End Function
Function MarkerSpace.MarkerChild.ExpandedChecked() As Integer
    Return 25
End Function
Function MarkerSpace.MarkerChild.Overloaded(ByVal Amount As Integer) As Integer
    Return Amount + 20
End Function
Function MarkerSpace.MarkerChild.Overloaded(ByVal Text As String) As Integer
    Return Len(Text) + 20
End Function
Function MarkerSpace.MarkerChild.Suppressed() As Integer
    Return 26
End Function
Property MarkerSpace.MarkerChild.Value() As Integer
    Return 27
End Property
Property MarkerSpace.MarkerChild.Value(ByVal NewValue As Integer)
End Property
Operator MarkerSpace.MarkerChild.Cast() As Integer
    Return 28
End Operator
Destructor MarkerSpace.MarkerChild()
End Destructor
Function MarkerSpace.MarkerChild.NewMethod() As Integer
    Return 29
End Function
Function MarkerSpace.MarkerChild.StaticMethod() As Integer
    Return 30
End Function

Function MarkerSpace.NonvirtualChild.Missing() As Integer
    Return 40
End Function
Destructor MarkerSpace.NonvirtualChild()
End Destructor
Sub MarkerSpace.PrivateBase.Hidden()
End Sub
Sub MarkerSpace.PrivateChild.Hidden()
End Sub
Function ExpandedType.Missing() As Integer
    Return 50
End Function

Dim As MarkerSpace.MarkerChild ChildItem
Dim As MarkerSpace.NonvirtualChild NonvirtualItem
Dim As MarkerSpace.MarkerBase Ptr BaseView = @ChildItem
Print "virtual="; BaseView->Missing()
Print "checked="; BaseView->Checked()
Print "property="; BaseView->Value
BaseView = @NonvirtualItem
Print "base-view="; BaseView->Missing()
Print "direct="; NonvirtualItem.Missing()
' end of override_marker.bas
