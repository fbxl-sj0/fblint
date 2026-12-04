' Project: fb-linter next-rule native evidence
' File: string_cast_native_probe_098.bas
' Purpose: Observe exact string-cast ownership before designing formatting advice.
' Responsibilities: A string cast, numeric cast and ordinary output procedure.
' This file intentionally does NOT implement or qualify a new diagnostic.
Type TextValue
    value As Integer
    Declare Operator Cast() As String
    Declare Operator Cast() As Double
End Type
Operator TextValue.Cast() As String
    Print "string conversion"
    Return Str(value)
End Operator
Operator TextValue.Cast() As Double
    Print "numeric conversion"
    Return CDbl(value)
End Operator
Sub formatText()
    Print "ordinary procedure"
End Sub
' end of string_cast_native_probe_098.bas
