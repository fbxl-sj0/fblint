' Project: fb-linter parameter-write fixtures
' File: parameter_writes_legacy.bas
' Purpose: Follow native legacy defaults and explicit OPTION BYVAL.
' Responsibilities: Distinguish scalar/ref defaults and macro-written mode words.
' This file intentionally does NOT apply modern defaults to legacy declarations.
#Lang "fblite"
Sub DefaultReference(inputValue As Long)
    inputValue = 1
End Sub
Sub WrittenValue(ByVal inputValue As Long) ' EXPECT: inputValue
    inputValue = 2
End Sub
Option ByVal
Sub DefaultValue(inputValue As Long) ' EXPECT: inputValue
    inputValue = 3
End Sub
#Define ModeWord ByVal
#Define NameWord generatedName
Sub ExpandedName(ModeWord NameWord As String) ' EXPECT-INVOKE-PARAM: NameWord
    NameWord = "changed"
End Sub
' end of parameter_writes_legacy.bas
