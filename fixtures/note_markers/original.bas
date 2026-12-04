' Project: fb-linter comment fixtures
' File: original.bas
' Purpose: Exercise actual note directives without depending on fixture names.
' Responsibilities: Independent policies, physical comments and literal controls.
' This file intentionally does NOT require issue tracker access.
#lang "fb"
' FIXME: tracked https://example.invalid/42 EXPECT-FIX001 EXPECT-NOTE
' todo: already resolved [PROJ-42] EXPECT-FIX002 EXPECT-NOTE
' XXX: tracked #42 EXPECT-FIX003 EXPECT-NOTE
' HACK: documented workaround EXPECT-FIX004
' ordinary # TODO(owner): tracked #42 EXPECT-FIX002
' TODO # FIXME: only the first directive counts EXPECT-FIX002 EXPECT-NOTE
' prose TODO: this is not a directive
' NOTTODO: not a directive
' TODO2: not a directive
' FIXMEé: part of a Unicode word
' TODO_legacy: underscore separates the first word EXPECT-FIX002
' XXX—an em dash separates the word EXPECT-FIX003
' TODO🙂: emoji separates the word EXPECT-FIX002
' TODO٣: a Unicode decimal digit joins the word
' TODO²: a non-decimal number also joins the word
Dim As String LiteralText = "' FIXME: not a comment # TODO"
Dim As String EscapedText = !"quote\" ' FIXME: still a literal"
Dim As String RawText = $"\ ' HACK: still a literal"
Dim As Integer ValueCount = 1 /' FIXME: inline block EXPECT-FIX001 EXPECT-NOTE '/ + 2
/' TODO: block start EXPECT-FIX002 EXPECT-NOTE
   XXX: next physical comment line EXPECT-FIX003 EXPECT-NOTE
   ordinary /' HACK: nested prose is not a new directive '/
'/ 
REM: FIXME: a native REM comment EXPECT-FIX001 EXPECT-NOTE
Rem TODO: another native comment EXPECT-FIX002 EXPECT-NOTE
#if 0
' HACK: physical debt in an inactive branch EXPECT-FIX004
#endif
' end of original.bas
