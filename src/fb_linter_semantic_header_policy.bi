' Project: fb-linter compiler source policy reader
' File: fb_linter_semantic_header_policy.bi
' Purpose: Validate accepted once, library and namespace import observations.
' Responsibilities: Per-source closure counts, capabilities and canonical inputs.
' This file intentionally does NOT parse directives or infer include guards.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_HEADER_POLICY_BI
#Define FB_LINTER_SEMANTIC_HEADER_POLICY_BI

Const HEADER_LIBRARY_PREFIX As String = "header-library:"
Const HEADER_IMPORT_PREFIX As String = "header-import:"
Type SourceHeaderPolicy
    PropertyRow As LongInt
    OnceFlag As Integer
    LibraryCount As LongInt
    ImportCount As LongInt
End Type

Function IndexSourceHeaderPolicies(Policies() As SourceHeaderPolicy) As Integer
    ReDim Policies(0 To Schema27RowCount)
    Dim As Long Libraries(), Imports(), ImportSources()
    ReDim Libraries(0 To Schema27RowCount), Imports(0 To Schema27RowCount), ImportSources(0 To Schema27RowCount)
    Dim As LongInt Identities()
    Dim As Long NextIdentity(), IdentityHeads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim Identities(0 To Schema27RowCount), NextIdentity(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, Len("header-policy:")) = "header-policy:" OrElse _
           Left(Key, Len(HEADER_LIBRARY_PREFIX)) = HEADER_LIBRARY_PREFIX OrElse _
           Left(Key, Len(HEADER_IMPORT_PREFIX)) = HEADER_IMPORT_PREFIX Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As Integer IsPolicy = (Left(Key, Len("header-policy:")) = "header-policy:")
            Dim As Integer IsImport = (Left(Key, Len(HEADER_IMPORT_PREFIX)) = HEADER_IMPORT_PREFIX)
            Dim As LongInt SourceId
            If AssignmentInputDecimal(IIf(IsPolicy, Mid(Key, Len("header-policy:") + 1), FblintTsvField(Payload, 0)), 1, SourceId) = 0 Then Return 0
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
            If SourceRow = 0 OrElse OwnerRow = 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", Schema27Value(SourceRow, 4), "source-header-policy-inputs"), 3) <> "available" OrElse _
               FblintTsvFieldCount(Payload) <> IIf(IsPolicy, 3, IIf(IsImport, 2, 4)) Then Return 0
            If IsPolicy Then
                With Policies(SourceRow)
                    If .PropertyRow > 0 OrElse Schema20Flag(FblintTsvField(Payload, 0)) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 1), 0, .LibraryCount) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, .ImportCount) = 0 Then Return 0
                    .PropertyRow = RowIndex: .OnceFlag = (FblintTsvField(Payload, 0) = "1")
                End With
            ElseIf IsImport Then
                Dim As LongInt StatementId, RecipientId
                If AssignmentInputDecimal(Mid(Key, Len(HEADER_IMPORT_PREFIX) + 1), 1, StatementId) = 0 OrElse _
                   AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, RecipientId) = 0 Then Return 0
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
                Dim As LongInt RecipientRow = Schema27Subject("symbol", LTrim(Str(RecipientId)))
                If StatementRow = 0 OrElse RecipientRow = 0 OrElse _
                   Schema27Value(StatementRow, 5) <> LTrim(Str(SourceId)) OrElse _
                   Schema27Number(RecipientRow, 3) <> 8 OrElse _
                   Schema27Rows(RecipientRow).ModuleOrdinal <> Schema27Rows(SourceRow).ModuleOrdinal OrElse _
                   ImportSources(StatementRow) > 0 Then Return 0
                ImportSources(StatementRow) = CLng(SourceRow): Imports(SourceRow) += 1
            Else
                Dim As LongInt Identity, BranchId
                Dim As String DecodedValue
                If Len(Key) > 64 OrElse AssignmentInputDecimal(Mid(Key, Len(HEADER_LIBRARY_PREFIX) + 1), 1, Identity) = 0 OrElse _
                   Schema20Choice(FblintTsvField(Payload, 1), "|inclib|libpath|") = 0 OrElse _
                   FblintSemanticDecodeField(FblintTsvField(Payload, 2), DecodedValue) = 0 OrElse InStr(DecodedValue, Chr(0)) OrElse _
                   AssignmentInputDecimal(FblintTsvField(Payload, 3), 0, BranchId) = 0 Then Return 0
                Dim As Integer Bucket = Schema27Bucket(LTrim(Str(Identity)))
                Dim As Long EarlierRow = IdentityHeads(Bucket)
                Do While EarlierRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    If Identities(EarlierRow) = Identity Then Return 0
                    EarlierRow = NextIdentity(EarlierRow)
                Loop
                Identities(RowIndex) = Identity: NextIdentity(RowIndex) = IdentityHeads(Bucket): IdentityHeads(Bucket) = CLng(RowIndex)
                If BranchId > 0 Then
                    Dim As LongInt BranchRow = Schema27Find("PPB", LTrim(Str(BranchId)))
                    If BranchRow = 0 OrElse Schema27Rows(BranchRow).ModuleOrdinal <> Schema27Rows(SourceRow).ModuleOrdinal Then Return 0
                End If
                Libraries(SourceRow) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "namespace-import" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(StatementRow, 5))
            If SourceRow = 0 Then Return 0
            If Schema27Value(Schema27Find("CAP", Schema27Value(SourceRow, 4), "source-header-policy-inputs"), 3) = "available" Then
                If ImportSources(StatementRow) <> SourceRow Then Return 0
                ImportSources(StatementRow) = 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Index As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse ImportSources(Index) > 0 Then Return 0
    Next Index
    RowIndex = Schema27First("SRC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("CAP", Schema27Value(RowIndex, 4), "source-header-policy-inputs"), 3) = "available" Then
            With Policies(RowIndex)
                If .PropertyRow = 0 OrElse .LibraryCount <> Libraries(RowIndex) OrElse .ImportCount <> Imports(RowIndex) Then Return 0
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateSourceHeaderPolicies() As Integer
    Dim As SourceHeaderPolicy Policies()
    Return IndexSourceHeaderPolicies(Policies())
End Function

#EndIf
' end of fb_linter_semantic_header_policy.bi
