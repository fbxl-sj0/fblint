'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_proposed_rules_safe.bas
'
' Purpose:
'
'     Protect known-safe forms from broad proposed-rule false positives.
'
' Responsibilities:
'
'     - cover fixed arrays, exact Mid assignments, and LOF comparisons
'     - distinguish disk handles from TCP handles
'     - distinguish relative asset paths from absolute paths
'
' This file intentionally does NOT contain:
'
'     - runnable application behavior
'     - positive cases for the proposed rules
'

#Lang "fb"

Type AbiHeader
    Size As UInteger
End Type

Enum ClearMemberName
    Clear
End Enum

Sub ExerciseSafeArrayAndStringForms()
    Dim FixedNumbers(0 To 3) As Integer
    Dim As String PacketBody = "body"
    Dim As String PacketFrame = Space(Len(PacketBody))
    Dim As Integer PacketBytes = Len(PacketBody)

    Erase FixedNumbers
    FixedNumbers(0) = 1

    Mid(PacketFrame, 1, Len(PacketBody)) = PacketBody
End Sub

Sub ExerciseSafeRawClear()
    Dim RawBytes(0 To 3) As UByte

    Clear RawBytes(0), 0, SizeOf(RawBytes)
End Sub

Sub ExerciseSafeAllocationBranch()
    Dim As Byte Ptr p

    p = Allocate(4)

    If p <> 0 Then
        Clear *p, 0, 4
        Deallocate(p)
        p = 0
    End If
End Sub

Sub ExerciseSafeFileForms()
    Dim As Integer FileNumber = 9
    Dim As Integer Value
    Dim As String InputText

    If Lof(FileNumber) <= 0 Then Exit Sub

    Open "fixture.dat" For Binary As #FileNumber
    Get #FileNumber, , Value
    Put #FileNumber, , Cast(Long, Value)
    Close #FileNumber

    Open "fixture.txt" For Input As #FileNumber
    Input #FileNumber, InputText
    Close #FileNumber
End Sub

Sub ExerciseSafeNetworkForms()
    Dim As String PacketData
    Dim As Integer TcpHandle

    If OPEN TCP("host=example.invalid,port=8080,timeout=1000" As #TcpHandle) <> 0 Then Exit Sub ' port=80 in old examples is not an active option
    Get #TcpHandle, , PacketData
    Close #TcpHandle
End Sub

Sub ExerciseSafeTargetForms()
    Dim As Integer Quotient = 10 / 2
    Dim As String RelativeAssetPath = "data/sprite.bmp"
    Dim Header As AbiHeader

    Header.Size = Len(AbiHeader)
End Sub

Sub ExerciseSafeOwnershipFamilies()
    Dim NewOwned As Integer Ptr = New Integer
    Dim AllocatedOwned As Integer Ptr = Allocate(SizeOf(Integer))

    Delete NewOwned
    Deallocate(AllocatedOwned)
End Sub

Sub ExerciseExistingGetMouseRule()
    Dim As Long MouseX
    Dim As Long MouseY
    Dim As Long MouseButtons

    GetMouse MouseX, MouseY, , MouseButtons
End Sub

Sub ExerciseCheckedScreenSetup()
    Dim As Integer ScreenResult

    ScreenResult = ScreenRes(320, 200)

    If ScreenResult <> 0 Then
        Exit Sub
    End If

    Screen 0
End Sub

Sub ExerciseGuardedCleanup()
    Dim As String CleanupFile = "fixture.dat"
    Dim As String CleanupDirectory = "fixture"

    If Dir(CleanupFile) <> "" Then
        If Kill(CleanupFile) <> 0 Then Exit Sub
    End If

    If Dir(CleanupDirectory) <> "" Then
        If RmDir(CleanupDirectory) <> 0 Then Exit Sub
    End If
End Sub

' end of test_proposed_rules_safe.bas
