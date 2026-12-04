' Project: fb-linter parameter-write fixtures
' File: parameter_writes_probe.bas
' Purpose: Exercise accepted direct writes without relying on parameter spelling.
' Responsibilities: Native destinations, actual defaults, includes and expansions.
' This file intentionally does NOT execute file or interactive input statements.
#Lang "fb"
#Include "parameter_writes_probe.bi"

Sub ReplacePublic(ByVal outputValue As Long) ' EXPECT: outputValue
    outputValue = 7
End Sub

Private Sub CompoundLocal(ByVal amount As Long) ' EXPECT: amount
    amount += 1
End Sub

Sub UseDefault(counter As Long) ' EXPECT: counter
    For counter = 1 To 0
    Next
End Sub

#Macro SetCopy(argument)
    argument = 9
#EndMacro
Sub AcceptedMacro(ByVal result As Long) ' EXPECT: result
    SetCopy(result)
End Sub

Sub ActiveBranch(ByVal enabled As Long) ' EXPECT: enabled
    #If 1
        enabled = 1
    #EndIf
End Sub

Declare Sub Forwarded(ByVal prototypeName As Long)
Sub Forwarded(ByVal bodyName As Long) ' EXPECT: bodyName
    bodyName = 2
End Sub

Sub ReplaceString(ByVal text As String) ' EXPECT: text
    text = "changed"
End Sub
Sub NativeSubstring(ByVal text As String) ' EXPECT: text
    Mid(text, 1, 1) = "x"
End Sub
Sub NativePadding(ByVal text As String) ' EXPECT: text
    LSet text = "left"
    RSet text = "right"
End Sub
Sub NativeRead(ByVal item As Long) ' EXPECT: item
    Read item
End Sub
Sub NativeSwap(ByVal item As Long) ' EXPECT: item
    Dim other As Long
    Swap item, other
End Sub
Sub NativeInput(ByVal item As Long) ' EXPECT: item
    Input #1, item
End Sub
Sub NativeLineInput(ByVal text As String) ' EXPECT: text
    Line Input #1, text
End Sub
Sub NativeGet(ByVal item As Long, ByVal byteCount As Integer) ' EXPECT: item,byteCount
    Get #1,, item,, byteCount
End Sub

#Macro DefineWriter()
Sub GeneratedWriter(ByVal macroInput As Long)
    macroInput = 1
End Sub
#EndMacro
DefineWriter() ' EXPECT-INVOKE

' end of parameter_writes_probe.bas
