' Project: fb-linter parameter-mode fixtures
' File: parameter_modes_probe.bas
' Purpose: Exercise compiler-accepted modern passing defaults and original sites.
' Responsibilities: Redeclarations, includes, macros, continuation and native ABI controls.
' This file intentionally does NOT infer mode from names or change public interfaces.
#Lang "fb"
#Include "parameter_modes_probe.bi"

Type ModeRecord
    item As Long
End Type
Declare Sub Forwarded(ByVal protoValue As Long)
Sub Forwarded(bodyValue As Long) ' EXPECT-MODE:bodyValue
    bodyValue += 1
End Sub
Sub PairModes(leftValue As Long, rightText As String) ' EXPECT-MODE:leftValue EXPECT-MODE:rightText
    leftValue += 1
    rightText += "p"
End Sub
Sub RecordMode(recordValue As ModeRecord) ' EXPECT-MODE:recordValue
    recordValue.item += 1
End Sub
Sub ContinuedMode( _
    continuedValue As Long, _ ' EXPECT-MODE:continuedValue
    ByVal chosenValue As Long)
    continuedValue += chosenValue
End Sub
#Define TypeWord Long
Sub TypeExpanded(physicalValue As TypeWord) ' EXPECT-MODE:physicalValue
    physicalValue += 1
End Sub
#Define NameWord expandedValue
Sub NameExpanded(NameWord As Long) ' EXPECT-MODE:NameWord
    expandedValue += 1
End Sub
#Macro BodyMacro()
Sub ExpandedBody(macroValue As Long)
    macroValue += 1
End Sub
#EndMacro
BodyMacro() ' EXPECT-MODE:BodyMacro
Sub SuppressedMode(suppressedValue As Long) ' EXPECT-MODE-SUPPRESSED:suppressedValue; fblint:disable-line FBL-API-002
    suppressedValue += 1
End Sub
#Line 500 "mode-logical-only.bas"
Sub RemappedMode(mappedValue As Long) ' EXPECT-MODE:mappedValue
    mappedValue += 1
End Sub
#Line 50 "parameter_modes_probe.bas"

Dim numberValue As Long = 4
Dim textValue As String = ""
Dim recordItem As ModeRecord
PairModes(numberValue, textValue)
IncludedModes(numberValue, textValue)
Forwarded(numberValue)
RecordMode(recordItem)
If numberValue <> 4 OrElse textValue <> "pi" OrElse recordItem.item <> 1 Then End 1
Print "modern passing defaults preserved"
' end of parameter_modes_probe.bas
