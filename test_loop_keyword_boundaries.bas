/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_loop_keyword_boundaries.bas

    Purpose:

        Verify that loop tracking recognizes whole FreeBASIC keywords.

    Responsibilities:

        - distinguish identifiers beginning with Do from Do loops
        - reject string-loop findings outside an actual loop

    This file intentionally does NOT contain:

        - an actual loop
        - repeated string construction
'/

#lang "fb"

Sub ExerciseLoopKeywordBoundary()
    Dim As Integer DoCopy
    Dim As String ResultText

    DoCopy = -1
    ResultText += "ready"
End Sub

' end of test_loop_keyword_boundaries.bas
