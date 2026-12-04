' Project: fb-linter semantic model reader
' File: fb_linter_semantic_includes.bi
' Purpose: Retain compiler-opened source paths for include identity checks.
' Responsibilities: Opened paths, compiler macro names and host-path lookup.
' This file intentionally does NOT infer include sites or evaluate directives.
'
' These tables belong to one validated root-module export. They are reset
' before the next root, including roots that cannot produce a usable model.
' Source-path spelling is retained for reading; keys follow the compiler host,
' not the selected code-generation target's filesystem case rules.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_INCLUDES_BI
#Define FB_LINTER_SEMANTIC_INCLUDES_BI

' FBC's dependency exporter caps the list of opened paths at 5,000.
Const INCLUDE_MAX_DEPENDENCIES As Integer = 5000
Const INCLUDE_DEPENDENCY_HASH_SIZE As Integer = 8191

Type IncludeDependency
    SourcePath As String
    PathKey As String
    HashNext As Integer
End Type

Type IncludeMacroName
    NameText As String
    HashNext As Integer
End Type

Dim Shared IncludeDependencies() As IncludeDependency
Dim Shared IncludeDependencyHeads() As Integer
Dim Shared As Integer IncludeDependencyCount
Dim Shared As Integer IncludeDependenciesComplete
Dim Shared IncludeMacroNames() As IncludeMacroName
Dim Shared IncludeMacroHeads() As Integer
Dim Shared As Integer IncludeMacroNameCount

Function SemanticIncludeRulesEnabled() As Integer
    If Len(Options.RequiredIncludePaths) > 0 AndAlso RuleIsEnabled("FBL-INC-017", "inc") Then Return -1
    If Len(Options.FacadeHeaderPaths) > 0 AndAlso RuleIsEnabled("FBL-INC-018", "inc") Then Return -1
    Return RuleIsEnabled("FBL-INC-002", "inc") OrElse RuleIsEnabled("FBL-INC-011", "inc") OrElse _
        RuleIsEnabled("FBL950", "preprocessor") OrElse _
        ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-INC-003", "inc") OrElse _
         RuleIsEnabled("FBL-INC-004", "inc") OrElse _
         RuleIsEnabled("FBL-INC-012", "inc") OrElse _
         RuleIsEnabled("FBL-INC-013", "inc")))
End Function

Sub ResetSemanticIncludes()
    IncludeDependencyCount = 0
    IncludeDependenciesComplete = 0
    IncludeMacroNameCount = 0
    Erase IncludeDependencies
    Erase IncludeDependencyHeads
    Erase IncludeMacroNames
    Erase IncludeMacroHeads
End Sub

Function IncludeDependencyHash(ByRef PathKey As String) As Integer
    Dim As UInteger HashValue
    For Position As Integer = 1 To Len(PathKey)
        HashValue = ((HashValue * 131u) + CUInt(Asc(PathKey, Position))) Mod _
            CUInt(INCLUDE_DEPENDENCY_HASH_SIZE)
    Next Position
    Return CInt(HashValue)
End Function

Function IncludeCompilerMacroAt(ByRef NameText As String) As Integer
    Dim As Integer EntryIndex
    Dim As Integer VisitedCount
    Dim As String SearchName = UCase(NameText)
    If Len(SearchName) = 0 OrElse UBound(IncludeMacroHeads) < 0 Then Return -1
    EntryIndex = IncludeMacroHeads(IncludeDependencyHash(SearchName)) - 1
    Do While EntryIndex >= 0
        If EntryIndex >= IncludeMacroNameCount Then Return -1
        VisitedCount += 1
        If VisitedCount > IncludeMacroNameCount Then Return -1
        If IncludeMacroNames(EntryIndex).NameText = SearchName Then Return EntryIndex
        EntryIndex = IncludeMacroNames(EntryIndex).HashNext - 1
    Loop
    Return -1
End Function

Function IncludeHostPathKey(ByRef SourcePath As String) As String
    If Len(SourcePath) = 0 OrElse InStr(SourcePath, Chr(0)) > 0 Then Return ""
#Ifdef __FB_WIN32__
    ' The Win32 API expands rooted and drive-relative paths using the host's
    ' current directory. It does not guess a target filesystem or resolve links.
    Dim As ZString * 32768 AbsolutePath
    Dim As DWORD RequiredBytes = GetFullPathNameA(StrPtr(SourcePath), _
        Sizeof(AbsolutePath), @AbsolutePath, Null)
    If RequiredBytes = 0 OrElse RequiredBytes >= Sizeof(AbsolutePath) Then Return ""
    Return ComparablePath(AbsolutePath)
#Else
    ' POSIX backslashes, case and trailing whitespace are significant. This
    ' key removes dot segments without treating them as Windows spellings.
    ' Canonical link identity is checked separately through the opened file.
    Dim As String AbsolutePath = SourcePath
    If Left(AbsolutePath, 1) <> "/" Then AbsolutePath = CurDir + "/" + AbsolutePath
    Dim As String Parts(Any), ResultText = "/"
    ReDim Parts(0 To Len(AbsolutePath))
    Dim As Integer Position = 1, NextSlash, PartCount
    Do
        NextSlash = InStr(Position, AbsolutePath, "/")
        If NextSlash = 0 Then NextSlash = Len(AbsolutePath) + 1
        Dim As String PartText = Mid(AbsolutePath, Position, NextSlash - Position)
        Select Case PartText
        Case "", "."
        Case "..": If PartCount > 0 Then PartCount -= 1
        Case Else: Parts(PartCount) = PartText: PartCount += 1
        End Select
        Position = NextSlash + 1
    Loop While NextSlash <= Len(AbsolutePath)
    For PartIndex As Integer = 0 To PartCount - 1
        If PartIndex > 0 Then ResultText += "/"
        ResultText += Parts(PartIndex)
    Next PartIndex
    Return ResultText
#EndIf
End Function

Function IncludeDependencyAt(ByRef SourcePath As String) As Integer
    Dim As String PathKey = IncludeHostPathKey(SourcePath)
    Dim As Integer EntryIndex
    Dim As Integer VisitedCount
    If Len(PathKey) = 0 OrElse UBound(IncludeDependencyHeads) < 0 Then Return -1
    EntryIndex = IncludeDependencyHeads(IncludeDependencyHash(PathKey)) - 1
    Do While EntryIndex >= 0
        If EntryIndex >= IncludeDependencyCount Then Return -1
        VisitedCount += 1
        If VisitedCount > IncludeDependencyCount Then Return -1
        If IncludeDependencies(EntryIndex).PathKey = PathKey Then Return EntryIndex
        EntryIndex = IncludeDependencies(EntryIndex).HashNext - 1
    Loop
    Return -1
End Function

Function CaptureSemanticIncludes(ByRef ModelPath As String) As Integer
    Dim As FblintModelCursor ModelCursor
    Dim As Integer FileNumber
    Dim As Integer Valid = -1
    Dim As Integer FooterSeen
    Dim As Integer HashSlot
    Dim As Integer NewCapacity
    Dim As String LineText
    Dim As String SourcePath
    Dim As String MacroName

    ResetSemanticIncludes
    ReDim IncludeDependencies(0 To INITIAL_ARRAY_CAPACITY - 1) As IncludeDependency
    ReDim IncludeDependencyHeads(0 To INCLUDE_DEPENDENCY_HASH_SIZE - 1) As Integer
    ReDim IncludeMacroNames(0 To INITIAL_ARRAY_CAPACITY - 1) As IncludeMacroName
    ReDim IncludeMacroHeads(0 To INCLUDE_DEPENDENCY_HASH_SIZE - 1) As Integer
    FileNumber = FreeFile
    If FblintCursorOpen(ModelCursor, ModelPath) = 0 Then Return 0
    Do While FblintCursorNext(ModelCursor, LineText) <> 0
        Select Case FblintTsvField(LineText, 0)
        Case "T"
            If FblintTsvField(LineText, 3) <> "define" Then Continue Do
            If FblintSemanticDecodeField(FblintTsvField(LineText, 2), MacroName) = 0 OrElse _
               Len(MacroName) = 0 OrElse InStr(MacroName, Chr(0)) > 0 Then
                Valid = 0
                Exit Do
            End If
            MacroName = UCase(MacroName)
            If IncludeCompilerMacroAt(MacroName) >= 0 Then Continue Do
            If IncludeMacroNameCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                Valid = 0
                Exit Do
            End If
            If IncludeMacroNameCount > UBound(IncludeMacroNames) Then
                NewCapacity = (UBound(IncludeMacroNames) * 2) + 1
                If NewCapacity >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then _
                    NewCapacity = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES - 1
                ReDim Preserve IncludeMacroNames(0 To NewCapacity) As IncludeMacroName
            End If
            HashSlot = IncludeDependencyHash(MacroName)
            With IncludeMacroNames(IncludeMacroNameCount)
                .NameText = MacroName
                .HashNext = IncludeMacroHeads(HashSlot)
            End With
            IncludeMacroHeads(HashSlot) = IncludeMacroNameCount + 1
            IncludeMacroNameCount += 1
        Case "D"
            If FblintSemanticDecodeField(FblintTsvField(LineText, 1), SourcePath) = 0 OrElse _
               Len(SourcePath) = 0 OrElse InStr(SourcePath, Chr(0)) > 0 Then
                Valid = 0
                Exit Do
            End If
            If IncludeDependencyAt(SourcePath) >= 0 Then Continue Do
            If IncludeDependencyCount >= INCLUDE_MAX_DEPENDENCIES Then
                Valid = 0
                Exit Do
            End If
            If IncludeDependencyCount > UBound(IncludeDependencies) Then
                NewCapacity = (UBound(IncludeDependencies) * 2) + 1
                If NewCapacity >= INCLUDE_MAX_DEPENDENCIES Then _
                    NewCapacity = INCLUDE_MAX_DEPENDENCIES - 1
                ReDim Preserve IncludeDependencies(0 To NewCapacity) As IncludeDependency
            End If
            With IncludeDependencies(IncludeDependencyCount)
                .SourcePath = SourcePath
                .PathKey = IncludeHostPathKey(SourcePath)
                If Len(.PathKey) = 0 Then
                    Valid = 0
                    Exit Do
                End If
                HashSlot = IncludeDependencyHash(.PathKey)
                .HashNext = IncludeDependencyHeads(HashSlot)
            End With
            IncludeDependencyHeads(HashSlot) = IncludeDependencyCount + 1
            IncludeDependencyCount += 1
        Case "END"
            FooterSeen = (FblintTsvField(LineText, 11) = "1")
        End Select
    Loop
    FblintCursorClose ModelCursor
    If Valid = 0 OrElse FooterSeen = 0 Then
        ResetSemanticIncludes
        Return 0
    End If
    If Schema27FactsComplete Then
        Dim As LongInt SourceFileRow = Schema27First("FILE")
        Do While SourceFileRow > 0
            Dim As String CapturedPath = Schema27Value(SourceFileRow, 2)
            If IncludeDependencyAt(CapturedPath) < 0 Then
                ResetSemanticIncludes
                Return 0
            End If
            SourceFileRow = Schema27Rows(SourceFileRow).NextTag
        Loop
    End If
    IncludeDependenciesComplete = -1
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_includes.bi
