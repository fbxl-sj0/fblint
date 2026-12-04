' Project: fb-linter compiler-owned method policies
' File: fb_linter_override_marker.bi
' Purpose: Recommend an explicit compiler check on actual overriding declarations.
' Responsibilities: Separate resolved overrides from written marker receipts.
' This file intentionally does NOT parse headers, remove VIRTUAL or edit APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_OVERRIDE_MARKER_BI
#Define FB_LINTER_OVERRIDE_MARKER_BI

#Include Once "fb_linter_semantic_producer.bi"

' Qualified owner traversal shares the ancestry policy's bounded formatter.
Const OVERRIDE_MARKER_MAX_WORK As LongInt = 1000000

Function OverrideMarkerCandidate(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .OverrideId = 0 Then Return 0
        Select Case .ProcedureKind
        Case "sub", "function", "property-get", "property-set", "operator"
            Return -1
        Case "destructor"
            Return (Options.OverrideIgnoreDestructors = 0)
        End Select
    End With
    Return 0
End Function

Function OverrideMarkerDeclaration(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt RowIndex = Schema27Find("DCL", LTrim(Str(ContractSymbols(SymbolId).ProcedurePrototypeRowId)))
    If RowIndex < 1 Then Return -1
    Dim As String SourcePath = UCase(Schema27Value(RowIndex, 6))
    Dim As LongInt StartLine = Schema27Number(RowIndex, 7), StartColumn = Schema27Number(RowIndex, 8)
    Dim As LongInt EndLine = Schema27Number(RowIndex, 9), EndColumn = Schema27Number(RowIndex, 10)
    Dim As LongInt EntryIndex = ContractSymbols(SymbolId).FirstDeclaration - 1, ResultIndex = -1
    Do While EntryIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EntryIndex >= ContractDeclarationCount Then Return -1
        With ContractDeclarations(EntryIndex)
            ' A physical body name is not a place where OVERRIDE is legal.
            ' Select a bound name inside the compiler's prototype occurrence,
            ' even when another part of that header came from a macro.
            If UCase(.SourcePath) = SourcePath AndAlso .LineNumber >= StartLine AndAlso .LineNumber <= EndLine Then
                If (.LineNumber <> StartLine OrElse .StartColumn >= StartColumn) AndAlso _
                   (.LineNumber <> EndLine OrElse .EndColumn <= EndColumn) Then ResultIndex = EntryIndex
            End If
            EntryIndex = .NextDeclaration - 1
        End With
    Loop
    Return ResultIndex
End Function

' -------------------------------------------------------------------------
' Complete evidence before any diagnostic is reported
' -------------------------------------------------------------------------

Sub RunOverrideMarkerChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-METH-006", "method") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FblintSemanticAuthoritative = 0 OrElse FblintSemanticAnalyzedFile <> RootPath OrElse _
       FblintSemanticSchemaVersion <> "27" OrElse ContractFactsComplete = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then
        If SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: override marker policy requires validated parser receipts for " + RootPath
        Exit Sub
    End If
    Dim As LongInt OwnerId, BaseId, WorkLeft = OVERRIDE_MARKER_MAX_WORK
    Dim As Integer Complete = -1
    Dim As String Names(Any)
    Dim As LongInt Sites(Any)
    ReDim Names(0 To UBound(ContractSymbols))
    ReDim Sites(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If OverrideMarkerCandidate(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            OwnerId = .OwnerId
            BaseId = .OverrideId
            If .HasWrittenOverrideReceipt = 0 OrElse OwnerId < 1 OrElse _
               OwnerId > UBound(ContractSymbols) OrElse BaseId < 1 OrElse BaseId > UBound(ContractSymbols) Then
                Complete = 0
                Exit For
            End If
            If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               ContractSymbols(BaseId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                Complete = 0
                Exit For
            End If
            If .WrittenOverride Then Continue For
            If AncestorQualifiedName(OwnerId, Names(SymbolId), WorkLeft) = 0 Then
                Complete = 0
                Exit For
            End If
            Select Case .ProcedureKind
            Case "destructor": Names(SymbolId) += ".DESTRUCTOR"
            Case "operator": Names(SymbolId) += ".OPERATOR " + UCase(.OperatorText)
            Case Else: Names(SymbolId) += "." + .NameText
            End Select
            Sites(SymbolId) = OverrideMarkerDeclaration(SymbolId, WorkLeft) + 1
            If WorkLeft < 0 Then
                Complete = 0
                Exit For
            End If
        End With
    Next SymbolId
    If Complete = 0 Then
        ' Absence in an older exporter is not a negative parser observation.
        ' Do not publish a partial root's warnings before discovering a gap.
        If SelectedRuleCount > 0 OrElse WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: incomplete written OVERRIDE receipts for " + RootPath
        Exit Sub
    End If
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(Names(SymbolId)) = 0 Then Continue For
        Dim As LongInt DeclarationIndex = Sites(SymbolId) - 1
        Dim As String MessageText = "override " + Names(SymbolId) + _
            " lacks an explicit OVERRIDE check in its TYPE declaration; review adding the marker without removing VIRTUAL."
        If DeclarationIndex < 0 Then
            DeclarationIndex = ContractSymbols(ContractSymbols(SymbolId).OwnerId).FirstDeclaration - 1
            If DeclarationIndex >= 0 Then MessageText += " The finding is anchored to its owning type."
        End If
        If DeclarationIndex >= 0 Then
            ContractReport RootPath, DeclarationIndex, "FBL-METH-006", "method", MessageText
        Else
            MessageText += " No physical declaration site was exported."
            ContractReportAt RootPath, RootPath, 0, -1, "FBL-METH-006", "method", MessageText
        End If
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_override_marker.bi
