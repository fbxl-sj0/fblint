' Project: fb-linter comment-policy tests
' File: todo_comments_probe.bas
' Purpose: Supply independent author, colon, case and spacing sites.
' Responsibilities: Apostrophe, REM, blocks and actual marker fragments.
' This file intentionally does NOT exercise program data-flow diagnostics.

' TODO: assign an author. EXPECT-AUTHOR
' TODO(alice) add the colon. EXPECT-COLON
' todo(alice): capitalize the tag. EXPECT-CAPITAL
' TODO(alice):add whitespace. EXPECT-SPACE
Rem TODO: assign an author. EXPECT-AUTHOR
Rem: TODO: a colon still starts a real REM comment. EXPECT-AUTHOR
Dim As Integer counterValue = 0 /' TODO(alice) add the colon. EXPECT-COLON '/
/'
    TODO(alice):add whitespace. EXPECT-SPACE
    ' TODO:missing attribution and spacing. EXPECT-AUTHOR EXPECT-SPACE
    /'
        TODO @developer:add whitespace. EXPECT-SPACE
    '/
'/
' Prefix prose # todo @developer: use uppercase. EXPECT-CAPITAL
' FIXME: attribution applies to accepted task tags. EXPECT-AUTHOR EXPECT-TAG
' XXX(author) add the colon. EXPECT-COLON EXPECT-TAG
' TODO @developer : the colon is not immediate. EXPECT-COLON
' TODO @developer EXPECT-COLON
' TODO(unfinished author EXPECT-COLON EXPECT-DESCRIPTION
' TODO(author):
' EXPECT-DESCRIPTION-PREVIOUS
' end of todo_comments_probe.bas
