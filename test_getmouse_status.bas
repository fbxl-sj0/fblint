'
' Project: fb-linter
' ------------------
'
' File: test_getmouse_status.bas
'
' Purpose:
'
'     Exercise detection of discarded status results from gfxlib and
'     explicitly named fallible functions.
'
' Responsibilities:
'
'     - verify FBL-ERR-009 and FBL-RET-008 for direct function statements
'
' This file intentionally does NOT contain:
'
'     - application behavior
'     - input-device recovery
'
#lang "fb"

Declare Function FALLIBLE_GetDeviceStatus() As Long

Sub TestGetMouseStatus()
    Dim As Long MouseX
    Dim As Long MouseY
    Dim As Long MouseButtons
    Dim As Integer JoystickButtons

    GetMouse MouseX, MouseY, , MouseButtons
    GetJoystick 0, JoystickButtons
    FALLIBLE_GetDeviceStatus
End Sub

Function FALLIBLE_GetDeviceStatus() As Long
    Return 1
End Function

' end of test_getmouse_status.bas
