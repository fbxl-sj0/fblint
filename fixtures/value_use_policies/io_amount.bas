' Project: fb-linter transfer amount tests
' File: io_amount.bas
' Purpose: Independently mark discarded GET counts and reaching-use controls.
' Responsibilities: Omitted outputs, overwrites, branches, loops and escapes.
' This file intentionally does NOT execute I/O at startup.
#lang "fb"

Sub Omitted(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Get #FileNumber, , BufferValue ' AMOUNT: BufferValue
End Sub

Sub Ignored(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
End Sub

Sub Checked(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue
    If CountValue <> Sizeof(BufferValue) Then Print "short"
End Sub

Sub Overwritten(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
    CountValue = 4
    Print CountValue
End Sub

Sub BothArmsOverwrite(ByVal FileNumber As Integer, ByVal Flag As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
    If Flag Then
        CountValue = 1
    Else
        CountValue = 2
    End If
    Print CountValue
End Sub

Sub OneArmReads(ByVal FileNumber As Integer, ByVal Flag As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue
    If Flag Then Print CountValue
End Sub

Sub EarlierRead(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Print CountValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
End Sub

Sub ConsecutiveReads(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
    Get #FileNumber, , BufferValue, , CountValue
    Print CountValue
End Sub

Sub LoopOverwrite(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    For Iteration As Long = 1 To 3
        Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
        CountValue = 0
        Print CountValue
    Next Iteration
End Sub

Function Returned(ByVal FileNumber As Integer) As UInteger
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue
    Return CountValue
End Function

Sub Escaped(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Dim As UInteger Ptr CountAddress = @CountValue
    Get #FileNumber, , BufferValue, , CountValue
    Print *CountAddress
End Sub

Sub FunctionStatusOnly(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As Integer StatusValue = Get(FileNumber, , BufferValue) ' AMOUNT: BufferValue
    If StatusValue <> 0 Then Print "error"
End Sub

' PUT has no optional actual-transfer output and uses an error contract.
Sub PutControl(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Put #FileNumber, , BufferValue
End Sub
' The C functions return an amount directly. Windows CRT and socket ABIs use
' 32-bit lengths/results, while POSIX uses size_t/ssize_t for these transfers.
#IfDef __FB_WIN32__
Type TransferLength As ULong
Type TransferResult As Long
Type SocketIdentity As UInteger
Type SocketLength As Long
#Else
Type TransferLength As UInteger
Type TransferResult As Integer
Type SocketIdentity As Long
Type SocketLength As UInteger
#EndIf

Extern "C"
    Declare Function ReadBytes Alias "read" (ByVal HandleValue As Long, ByVal BufferAddress As Any Ptr, ByVal Requested As TransferLength) As TransferResult
    Declare Function WriteBytes Alias "write" (ByVal HandleValue As Long, ByVal BufferAddress As Any Ptr, ByVal Requested As TransferLength) As TransferResult
    Declare Function ReceiveBytes Alias "recv" (ByVal HandleValue As SocketIdentity, ByVal BufferAddress As Any Ptr, ByVal Requested As SocketLength, ByVal Flags As Long) As TransferResult
    Declare Function SendBytes Alias "send" (ByVal HandleValue As SocketIdentity, ByVal BufferAddress As Any Ptr, ByVal Requested As SocketLength, ByVal Flags As Long) As TransferResult
    Declare Function ReadItems Alias "fread" (ByVal BufferAddress As Any Ptr, ByVal ItemSize As UInteger, ByVal Requested As UInteger, ByVal StreamAddress As Any Ptr) As UInteger
    Declare Function WriteItems Alias "fwrite" (ByVal BufferAddress As Any Ptr, ByVal ItemSize As UInteger, ByVal Requested As UInteger, ByVal StreamAddress As Any Ptr) As UInteger
End Extern

Sub DiscardedExternal(ByVal FileDescriptor As Long, ByVal SocketHandle As SocketIdentity, ByVal StreamAddress As Any Ptr)
    Dim As Long BufferValue
    ReadBytes(FileDescriptor, @BufferValue, Sizeof(BufferValue)) ' AMOUNT: ReadBytes
    WriteBytes(FileDescriptor, @BufferValue, Sizeof(BufferValue)) ' AMOUNT: WriteBytes
    ReceiveBytes(SocketHandle, @BufferValue, Sizeof(BufferValue), 0) ' AMOUNT: ReceiveBytes
    SendBytes(SocketHandle, @BufferValue, Sizeof(BufferValue), 0) ' AMOUNT: SendBytes
    ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress) ' AMOUNT: ReadItems
    WriteItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress) ' AMOUNT: WriteItems
End Sub

Sub ExternalStoredButUnused(ByVal StreamAddress As Any Ptr)
    Dim As Long BufferValue
    Dim As UInteger ItemCount = ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress) ' AMOUNT: ReadItems
End Sub

Sub ExternalReadBeforeOverwrite(ByVal StreamAddress As Any Ptr)
    Dim As Long BufferValue
    Dim As UInteger ItemCount = ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress)
    Print ItemCount
End Sub

Sub ExternalOverwritten(ByVal StreamAddress As Any Ptr)
    Dim As Long BufferValue
    Dim As UInteger ItemCount = ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress) ' AMOUNT: ReadItems
    ItemCount = 0
    Print ItemCount
End Sub

Function ExternalForwarded(ByVal StreamAddress As Any Ptr) As UInteger
    Dim As Long BufferValue
    Return ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress)
End Function

Function AssignedReturn(ByVal StreamAddress As Any Ptr) As UInteger
    Dim As Long BufferValue
    AssignedReturn = ReadItems(@BufferValue, Sizeof(BufferValue), 1, StreamAddress)
End Function

' end of io_amount.bas
