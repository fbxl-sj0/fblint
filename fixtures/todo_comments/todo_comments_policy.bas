' Project: fb-linter comment-policy tests
' File: todo_comments_policy.bas
' Purpose: Verify line and next-line suppression use.
' Responsibilities: Keep independent findings and suppression accounting.
' This file intentionally does NOT declare block comments as directives.

' FB-LINTER: DISABLE-NEXT-LINE FBL-DOC-TODO-001
' TODO: tracked by another policy. EXPECT-AUTHOR-SUPPRESSED
' TODO: tracked by another policy. EXPECT-AUTHOR-SUPPRESSED FBLINT: DISABLE-LINE FBL-DOC-TODO-001
' NOLINT(FBL-DOC-TODO-001) # TODO: tracked by another policy. EXPECT-AUTHOR-SUPPRESSED
' TODO: this site remains selected. EXPECT-AUTHOR
' end of todo_comments_policy.bas
