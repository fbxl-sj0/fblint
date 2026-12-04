' Project: fb-linter regression tests
' File: test_file_session_semantics.bas
' Purpose: Verify selected runtime calls sharing file-unit and directory state.
' Responsibilities: Local identities, loop dominance, macros and unknown effects.
' This file intentionally does NOT execute enumeration or disk operations.
#Lang "fb"

#Define NextEntry(target) target = Dir()
Declare Sub UnknownEffect()
Declare Function OtherFree CDecl Alias "fb_FileFree"() As Long

Sub UnreservedUnits()
    Dim As Integer firstUnit = FreeFile
    Dim As Integer secondUnit = FreeFile ' EXPECT: FBL-IO-017
    Dim As Long thirdUnit = FreeFile() ' EXPECT: FBL-IO-017
    thirdUnit = FreeFile()
End Sub

Sub ReservedUnits()
    Dim As Integer firstUnit = FreeFile
    Open "fixture.bin" For Binary As firstUnit
    Dim As Integer secondUnit = FreeFile
End Sub

Sub UnknownUnits()
    Dim As Integer firstUnit = FreeFile
    UnknownEffect()
    Dim As Integer secondUnit = FreeFile
End Sub

Sub BranchUnits(ByVal condition As Integer)
    Dim As Integer firstUnit
    If condition Then firstUnit = FreeFile
    Dim As Integer secondUnit = FreeFile
End Sub

Sub UserAliasUnits()
    Dim As Long firstUnit = OtherFree()
    Dim As Long secondUnit = OtherFree()
End Sub

Sub ReplacedSearch()
    Dim As String entryText = Dir("assets/*.dat")
    Do While entryText <> ""
        Dim As String probeText = Dir("settings.ini")
        Print probeText
        entryText = Dir() ' EXPECT: FBL-IO-018
    Loop
End Sub

Sub MacroSearch()
    Dim As String entryText = Dir("maps/*.map")
    Dim As String probeText = Dir("metadata.ini")
    NextEntry(entryText) ' EXPECT: FBL-IO-018
End Sub

Sub EmptyMaskSearch()
    Dim As String entryText = Dir("maps/*.map")
    Dim As String probeText = Dir("metadata.ini")
    entryText = Dir("") ' EXPECT: FBL-IO-018
End Sub

Sub ConsumedReplacement()
    Dim As String entryText = Dir("assets/*.dat")
    Dim As String probeText = Dir("settings/*.ini")
    probeText = Dir()
    entryText = Dir()
End Sub

Sub ConditionalReplacement(ByVal condition As Integer)
    Dim As String entryText = Dir("assets/*.dat")
    Dim As String probeText
    If condition Then probeText = Dir("settings.ini")
    entryText = Dir()
End Sub

Sub UnknownSearch(ByRef mask As String)
    Dim As String entryText = Dir("assets/*.dat")
    Dim As String probeText = Dir(mask)
    entryText = Dir()
End Sub

Sub EscapedSearch()
    Dim As String entryText = Dir("assets/*.dat")
    UnknownEffect()
    Dim As String probeText = Dir("settings.ini")
    entryText = Dir()
End Sub

Sub StandardContinuation()
    Dim As String entryText = Dir("assets/*.dat")
    Dim As Long attributes
    entryText = Dir(attributes)
    entryText = Dir("")
End Sub

Sub ReusedResult()
    Dim As String entryText = Dir("assets/*.dat")
    entryText = "metadata"
    Dim As String probeText = Dir("settings.ini")
    entryText = Dir()
End Sub

Sub NarrowedUnits()
    Dim As Boolean firstUnit = FreeFile
    Dim As Integer secondUnit = FreeFile
End Sub

Sub UnevaluatedCalls()
    Dim As Integer query = SizeOf(FreeFile()) + SizeOf(Dir("*.bas"))
    #If 0
        Dim As Integer firstUnit = FreeFile
        Dim As Integer secondUnit = FreeFile
        Dim As String entryText = Dir("*.bas")
        Dim As String probeText = Dir("*.bi")
        entryText = Dir()
    #EndIf
End Sub
' end of test_file_session_semantics.bas
