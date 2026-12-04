' Project: fb-linter compiler declarations
' File: fb_linter_declaration_repeat_inputs.bi
' Purpose: Validate accepted occurrence-specific declaration repetition decisions.
' Responsibilities: Native declaration coverage, source ownership and bounded indexes.
' This file intentionally does NOT parse signatures or infer type compatibility.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_REPEAT_INPUTS_BI
#Define FB_LINTER_DECLARATION_REPEAT_INPUTS_BI

Type DeclarationRepeatInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    KindText As String
    IsRepeated As Integer
    NextHash As Long
    IsMatched As Integer
End Type

Const DECLARATION_REPEAT_WORK_LIMIT As LongInt = 4 * SCHEMA27_ROW_LIMIT

Private Function DeclarationRepeatsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-repetition-inputs"), 3) = "available"
End Function

Private Function DeclarationRepeatKey(ByVal StatementRow As LongInt, ByRef KindText As String, _
    ByVal SymbolRow As LongInt) As String
    Return Schema27Key("declaration-repeat", LTrim(Str(StatementRow)), KindText, LTrim(Str(SymbolRow)))
End Function

Private Function MatchDeclarationRepeat(Inputs() As DeclarationRepeatInput, Heads() As Long, _
    ByVal StatementRow As LongInt, ByRef KindText As String, ByVal SymbolRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String KeyText = DeclarationRepeatKey(StatementRow, KindText, SymbolRow)
    WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
    Dim As Long Slot = Heads(Schema27Bucket(KeyText))
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Inputs(Slot)
            If .StatementRow = StatementRow AndAlso .KindText = KindText AndAlso _
               .SymbolRow = SymbolRow AndAlso .IsMatched = 0 Then
                .IsMatched = -1: Return -1
            End If
            Slot = .NextHash
        End With
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Occurrence ownership and complete native declaration coverage
' -------------------------------------------------------------------------

Function IndexDeclarationRepeats(Inputs() As DeclarationRepeatInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    Dim As Long Heads()
    Dim As UByte IdSeen(), PreviousSeen()
    ReDim Heads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim IdSeen(0 To Schema27RowCount)
    ReDim PreviousSeen(0 To Schema27RowCount)
    Dim As LongInt Capacity, RowIndex = Schema27First("K"), WorkLeft = DECLARATION_REPEAT_WORK_LIMIT
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If DeclarationRepeatsAvailable(ModuleOrdinal) AndAlso _
           (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" OrElse _
            ProcedureInputAvailable(ModuleOrdinal) = 0) Then Return 0
    Next ModuleOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), Len("redeclaration-")) = "redeclaration-" Then Capacity += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To Capacity)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("redeclaration-")) = "redeclaration-" Then
            Dim As LongInt Identity, StatementId, SourceId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If Left(KeyText, Len("redeclaration-input:")) <> "redeclaration-input:" OrElse _
               DeclarationInputInteger(Mid(KeyText, Len("redeclaration-input:") + 1), Identity) = 0 OrElse _
               IdSeen(Identity) <> 0 OrElse FblintTsvFieldCount(Payload) <> 4 OrElse Schema27Value(RowIndex, 1) <> "symbol" Then Return 0
            IdSeen(Identity) = 1
            If DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               DeclarationInputInteger(FblintTsvField(Payload, 3), SourceId) = 0 Then Return 0
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String KindText = FblintTsvField(Payload, 1), RepeatText = FblintTsvField(Payload, 2)
            If SymbolRow = 0 OrElse StatementRow = 0 OrElse SourceRow = 0 OrElse _
               DeclarationRepeatsAvailable(ModuleOrdinal) = 0 OrElse Schema20Choice(RepeatText, "|0|1|") = 0 OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Number(StatementRow, 5) <> SourceId OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
            Select Case KindText
            Case "extern": If Schema27Number(SymbolRow, 3) <> 1 Then Return 0
            Case "typedef": If Schema27Number(SymbolRow, 3) <> 13 Then Return 0
            Case "prototype": If Schema27Number(SymbolRow, 3) <> 3 Then Return 0
            Case Else: Return 0
            End Select
            If RepeatText = "1" AndAlso PreviousSeen(SymbolRow) = 0 Then Return 0
            PreviousSeen(SymbolRow) = 1
            InputCount += 1: If InputCount > Capacity Then Return 0
            KeyText = DeclarationRepeatKey(StatementRow, KindText, SymbolRow)
            WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
            Dim As Integer Bucket = Schema27Bucket(KeyText)
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .SymbolRow = SymbolRow: .StatementRow = StatementRow
                .SourceId = SourceId: .KindText = KindText: .IsRepeated = (RepeatText = "1")
                .NextHash = Heads(Bucket)
            End With
            Heads(Bucket) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Declarations()
    Dim As LongInt GroupCount, DeclarationCount
    If IndexDeclarationTypes(Groups(), GroupCount, Declarations(), DeclarationCount) = 0 Then Return 0
    For Slot As LongInt = 1 To DeclarationCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Declarations(Slot)
            If DeclarationRepeatsAvailable(Schema27Rows(.PropertyRow).ModuleOrdinal) AndAlso Groups(.GroupSlot).KindText = "extern" Then
                If MatchDeclarationRepeat(Inputs(), Heads(), Groups(.GroupSlot).StatementRow, "extern", .SymbolRow, WorkLeft) = 0 Then Return 0
            End If
        End With
    Next Slot
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then Return 0
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Headers(Slot)
            If DeclarationRepeatsAvailable(Schema27Rows(.PropertyRow).ModuleOrdinal) AndAlso .RoleText = "prototype" Then
                If MatchDeclarationRepeat(Inputs(), Heads(), .StatementRow, "prototype", .SymbolRow, WorkLeft) = 0 Then Return 0
            End If
        End With
    Next Slot
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso Schema27Number(SymbolRow, 3) = 13 AndAlso _
           DeclarationRepeatsAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If MatchDeclarationRepeat(Inputs(), Heads(), StatementRow, "typedef", SymbolRow, WorkLeft) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A generated alias name can have only a logical point, so B deliberately
    ' omits an editor extent. Its native declaration origin and the distinct
    ' occurrence origin still prove which accepted macro statement owns it.
    Dim As UByte MacroCovered()
    ReDim MacroCovered(0 To Schema27RowCount)
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .IsMatched OrElse .KindText <> "typedef" Then Continue For
            Dim As String SymbolId = Schema27Value(.SymbolRow, 1)
            Dim As LongInt OriginRow = Schema27Find("MR", "symbol", SymbolId, Schema27Value(.PropertyRow, 3))
            Dim As String InvocationId = Schema27Value(OriginRow, 3)
            Dim As LongInt NativeRow = Schema27Find("MR", "symbol", SymbolId, "declaration-" + InvocationId)
            Dim As LongInt StatementOrigin = Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start")
            Dim As String StatementInvocation = Schema27Value(StatementOrigin, 3), CurrentInvocation = InvocationId
            If OriginRow = 0 OrElse NativeRow = 0 OrElse StatementOrigin = 0 Then Return 0
            Do While CurrentInvocation <> "0" AndAlso CurrentInvocation <> StatementInvocation
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt InvocationRow = Schema27Find("MI", CurrentInvocation)
                If InvocationRow = 0 Then Return 0
                CurrentInvocation = Schema27Value(InvocationRow, 2)
            Loop
            If CurrentInvocation <> StatementInvocation Then Return 0
            MacroCovered(NativeRow) = 1: .IsMatched = -1
        End With
    Next Slot
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), Len("declaration-")) = "declaration-" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            If Schema27Number(SymbolRow, 3) = 13 AndAlso DeclarationRepeatsAvailable(Schema27Rows(RowIndex).ModuleOrdinal) AndAlso _
               MacroCovered(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).IsMatched = 0 Then Return 0
    Next Slot
    Return -1
End Function

Function Schema27ValidateDeclarationRepeats() As Integer
    Dim As DeclarationRepeatInput Inputs()
    Dim As LongInt InputCount
    Return IndexDeclarationRepeats(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_declaration_repeat_inputs.bi
