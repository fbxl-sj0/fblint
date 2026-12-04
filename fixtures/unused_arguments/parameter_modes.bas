' Project: fb-linter unused-argument regression work
' File: parameter_modes.bas
' Purpose: Distinguish real parameter bindings from matching source text.
' Responsibilities: Modes, source-only type queries, defaults and namespaces.
' This file intentionally does NOT suggest removing ABI-significant arguments.
#Lang "fb"

Namespace FirstSpace
    Function work(ByVal unusedSlot As Integer, ByVal liveSlot As Integer) As Integer ' EXPECT-ARG: unusedSlot
        Return liveSlot
    End Function
End Namespace
Namespace SecondSpace
    Function work(ByVal unusedSlot As Integer, ByVal liveSlot As Integer) As Integer ' EXPECT-ARG: unusedSlot
        Return liveSlot + 1
    End Function
End Namespace

Sub unrelatedText(ByVal textOnlySlot As Integer) ' EXPECT-ARG: textOnlySlot
    ' textOnlySlot occurs in a comment, not a bound source use.
    Print "textOnlySlot"
End Sub

Function queryType(ByVal queriedSlot As Integer) As Integer
    Return SizeOf(queriedSlot)
End Function

Function queryLength(ByRef queriedString As Const String) As Integer
    Return Len(queriedString)
End Function

Sub writeValue(ByVal writtenSlot As Integer)
    writtenSlot = 1
    Print 2
End Sub

Sub writeReference(ByRef writtenSlot As Integer)
    writtenSlot = 3
End Sub

Sub referenceMode(ByRef unusedReference As Integer) ' EXPECT-ARG: unusedReference
    Print 4
End Sub

Sub constReferenceMode(ByRef unusedReference As Const String) ' EXPECT-ARG: unusedReference
    Print 5
End Sub

Sub descriptorMode(unusedItems() As Integer) ' EXPECT-ARG: unusedItems
    Print 6
End Sub

Sub optionalMode(ByVal optionalSlot As Integer = 7) ' EXPECT-ARG: optionalSlot
    Print 8
End Sub

Sub underscoreMode(ByVal _intentionalSlot As Integer)
    Print 9
End Sub

Sub configuredMode(ByVal ignored_context As Integer)
    Print 10
End Sub

Sub emptyMode(ByVal stubSlot As Integer)
End Sub

Function emptyFunction(ByVal stubSlot As Integer) As Integer
    ' The compiler's missing-result warning is intentional in this stub test.
End Function

Sub aliasMode Alias "retained_alias"(ByVal requiredSlot As Integer)
    Print 11
End Sub

Sub exportedMode(ByVal requiredSlot As Integer) Export
    Print 12
End Sub

Function callbackMode Cdecl(ByVal requiredSlot As Integer) As Integer
    Return 13
End Function

Sub passCallback(ByVal callbackPointer As Function Cdecl(ByVal As Integer) As Integer)
    Print callbackPointer(14)
End Sub

Function overloadMode Overload(ByVal unusedSlot As Integer) As Integer ' EXPECT-ARG: unusedSlot
    Return 15
End Function

Function overloadMode Overload(ByRef liveSlot As Const String) As Integer
    Return Len(liveSlot)
End Function

#Macro ReadHiddenParameter()
    Print macroSlot
#EndMacro
Sub macroRead(ByVal macroSlot As Integer)
    ReadHiddenParameter()
End Sub

Sub valueString(ByVal unusedString As String) ' EXPECT-ARG: unusedString
    Print 19
End Sub

Sub ordinaryCdecl Cdecl(ByVal ordinarySlot As Integer) ' EXPECT-ARG: ordinarySlot
    Print 35
End Sub

Sub ordinaryStdcall Stdcall(ByVal ordinarySlot As Integer) ' EXPECT-ARG: ordinarySlot
    Print 36
End Sub

Sub varargMode Cdecl(ByVal countSlot As Integer, ...) ' EXPECT-ARG: countSlot
    Print 37
End Sub

Print FirstSpace.work(1, 2), SecondSpace.work(3, 4)
unrelatedText 5
Print queryType(6), queryLength("seven")
writeValue 8
Dim As Integer referenceValue
writeReference referenceValue
referenceMode referenceValue
constReferenceMode "nine"
Dim As Integer items(0 To 1)
descriptorMode items()
optionalMode
underscoreMode 10
configuredMode 11
emptyMode 12
Print emptyFunction(13)
aliasMode 14
exportedMode 15
passCallback @callbackMode
Print overloadMode(16), overloadMode("seventeen")
macroRead 18
valueString "twenty"
ordinaryCdecl 38
ordinaryStdcall 39
varargMode 40, 41
End 0
' end of parameter_modes.bas
