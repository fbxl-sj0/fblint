' Project: fb-linter compiler-owned API policies
' File: fb_linter_property_rules.bi
' Purpose: Diagnose public setters with no corresponding public read interface.
' Responsibilities: Actual accessor owners, index contracts and honest sites.
' This file intentionally does NOT invent getters or resolve custom conversions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_PROPERTY_RULES_BI
#Define FB_LINTER_PROPERTY_RULES_BI

#Include Once "fb_linter_semantic_producer.bi"

Const PROPERTY_MAX_WORK As LongInt = 1000000

' -------------------------------------------------------------------------
' Accessor identity and index contracts
' -------------------------------------------------------------------------

Function PropertyIsAccessor(ByVal SymbolId As LongInt, ByRef KindText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .ProcedureKind <> KindText OrElse .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        Return (ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT)
    End With
End Function

Function PropertyBucket(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt HashValue = ContractSymbols(SymbolId).OwnerId Mod METHOD_HASH_SIZE
    For Position As Integer = 1 To Len(ContractSymbols(SymbolId).NameText)
        HashValue = (HashValue * 33 + Asc(ContractSymbols(SymbolId).NameText, Position)) Mod METHOD_HASH_SIZE
    Next Position
    Return CInt(HashValue)
End Function

Function PropertySameIndex(ByVal FirstId As LongInt, ByVal SecondId As LongInt) As Integer
    If ContractSymbols(FirstId).ExplicitCount <> ContractSymbols(SecondId).ExplicitCount Then Return 0
    If ContractSymbols(FirstId).ExplicitCount = 1 Then Return -1
    Dim As LongInt FirstSlot = ContractParameterAt(FirstId, 0)
    Dim As LongInt SecondSlot = ContractParameterAt(SecondId, 0)
    If FirstSlot < 0 OrElse SecondSlot < 0 Then Return 0
    Dim As LongInt FirstParameter = ContractParameters(FirstSlot).SymbolId
    Dim As LongInt SecondParameter = ContractParameters(SecondSlot).SymbolId
    Return (ContractSymbols(FirstParameter).DataTypeId = ContractSymbols(SecondParameter).DataTypeId AndAlso _
        ContractSymbols(FirstParameter).SubTypeId = ContractSymbols(SecondParameter).SubTypeId AndAlso _
        ContractParameters(FirstSlot).ModeText = ContractParameters(SecondSlot).ModeText AndAlso _
        ContractParameters(FirstSlot).DescriptorRank = ContractParameters(SecondSlot).DescriptorRank)
End Function

Function PropertyStringType(ByVal DataTypeId As LongInt) As Integer
    ' FBC 1.20.4 symb.bi: CHAR/WCHAR/STRING/FIXSTR/USTRING. These codes
    ' are used only after the known-producer gate, never inferred from spelling.
    Select Case DataTypeId
    Case 4, 7, 17, 18, 26: Return -1
    End Select
    Return 0
End Function

Function PropertyIndexMayRead(ByVal SetterId As LongInt, ByVal GetterId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 Then Return -1
    If ContractSymbols(GetterId).ExplicitCount <> ContractSymbols(SetterId).ExplicitCount - 1 Then Return 0
    If ContractSymbols(GetterId).ExplicitCount = 0 Then Return -1
    Dim As LongInt SetterSlot = ContractParameterAt(SetterId, 0)
    Dim As LongInt GetterSlot = ContractParameterAt(GetterId, 0)
    If SetterSlot < 0 OrElse GetterSlot < 0 Then
        ContractFactsComplete = 0
        Return -1
    End If
    Dim As LongInt SetterParameter = ContractParameters(SetterSlot).SymbolId
    Dim As LongInt GetterParameter = ContractParameters(GetterSlot).SymbolId
    Dim As LongInt SetterType = ContractSymbols(SetterParameter).DataTypeId
    Dim As LongInt GetterType = ContractSymbols(GetterParameter).DataTypeId

    If (ContractParameters(SetterSlot).ModeText = "bydesc") <> _
       (ContractParameters(GetterSlot).ModeText = "bydesc") Then Return 0
    If ContractParameters(SetterSlot).ModeText = "bydesc" Then
        If ContractParameters(SetterSlot).DescriptorRank > 0 AndAlso _
           ContractParameters(GetterSlot).DescriptorRank > 0 AndAlso _
           ContractParameters(SetterSlot).DescriptorRank <> ContractParameters(GetterSlot).DescriptorRank Then Return 0
        ' Descriptor element conversions are not scalar argument conversions.
        Return ((SetterType And Not FBLINT_SEMANTIC_DATATYPE_CONST) = _
            (GetterType And Not FBLINT_SEMANTIC_DATATYPE_CONST) AndAlso _
            ContractSymbols(SetterParameter).SubTypeId = ContractSymbols(GetterParameter).SubTypeId)
    End If

    ' Matching scalar contracts and builtin numeric/string conversions cannot
    ' prove a missing read interface. The setter's final VALUE type and the
    ' getter's return type need not agree: a property may deliberately convert.
    SetterType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
    GetterType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
    If SetterType = GetterType AndAlso _
       ContractSymbols(SetterParameter).SubTypeId = ContractSymbols(GetterParameter).SubTypeId Then Return -1
    ' FBC's five low datatype bits identify the base type. Pointers, UDTs,
    ' callbacks and other complex contracts require actual overload/conversion
    ' evidence. Stay quiet rather than declare a potentially readable API bad.
    If SetterType > 31 OrElse GetterType > 31 OrElse SetterType = 20 OrElse GetterType = 20 Then Return -1
    Dim As Integer SetterString = PropertyStringType(SetterType)
    Dim As Integer GetterString = PropertyStringType(GetterType)
    Dim As Integer SetterNumeric = (SetterType >= 1 AndAlso SetterType <= 16 AndAlso SetterString = 0)
    Dim As Integer GetterNumeric = (GetterType >= 1 AndAlso GetterType <= 16 AndAlso GetterString = 0)
    If SetterString AndAlso GetterString Then Return -1
    If SetterNumeric AndAlso GetterNumeric Then Return -1
    If (SetterString AndAlso GetterNumeric) OrElse (SetterNumeric AndAlso GetterString) Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Reporting and root-local indexes
' -------------------------------------------------------------------------

Function PropertyDeclaration(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt EntryIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    Dim As LongInt Visits, Result = -1
    Do While EntryIndex >= 0
        Visits += 1
        If EntryIndex >= ContractDeclarationCount OrElse Visits > ContractDeclarationCount Then Return -1
        Result = EntryIndex
        EntryIndex = ContractDeclarations(EntryIndex).NextDeclaration - 1
    Loop
    ' Prefer the original prototype to a later body. B is already validated;
    ' encoded source and expansions are not subjected to an ASCII name test.
    Return Result
End Function

Sub PropertyReport(ByRef RootPath As String, ByVal SetterId As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt OwnerId = ContractSymbols(SetterId).OwnerId
    Dim As LongInt DeclarationIndex = PropertyDeclaration(SetterId)
    Dim As String QualifiedName, IndexText = "non-indexed"
    If AncestorQualifiedName(SetterId, QualifiedName, WorkLeft) = 0 Then
        ContractFactsComplete = 0
        Exit Sub
    End If
    If ContractSymbols(SetterId).ExplicitCount = 2 Then
        Dim As LongInt Slot = ContractParameterAt(SetterId, 0)
        If Slot < 0 Then
            ContractFactsComplete = 0
            Exit Sub
        End If
        IndexText = ContractParameters(Slot).ModeText + " " + ContractSymbols(ContractParameters(Slot).SymbolId).TypeText
        If ContractParameters(Slot).ModeText = "bydesc" Then _
            IndexText += " rank " + LTrim(Str(ContractParameters(Slot).DescriptorRank))
    End If
    Dim As String MessageText = "public property " + QualifiedName + " has a setter but no public getter for its " + _
        IndexText + " read interface; consider a readable property or an explicitly named action method."
    If DeclarationIndex < 0 Then
        DeclarationIndex = PropertyDeclaration(OwnerId)
        If DeclarationIndex >= 0 Then MessageText += " The finding is anchored to its owning type."
    End If
    If DeclarationIndex >= 0 Then
        ContractReport RootPath, DeclarationIndex, "FBL-API-019", "api", MessageText
    Else
        MessageText += " No physical declaration site was exported."
        ContractReportAt RootPath, RootPath, 0, -1, "FBL-API-019", "api", MessageText
    End If
End Sub

Sub RunPropertyPolicyChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-API-019", "api") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FblintSemanticAuthoritative = 0 OrElse FblintSemanticAnalyzedFile <> RootPath OrElse _
       FblintSemanticSchemaVersion <> "27" OrElse ContractFactsComplete = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then
        If SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: property API policy requires validated schema 27 accessor contracts for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Heads(0 To METHOD_HASH_SIZE - 1), Reported(0 To METHOD_HASH_SIZE - 1)
    Dim As LongInt NextGetters(Any), NextReports(Any)
    Dim As LongInt SymbolId, CandidateId, WorkLeft = PROPERTY_MAX_WORK
    Dim As Integer Bucket, MayRead, AlreadyReported
    ReDim NextGetters(0 To UBound(ContractSymbols)) As LongInt
    ReDim NextReports(0 To UBound(ContractSymbols)) As LongInt
    ' A property is a member, not a global procedure. Missing ownership or an
    ' impossible caller-slot count is missing evidence, not an empty API.
    ' Validate before reporting, so a damaged getter cannot become a warning
    ' about a healthy setter elsewhere in the same property group.
    For SymbolId = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" Then Continue For
            If .ProcedureKind <> "property-get" AndAlso .ProcedureKind <> "property-set" Then Continue For
            Dim As Integer ValidAccessor = -1
            If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then
                ValidAccessor = 0
            ElseIf ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                ValidAccessor = 0
            End If
            If .ProcedureKind = "property-get" Then
                If .ExplicitCount < 0 OrElse .ExplicitCount > 1 Then ValidAccessor = 0
            Else
                If .ExplicitCount < 1 OrElse .ExplicitCount > 2 Then ValidAccessor = 0
            End If
            If ValidAccessor = 0 Then
                ContractFactsComplete = 0
                If SelectedRuleCount > 0 Then _
                    RecordAnalysisFailure "fb-linter: incomplete property ownership/signature for " + RootPath
                Exit Sub
            End If
        End With
    Next SymbolId
    For SymbolId = 1 To UBound(ContractSymbols)
        If PropertyIsAccessor(SymbolId, "property-get") = 0 OrElse _
           ContractSymbols(SymbolId).VisibilityText <> "public" Then Continue For
        Bucket = PropertyBucket(SymbolId)
        NextGetters(SymbolId) = Heads(Bucket)
        Heads(Bucket) = SymbolId
    Next SymbolId
    For SymbolId = 1 To UBound(ContractSymbols)
        If PropertyIsAccessor(SymbolId, "property-set") = 0 OrElse _
           ContractSymbols(SymbolId).VisibilityText <> "public" Then Continue For
        If ContractSymbols(SymbolId).ExplicitCount < 1 OrElse ContractSymbols(SymbolId).ExplicitCount > 2 Then
            ContractFactsComplete = 0
            Exit For
        End If
        Bucket = PropertyBucket(SymbolId)
        CandidateId = Heads(Bucket)
        MayRead = 0
        Do While CandidateId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            With ContractSymbols(CandidateId)
                ' A derived setter hides the base property group. FBC does
                ' not fall back to a base getter; actual owner/name identities
                ' must match. Unmodified inherited APIs are checked once at
                ' their defining owner, not redundantly on every descendant.
                If .OwnerId = ContractSymbols(SymbolId).OwnerId AndAlso _
                   .NameText = ContractSymbols(SymbolId).NameText Then
                    If PropertyIndexMayRead(SymbolId, CandidateId, WorkLeft) Then
                        MayRead = -1
                        Exit Do
                    End If
                End If
            End With
            CandidateId = NextGetters(CandidateId)
        Loop
        If WorkLeft < 0 OrElse ContractFactsComplete = 0 Then Exit For
        If MayRead Then Continue For
        CandidateId = Reported(Bucket)
        AlreadyReported = 0
        Do While CandidateId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            With ContractSymbols(CandidateId)
                If .OwnerId = ContractSymbols(SymbolId).OwnerId AndAlso .NameText = ContractSymbols(SymbolId).NameText AndAlso _
                   PropertySameIndex(SymbolId, CandidateId) Then
                    AlreadyReported = -1
                    Exit Do
                End If
            End With
            CandidateId = NextReports(CandidateId)
        Loop
        If WorkLeft < 0 Then Exit For
        If AlreadyReported Then Continue For
        PropertyReport RootPath, SymbolId, WorkLeft
        NextReports(SymbolId) = Reported(Bucket)
        Reported(Bucket) = SymbolId
    Next SymbolId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: property API work limit exceeded for " + RootPath
End Sub

#EndIf
' end of fb_linter_property_rules.bi
