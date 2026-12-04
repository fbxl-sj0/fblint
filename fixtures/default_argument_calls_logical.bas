' Project: fb-linter regression fixtures
' File: default_argument_calls_logical.bas
' Purpose: Preserve physical default-call sites under logical line directives.
' Responsibilities: Function, SUB, macro and constructor call origins.
' This file intentionally does NOT execute calls or change optional semantics.
#Lang "fb"
#Line 600 "logical-defaults.bas"
#Define ChosenInvocation Chosen()
Function Chosen(ByVal value As Integer = 7) As Integer
    Return value
End Function
Sub Consume(ByVal value As Integer = 7)
End Sub
Type ObjectValue
    state As Integer
    Declare Constructor(ByVal value As Integer = 3)
End Type
Constructor ObjectValue(ByVal value As Integer)
    state = value
End Constructor
Dim resultValue As Integer = Chosen() ' DEFAULT-CALL:Chosen:1
Consume() ' DEFAULT-CALL:Consume:1
resultValue = ChosenInvocation ' DEFAULT-CALL:ChosenInvocation:1
Dim ownedObject As ObjectValue ' DEFAULT-CALL:Dim:1
' end of default_argument_calls_logical.bas
