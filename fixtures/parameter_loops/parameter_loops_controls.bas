' Project: fb-linter parameter-loop controls
' File: parameter_loops_controls.bas
' Purpose: Reject ordinary assignment, local-name and inactive-source guesses.
' Responsibilities: Distinct counter identities and unrelated compiler owners.
' This file intentionally does NOT test rejected BYREF FOR syntax.
#Lang "fb"

Namespace OtherOwner
    Dim Shared position As Long
End Namespace

Declare Sub NoBody(ByVal position As Long)

Sub OrdinaryWrite(ByVal position As Long)
    position = 5
End Sub

Sub UnrelatedLocals(ByVal inputValue As Long)
    Dim position As Long
    For position = 1 To 0
    Next position
    For position As Long = 1 To 0
    Next position
    Print inputValue
End Sub

Sub QualifiedGlobal(ByVal position As Long)
    For OtherOwner.position = 1 To 0
    Next OtherOwner.position
    Print position
End Sub

#Macro UncalledLoop(item)
    For item = 1 To 0
    Next item
#EndMacro

Sub InactiveLoop(ByVal position As Long)
    #If 0
        For position = 1 To 0
        Next position
    #EndIf
    Print position
End Sub

Sub AnotherName(ByRef inputValue As Long)
    For localCount As Long = 1 To 0
    Next localCount
    Print inputValue
End Sub

' end of parameter_loops_controls.bas
