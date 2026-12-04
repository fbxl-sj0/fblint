'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_getmouse_status_safe.bas
'
' Purpose:
'
'     Keep used status results, output calls, and qualified user methods clear.
'
' Responsibilities:
'
'     - capture or test intrinsic status results
'     - distinguish user code from the known gfxlib function names
'
' This file intentionally does NOT contain:
'
'     - a direct standalone call that discards a known status result
'
#lang "fb"

Declare Function FALLIBLE_GetDeviceStatus() As Long

Namespace UserInput
    Function GetMouse(ByRef MouseX As Long, ByRef MouseY As Long) As Long
        Return 0
    End Function
End Namespace

Function FALLIBLE_GetDeviceStatus() As Long
    Return 1
End Function

Sub TestConsumedStatus()
    Dim As Long MouseX
    Dim As Long MouseY
    Dim As Long MouseButtons
    Dim As Long Status
    Dim As Integer JoystickButtons

    Status = GetMouse(MouseX, MouseY, , MouseButtons)
    If Status <> 0 Then Print "no mouse"
    GetMouse( _
        MouseX, MouseY, , MouseButtons)
    If GetJoystick(0, JoystickButtons) <> 0 Then Print "no joystick"
    Print FALLIBLE_GetDeviceStatus()
    Print UserInput.GetMouse(MouseX, MouseY)
End Sub

' end of test_getmouse_status_safe.bas
