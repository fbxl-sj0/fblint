' Project: fb-linter issue-link tests
' File: todo_links_controls.bas
' Purpose: Keep tracked tasks, literals and ordinary prose quiet.
' Responsibilities: Native comments and accepted inline/continuation forms.
' This file intentionally does NOT claim that a URL or issue exists.

Dim As String issueLiteral = "TODO: a source literal does not need a link."
Dim As String escapedLiteral = !"\" TODO: another source literal."
' Prose mentioning TODO is not a task marker.
' TODO2 is not a task marker either.
' HACK: this family does not lint HACK.
' TODO(author): https://tracker.invalid/issues/1
' TODO(author): http://tracker.invalid/issues/2
' TODO(author): #003 with descriptive text.
' TODO(author): following URL after explanatory comments.
' Explanation is allowed between the task and its link.

' https://tracker.invalid/issues/3
' TODO(author): following numeric issue code.
' 003
' TODO(author): following uppercase code with a hyphen.
' ABC-003
' TODO(author): following uppercase code without a hyphen.
' ABC003
Rem: TODO(author): following REM comments can carry the link.
Rem https://tracker.invalid/issues/4
/' TODO(author): a block can carry its own #004. '/
/' TODO(author): separate adjacent blocks can carry a URL. '/ /' https://tracker.invalid/issues/5 '/
/'
    TODO(author): a later physical block fragment carries the link.
    https://tracker.invalid/issues/6
    /'
        TODO(author): nested physical fragments still have real boundaries.
        006
    '/
'/
' TODO(http://tracker.invalid/7): attribution and link checks remain independent.
' TODO(author): xhttps://tracker.invalid/8 matches the upstream unanchored prefix.
' TODO(author): http:// is syntax, not a reachability check.
' TODO(author): ordinary TODO2 prose below is not another directive.
' TODO2 ordinary prose.
' 008
' end of todo_links_controls.bas
