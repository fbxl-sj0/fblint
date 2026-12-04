' Project: fb-linter issue-link tests
' File: todo_links_policy.bas
' Purpose: Keep deferred reporting tied to the original suppression site.
' Responsibilities: Line, next-line and fragment suppression consumption.
' This file intentionally does NOT suppress a different later task.

' FB-LINTER: DISABLE-NEXT-LINE FBL-DOC-TODO-007
' TODO(author): no link on this task. EXPECT-LINK-SUPPRESSED
' Ordinary explanatory continuation, not a task or link.
' TODO(author): no link. EXPECT-LINK-SUPPRESSED FBLINT: DISABLE-LINE FBL-DOC-TODO-007
' NOLINT(FBL-DOC-TODO-007) # TODO(author): no link. EXPECT-LINK-SUPPRESSED
' TODO(author): one unsuppressed task. EXPECT-LINK
' end of todo_links_policy.bas
