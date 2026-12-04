' Project: fb-linter unused-argument regression work
' File: parameter_included.bi
' Purpose: Locate unused definition parameters in user-owned include files.
' Responsibilities: Included definitions, exact physical sites and suppressions.
' This file intentionally does NOT contain a module entry point.
#Pragma Once

Sub includedWork(ByVal headerSlot As Integer) ' EXPECT-ARG: headerSlot
    Print 29
End Sub

' fblint: disable-next-line FBL-DATA-001 reason: external header contract
Sub includedSuppressed(ByVal headerSlot As Integer)
    Print 30
End Sub
' end of parameter_included.bi
