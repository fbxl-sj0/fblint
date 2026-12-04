' Project: fb-linter compiler procedure inputs
' File: fb_linter_procedure_inputs.bi
' Purpose: Validate original named procedure typing and visibility choices.
' Responsibilities: Occurrence ownership, complete definition facts and bounds.
' This file intentionally does NOT parse headers or decide declaration policy.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PROCEDURE_INPUTS_BI
#Define FB_LINTER_PROCEDURE_INPUTS_BI

Type ProcedureTypeInput
    PropertyRow As LongInt
    StatementRow As LongInt
    SymbolRow As LongInt
    VisibilityRow As LongInt
    RoleText As String
    KindText As String
    ResultForm As String
    VisibilityText As String
    IsExported As Integer
End Type

' Counting and indexing use separate bounded sweeps. Allocate one entry per
' header, rather than one string-bearing entry per unrelated K property.
Const PROCEDURE_INPUT_WORK_LIMIT As LongInt = 4 * SCHEMA27_ROW_LIMIT

Private Function ProcedureInputAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) = "available"
End Function

Private Function ProcedureInputHeader(ByVal RowIndex As LongInt, ByRef Header As ProcedureTypeInput) As Integer
    Dim As String KeyText = Schema27Value(RowIndex, 3), Payload = Schema27Value(RowIndex, 4)
    Dim As LongInt Identity, StatementId
    If DeclarationInputInteger(Mid(KeyText, Len("procedure-typing-input:") + 1), Identity) = 0 OrElse _
       Schema27Value(RowIndex, 1) <> "symbol" OrElse FblintTsvFieldCount(Payload) <> 5 Then Return 0
    If DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 Then Return 0
    With Header
        .PropertyRow = RowIndex
        .StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
        .SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
        .RoleText = FblintTsvField(Payload, 1): .KindText = FblintTsvField(Payload, 2)
        .ResultForm = FblintTsvField(Payload, 3)
        Dim As String ExportText = FblintTsvField(Payload, 4)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If .StatementRow = 0 OrElse .SymbolRow = 0 OrElse Schema27Number(.SymbolRow, 3) <> 3 OrElse _
           Schema27Rows(.StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(.SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse ProcedureInputAvailable(ModuleOrdinal) = 0 OrElse _
           Schema20Choice(.RoleText, "|prototype|definition|") = 0 OrElse Schema20Choice(ExportText, "|0|1|") = 0 Then Return 0
        If Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
        Dim As String SymbolId = Schema27Value(RowIndex, 2)
        Dim As LongInt TypeRow = Schema27Find("T", SymbolId)
        Dim As String SelectedKind = Schema27Value(Schema27Find("F", SymbolId), 2)
        If TypeRow = 0 Then Return 0
        Select Case .KindText
        Case "sub"
            If .ResultForm <> "none" OrElse Schema27Number(TypeRow, 6) <> 0 Then Return 0
        Case "function"
            If Schema20Choice(.ResultForm, "|as|suffix|implicit|") = 0 OrElse Schema27Number(TypeRow, 6) = 0 Then Return 0
        Case "property"
            If .ResultForm <> "special" OrElse Left(SelectedKind, Len("property-")) <> "property-" Then Return 0
        Case "operator", "constructor", "destructor"
            If .ResultForm <> "special" Then Return 0
        Case Else
            Return 0
        End Select
        If .KindText <> "property" AndAlso .KindText <> SelectedKind Then Return 0
        .IsExported = (ExportText = "1")
        If .RoleText = "definition" Then
            .VisibilityRow = Schema27Find("K", "symbol", SymbolId, "procedure-written-visibility:" + LTrim(Str(StatementId)))
            If .VisibilityRow = 0 Then Return 0
            .VisibilityText = Schema27Value(.VisibilityRow, 4)
            If Schema20Choice(.VisibilityText, "|default|public|private|") = 0 Then Return 0
        End If
    End With
    Return -1
End Function

Function IndexProcedureTypes(Headers() As ProcedureTypeInput, ByRef HeaderCount As LongInt) As Integer
    HeaderCount = 0
    Dim As LongInt WorkLeft = PROCEDURE_INPUT_WORK_LIMIT, RowIndex = Schema27First("K")
    Dim As Long HeaderSlots()
    Dim As UByte IdSeen(), VisibilitySeen()
    ReDim HeaderSlots(0 To Schema27RowCount)
    ReDim IdSeen(0 To Schema27RowCount)
    ReDim VisibilitySeen(0 To Schema27RowCount)
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("procedure-typing-input:")) = "procedure-typing-input:" Then
            HeaderCount += 1
        ElseIf Left(KeyText, Len("procedure-written-visibility")) = "procedure-written-visibility" Then
            Dim As LongInt StatementId
            If DeclarationInputInteger(Mid(KeyText, Len("procedure-written-visibility:") + 1), StatementId) = 0 Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse StatementRow = 0 OrElse VisibilitySeen(StatementRow) <> 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               ProcedureInputAvailable(Schema27Rows(RowIndex).ModuleOrdinal) = 0 Then Return 0
            VisibilitySeen(StatementRow) = 1
        ElseIf Left(KeyText, Len("procedure-typing-")) = "procedure-typing-" Then
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Headers(0 To HeaderCount)
    Dim As LongInt Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("procedure-typing-input:")) = "procedure-typing-input:" Then
            Dim As LongInt Identity
            If DeclarationInputInteger(Mid(KeyText, Len("procedure-typing-input:") + 1), Identity) = 0 OrElse IdSeen(Identity) <> 0 Then Return 0
            IdSeen(Identity) = 1: Slot += 1
            If Slot > HeaderCount OrElse ProcedureInputHeader(RowIndex, Headers(Slot)) = 0 Then Return 0
            Dim As LongInt StatementRow = Headers(Slot).StatementRow
            If HeaderSlots(StatementRow) <> 0 Then Return 0
            HeaderSlots(StatementRow) = CLng(Slot)
            If (Headers(Slot).RoleText = "definition") <> (VisibilitySeen(StatementRow) <> 0) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        If (RoleText = "procedure-definition" OrElse RoleText = "procedure-prototype") AndAlso _
           ProcedureInputAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "declaration", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If StatementRow = 0 Then Return 0
            Slot = HeaderSlots(StatementRow)
            If Slot = 0 OrElse Headers(Slot).RoleText <> Mid(RoleText, Len("procedure-") + 1) OrElse _
               Schema27Value(Headers(Slot).PropertyRow, 2) <> Schema27Value(RowIndex, 2) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Slot = HeaderSlots(RowIndex)
        If VisibilitySeen(RowIndex) <> 0 AndAlso Slot = 0 Then Return 0
        If ProcedureInputAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            Dim As LongInt TokenId = Schema27Number(RowIndex, 9)
            Dim As String RouteText = Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2)
            ' Aggregate fields can be named FUNCTION or SUB. Their shared
            ' aggregate-member route does not identify a procedure header.
            ' Typed procedure DCL receipts above still require member headers;
            ' FUNCTION return assignments take a different accepted route.
            If (TokenId = 334 OrElse TokenId = 345 OrElse TokenId = 346) AndAlso _
               RouteText = "declaration" AndAlso Slot = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateProcedureTypes() As Integer
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    Return IndexProcedureTypes(Headers(), HeaderCount)
End Function

#EndIf
' end of fb_linter_procedure_inputs.bi
