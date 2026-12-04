' Project: fb-linter parameter-mode fixtures
' File: parameter_modes_probe.bi
' Purpose: Exercise original included definition formals.
' Responsibilities: Independent physical name sites on the same header line.
' This file intentionally does NOT declare foreign callbacks or alter defaults.
Sub IncludedModes(headerNumber As Long, headerText As String) ' EXPECT-MODE:headerNumber EXPECT-MODE:headerText
    headerNumber += 1
    headerText += "i"
End Sub
' end of parameter_modes_probe.bi
