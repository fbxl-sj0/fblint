' Project: fb-linter parameter-write fixtures
' File: parameter_writes_probe.bi
' Purpose: Retain included, member and logical-line definition identities.
' Responsibilities: Body slots and physical parameter name locations.
' This file intentionally does NOT change the selected compiler dialect.
Type WriteRecord
    number As Long
    Declare Sub Replace(ByVal inputValue As Long)
    Declare Property Value(ByVal inputValue As Long)
End Type

Sub WriteRecord.Replace(ByVal inputValue As Long) ' EXPECT: inputValue
    inputValue = 1
End Sub
Property WriteRecord.Value(ByVal inputValue As Long) ' EXPECT: inputValue
    inputValue = 2
End Property
Sub ReplaceRecord(ByVal inputValue As WriteRecord) ' EXPECT: inputValue
    inputValue = Type<WriteRecord>(3)
End Sub

Extern "C"
    Sub ForeignDefinition(ByVal inputValue As Long) ' EXPECT: inputValue
        inputValue = 4
    End Sub
End Extern

#Line 300 "virtual-parameter-source.bi"
Sub LogicalDefinition( _
    ByVal inputValue As Long) ' EXPECT: inputValue
    inputValue = 5
End Sub
' end of parameter_writes_probe.bi
