' Project: fb-linter parameter-loop policy
' File: parameter_loops_probe.bas
' Purpose: Separate counter reuse and scoped argument hiding from ordinary writes.
' Responsibilities: Accepted native loops, distinct scopes and macro origins.
' This file intentionally does NOT modify calling conventions or invoke input.
#Lang "fb"

Sub DirectCounter(ByVal position As Long)
    For position = 1 To 0 ' EXPECT: position
    Next position
End Sub

Sub LocalCounter(ByVal position As Long)
    For position As Long = 1 To 0 ' EXPECT: position
        Print position
    Next position
    Print position
End Sub

Sub RefLocalCounter(ByRef position As Long)
    For position As Long = 1 To 0 ' EXPECT: position
        Print position
    Next position
    Print position
End Sub

Sub OrdinaryWrite(ByVal position As Long)
    position = 5
End Sub

#Macro WrittenCounter(counter)
    For counter = 1 To 0
    Next counter
#EndMacro

Sub MacroCounter(ByVal coordinate As Long)
    WrittenCounter(coordinate) ' EXPECT-INVOKE: WrittenCounter
End Sub

Sub PointerCounter(ByVal cursor As Long Ptr)
    For cursor = 0 To 0 ' EXPECT: cursor
    Next cursor
End Sub

' end of parameter_loops_probe.bas
