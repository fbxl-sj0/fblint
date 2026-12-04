'
' Project: fb-linter regression fixtures
' -----------------------------------
'
' File: test_maintenance_markers.bas
'
' Purpose:
'
'     Verify maintenance markers are recognized only in active source comments.
'
' Responsibilities:
'
'     - cover TODO, FIXME, XXX, and HACK comment markers
'     - ignore marker spellings in code and strings
'     - ignore block-comment examples, compounds, and ordinary prose
'
' This file intentionally does NOT contain:
'
'     - REM comments or marker-only comments
'
#lang "fb"

' TODO: add support for the old archive format ' EXPECT: FBL006
' FIXME: handle the empty response from the device ' EXPECT: FBL006
' XXX: replace this compatibility branch ' EXPECT: FBL006
' HACK: keep the workaround until the driver is fixed ' EXPECT: FBL006

Sub ExerciseMarkerSpellingsAsCode()
    Dim As Integer FIXME = 0
    FIXME += 1

    Dim As String markerText = _
        "TODO: value, FIXME: value, XXX: value, HACK: value"
End Sub

/' These markers are examples in an inactive block comment.
   TODO: this is documentation
   FIXME: this is documentation
   XXX: this is documentation
   HACK: this is documentation '/

' The words todo, fixme, xxx, and hack can also appear in ordinary prose.
' The compound TODO-format label is prose, not an active marker.

' end of test_maintenance_markers.bas
