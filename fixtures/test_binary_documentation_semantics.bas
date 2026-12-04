' Project: fb-linter regression tests
' File: test_binary_documentation_semantics.bas
' Purpose: Verify binary documentation against selected transfers and layouts.
' Responsibilities: Actual records, target sizes, comments and binary disk units.
' This file intentionally does NOT execute file operations.
#Lang "fb"

Type PlainRecord ' EXPECT: FBL014
    numberValue As Long
End Type

Sub UndocumentedRecord()
    Dim As PlainRecord value
    Put #7, , value ' EXPECT: FBL-DOC-BIN-001
End Sub

' Binary layout: bytes 0-3 contain a signed Long.
Type DescribedRecord
    numberValue As Long
End Type
Sub DescribedTransfer()
    Dim As DescribedRecord value
    Put #7, , value
End Sub

' Record size: 4 bytes.
Type CorrectSize
    numberValue As Long
End Type
' Record size: 3 bytes.
Type WrongSize ' EXPECT: FBL-DOC-BIN-002
    numberValue As Long
End Type
' Record size: 4x bytes, unsupported text.
Type UnsupportedSize
    numberValue As Long
End Type
' Record size: 18446744073709551616 bytes, outside the reader's range.
Type OverflowSize
    numberValue As Long
End Type

Sub TransferSizeComments()
    Dim As DescribedRecord value
    Put #7, , value ' Record size: 4 bytes.
    Put #7, , value ' Record size: 5 bytes. EXPECT: FBL-DOC-BIN-002
    Print Len(Type<Long>(1))
End Sub

Sub RawByteFile()
    Dim As Integer unit = FreeFile
    Dim As UByte value
    Open "input.bin" For Binary As unit
    Get #unit, , value ' EXPECT: FBL-DOC-BIN-003
    Put #unit, , value
    Close unit
End Sub

Sub DescribedFile()
    Dim As Integer unit = FreeFile
    Dim As UByte value
    Open "input.bin" For Binary As unit ' File format: a sequence of unsigned octets.
    Get #unit, , value
    Close unit
End Sub

Sub SiteDescribedFile()
    Dim As Integer unit = FreeFile
    Dim As UByte value
    Open "input.bin" For Binary As unit
    Get #unit, , value ' Format documented in the external schema.
    Put #unit, , value
    Close unit
End Sub

Sub InputModeRawTransfer()
    Dim As Integer unit = FreeFile
    Dim As UByte value
    Open "input.dat" For Input As unit
    Get #unit, , value
    Close unit
End Sub

Sub LockOnly()
    Open "input.bin" For Binary As 7
    Lock #7, 1 To 1
    Unlock #7, 1 To 1
    Close 7
End Sub

Sub ScalarUdtComment()
    Dim As Long value
    Put #7, , value ' UDT marker cannot establish the actual data type.
End Sub

Sub UnknownUnitAssociation(ByVal otherUnit As Integer)
    Dim As UByte value
    Open "input.bin" For Binary As 7
    Get #otherUnit, , value
    Close 7
End Sub

#Macro RawRecord(unit, value)
    Put #(unit), , value
#EndMacro
Sub MacroRecord()
    Dim As PlainRecord value
    RawRecord(7, value) ' EXPECT: FBL-DOC-BIN-001
End Sub

Sub DeadRecord()
    Dim As PlainRecord value
    Exit Sub
    Put #7, , value
End Sub

#If 0
' Record size: 3 bytes.
Type InactiveSize
    numberValue As Long
End Type
#EndIf
' end of test_binary_documentation_semantics.bas
