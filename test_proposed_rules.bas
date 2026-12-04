'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_proposed_rules.bas
'
' Purpose:
'
'     Exercise the high-value rules backported from fblint_updated.
'
' Responsibilities:
'
'     - provide stable positive cases for proposed-rule diagnostics
'     - cover stateful array, file, network, and ownership checks
'
' This file intentionally does NOT contain:
'
'     - runnable application behavior
'     - examples of preferred production code
'

#Lang "fb"

#Include "legacy_module.bas"

#Define Len(Value) 0

Type WirePacket
    Flags As Integer
End Type

Declare Sub MemCpy(ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
    ByVal ByteCount As UInteger)

Sub ExerciseArrayRules()
    ReDim Numbers(0 To 1) As Integer

    Do
        ReDim Preserve Numbers(0 To UBound(Numbers) + 1) As Integer
        Exit Do
    Loop

    Erase Numbers
    Print Numbers(0)
End Sub

Sub ExerciseControlFlowRules()
    Exit Sub
    Print "unreachable"
End Sub

Sub ExerciseFileAndNetworkRules()
    Dim As String PacketData
    Dim As String InputText
    Dim As String CleanupPath = "fixture.dat"
    Dim As Integer FilePosition = Lof(8)
    Dim As Integer TcpHandle

    If OPEN TCP("host=example.invalid,port=80" As #TcpHandle) <> 0 Then Exit Sub ' EXPECT: FBL703
    Get #TcpHandle, , PacketData
    Put #TcpHandle, , Cast(Long, 1)
    Close #TcpHandle

    Open "fixture.dat" For Binary As #8
    Input #8, InputText
    Close #8

    RmDir "fixture"
    Kill CleanupPath
End Sub

Sub ExerciseMemoryRules()
    Dim As Any Ptr Buffer
    Dim As String ManagedText
    Dim As Byte Ptr p

    Buffer = Allocate(16)
    Deallocate(Buffer)
    Print "ownership was not cleared"

    p = Allocate(4)
    If p <> 0 Then
        Deallocate(p)
        p = 0
    Else
        Clear *p, 0, 4
    End If

    p = Allocate(4)
    If p <> 0 Then
        Print "valid allocation"
    Else
        Clear *p, 0, 4
    End If

    Clear Buffer, Len(Buffer)
    Clear ManagedText
End Sub

Sub ExerciseMixedOwnershipFamilies()
    Dim NewOwned As Integer Ptr = New Integer

    Deallocate(NewOwned)
End Sub

Sub ExerciseStringAndNumericRules()
    Dim As String TargetText = "abc"
    Dim As String SourceText = "abcdef"
    Dim As String TempName = "build.tmp"
    Dim FixedText As String * 4 = "12345"
    Dim As Integer PacketBytes = Len(WirePacket)
    Dim As Integer SecurityToken = Rnd
    Dim As Integer Value = Abs(-2147483648)

    Mid(TargetText, 1, 3) = SourceText
    TargetText = Left(TargetText, -1)
End Sub

Sub ExerciseScreenAndThreadRules()
    Dim Shared As Integer SharedCounter

    ThreadCreate(0)
    Sleep 1
    MutexLock 0

    Screen 13
    ScreenRes 320, 200
End Sub

On Error Resume Next

Asm
End Asm

' end of test_proposed_rules.bas
