' Project: fb-linter
' File: fb_linter_symbol_policy.bi
' Purpose: Apply independent declaration policies to compiler-owned symbols.
' Responsibilities: Boolean interfaces/fields, identifier policies and scope counts.
' This file intentionally does NOT infer types from spelling, rename APIs,
' combine sibling scopes, or prove that independent flags are invalid states.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SYMBOL_POLICY_BI
#Define FB_LINTER_SYMBOL_POLICY_BI

' Work is shared by one accepted root. Queues and counts own no compiler data.
' ASCII identifier grammar limits each scope's distinct single letters to 26.
Const SYMBOL_POLICY_MAX_WORK As LongInt = 8 * SCHEMA27_ROW_LIMIT
Const SYMBOL_POLICY_MAX_ALLOWANCE_CHARS As Integer = 16384
Const SYMBOL_POLICY_SCOPE_CLASS As Integer = 15
Const SYMBOL_POLICY_NAMESPACE_CLASS As Integer = 8
Const SYMBOL_POLICY_DEFINE_CLASS As Integer = 5
' Exclude lowered ABI storage, descriptors and anonymous/compiler-private data.
Const SYMBOL_POLICY_NON_BINDING_ATTRIBUTES As LongInt = &H01883000 Or _
    FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
    FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
    FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM
' FBC 1.20.4 ast.bi: SCOPEEND closes the canonical scope named by the node.
Const SYMBOL_POLICY_NODE_SCOPE_END As LongInt = 34

Declare Function ParseNonNegativeIntegerOption(ByRef OptionName As String, ByRef ValueText As String) As Integer

' -------------------------------------------------------------------------
' Identifier configuration and compiler-owned names
' -------------------------------------------------------------------------

Function ParseIdentifierThreshold(ByRef OptionName As String, ByRef ValueText As String) As Integer
    Dim As Integer Result = ParseNonNegativeIntegerOption(OptionName, ValueText)
    If Result > 128 Then
        Print "fb-linter: "; OptionName; " exceeds the 128-character identifier bound"
        End 2
    End If
    Return Result
End Function

Sub ValidateIdentifierList(ByRef OptionName As String, ByRef Names As String, ByVal AllowPeriods As Integer = 0)
    Dim As Integer StartPosition = 1, EndPosition, Invalid
    Dim As String ItemText
    If Len(Names) > SYMBOL_POLICY_MAX_ALLOWANCE_CHARS Then Invalid = -1
    Do While Invalid = 0 AndAlso StartPosition <= Len(Names)
        EndPosition = InStr(StartPosition, Names, ";")
        If EndPosition = 0 Then EndPosition = Len(Names) + 1
        ItemText = Trim(Mid(Names, StartPosition, EndPosition - StartPosition))
        If Len(ItemText) Then
            If Len(ItemText) > 128 OrElse ParserIsIdentStart(Left(ItemText, 1)) = 0 Then Invalid = -1
            For Position As Integer = 1 To Len(ItemText)
                If AllowPeriods AndAlso Mid(ItemText, Position, 1) = "." AndAlso _
                   Position > 1 AndAlso Position < Len(ItemText) Then Continue For
                If ParserIsIdentChar(Mid(ItemText, Position, 1)) = 0 Then Invalid = -1
            Next Position
        End If
        StartPosition = EndPosition + 1
    Loop
    If Invalid Then
        Print "fb-linter: "; OptionName; " must be a bounded semicolon-separated identifier list"
        End 2
    End If
End Sub

Sub ValidateShortIdentifiers(ByRef Names As String)
    ValidateIdentifierList "allowed-short-identifiers", Names
End Sub

Function PolicyNormalizeName(ByRef NameText As String, ByVal AllowPeriods As Integer = 0) As Integer
    If Len(NameText) = 0 Then Return 0
    If InStr("%&!#$", Right(NameText, 1)) > 0 Then NameText = Left(NameText, Len(NameText) - 1)
    If Len(NameText) = 0 OrElse ParserIsIdentStart(Left(NameText, 1)) = 0 Then Return 0
    For Position As Integer = 1 To Len(NameText)
        If ParserIsIdentChar(Mid(NameText, Position, 1)) Then Continue For
        If AllowPeriods AndAlso Mid(NameText, Position, 1) = "." AndAlso _
           Position > 1 AndAlso Position < Len(NameText) Then Continue For
        Return 0
    Next Position
    Return -1
End Function

Function PolicyWrittenName(ByVal DeclarationIndex As LongInt, ByRef NameText As String) As Integer
    If MethodDeclarationName(DeclarationIndex, NameText) = 0 Then Return 0
    Return PolicyNormalizeName(NameText, InStr(ContractSymbols( _
        ContractDeclarations(DeclarationIndex).SymbolId).NameText, ".") > 0)
End Function

Function PolicyOrdinaryVariable(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            (.Attributes And SYMBOL_POLICY_NON_BINDING_ATTRIBUTES) = 0)
    End With
End Function

Sub PolicyReportSymbol(ByRef RootPath As String, ByVal SymbolId As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String, ByRef WorkLeft As LongInt)
    Dim As LongInt ReferenceIndex = ContractSymbols(SymbolId).FirstSourceReference - 1
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    Dim As String WrittenName
    If ReferenceIndex >= 0 Then
        With ContractSourceReferences(ReferenceIndex)
            If ContractSourceNameAt(.SourcePath, .LineNumber, .StartColumn, .EndColumn, WrittenName) AndAlso _
               PolicyNormalizeName(WrittenName, InStr(ContractSymbols(SymbolId).NameText, ".") > 0) AndAlso _
               WrittenName = ContractSymbols(SymbolId).NameText Then
                MessageText += " Anchored to its first compiler-bound physical use."
                ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, RuleId, "naming", MessageText
                Exit Sub
            End If
        End With
    End If
    If ContractSymbols(SymbolId).BodyStartLine > 0 Then
        MessageText += " Anchored to its compiler-owned procedure header."
        ContractReportBody RootPath, SymbolId, RuleId, "naming", MessageText
        Exit Sub
    End If
    Do While OwnerId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractSymbols(OwnerId).BodyStartLine > 0 Then
            MessageText += " Anchored to its owning procedure header."
            ContractReportBody RootPath, OwnerId, RuleId, "naming", MessageText
            Exit Sub
        End If
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    MessageText += " The compiler supplied no physical declaration or use range."
    ContractReportAt RootPath, RootPath, 0, 0, RuleId, "naming", MessageText
End Sub

Function PolicyForeign(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        Return ((.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 OrElse Len(.AliasText) > 0)
    End With
End Function

Function PolicyNamedSymbol(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .OriginText = "runtime" OrElse PolicyForeign(SymbolId) Then Return 0
        If (.Attributes And SYMBOL_POLICY_NON_BINDING_ATTRIBUTES) <> 0 Then Return 0
        Select Case .ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR
            ' A real declaration root distinguishes expanded/implicit locals
            ' from compiler-created storage without a source name binding.
            Return (.FirstDeclaration > 0 OrElse .DeclarationRootId > 0)
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM, FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, CONTRACT_SYMBOL_TYPEDEF, _
             SYMBOL_POLICY_NAMESPACE_CLASS, SYMBOL_POLICY_DEFINE_CLASS
            Return -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
            Return (.ProcedureKind = "sub" OrElse .ProcedureKind = "function" OrElse _
                .ProcedureKind = "property-get" OrElse .ProcedureKind = "property-set")
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM
            Return (.OwnerId > 0 AndAlso PolicyForeign(.OwnerId) = 0 AndAlso _
                ContractSymbols(.OwnerId).OriginText <> "runtime")
        End Select
    End With
    Return 0
End Function

Function PolicyCanonicalName(ByVal SymbolId As LongInt, ByRef NameText As String) As Integer
    With ContractSymbols(SymbolId)
        NameText = .NameText
        If Len(NameText) = 0 AndAlso .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
           .HasDeclaredParameterName Then NameText = UCase(.DeclaredParameterName)
    End With
    Return PolicyNormalizeName(NameText, InStr(NameText, ".") > 0)
End Function

Function PolicyInheritedShortName(ByVal SymbolId As LongInt, ByRef NameText As String, _
    ByRef WorkLeft As LongInt) As Integer
    If Options.MinIdentCharsCheckOverrides Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return (.OverrideId > 0)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse .OwnerId < 1 Then Return 0
    End With
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    Dim As LongInt BaseId = ContractSymbols(OwnerId).OverrideId
    Dim As LongInt Slot = ContractSymbols(OwnerId).FirstParameter - 1, BaseParameter
    If BaseId = 0 Then Return 0
    Do While Slot >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot >= ContractParameterCount Then
            WorkLeft = -1
            Return 0
        End If
        If ContractParameters(Slot).SymbolId = SymbolId Then
            BaseParameter = ContractParameterAt(BaseId, ContractParameters(Slot).Ordinal)
            If BaseParameter < 0 Then Return 0
            Dim As LongInt BaseSymbolId = ContractParameters(BaseParameter).SymbolId
            Dim As String CanonicalBaseName
            If PolicyCanonicalName(BaseSymbolId, CanonicalBaseName) AndAlso CanonicalBaseName = NameText Then Return -1
            ' Abstract/prototype-only formal names can be absent from T. A B
            ' declaration still proves the documented name of the same slot.
            Dim As LongInt DeclarationIndex = ContractSymbols(BaseSymbolId).FirstDeclaration - 1
            Dim As String BaseName
            Do While DeclarationIndex >= 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If PolicyWrittenName(DeclarationIndex, BaseName) AndAlso BaseName = NameText Then Return -1
                DeclarationIndex = ContractDeclarations(DeclarationIndex).NextDeclaration - 1
            Loop
            Return 0
        End If
        Slot = ContractParameters(Slot).NextParameter - 1
    Loop
    Return 0
End Function

Function PolicyNameInList(ByRef NameText As String, ByRef Names As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer StartPosition = 1, EndPosition
    Dim As String ItemText
    Do While StartPosition <= Len(Names)
        EndPosition = InStr(StartPosition, Names, ";")
        If EndPosition = 0 Then EndPosition = Len(Names) + 1
        ItemText = UCase(Trim(Mid(Names, StartPosition, EndPosition - StartPosition)))
        WorkLeft -= Len(ItemText) + 1
        If WorkLeft < 0 Then Return 0
        If ItemText = NameText Then Return -1
        StartPosition = EndPosition + 1
    Loop
    Return 0
End Function

Function PolicyAllowedName(ByRef NameText As String, ByRef WorkLeft As LongInt) As Integer
    Return PolicyNameInList(NameText, Options.AllowedShortIdentifiers, WorkLeft)
End Function

' -------------------------------------------------------------------------
' Boolean interface and aggregate policies
' -------------------------------------------------------------------------

Sub PolicyCheckBooleanParameters(ByRef RootPath As String, ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Count, ParameterId
    Dim As String MessageText, SignatureText
    With ContractSymbols(ProcedureId)
        If .ProcedureKind = "procedure-pointer" OrElse .OverrideId > 0 OrElse PolicyForeign(ProcedureId) Then Exit Sub
        If .FirstDeclaration = 0 Then
            Select Case .ProcedureKind
            Case "constructor", "destructor", "operator"
                If .BodyStartLine = 0 AndAlso (.OwnerId = 0 OrElse ContractSymbols(.OwnerId).FirstDeclaration = 0) Then Exit Sub
            Case Else
                Exit Sub
            End Select
        End If
    End With
    Do While ParameterIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ParameterIndex >= ContractParameterCount Then
            WorkLeft = -1
            Exit Sub
        End If
        ParameterId = ContractParameters(ParameterIndex).SymbolId
        If Len(SignatureText) Then SignatureText = ", " + SignatureText
        SignatureText += ContractParameters(ParameterIndex).ModeText + " " + _
            ContractSymbols(ParameterId).TypeText
        If ContractParameters(ParameterIndex).ModeText <> "bydesc" AndAlso _
           ContractParameters(ParameterIndex).ModeText <> "vararg" AndAlso _
           (ContractSymbols(ParameterId).DataTypeId And &H1FF) = 1 Then Count += 1
        ParameterIndex = ContractParameters(ParameterIndex).NextParameter - 1
    Loop
    If Count <= Options.MaxBooleanParameters Then Exit Sub
    MessageText = "procedure has " + LTrim(Str(Count)) + _
        " compiler-confirmed scalar Boolean parameters, exceeding the configured limit of " + _
        LTrim(Str(Options.MaxBooleanParameters)) + _
        "; consider a named option type, enum, or separate operations."
    If ContractSymbols(ProcedureId).FirstDeclaration > 0 Then
        DispatchReportDeclaration RootPath, ProcedureId, "FBL-API-005", MessageText, "api"
    ElseIf ContractSymbols(ProcedureId).BodyStartLine > 0 Then
        ContractReportBody RootPath, ProcedureId, "FBL-API-005", "api", MessageText
    Else
        ' Special-member prototypes have no name binding. Keep overloads
        ' distinct at the honest owning-type anchor, including their types.
        MessageText += " Signature: " + ContractSymbols(ProcedureId).ProcedureKind + "(" + SignatureText + ")."
        DispatchReportDeclaration RootPath, ProcedureId, "FBL-API-005", MessageText, "api"
    End If
End Sub

Sub PolicyCheckBooleanFields(ByRef RootPath As String, ByVal TypeId As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt FieldId = ContractSymbols(TypeId).FirstField, Count
    Dim As String MessageText
    With ContractSymbols(TypeId)
        If .IsUnion OrElse .PackingAlignment > 0 OrElse .FirstDeclaration = 0 OrElse PolicyForeign(TypeId) Then Exit Sub
    End With
    Do While FieldId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Exit Sub
        End If
        With ContractSymbols(FieldId)
            If .OwnerId = TypeId AndAlso .ArrayRank = 0 AndAlso _
               (.DataTypeId And &H1FF) = 1 Then Count += 1
            FieldId = .NextField
        End With
    Loop
    If Count <= Options.MaxBooleanFields Then Exit Sub
    MessageText = "type has " + LTrim(Str(Count)) + _
        " direct compiler-confirmed scalar Boolean fields, exceeding the configured limit of " + _
        LTrim(Str(Options.MaxBooleanFields)) + _
        "; review whether an enum or explicit state model would express the permitted combinations."
    DispatchReportDeclaration RootPath, TypeId, "FBL-DECL-025", MessageText, "decl"
End Sub

' -------------------------------------------------------------------------
' Identifier length and lexical-scope policies
' -------------------------------------------------------------------------


Sub PolicyCheckSingleLetterScopes(ByRef RootPath As String, ByRef WorkLeft As LongInt)
    Dim As LongInt ScopeSlots(Any), ScopeIds(Any), Anchors(Any), Ends(Any), Earliest(Any, Any), ParameterVariables(Any)
    Dim As LongInt ScopeCount, OwnerId, Slot, NodeId, DeclarationIndex, LetterIndex, CurrentId, Count
    Dim As UInteger NamesMask, OwnMask, ParentMask
    Dim As String NameText
    ReDim ScopeSlots(0 To UBound(ContractSymbols)) As LongInt
    ReDim ParameterVariables(0 To UBound(ContractSymbols)) As LongInt
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        With ContractParameters(ParameterIndex)
            ParameterVariables(.SymbolId) = .VariableId
        End With
    Next ParameterIndex
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If ContractSymbols(SymbolId).ClassId = SYMBOL_POLICY_SCOPE_CLASS OrElse _
           ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            ScopeCount += 1
            ScopeSlots(SymbolId) = ScopeCount
        End If
    Next SymbolId
    ReDim ScopeIds(0 To ScopeCount) As LongInt
    ReDim Anchors(0 To ScopeCount) As LongInt
    ReDim Ends(0 To ScopeCount) As LongInt
    ReDim Earliest(0 To ScopeCount, 0 To 25) As LongInt
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If ScopeSlots(SymbolId) > 0 Then ScopeIds(ScopeSlots(SymbolId)) = SymbolId
    Next SymbolId
    For NodeId = 1 To UBound(ContractNodes)
        If ContractNodes(NodeId).ClassId <> SYMBOL_POLICY_NODE_SCOPE_END Then Continue For
        OwnerId = ContractNodes(NodeId).SymbolId
        If OwnerId > 0 AndAlso ScopeSlots(OwnerId) > 0 Then Ends(ScopeSlots(OwnerId)) = NodeId
    Next NodeId
    For DeclarationIndex = 0 To ContractDeclarationCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With ContractSymbols(ContractDeclarations(DeclarationIndex).SymbolId)
            If .OriginText <> "source" OrElse PolicyForeign(ContractDeclarations(DeclarationIndex).SymbolId) Then Continue For
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Continue For
            If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM)) <> 0 Then Continue For
            OwnerId = .OwnerId
            NodeId = .DeclarationRootId
        End With
        If OwnerId < 1 OrElse ScopeSlots(OwnerId) = 0 Then Continue For
        If PolicyWrittenName(DeclarationIndex, NameText) = 0 OrElse Len(NameText) <> 1 Then Continue For
        If ContractSymbols(ContractDeclarations(DeclarationIndex).SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            ' A prototype can document a different name from the definition.
            ' Only the actual body binding contributes to a local scope.
            Slot = ParameterVariables(ContractDeclarations(DeclarationIndex).SymbolId)
            If Slot < 1 OrElse NameText <> ContractSymbols(Slot).NameText Then Continue For
            With ContractDeclarations(DeclarationIndex)
                If ComparablePath(.SourcePath) <> ComparablePath(ContractSymbols(OwnerId).BodySourcePath) OrElse _
                   .LineNumber < ContractSymbols(OwnerId).BodyStartLine OrElse _
                   .LineNumber > ContractSymbols(OwnerId).BodyEndLine Then Continue For
            End With
        End If
        LetterIndex = Asc(NameText) - Asc("A")
        If LetterIndex < 0 OrElse LetterIndex > 25 Then Continue For
        Slot = ScopeSlots(OwnerId)
        If NodeId = 0 AndAlso ContractSymbols(ContractDeclarations(DeclarationIndex).SymbolId).ClassId <> _
            FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            RecordAnalysisFailure "fb-linter: single-letter scope analysis lacks declaration order for " + NameText + " in " + RootPath
            Continue For
        End If
        ' Store root+1: zero means absent, one is a formal visible on entry.
        If Earliest(Slot, LetterIndex) = 0 OrElse NodeId + 1 < Earliest(Slot, LetterIndex) Then
            Earliest(Slot, LetterIndex) = NodeId + 1
            If Anchors(Slot) = 0 Then Anchors(Slot) = DeclarationIndex + 1
        End If
    Next DeclarationIndex
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If PolicyOrdinaryVariable(SymbolId) = 0 OrElse PolicyForeign(SymbolId) Then Continue For
        With ContractSymbols(SymbolId)
            If .FirstDeclaration > 0 OrElse .DeclarationRootId = 0 Then Continue For
            OwnerId = .OwnerId
            NodeId = .DeclarationRootId
            NameText = .NameText
        End With
        If OwnerId < 1 OrElse ScopeSlots(OwnerId) = 0 OrElse Len(NameText) <> 1 Then Continue For
        LetterIndex = Asc(NameText) - Asc("A")
        If LetterIndex < 0 OrElse LetterIndex > 25 Then Continue For
        Slot = ScopeSlots(OwnerId)
        If Earliest(Slot, LetterIndex) = 0 OrElse NodeId + 1 < Earliest(Slot, LetterIndex) Then
            Earliest(Slot, LetterIndex) = NodeId + 1
            If Anchors(Slot) = 0 Then Anchors(Slot) = -SymbolId
        End If
    Next SymbolId
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt SymbolId = ContractParameters(ParameterIndex).VariableId
        If SymbolId < 1 Then Continue For
        OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse ScopeSlots(OwnerId) = 0 OrElse ContractSymbols(OwnerId).BodyStartLine = 0 Then Continue For
        NameText = ContractSymbols(SymbolId).NameText
        If Len(NameText) <> 1 Then Continue For
        LetterIndex = Asc(NameText) - Asc("A")
        If LetterIndex < 0 OrElse LetterIndex > 25 Then Continue For
        Slot = ScopeSlots(OwnerId)
        Earliest(Slot, LetterIndex) = 1
        If Anchors(Slot) = 0 Then Anchors(Slot) = -SymbolId
    Next ParameterIndex
    For ScopeIndex As LongInt = 1 To ScopeCount
        If Anchors(ScopeIndex) = 0 Then Continue For
        OwnerId = ScopeIds(ScopeIndex)
        If ContractSymbols(OwnerId).ClassId = SYMBOL_POLICY_SCOPE_CLASS AndAlso Ends(ScopeIndex) = 0 Then
            RecordAnalysisFailure "fb-linter: single-letter scope analysis lacks scope closure for " + RootPath
            Continue For
        End If
        NamesMask = 0
        OwnMask = 0
        ParentMask = 0
        CurrentId = OwnerId
        Do While CurrentId > 0
            WorkLeft -= 26
            If WorkLeft < 0 OrElse CurrentId > UBound(ScopeSlots) Then
                WorkLeft = -1
                Exit Sub
            End If
            Slot = ScopeSlots(CurrentId)
            If Slot = 0 Then Exit Do
            For Letter As Integer = 0 To 25
                NodeId = Earliest(Slot, Letter)
                If NodeId > 0 AndAlso (Ends(ScopeIndex) = 0 OrElse NodeId - 1 < Ends(ScopeIndex)) Then
                    NamesMask Or= CUInt(1) Shl Letter
                    If Slot = ScopeIndex Then
                        OwnMask Or= CUInt(1) Shl Letter
                    Else
                        ParentMask Or= CUInt(1) Shl Letter
                    End If
                End If
            Next Letter
            CurrentId = ContractSymbols(CurrentId).OwnerId
        Loop
        ' A wholly shadowing inner scope adds no new name to remember.
        If (OwnMask And Not ParentMask) = 0 Then Continue For
        Count = 0
        For Letter As Integer = 0 To 25
            If (NamesMask And (CUInt(1) Shl Letter)) <> 0 Then Count += 1
        Next Letter
        If Count <= Options.MaxSingleCharNames Then Continue For
        Dim As String MessageText = LTrim(Str(Count)) + _
            " distinct single-letter bindings in this compiler-defined lexical scope exceed the configured limit of " + _
            LTrim(Str(Options.MaxSingleCharNames)) + "; consider descriptive names."
        If Anchors(ScopeIndex) > 0 Then
            ContractReport RootPath, Anchors(ScopeIndex) - 1, "FBL-NAME-007", "naming", MessageText
        Else
            PolicyReportSymbol RootPath, -Anchors(ScopeIndex), "FBL-NAME-007", MessageText, WorkLeft
        End If
    Next ScopeIndex
End Sub

Function PolicyUnderscoreDigitName(ByRef NameText As String) As Integer
    If Len(NameText) = 0 Then Return 0
    For Position As Integer = 1 To Len(NameText)
        If InStr("_0123456789", Mid(NameText, Position, 1)) = 0 Then Return 0
    Next Position
    Return -1
End Function

Sub PolicyCheckImplicitUnderscoreNames(ByRef RootPath As String, ByRef WorkLeft As LongInt)
    Dim As LongInt SymbolId, ParameterId, DeclarationIndex
    Dim As String NameText, MessageText
    ' Bindings cover encoded roots and included declarations alike. This pass
    ' owns physical reports when contracts are available; the old style pass
    ' remains the fallback rather than reporting the same root a second time.
    For DeclarationIndex = 0 To ContractDeclarationCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        SymbolId = ContractDeclarations(DeclarationIndex).SymbolId
        ' This policy checks variable/parameter bindings, not arbitrary
        ' declaration names. Constants, fields and procedures share the
        ' same declaration table but belong to different naming policies.
        If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Continue For
        If PolicyWrittenName(DeclarationIndex, NameText) = 0 OrElse _
           PolicyUnderscoreDigitName(NameText) = 0 Then Continue For
        MessageText = "Identifier '" + NameText + "' contains only underscores and digits; use a descriptive name."
        ContractReport RootPath, DeclarationIndex, "FBL-NAME-004", "naming", MessageText
    Next DeclarationIndex
    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With ContractSymbols(SymbolId)
            If .FirstDeclaration > 0 OrElse .DeclarationRootId = 0 OrElse _
               PolicyOrdinaryVariable(SymbolId) = 0 Then Continue For
            NameText = .NameText
        End With
        If PolicyUnderscoreDigitName(NameText) = 0 Then Continue For
        MessageText = "Identifier '" + NameText + "' contains only underscores and digits; use a descriptive name."
        PolicyReportSymbol RootPath, SymbolId, "FBL-NAME-004", MessageText, WorkLeft
    Next SymbolId
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        ParameterId = ContractParameters(ParameterIndex).SymbolId
        SymbolId = ContractParameters(ParameterIndex).VariableId
        If SymbolId < 1 OrElse ContractSymbols(ParameterId).FirstDeclaration > 0 Then Continue For
        NameText = ContractSymbols(SymbolId).NameText
        If PolicyUnderscoreDigitName(NameText) = 0 Then Continue For
        MessageText = "Identifier '" + NameText + "' contains only underscores and digits; use a descriptive name."
        PolicyReportSymbol RootPath, SymbolId, "FBL-NAME-004", MessageText, WorkLeft
    Next ParameterIndex
End Sub


' -------------------------------------------------------------------------
' Configured variable-name policy and root dispatch
' -------------------------------------------------------------------------


Sub RunSymbolPolicyChecks(ByRef RootPath As String)
    Dim As LongInt WorkLeft = SYMBOL_POLICY_MAX_WORK
    Dim As Integer PolicyChecks = (Options.Profile = "style" OrElse SelectedRuleCount > 0)
    If SemanticSymbolPolicyRulesEnabled() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" Then Continue For
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-005", "api") Then
                PolicyCheckBooleanParameters RootPath, SymbolId, WorkLeft
            ElseIf (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) AndAlso _
                SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-025", "decl") Then
                PolicyCheckBooleanFields RootPath, SymbolId, WorkLeft
            End If
        End With
    Next SymbolId
    If PolicyChecks AndAlso RuleIsEnabled("FBL-NAME-007", "naming") Then PolicyCheckSingleLetterScopes RootPath, WorkLeft
    If PolicyChecks AndAlso RuleIsEnabled("FBL-NAME-004", "naming") Then PolicyCheckImplicitUnderscoreNames RootPath, WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: symbol policy analysis exceeded its work/ownership bound for " + RootPath
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_symbol_policy.bi
