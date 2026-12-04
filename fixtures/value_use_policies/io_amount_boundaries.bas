' Project: fb-linter transfer amount boundary tests
' File: io_amount_boundaries.bas
' Purpose: Exercise native transfer forms and conservative storage/API boundaries.
' Responsibilities: Arrays, strings, status-only use, aliases and vector transfers.
' This file intentionally does NOT execute I/O at startup.
#lang "fb"

Sub NativeForms(ByVal FileNumber As Integer)
    Dim ArrayValues(0 To 3) As Long
    Dim As String * 8 FixedText
    Dim As String DynamicText = Space(8)
    Dim As Wstring * 8 WideText
    Dim As UInteger CountValue
    Get #FileNumber, , ArrayValues() ' AMOUNT: ArrayValues
    Get #FileNumber, , ArrayValues(), , CountValue ' AMOUNT: CountValue
    Get #FileNumber, , FixedText ' AMOUNT: FixedText
    Get #FileNumber, , FixedText, , CountValue ' AMOUNT: CountValue
    Get #FileNumber, , DynamicText ' AMOUNT: DynamicText
    Get #FileNumber, , DynamicText, , CountValue ' AMOUNT: CountValue
    Get #FileNumber, , WideText ' AMOUNT: WideText
    Get #FileNumber, , WideText, , CountValue ' AMOUNT: CountValue
End Sub

Sub ExplicitOffsets(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, Clng(1), BufferValue, , CountValue ' AMOUNT: CountValue
    Get #FileNumber, Clngint(1), BufferValue, , CountValue ' AMOUNT: CountValue
End Sub

Sub ConditionalStatusOnly(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    If Get(FileNumber, , BufferValue, , CountValue) <> 0 Then Print "error" ' AMOUNT: CountValue
End Sub

Sub SameConditionRead(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    If Get(FileNumber, , BufferValue, , CountValue) = 0 AndAlso CountValue > 0 Then Print "data"
End Sub

Sub ReadInSelectedBody(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    If Get(FileNumber, , BufferValue, , CountValue) = 0 Then Print CountValue
End Sub

Sub Forwarded(ByVal FileNumber As Integer, ByRef CountValue As UInteger)
    Dim As Long BufferValue
    Get #FileNumber, , BufferValue, , CountValue
End Sub

Sub ByValOutputIgnored(ByVal FileNumber As Integer, ByVal CountValue As UInteger)
    Dim As Long BufferValue
    Get #FileNumber, , BufferValue, , CountValue ' AMOUNT: CountValue
End Sub

Sub ByValOutputRead(ByVal FileNumber As Integer, ByVal CountValue As UInteger)
    Dim As Long BufferValue
    Get #FileNumber, , BufferValue, , CountValue
    Print CountValue
End Sub

Sub BufferWriteMayFail(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Get #FileNumber, , BufferValue, , CountValue
    Get #FileNumber, , CountValue ' AMOUNT: CountValue
    Print CountValue
End Sub

Sub StatusOverwritesAmount(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    CountValue = Get(FileNumber, , BufferValue, , CountValue) ' AMOUNT: CountValue)
    Print CountValue
End Sub

Dim Shared GlobalCount As UInteger
Sub GlobalOutput(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Get #FileNumber, , BufferValue, , GlobalCount
End Sub

Type CountHolder
    CountValue As UInteger
End Type
Sub FieldOutput(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As CountHolder Holder
    Get #FileNumber, , BufferValue, , Holder.CountValue
End Sub

Sub ArrayOutput(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim Counts(0 To 1) As UInteger
    Get #FileNumber, , BufferValue, , Counts(0)
End Sub

Sub EscapedEarlier(ByVal FileNumber As Integer)
    Dim As Long BufferValue
    Dim As UInteger CountValue
    Dim As UInteger Ptr CountPointer = @CountValue
    Get #FileNumber, , BufferValue, , CountValue
    Print *CountPointer
End Sub

Extern "C"
    Declare Function ReadItemsByRef Alias "fread" (ByRef BufferValue As Any, ByVal ItemSize As UInteger, ByVal Requested As UInteger, ByVal StreamAddress As Any Ptr) As UInteger
    Declare Function WrongRead Alias "read" (ByVal HandleValue As Long, ByVal BufferAddress As Any Ptr, ByVal Requested As UInteger) As Double
    Declare Function WrongWrite Alias "fwrite" (ByVal BufferAddress As Any Ptr, ByVal ItemSize As Long, ByVal Requested As Long, ByVal StreamAddress As Any Ptr) As UInteger
End Extern
Sub ByRefBufferContract()
    Dim As Long BufferValue
    ReadItemsByRef(BufferValue, Sizeof(BufferValue), 1, 0) ' AMOUNT: ReadItemsByRef
End Sub

Sub ConsumeAmount(ByVal CountValue As UInteger)
    Print CountValue
End Sub
Sub NestedAmountUse()
    Dim As Long BufferValue
    ConsumeAmount(ReadItemsByRef(BufferValue, Sizeof(BufferValue), 1, 0))
End Sub

Namespace NativeIo
    Extern "C"
        Declare Function ReadItems Alias "fread" (ByRef BufferValue As Any, ByVal ItemSize As UInteger, ByVal Requested As UInteger, ByVal StreamAddress As Any Ptr) As UInteger
    End Extern
End Namespace
Sub QualifiedAmountCall()
    Dim As Long BufferValue
    NativeIo.ReadItems(BufferValue, Sizeof(BufferValue), 1, 0) ' AMOUNT: ReadItems
End Sub
Sub WrongSignatures()
    WrongRead(1, 0, 4)
    WrongWrite(0, 4, 1, 0)
End Sub

#IfNDef __FB_WIN32__
Extern "C"
    Declare Function ReadVectors Alias "readv" (ByVal HandleValue As Long, ByVal VectorAddress As Any Ptr, ByVal CountValue As Long) As Integer
    Declare Function WriteVectors Alias "writev" (ByVal HandleValue As Long, ByVal VectorAddress As Any Ptr, ByVal CountValue As Long) As Integer
    Declare Function ReceiveMessage Alias "recvmsg" (ByVal HandleValue As Long, ByVal MessageAddress As Any Ptr, ByVal Flags As Long) As Integer
    Declare Function SendMessage Alias "sendmsg" (ByVal HandleValue As Long, ByVal MessageAddress As Any Ptr, ByVal Flags As Long) As Integer
End Extern
Sub PosixVectors()
    ReadVectors(1, 0, 1) ' AMOUNT-LINUX: ReadVectors
    WriteVectors(1, 0, 1) ' AMOUNT-LINUX: WriteVectors
    ReceiveMessage(1, 0, 0) ' AMOUNT-LINUX: ReceiveMessage
    SendMessage(1, 0, 0) ' AMOUNT-LINUX: SendMessage
End Sub
#EndIf
' end of io_amount_boundaries.bas
