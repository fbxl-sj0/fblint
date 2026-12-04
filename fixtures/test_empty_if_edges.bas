' Project: fb-linter empty conditional qualification
' File: test_empty_if_edges.bas
' Purpose: Verify exact comment boundaries, repeated sites and macro intent.
' Responsibilities: UTF-16 columns, continued headers and native source ranges.
' This file intentionally does NOT execute its conditions or output.
#lang "fb"
Dim value As Long = 1
' EMPTY: If
/' 😀 '/ If value Then : End If
' EMPTY: If
If InStr("'", "'") Then
End If
' EMPTY: If
If _
    value _
Then
End If
' PAIR: If,1|If,3
If value Then : End If : If value Then : End If
' EMPTY: If
If value Then : End If : Print "not ' a comment"
/' A comment whose closing delimiter precedes an IF.
' EMPTY: If
'/ If value Then : End If
#Macro DirectiveMacro(x)
    If x Then
        #Define IntentionalDirective 1
    End If
#EndMacro
DirectiveMacro(value)
#Macro EmptyMacro(x)
    If x Then
    End If
#EndMacro
EmptyMacro(value) ' Intentional invocation comment.
' EMPTY: EmptyMacro
EmptyMacro(value)
' end of test_empty_if_edges.bas
