' Project: fb-linter redundant branch qualification
' File: forms.bas
' Purpose: Cover native integer widths, nested expressions and physical macros.
' Responsibilities: True-arm ownership, loop resets and nontextual write ordering.
' This file intentionally does NOT execute its fixture procedures.
#Lang "fb"
#Define ReadyValue value
#Macro RetestValue()
    If value Then result += 1
#EndMacro
Sub NativeWidths(ByVal small As UByte, ByVal medium As Short, ByVal wide As ULongInt)
    Dim result As Integer
    If small Then
        If small Then result += 1 ' expected redundant
    End If
    If medium Then
        If medium Then result += 1 ' expected redundant
    End If
    If wide Then
        If wide Then result += 1 ' expected redundant
    End If
End Sub
Sub NestedForms(ByVal value As Integer, ByVal leftReady As Boolean, ByVal rightReady As Boolean)
    Dim result As Integer
    If value AndAlso (leftReady AndAlso rightReady) Then
        If (rightReady OrElse (leftReady AndAlso value)) Then result += 1 ' expected redundant
    End If
    If ReadyValue Then
        If ReadyValue Then result += 1 ' expected redundant
        RetestValue() ' expected macro
    End If
    If value Then If value Then result += 1 ' expected inline
    If value Then
        If leftReady Then
            result += 1
        ElseIf value Then ' expected redundant
            result += 1
        End If
    End If
End Sub
Sub OuterTestResets(ByVal value As Integer, ByVal again As Boolean)
    Dim result As Integer
    Do
        If value Then
            If value Then result += 1 ' expected redundant
            value = 0
        End If
    Loop While again
End Sub
Sub SourceAfterButExecutedBefore(ByVal value As Integer)
    Dim result As Integer
    If value Then
        GoTo changeFirst
retest:
        If value Then result += 1
        Return
changeFirst:
        value = 0
        GoTo retest
    End If
End Sub
Sub IntegerBitMasks(ByVal value As Integer, ByVal other As Integer)
    Dim result As Integer
    If value Then
        If value And other Then result += 1
        If value Or other Then result += 1
    End If
End Sub
' end of forms.bas
