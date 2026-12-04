'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_vague_maintenance_markers.bas
'
' Purpose:
'
'     Verify all supported maintenance markers require actionable text.
'
' Responsibilities:
'
'     - report marker-only HACK and XXX comments
'     - avoid treating a second marker as the first marker's description
'
' This file intentionally does NOT contain:
'
'     - actionable marker descriptions
'
#lang "fb"

' HACK:
' XXX:

' end of test_vague_maintenance_markers.bas
