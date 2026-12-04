' Project: fb-linter compiler integration
' File: fb_linter_predefined_names.bi
' Purpose: Identify predefined declarations using the selected compiler itself.
' Responsibilities: Cache validated empty-module identities by compiler/context.
' This file intentionally does NOT hardcode predefined names or lint source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Include Once "fb_linter_semantic_cursor.bi"

#Ifndef FB_LINTER_PREDEFINED_NAMES_BI
#Define FB_LINTER_PREDEFINED_NAMES_BI

Type PredefinedNameSymbol
    ClassId As Integer
    OwnerId As LongInt
    NameText As String
    RedefinableConstant As Integer
End Type

' One synchronous lint process owns this cache. It is not shared between
' threads or persisted across runs, so another compiler cannot poison it.
Dim Shared As String PredefinedNameContext, PredefinedNameKeys(Any)
Dim Shared As LongInt PredefinedNameCount

Function PredefinedNameKind(ByVal ClassId As Integer) As Integer
    Select Case ClassId
    Case 2, 5, 8, 9, 10, 11, 12, 13
        ' Constants, macros, namespaces, enums, aggregates, fields and aliases.
        Return -1
    End Select
    Return 0
End Function

Function PredefinedNameKey(ByVal SymbolId As LongInt, Symbols() As PredefinedNameSymbol, _
    ByRef WorkLeft As LongInt) As String
    Dim As String KeyText
    Dim As LongInt Depth
    Do While SymbolId > 0
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(Symbols) OrElse _
           Depth > FBLINT_MAX_SEMANTIC_PATH_DEPTH Then
            WorkLeft = -1
            Return ""
        End If
        With Symbols(SymbolId)
            KeyText += LTrim(Str(.ClassId)) + ":" + .NameText + ":" + _
                LTrim(Str(.RedefinableConstant)) + ";"
            SymbolId = .OwnerId
        End With
    Loop
    Return KeyText
End Function

Function PreparePredefinedNames(ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As String CompilerPath = FblintFindSemanticCompiler(RootPath)
    Dim As String ContextText = CompilerPath + Chr(9) + ContractTargetText + Chr(9) + ContractLanguageText
    Dim As String BasePath, ModelPath, OutputPath, ProbePath, CompilerOutput, LineText
    Dim As String LatestTypes(Any), Fields(0 To 18), SchemaText, TagText
    Dim As LongInt CanonicalIds(Any), SymbolId
    Dim As PredefinedNameSymbol Symbols(Any)
    Dim As Integer FileNumber, Valid, ContextSeen
    Dim As Long CompilerExitCode = -1

    If ContextText = PredefinedNameContext Then Return -1
    PredefinedNameContext = ""
    PredefinedNameCount = 0
    Erase PredefinedNameKeys
    If Len(CompilerPath) = 0 OrElse Len(ContractTargetText) = 0 OrElse Len(ContractLanguageText) = 0 Then Return 0
    If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then Return 0
    ProbePath = BasePath + ".bas"
    FileNumber = FreeFile
    If Open(ProbePath For Output As #FileNumber) <> 0 Then
        FblintDeleteSemanticTemps BasePath, ModelPath, ProbePath, OutputPath
        Return 0
    End If
    Print #FileNumber, "' Project: fb-linter compiler integration"
    Print #FileNumber, "' File: predefined name probe"
    Print #FileNumber, "' Purpose: Export this compiler's predefined identities."
    Print #FileNumber, "' Responsibilities: Supply an empty module in the selected target and dialect."
    Print #FileNumber, "' This file intentionally does NOT add source declarations or execute code."
    Print #FileNumber, "#lang " + Chr(34) + ContractLanguageText + Chr(34)
    Print #FileNumber, "' end of predefined name probe"
    Close #FileNumber
    Valid = FblintLaunchCompiler(CompilerPath, ProbePath, ModelPath, OutputPath, _
        CompilerOutput, CompilerExitCode, 0, ContractTargetText)
    If Valid AndAlso CompilerExitCode = 0 Then Valid = FblintValidateSecondaryMetadata( _
        ModelPath, LatestTypes(), CanonicalIds(), SchemaText, WorkLeft)
    If CompilerExitCode <> 0 Then Valid = 0
    If Valid Then
        FileNumber = FreeFile
        Dim As FblintModelCursor ModelCursor
        If FblintCursorOpen(ModelCursor, ModelPath) = 0 Then
            Valid = 0
        Else
            Do While FblintCursorNext(ModelCursor, LineText) <> 0
                TagText = FblintTsvField(LineText, 0)
                If TagText <> "FBCSEM" AndAlso TagText <> "Q" Then Continue Do
                If Schema20Fields(LineText, Fields(), SchemaText) = 0 Then
                    Valid = 0
                    Exit Do
                End If
                If Fields(0) = "FBCSEM" AndAlso Fields(2) <> FblintSemanticCompilerVersion Then Valid = 0
                If Fields(0) = "Q" Then
                    ContextSeen = -1
                    If ComparablePath(Fields(1)) <> ComparablePath(ProbePath) OrElse _
                       Fields(2) <> ContractTargetText OrElse Fields(4) <> ContractLanguageText Then Valid = 0
                End If
            Loop
            FblintCursorClose ModelCursor
            If ModelCursor.Failed Then Valid = 0
        End If
    End If
    FblintDeleteSemanticTemps BasePath, ModelPath, ProbePath, OutputPath
    If Valid = 0 OrElse ContextSeen = 0 Then Return 0
    ReDim Symbols(0 To UBound(CanonicalIds)) As PredefinedNameSymbol
    ReDim PredefinedNameKeys(0 To UBound(CanonicalIds)) As String
    For SymbolId = 1 To UBound(LatestTypes)
        If SymbolId > UBound(CanonicalIds) Then Exit For
        If Len(LatestTypes(SymbolId)) = 0 OrElse CanonicalIds(SymbolId) <> SymbolId Then Continue For
        If Schema20Fields(LatestTypes(SymbolId), Fields()) = 0 Then Return 0
        With Symbols(SymbolId)
            .ClassId = Schema20ClassId(Fields(3))
            .NameText = UCase(Fields(2))
            .OwnerId = ContractCanonicalId(Fields(8), CanonicalIds())
            ' FBC's predefined TRUE/FALSE can be replaced by source constants.
            ' Such a replacement is a new user binding, not the predefined one.
            If .ClassId = 2 Then .RedefinableConstant = ((ValLng(Fields(12)) And &H100000) <> 0)
        End With
    Next SymbolId
    For SymbolId = 1 To UBound(Symbols)
        If PredefinedNameKind(Symbols(SymbolId).ClassId) = 0 OrElse Len(Symbols(SymbolId).NameText) = 0 Then Continue For
        PredefinedNameKeys(PredefinedNameCount) = PredefinedNameKey(SymbolId, Symbols(), WorkLeft)
        If WorkLeft < 0 Then Return 0
        PredefinedNameCount += 1
    Next SymbolId
    PredefinedNameContext = ContextText
    TraceLog "compiler predefined-name identities accepted: " + LTrim(Str(PredefinedNameCount))
    Return -1
End Function

Function IsPredefinedName(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String KeyText
    Dim As LongInt CurrentId = SymbolId, Depth
    Dim As Integer RedefinableConstant
    If PredefinedNameKind(ContractSymbols(SymbolId).ClassId) = 0 Then Return 0
    Do While CurrentId > 0
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse CurrentId > UBound(ContractSymbols) OrElse Depth > FBLINT_MAX_SEMANTIC_PATH_DEPTH Then
            WorkLeft = -1
            Return 0
        End If
        With ContractSymbols(CurrentId)
            RedefinableConstant = 0
            If .ClassId = 2 Then RedefinableConstant = ((.StatusFlags And &H100000) <> 0)
            KeyText += LTrim(Str(.ClassId)) + ":" + .NameText + ":" + LTrim(Str(RedefinableConstant)) + ";"
            CurrentId = .OwnerId
        End With
    Loop
    For KeyIndex As LongInt = 0 To PredefinedNameCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If PredefinedNameKeys(KeyIndex) = KeyText Then Return -1
    Next KeyIndex
    Return 0
End Function

#EndIf
' end of fb_linter_predefined_names.bi
