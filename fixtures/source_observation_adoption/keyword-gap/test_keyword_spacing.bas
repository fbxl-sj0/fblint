' Project: fb-linter keyword spacing controls
' File: test_keyword_spacing.bas
' Purpose: Exercise each keyword gap independently of identifier spelling.
' Responsibilities: Space/tab ownership and active physical source controls.
' This file intentionally does NOT execute its print or assembly statements.
#lang "fb"
Dim As Long value = 1
If  value Then
    value = value  And  1
End If
If	value Then
    value = value	And	1
End If
Dim  As  Long other = value
Print  "If  Then  And"
Type PlainFields
    print  As Long
    name As Long
End Type
Dim As PlainFields instance
instance.print  = value
instance.name	= value
#If 0
If  invalid inactive Then
#EndIf
#Define choose(x) If  x Then
choose(value)
End If
If value Then  ' Inline comment separation is not keyword spacing.
End If
Asm
    nop
End Asm
' end of test_keyword_spacing.bas
