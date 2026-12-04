' Project: fb-linter issue-link tests
' File: todo_links_probe.bas
' Purpose: Distinguish missing tracking links from independent conventions.
' Responsibilities: Real task sites, following comments and intervening code.
' This file intentionally does NOT test automatic source repair.

' TODO(author): an untracked task. EXPECT-LINK
' Explanation without a link.
' TODO(author): ISSUE-003 alone is not an inline issue link. EXPECT-LINK
' TODO(author): 003 alone is not an inline issue link. EXPECT-LINK
' TODO(author): [FB-17] belongs to the separate FBL006 policy. EXPECT-LINK
' TODO(author): HTTPS://tracker.invalid/1 is not the lowercase URL syntax. EXPECT-LINK
' TODO(author): https//tracker.invalid/1 is not a URL prefix. EXPECT-LINK
' TODO(author): a later task owns its link. EXPECT-LINK
' TODO(author): this different task has #22.
' TODO(author): HACK starts a different task. EXPECT-LINK
' HACK: https://tracker.invalid/23
' TODO(author): this preceding task owns the following link.
' https://tracker.invalid/24
' TODO(author): this task remains untracked after the preceding URL. EXPECT-LINK
' Prose mentions https://tracker.invalid/25 but is not an own-comment link.
' TODO(author): incomplete numeric continuation. EXPECT-LINK
' 003 plus prose
' TODO(author): lowercase tracker continuation. EXPECT-LINK
' abc-003
' TODO(author): negative numbers are not issue codes. EXPECT-LINK
' -003
' TODO(author): code ends the comment association. EXPECT-LINK
Dim As Integer linkControlValue = 0
' https://tracker.invalid/26
' TODO(author): even a string expression interrupts the association. EXPECT-LINK
Print "https://tracker.invalid/27"
' https://tracker.invalid/28
' TODO(author): code on the next comment line interrupts too. EXPECT-LINK
linkControlValue += 1 ' https://tracker.invalid/29
/' TODO(author): intervening punctuation interrupts inline comments. EXPECT-LINK '/ : /' https://tracker.invalid/30 '/
' FIXME(author): noncanonical tags still need a link. EXPECT-LINK
' XXX(author): another task needs its own link. EXPECT-LINK
' Prefix prose # todo(author): actual marker fragment. EXPECT-LINK
' end of todo_links_probe.bas
