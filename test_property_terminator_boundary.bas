''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_property_terminator_boundary.bas
''
'' Purpose:
''
''     Verify that a Return in a property getter does not make code after
''     End Property appear unreachable.
''
'' Responsibilities:
''
''     - define a property getter with an unconditional Return
''     - resume with ordinary module-level declarations
''
'' This file intentionally does NOT contain:
''
''     - code after a terminator in the same property body
''     - allocation or resource ownership
''

#lang "fb"

Type PropertyBoundaryProbe
    Declare Property Value() As Integer
    As Integer Value_
End Type

Property PropertyBoundaryProbe.Value() As Integer
    Return This.Value_
End Property

Dim As PropertyBoundaryProbe Probe

'' end of test_property_terminator_boundary.bas
