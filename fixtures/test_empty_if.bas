' Project: fb-linter empty conditional policy
' File: test_empty_if.bas
' Purpose: Distinguish bare empty IFs from intentional and executable bodies.
' Responsibilities: Native branch structure, comments, labels and conditions.
' This file intentionally does NOT execute the sample conditions.
#lang "fb"
Dim value As Long = 1
' EMPTY: If
If value Then
End If
' EMPTY: If
If 0 Then

End If
If value Then
    ' Intentional placeholder.
End If
If value Then ' Intentional header comment.
End If
If value Then
End If ' Intentional closing comment.
If value Then
Else
End If
If value Then
ElseIf value + 1 Then
End If
If value Then
    Dim local_value As Long
End If
If value Then
    Const local_value = 1
End If
If value Then
target_label:
End If
If value Then
    value += 1
End If
If value Then
    If value Then
        value += 1
    End If
End If
Declare Function condition_value() As Long
Function condition_value() As Long
    Return 1
End Function
' EMPTY: If
If condition_value() Then
End If
' EMPTY: If
If value Then : End If
If value Then
    /' Intentional nested /' comment '/ body. '/
End If
If value Then
    #Define BodyDirective 1
End If
#Macro EmptyMacro(x)
    If x Then
    End If
#EndMacro
' EMPTY: EmptyMacro
EmptyMacro(value)
#Macro IntentionalMacro(x)
    If x Then
        ' Intentional placeholder.
    End If
#EndMacro
IntentionalMacro(value)
' FB-LINTER: DISABLE-NEXT-LINE FBL-CF-014
If value Then
End If
' end of test_empty_if.bas
