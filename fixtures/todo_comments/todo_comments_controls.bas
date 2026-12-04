' Project: fb-linter comment-policy tests
' File: todo_comments_controls.bas
' Purpose: Keep literals, prose and conforming comments quiet.
' Responsibilities: Distinguish explicit task markers from arbitrary text.
' This file intentionally does NOT require a compiler sidecar.

Dim As String plainText = "TODO: no author is needed inside a string."
Dim As String escapedText = !"Quote \" TODO: still a literal."
Dim As String doubledText = "Quote "" TODO: still a literal."
Dim As String rawText = $"TODO(alice):string contents are not comments."
' Ordinary prose mentions TODO without declaring a task.
' TODO2 is an ordinary word, not a task marker.
' HACK: this family does not impose the flake8-todos convention on HACK.
' TODO(author): conforming attribution, colon and whitespace.
' TODO @author: another accepted attribution form.
' TODO(): attribution syntax is present; identity validation is not this policy.
Rem TODO(author): conforming maintenance marker.
Rem" A quote inside REM text does not start a source literal.
Rem+ This punctuation is still inside the native comment.
/' TODO(author): conforming block. '/
/'
    prose about TODO remains prose.
    /'
        TODO(author): conforming nested block text.
    '/
'/
/' '/ /' TODO(author): another conforming fragment. '/
' end of todo_comments_controls.bas
