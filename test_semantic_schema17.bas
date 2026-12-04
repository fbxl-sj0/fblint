' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_semantic_schema17.bas
'
' Purpose:
'
'     Verify the linter reads the current append-only FBC semantic schema.
'
' Responsibilities:
'
'     - cover a schema-17 implicit delete-destructor record
'     - require compiler-backed numeric expression facts from that model
'
' This file intentionally does NOT contain:
'
'     - compiler source or model-writer implementation
'     - version-specific semantics outside FreeBASIC 1.20.4

#lang "fb"

Type SemanticSchema17Probe
    Value As Long
    Declare Destructor()
End Type

Destructor SemanticSchema17Probe()
    This.Value = 0
End Destructor

Sub CheckSchema17Facts()
    Dim As Long numericValue = 1
    numericValue = CLng(numericValue)

    Dim As SemanticSchema17Probe Ptr item = _
        New SemanticSchema17Probe
    Delete item
End Sub

CheckSchema17Facts()

' end of test_semantic_schema17.bas
