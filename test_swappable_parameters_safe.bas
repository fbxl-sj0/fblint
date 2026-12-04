'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_swappable_parameters_safe.bas
'
' Purpose:
'
'     Protect distinct-type parameters and differing passing modes from the
'     same-type adjacent-parameter warning.
'
' Responsibilities:
'
'     - cover two simple signatures with safe type or mode boundaries
'
' This file intentionally does NOT contain:
'
'     - adjacent parameters with identical compiler-resolved types and modes
'

#Lang "fb"

Sub SetItemOptions(ByVal itemId As Integer, ByVal optionValue As Double)
    Print itemId, optionValue
End Sub

Sub SetWindowSize(ByVal screenWidth As Integer, ByVal screenHeight As Integer)
    Print screenWidth, screenHeight
End Sub

Sub SetItemAndState(ByVal itemId As Integer, ByRef itemState As Integer)
    Print itemId, itemState
End Sub

Sub CopyItemState(ByRef itemId As Const Integer, _
                  ByRef outputId As Integer)
    outputId = itemId
End Sub

' end of test_swappable_parameters_safe.bas
