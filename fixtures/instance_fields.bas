' Project: fb-linter direct instance-field regressions
' File: instance_fields.bas
' Purpose: Verify source field identity rather than offset or spelling guesses.
' Responsibilities: Storage kinds, visibility, runtime and included declarations.
' This file intentionally does NOT provide the production field-counting logic.
#Lang "fb"
#Include Once "instance_fields.bi"

Type RootFields ' EXPECT-FIELDS: 8
    items(0 To 3) As Integer
    firstBits : 3 As UInteger
    secondBits : 3 As UInteger
    callback As Sub(ByVal value As Integer)
    payload As String
Protected:
    protectedValue As Integer
Private:
    firstPrivate As Integer
    secondPrivate As Integer
End Type

Type RootMuted ' SUPPRESSED-FIELDS: 8; FB-LINTER: DISABLE-LINE FBL-DESIGN-004 -- deliberate fixture
    As Integer firstValue, secondValue, thirdValue, fourthValue
    As Integer fifthValue, sixthValue, seventhValue, eighthValue
End Type

Dim As RootFields recordValue
recordValue.items(3) = 42
recordValue.firstBits = 5
recordValue.secondBits = 3
recordValue.payload = "compiler-owned"
Print recordValue.items(3); ","; recordValue.firstBits; ","; recordValue.secondBits

' end of instance_fields.bas
