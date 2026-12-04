' Project: fb-linter native declaration infrastructure
' File: fb_linter_native_macro_formals.bi
' Purpose: Retain generated formal definitions without invented physical spans.
' Responsibilities: Counted signatures, definition ownership and invocation sites.
' This file intentionally does NOT parse macro text or offer signature edits.

#Ifndef FB_LINTER_NATIVE_MACRO_FORMALS_BI
#Define FB_LINTER_NATIVE_MACRO_FORMALS_BI
#Include Once "fb_linter_native_declaration_inputs.bi"

Private Function NativeMacroFormalDefinitions(Definitions() As UByte, Parameters() As UByte, DefinitionIds() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Definitions(0 To UBound(ContractSymbols)), Parameters(0 To UBound(ContractSymbols))
    ReDim DefinitionIds(0 To UBound(ContractSymbols))
    Dim As NativeDeclarationGroup Groups()
    Dim As NativeDeclarationInput Inputs()
    Dim As LongInt GroupCount, InputCount, DefinitionOwners()
    ReDim DefinitionOwners(0 To Schema27RowCount)
    If IndexNativeDeclarations(Groups(), GroupCount, Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "generated formal signature coverage is incomplete"
        Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "generated formal definition budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 3), Len("procedure-typing-input:")) = "procedure-typing-input:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If FblintTsvField(Payload, 1) = "definition" Then
                Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
                Dim As LongInt StatementRow = Schema27Find("ST", FblintTsvField(Payload, 0))
                If ProcedureId < 1 OrElse StatementRow < 1 Then
                    FailureText = "generated formal definition ownership is unavailable": Return 0
                End If
                If DefinitionOwners(StatementRow) <> 0 AndAlso DefinitionOwners(StatementRow) <> ProcedureId Then
                    FailureText = "generated formal definition ownership conflicts": Return 0
                End If
                DefinitionOwners(StatementRow) = ProcedureId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "generated formal group budget exceeded": Return 0
        With Groups(Slot)
            If .KindText <> "signature" Then Continue For
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(.OwnerRow, 1))
            If ProcedureId < 1 OrElse DefinitionOwners(.StatementRow) <> ProcedureId Then Continue For
            If Definitions(ProcedureId) = 255 Then FailureText = "generated formal definition count overflow": Return 0
            Definitions(ProcedureId) += 1
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "generated formal membership budget exceeded": Return 0
                Dim As LongInt RawId = Schema27Number(Inputs(.Offset + Ordinal).SymbolRow, 1)
                Dim As LongInt ParameterId = EnumCanonicalSymbolId(RawId)
                If ParameterId < 1 OrElse ContractSymbols(ParameterId).OwnerId <> ProcedureId Then
                    FailureText = "generated formal membership contradicts its definition": Return 0
                End If
                If Parameters(ParameterId) = 255 Then FailureText = "generated formal membership count overflow": Return 0
                Parameters(ParameterId) += 1
                If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(RawId)), "formal-span-kind"), 4) = "generated" Then _
                    DefinitionIds(ParameterId) = RawId
            Next Ordinal
        End With
    Next Slot
    Return -1
End Function

Private Function NativeMacroFormalSite(ByVal ParameterId As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String ParameterText = LTrim(Str(ParameterId))
    Dim As LongInt NameRow = Schema27Find("MR", "symbol", ParameterText, "formal-name")
    Dim As LongInt StartRow = Schema27Find("MR", "symbol", ParameterText, "formal-start")
    Dim As LongInt ExpansionId = Schema27Number(NameRow, 3), Visits, LocationRow
    If ExpansionId < 1 OrElse ExpansionId <> Schema27Number(StartRow, 3) Then
        FailureText = "generated formal invocation ownership is unavailable": Return 0
    End If
    Do While ExpansionId > 0
        WorkLeft -= 1: Visits += 1
        Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(ExpansionId)))
        If WorkLeft < 0 OrElse Visits > Schema27Count("MI") OrElse InvocationRow < 1 OrElse _
           Schema27Value(InvocationRow, 7) <> "normal" Then
            FailureText = "generated formal invocation ancestry is invalid": Return 0
        End If
        Dim As LongInt Candidate = Schema27Find("LOC", "macro-attempt", LTrim(Str(ExpansionId)), "name")
        If Candidate > 0 AndAlso Schema27Value(Candidate, 11) = "mapped" Then LocationRow = Candidate
        ExpansionId = Schema27Number(InvocationRow, 2)
    Loop
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If LocationRow < 1 OrElse FileRow < 1 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "generated formal physical invocation is unavailable": Return 0
    End If
    Site.NameText = Schema27Value(Schema27Find("K", "symbol", ParameterText, "declaration-name"), 4)
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

#EndIf
' end of fb_linter_native_macro_formals.bi
