' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_method_without_instance_use.bas
'
' Purpose:
'
'     Exercise the semantic check for instance methods that do not use their
'     implicit object instance.
'
' Responsibilities:
'
'     - mark instance methods with no instance-bound references
'     - keep fields, This, instance calls, and Static methods out of findings
'
' This file intentionally does NOT contain:
'
'     - automatic conversion to Static methods
'     - project-wide API compatibility analysis
'
#lang "fb"

Const SharedValue As Integer = 4

Type MethodUseSample
    Value As Integer
    Declare Sub ParameterOnly(ByVal Item As Integer)
    Declare Function GlobalOnly() As Integer
    Declare Sub UsesField()
    Declare Sub UsesThis()
    Declare Sub CallsInstanceMethod()
    Declare Sub InstanceHelper()
    Declare Static Sub AlreadyStatic()
End Type

Sub MethodUseSample.ParameterOnly(ByVal Item As Integer) ' EXPECT: FBL-METH-002
    Dim As Integer LocalValue = Item + 1
    Print LocalValue
End Sub

Function MethodUseSample.GlobalOnly() As Integer ' EXPECT: FBL-METH-002
    Return SharedValue
End Function

Sub MethodUseSample.UsesField()
    Value += 1
End Sub

Sub MethodUseSample.UsesThis()
    This.Value += 1
End Sub

Sub MethodUseSample.CallsInstanceMethod()
    InstanceHelper()
End Sub

Sub MethodUseSample.InstanceHelper() ' EXPECT: FBL-METH-002
    Print "helper"
End Sub

Static Sub MethodUseSample.AlreadyStatic()
    Print "static"
End Sub

' end of test_method_without_instance_use.bas
