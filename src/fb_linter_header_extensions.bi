' Project: fb-linter physical header policies
' File: fb_linter_header_extensions.bi
' Purpose: Share configured physical header suffix handling.
' Responsibilities: Bounded suffix lists and case-insensitive physical paths.
' This file intentionally does NOT infer include ownership or logical filenames.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_HEADER_EXTENSIONS_BI
#Define FB_LINTER_HEADER_EXTENSIONS_BI

' Empty entries explicitly select extensionless files. These are suffixes,
' not paths or wildcard patterns; logical #LINE names are never consulted.
Function ParseHeaderExtensions(ByVal Text As String, ByVal OptionName As String) As String
    If Len(Text) > 4096 Then
        Print "fb-linter: " + OptionName + " exceeds 4096 bytes."
        End 2
    End If
    Dim As String Result, Part
    Dim As Integer StartAt = 1
    For Position As Integer = 1 To Len(Text) + 1
        If Position <= Len(Text) AndAlso Mid(Text, Position, 1) <> ";" Then Continue For
        Part = LCase(Trim(Mid(Text, StartAt, Position - StartAt)))
        If Left(Part, 1) = "." Then Part = Mid(Part, 2)
        If Len(Part) > 64 Then
            Print "fb-linter: " + OptionName + " contains an oversized suffix."
            End 2
        End If
        For Index As Integer = 1 To Len(Part)
            Dim As Integer Code = Asc(Part, Index)
            If (Code >= Asc("a") AndAlso Code <= Asc("z")) OrElse _
               (Code >= Asc("0") AndAlso Code <= Asc("9")) OrElse InStr("_-+", Chr(Code)) Then Continue For
            Print "fb-linter: " + OptionName + " requires semicolon-separated file suffixes."
            End 2
        Next Index
        If StartAt > 1 Then Result += ";"
        Result += Part: StartAt = Position + 1
    Next Position
    Return Result
End Function

Function HeaderPathHasExtension(ByRef Path As String, ByRef Extensions As String) As Integer
    Dim As Integer LastSeparator, LastDot
    For Position As Integer = 1 To Len(Path)
        Select Case Mid(Path, Position, 1)
        Case "/", Chr(92)
            LastSeparator = Position: LastDot = 0
        Case "."
            LastDot = Position
        End Select
    Next Position
    Dim As String ExtensionText
    If LastDot > LastSeparator Then ExtensionText = LCase(Mid(Path, LastDot + 1))
    Return InStr(";" + Extensions + ";", ";" + ExtensionText + ";") > 0
End Function

#EndIf
' end of fb_linter_header_extensions.bi
