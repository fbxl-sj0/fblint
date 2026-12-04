' Project: fb-linter parameter-mode fixtures
' File: parameter_modes_legacy.bas
' Purpose: Observe actual legacy defaults before and after OPTION BYVAL.
' Responsibilities: Accepted modes and independent physical formal sites.
' This file intentionally does NOT assume modern type-dependent defaults.
#Lang "fblite"
Sub LegacyReference(firstValue As Long, textValue As String) ' EXPECT-MODE:firstValue EXPECT-MODE:textValue
    firstValue += 1
    textValue += "r"
End Sub
Option ByVal
Sub LegacyValue(secondValue As Long, secondText As String) ' EXPECT-MODE:secondValue EXPECT-MODE:secondText
    secondValue += 1
    secondText += "v"
End Sub
Dim numberValue As Long
Dim textValue As String
LegacyReference(numberValue, textValue)
LegacyValue(numberValue, textValue)
If numberValue <> 1 OrElse textValue <> "r" Then End 1
Print "legacy passing defaults preserved"
' end of parameter_modes_legacy.bas
