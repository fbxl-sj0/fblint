' Project: fb-linter regression tests
' File: test_semantic_metadata.bas
' Purpose: Exercise the production metadata validators without rule scaffolding.
' Responsibilities: Check acceptance, contract retention and owned-array reset.
' This file intentionally does NOT implement a second semantic-model parser.
'
' Ownership: The validator owns its input handle. This test closes its separate
' projection-check handle on every exit path. Its local output arrays must be
' empty after a rejected model.

#Lang "fb"

' The runner supplies the production storage limits as compiler definitions.
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = FBLINT_TEST_MODEL_IDENTITY_LIMIT
Const FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS As LongInt = FBLINT_TEST_EXPRESSION_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const DECIMAL_RADIX As Integer = 10

' These are the same symbol classes and allocation seed used by the reader.
Const INITIAL_ARRAY_CAPACITY As Integer = FBLINT_TEST_ARRAY_CAPACITY
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = FBLINT_TEST_PROC_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = FBLINT_TEST_FIELD_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = FBLINT_TEST_VARIABLE_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = FBLINT_TEST_CONSTANT_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = FBLINT_TEST_ENUM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = FBLINT_TEST_STRUCT_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS As LongInt = FBLINT_TEST_CLASS_CLASS
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As LongInt = FBLINT_TEST_DATATYPE_ENUM
Const FBLINT_SEMANTIC_NODE_CLASS_VAR As LongInt = FBLINT_TEST_VAR_CLASS
Const FBLINT_SEMANTIC_PROC_ATTRIB_METHOD As LongInt = FBLINT_TEST_METHOD_ATTRIB
Type MetadataTestOptions
    Profile As String
    BadBuiltins As String
    BannedApis As String
    ' The real retention selector also reads the configured API policy switches.
    DisallowedFields As String
    DisallowedMethods As String
    DisallowedMacros As String
    DisallowedTypes As String
    DummyVariableRegex As String
    ExtendedBannedApis As String
    DuplicateCodeMinStatements As Integer
    EnableQbCompat As Integer
    EnableLibrary As Integer
    SignificantDropTypes As String
    RequiredIncludes As String
    RequiredIncludePaths As String
    RestrictedIncludeRoots As String
    DeprecatedArguments As String
    DeprecatedTypes As String
    IdentifierNamePatterns As String
    PreferredIncludes As String
    DeclarationOrder As String
    FacadeHeaderPaths As String
End Type
Dim Shared Options As MetadataTestOptions
Dim Shared As Integer SelectedRuleCount
Function RuleIsEnabled(ByRef RuleId As String, ByRef Category As String) As Integer
    Return -1
End Function

' Retention selectors share the CLI target predicates. This reader-only test
' has no portable or embedded policy and uses the default desktop context.
Function PortableRulesEnabled() As Integer
    Return 0
End Function
Function EmbeddedRulesEnabled() As Integer
    Return 0
End Function
Function TargetInList(ByRef Targets As String) As Integer
    Return 0
End Function
Function TargetLacksProcessSupport() As Integer
    Return 0
End Function
Function TargetLacksTcpSupport() As Integer
    Return 0
End Function
Function TargetLacksThreadSupport() As Integer
    Return 0
End Function
Function TargetHasLimitedFilesystem() As Integer
    Return 0
End Function
Function TargetIsNotDesktopGraphics() As Integer
    Return 0
End Function

' Production diagnostics use the centralized trace helper. This standalone
' reader test intentionally discards trace text while retaining that boundary.
Sub TraceLog(ByRef Message As String)
End Sub

#Include Once "test_fixture_semantic_timing.bi"
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_semantic_contracts.bi"

Function SemanticCFormatRulesEnabled() As Integer
    Return 0
End Function
Function SemanticTemporaryConstructionEnabled() As Integer
    Return 0
End Function
Function SemanticExplicitConstructorEnabled() As Integer
    Return 0
End Function

Function TestSemanticIdentityBounds() As Integer
    Dim As Schema20Identity Identities()
    ReDim Identities(0 To 63, 0 To 2) As Schema20Identity
    Dim As String IdentityText = LTrim(Str(FBLINT_MAX_SEMANTIC_SYMBOL_TYPES + 1))
    If Schema20Reference("symbol", IdentityText, 0, Identities()) <> 0 Then Return 0
    IdentityText = LTrim(Str(FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES + 1))
    If Schema20Reference("node", IdentityText, 0, Identities()) <> 0 OrElse _
       Schema20Reference("expression", IdentityText, 0, Identities()) <> 0 Then Return 0
    ' Identity and retained-span budgets are separate production limits. Symbol
    ' and node domains can now share a bound; do not assume one is smaller.
    ' Use the existing small allocation for positive controls instead of
    ' allocating millions of identities merely to test a range predicate.
    IdentityText = "63"
    If Schema20Reference("node", IdentityText, 0, Identities()) = 0 OrElse _
       Schema20Reference("expression", IdentityText, 0, Identities()) = 0 OrElse _
       Schema20Reference("symbol", IdentityText, 0, Identities()) = 0 Then Return 0
    If FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS < 1 OrElse _
       FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then Return 0
    Return -1
End Function

' Validate retained facts independently of diagnostic messages. Both models
' use the same written constants, but the compiler selects enum storage width.
Function MetadataEnumFacts(ByVal ExpectedBytes As LongInt) As Integer
    Dim As LongInt SymbolId
    Dim As LongInt WideId
    Dim As LongInt ExternalId
    Dim As LongInt EnumId
    Dim As String ExpectedWideValue = "signed:4294967298"
    If ExpectedBytes = 4 Then ExpectedWideValue = "signed:2"
    For SymbolId = 1 To UBound(ContractSymbols)
        Select Case ContractSymbols(SymbolId).NameText
        Case "WIDEFIRST": WideId = SymbolId
        Case "EXTERNALFIRST": ExternalId = SymbolId
        End Select
    Next SymbolId
    If WideId < 1 OrElse ExternalId < 1 OrElse ContractEnumBytes <> ExpectedBytes Then Return 0
    EnumId = ContractSymbols(WideId).SubTypeId
    If EnumId < 1 OrElse EnumId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(EnumId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse _
       ContractSymbols(EnumId).EnumElementCount <> 3 OrElse _
       ContractSymbols(WideId).OwnerId <> EnumId OrElse _
       ContractSymbols(WideId).ConstantKey <> ExpectedWideValue Then Return 0
    EnumId = ContractSymbols(ExternalId).SubTypeId
    If EnumId < 1 OrElse EnumId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(EnumId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse _
       ContractSymbols(EnumId).EnumElementCount <> 3 OrElse _
       ContractSymbols(ExternalId).OwnerId = EnumId OrElse _
       ContractSymbols(ExternalId).OwnerId <> ContractSymbols(EnumId).OwnerId OrElse _
       ContractSymbols(ExternalId).ConstantKey <> "signed:6" Then Return 0
    Return -1
End Function

Dim As String ModelPath = Command(1)
Dim As String Expected = Command(2)
Dim As String LatestTypes()
Dim As LongInt CanonicalIds()
Dim As Integer Accepted
Dim As Integer FileNumber
Dim As String LineText
Dim As String Projected
Dim As String TagText
Dim As LongInt ProcedureId
Dim As LongInt ReceiverId
Dim As LongInt BodyVariableId
Dim As LongInt RetainedId, TargetId
Dim As String PropertyText
Dim As Integer ReferenceSeen(Any)

If Len(ModelPath) = 0 OrElse (Expected <> "valid" AndAlso Expected <> "invalid") Then
    If ModelPath = "--test-semantic-identity-bounds" Then
        If TestSemanticIdentityBounds() = 0 Then End 1
        Print "Semantic identity bounds passed."
        End 0
    End If
    Print "Usage: metadata.exe model.semantic valid|invalid"
    End 2
End If
Dim As String SchemaVersion
FileNumber = FreeFile
If Open(ModelPath For Input As #FileNumber) <> 0 Then End 2
If Eof(FileNumber) = 0 Then Line Input #FileNumber, LineText
Close #FileNumber
SchemaVersion = FblintTsvField(LineText, 1)
If SchemaVersion = "27" Then
    Accepted = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
Else
    Accepted = FblintValidateSchema20Metadata(ModelPath, LatestTypes(), CanonicalIds())
End If
If (Accepted <> 0) <> (Expected = "valid") Then
    Print "Unexpected model acceptance: "; ModelPath
    End 1
End If
If Accepted = 0 AndAlso (UBound(LatestTypes) >= 0 OrElse UBound(CanonicalIds) >= 0) Then
    Print "Rejected model retained partial metadata: "; ModelPath
    End 1
End If
If Accepted <> 0 Then
    Options.Profile = "strict"
    If CaptureSemanticContracts(ModelPath, LatestTypes(), CanonicalIds(), SchemaVersion) = 0 OrElse _
       ContractFactsComplete = 0 OrElse UBound(ContractSymbols) < 0 Then
        Print "Accepted model did not retain contract facts: "; ModelPath
        End 1
    End If
    ' Snapshot capacity and retired identity capacity can grow independently.
    For SymbolId As LongInt = 1 To UBound(LatestTypes)
        If SymbolId > UBound(CanonicalIds) Then Exit For
        If CanonicalIds(SymbolId) <> SymbolId OrElse Len(LatestTypes(SymbolId)) = 0 Then Continue For
        If SymbolId > UBound(ContractSymbols) Then
            Print "Contract snapshot lost a live symbol: "; ModelPath
            End 1
        End If
        Dim As String ExpectedFields(0 To 18)
        If Schema20Fields(LatestTypes(SymbolId), ExpectedFields()) = 0 Then End 1
        If ContractSymbols(SymbolId).AliasText <> ExpectedFields(15) OrElse _
           ContractSymbols(SymbolId).IsUnion <> (ExpectedFields(3) = "union") Then
            Print "Symbol policy metadata lost alias or aggregate kind: "; ModelPath
            End 1
        End If
    Next SymbolId
    ReDim ReferenceSeen(0 To UBound(ContractSymbols)) As Integer
    For ProcedureId = 1 To UBound(ContractSymbols)
        ReceiverId = ContractSymbols(ProcedureId).ReceiverParameterId
        BodyVariableId = ContractSymbols(ProcedureId).ReceiverVariableId
        If ReceiverId = 0 Then
            If BodyVariableId <> 0 Then End 1
            Continue For
        End If
        If ReceiverId > UBound(ContractSymbols) OrElse _
           ContractSymbols(ReceiverId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           ContractSymbols(ReceiverId).OwnerId <> ProcedureId Then
            Print "Receiver lost its canonical formal owner: "; ModelPath
            End 1
        End If
        If BodyVariableId > 0 Then
            If BodyVariableId > UBound(ContractSymbols) OrElse _
               ContractSymbols(BodyVariableId).OwnerId <> ProcedureId Then
                Print "Receiver body storage lost its canonical owner: "; ModelPath
                End 1
            End If
        End If
    Next ProcedureId
    If Command(3) = "enums" OrElse Command(3) = "enums-win32" Then
        Dim As LongInt ExpectedEnumBytes = 8
        If Command(3) = "enums-win32" Then ExpectedEnumBytes = 4
        If MetadataEnumFacts(ExpectedEnumBytes) = 0 Then
            Print "Enum retention lost exact values, owners, typed operations or target width: "; ModelPath
            End 1
        End If
    End If
    FileNumber = FreeFile
    If Open(ModelPath For Input As #FileNumber) <> 0 Then End 2
    Do While Eof(FileNumber) = 0
        Line Input #FileNumber, LineText
        Projected = Schema20ProjectRecord(LineText, LatestTypes(), CanonicalIds())
        TagText = FblintTsvField(LineText, 0)
        If Len(Projected) = 0 OrElse FblintTsvFieldCount(Projected) <> FblintTsvFieldCount(LineText) Then
            Print "Projection changed record boundaries: "; ModelPath
            Close #FileNumber
            End 1
        End If
        If TagText = "N" AndAlso FblintTsvField(LineText, 5) = "-1" Then
            If FblintTsvField(Projected, 5) <> "0" Then
                Print "AST absence sentinel was not projected: "; ModelPath
                Close #FileNumber
                End 1
            End If
        End If
        If TagText = "E" AndAlso FblintTsvField(LineText, 8) = "5" Then
            If FblintTsvField(Projected, 9) <> FblintTsvField(LineText, 9) Then
                Print "Conversion sentinel changed: "; ModelPath
                Close #FileNumber
                End 1
            End If
        End If
        ' Check the actual retention pass against every accepted wire fact,
        ' not a second set of hand-written fixture IDs.
        If TagText = "N" AndAlso FblintTsvField(LineText, 3) <> "root" Then
            RetainedId = ValLng(FblintTsvField(LineText, 1))
            If ContractNodes(RetainedId).ParentId <> ValLng(FblintTsvField(LineText, 2)) Then End 1
        ElseIf TagText = "K" AndAlso FblintTsvField(LineText, 1) = "symbol" AndAlso _
            FblintTsvField(LineText, 3) = "packing-alignment" Then
            RetainedId = ValLng(FblintTsvField(Projected, 2))
            If ContractSymbols(RetainedId).PackingAlignment <> ValLng(FblintTsvField(LineText, 4)) Then End 1
        ElseIf TagText = "K" AndAlso FblintTsvField(LineText, 1) = "node" Then
            RetainedId = ValLng(FblintTsvField(LineText, 2))
            PropertyText = FblintTsvField(LineText, 3)
            Select Case PropertyText
            Case "byte-offset"
                If ContractNodes(RetainedId).ByteOffset <> ValLng(FblintTsvField(LineText, 4)) Then End 1
            Case "branch-kind"
                If ContractNodes(RetainedId).BranchKind <> FblintTsvField(LineText, 4) Then End 1
            Case "passing-mode"
                If ContractNodes(RetainedId).ArgumentMode <> FblintTsvField(LineText, 4) Then End 1
            Case "inverse-branch"
                If ContractNodes(RetainedId).InverseBranch <> (FblintTsvField(LineText, 4) = "1") Then End 1
            End Select
        ElseIf TagText = "G" Then
            Dim As String ParameterFields(0 To 18)
            If Schema20Fields(LineText, ParameterFields()) = 0 Then End 1
            Dim As LongInt ParameterOwner = ContractCanonicalId(ParameterFields(1), CanonicalIds())
            Dim As LongInt ParameterSymbol = ContractCanonicalId(ParameterFields(2), CanonicalIds())
            Dim As LongInt ActualVariable = ContractCanonicalId(ParameterFields(7), CanonicalIds())
            If ParameterFields(8) = "1" Then
                If ContractSymbols(ParameterOwner).ReceiverParameterId <> ParameterSymbol Then End 1
                If ActualVariable > 0 AndAlso ContractSymbols(ParameterOwner).ReceiverVariableId <> ActualVariable Then End 1
            Else
                Dim As LongInt ParameterSlot = ContractParameterAt(ParameterOwner, ValLng(ParameterFields(3)))
                If ParameterSlot < 0 Then End 1
                With ContractParameters(ParameterSlot)
                    If .SymbolId <> ParameterSymbol OrElse .ModeText <> ParameterFields(4) OrElse _
                       .OptionalFlag <> (ParameterFields(5) = "1") OrElse .DescriptorRank <> ValLng(ParameterFields(6)) Then End 1
                    If ActualVariable > 0 AndAlso .VariableId <> ActualVariable Then End 1
                End With
            End If
        ElseIf TagText = "Q" Then
            If ContractTargetText <> FblintTsvField(LineText, 2) OrElse _
               ContractLanguageText <> FblintTsvField(LineText, 4) Then
                Print "Contract context lost its compiler target or dialect: "; ModelPath
                End 1
            End If
        ElseIf TagText = "B" AndAlso FblintTsvField(LineText, 2) = "reference" AndAlso _
               FblintTsvField(LineText, 3) = "1" Then
            Dim As String ReferenceFields(0 To 18)
            If Schema20Fields(LineText, ReferenceFields()) = 0 Then End 1
            If ReferenceFields(5) <> ReferenceFields(7) Then Continue Do
            RetainedId = ContractCanonicalId(ReferenceFields(1), CanonicalIds())
            If RetainedId < 1 OrElse ReferenceSeen(RetainedId) Then Continue Do
            ReferenceSeen(RetainedId) = -1
            TargetId = ContractSymbols(RetainedId).FirstSourceReference - 1
            If TargetId < 0 OrElse TargetId >= ContractSourceReferenceCount Then End 1
            With ContractSourceReferences(TargetId)
                If .SymbolId <> RetainedId OrElse .SourcePath <> ReferenceFields(4) OrElse _
                   .LineNumber <> ValLng(ReferenceFields(5)) OrElse _
                   .StartColumn <> ValLng(ReferenceFields(6)) OrElse .EndColumn <> ValLng(ReferenceFields(8)) Then
                    Print "First physical reference lost its compiler binding: "; ModelPath
                    End 1
                End If
            End With
        ElseIf TagText = "H" AndAlso FblintTsvField(LineText, 3) = "symbol" Then
            RetainedId = ValLng(FblintTsvField(Projected, 2))
            TargetId = ValLng(FblintTsvField(Projected, 4))
            PropertyText = FblintTsvField(LineText, 5)
            If FblintTsvField(LineText, 1) = "node" Then
                If PropertyText = "branch-target" AndAlso ContractNodes(RetainedId).BranchTargetId <> TargetId Then End 1
                If PropertyText = "static-target" AndAlso ContractNodes(RetainedId).StaticTargetId <> TargetId Then End 1
            ElseIf FblintTsvField(LineText, 1) = "symbol" AndAlso PropertyText = "virtual-table" Then
                If ContractSymbols(RetainedId).VirtualTableId <> TargetId Then End 1
            End If
        End If
    Loop
    Close #FileNumber
    ResetSemanticContracts
    If ContractFactsComplete <> 0 OrElse ContractParameterCount <> 0 OrElse _
       ContractDeclarationCount <> 0 OrElse UBound(ContractSymbols) >= 0 OrElse _
       UBound(ContractParameters) >= 0 OrElse UBound(ContractDeclarations) >= 0 OrElse _
       UBound(ContractNodes) >= 0 OrElse ContractEnumBytes <> 0 OrElse _
       ContractSourceReferenceCount <> 0 OrElse UBound(ContractSourceReferences) >= 0 OrElse _
       Len(ContractTargetText) <> 0 OrElse Len(ContractLanguageText) <> 0 Then
        Print "Contract reset retained owned facts: "; ModelPath
        End 1
    End If
End If
End 0

' end of test_semantic_metadata.bas
