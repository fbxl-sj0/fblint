' Project: fb-linter compiler-owned declaration lists
' File: fb_linter_native_declaration_inputs.bi
' Purpose: Validate complete source field, REDIM and formal parameter lists.
' Responsibilities: Independent closure, exact symbol membership and bounded indexing.
' This file intentionally does NOT parse source lists or infer declaration status.
#Ifndef FB_LINTER_NATIVE_DECLARATION_INPUTS_BI
#Define FB_LINTER_NATIVE_DECLARATION_INPUTS_BI

Type NativeDeclarationGroup
    PropertyRow As LongInt
    StatementRow As LongInt
    OwnerRow As LongInt
    SourceId As LongInt
    KindText As String
    Count As LongInt
    Offset As LongInt
    EndSeen As Integer
End Type

Type NativeDeclarationInput
    PropertyRow As LongInt
    GroupSlot As LongInt
    SymbolRow As LongInt
    SourceId As LongInt
    WrittenType As String
    IsDeclaration As Integer
End Type

Function IndexNativeDeclarations(Groups() As NativeDeclarationGroup, ByRef GroupCount As LongInt, _
    Inputs() As NativeDeclarationInput, ByRef InputCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    GroupCount = 0: InputCount = 0
    Dim As Long Slots(), ModuleLists(), ModuleSignatures(), ModuleListClosures(), ModuleSignatureClosures()
    Dim As UByte FieldSeen(), FormalSeen()
    ReDim Slots(0 To Schema27RowCount): ReDim FieldSeen(0 To Schema27RowCount): ReDim FormalSeen(0 To Schema27RowCount)
    ReDim ModuleLists(0 To Schema27Count("M")): ReDim ModuleSignatures(0 To Schema27Count("M"))
    ReDim ModuleListClosures(0 To Schema27Count("M")): ReDim ModuleSignatureClosures(0 To Schema27Count("M"))
    ReDim Groups(0 To Schema27Count("K"))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "native declaration index budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), PrefixText, KindText
        If Left(KeyText, Len("native-list:")) = "native-list:" Then PrefixText = "native-list:"
        If Left(KeyText, Len("source-signature:")) = "source-signature:" Then PrefixText = "source-signature:"
        If Len(PrefixText) Then
            Dim As LongInt GroupId, StatementId, SourceId, CountValue
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               DeclarationInputInteger(Mid(KeyText, Len(PrefixText) + 1), GroupId) = 0 OrElse Slots(GroupId) <> 0 Then Return 0
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String EndKey
            If PrefixText = "source-signature:" Then
                KindText = "signature": EndKey = "source-signature-end:"
                If DeclarationInputInteger(Payload, StatementId) = 0 OrElse Schema27Number(OwnerRow, 3) <> 3 Then Return 0
                ModuleSignatures(ModuleOrdinal) += 1
            Else
                EndKey = "native-list-end:"
                If FblintTsvFieldCount(Payload) <> 3 OrElse _
                   DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
                   DeclarationInputInteger(FblintTsvField(Payload, 2), SourceId) = 0 Then Return 0
                KindText = FblintTsvField(Payload, 1)
                If KindText = "field" Then
                    If Schema27Number(OwnerRow, 3) <> 10 Then Return 0
                ElseIf KindText = "redim" OrElse KindText = "storage" Then
                    If Schema27Number(OwnerRow, 3) <> 3 AndAlso Schema27Number(OwnerRow, 3) <> 8 Then Return 0
                Else
                    Return 0
                End If
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
                If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                ModuleLists(ModuleOrdinal) += 1
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt EndRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), EndKey + LTrim(Str(GroupId)))
            If OwnerRow = 0 OrElse StatementRow = 0 OrElse EndRow = 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               DeclarationInputInteger(Schema27Value(EndRow, 4), CountValue, 0) = 0 OrElse _
               CountValue > Schema27Count("K") - InputCount OrElse (KindText <> "signature" AndAlso CountValue = 0) Then Return 0
            GroupCount += 1
            With Groups(GroupCount)
                .PropertyRow = RowIndex: .StatementRow = StatementRow: .OwnerRow = OwnerRow: .SourceId = SourceId
                .KindText = KindText: .Count = CountValue: .Offset = InputCount
            End With
            Slots(GroupId) = CLng(GroupCount): InputCount += CountValue
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To InputCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "native declaration input budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), PrefixText, GroupText
        Dim As Integer IsInput, IsSignature
        If Left(KeyText, Len("native-list-input:")) = "native-list-input:" Then PrefixText = "native-list-input:": IsInput = -1
        If Left(KeyText, Len("source-signature-input:")) = "source-signature-input:" Then PrefixText = "source-signature-input:": IsInput = -1: IsSignature = -1
        If Left(KeyText, Len("native-list-end:")) = "native-list-end:" Then PrefixText = "native-list-end:"
        If Left(KeyText, Len("source-signature-end:")) = "source-signature-end:" Then PrefixText = "source-signature-end:": IsSignature = -1
        If Len(PrefixText) Then
            Dim As LongInt GroupId, Ordinal
            If IsInput Then
                Dim As LongInt Separator = InStr(Len(PrefixText) + 1, KeyText, ":")
                If Separator = 0 OrElse DeclarationInputInteger(Mid(KeyText, Separator + 1), Ordinal) = 0 Then Return 0
                GroupText = Mid(KeyText, Len(PrefixText) + 1, Separator - Len(PrefixText) - 1)
            Else
                GroupText = Mid(KeyText, Len(PrefixText) + 1)
            End If
            If DeclarationInputInteger(GroupText, GroupId) = 0 OrElse Slots(GroupId) = 0 Then Return 0
            Dim As LongInt Slot = Slots(GroupId)
            With Groups(Slot)
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 2) <> Schema27Value(.OwnerRow, 1) OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.PropertyRow).ModuleOrdinal OrElse _
                   (IsSignature <> 0) <> (.KindText = "signature") Then Return 0
                If IsInput = 0 Then
                    .EndSeen += 1: If .EndSeen <> 1 Then Return 0
                Else
                    If Ordinal > .Count Then Return 0
                    Dim As LongInt InputSlot = .Offset + Ordinal, SymbolId, SourceId
                    If Inputs(InputSlot).PropertyRow <> 0 Then Return 0
                    Dim As String WrittenType, Payload = Schema27Value(RowIndex, 4)
                    Dim As Integer DeclaredValue
                    If IsSignature Then
                        If DeclarationInputInteger(Payload, SymbolId) = 0 Then Return 0
                    Else
                        If FblintTsvFieldCount(Payload) <> 4 OrElse _
                           DeclarationInputInteger(FblintTsvField(Payload, 0), SymbolId) = 0 OrElse _
                           DeclarationInputInteger(FblintTsvField(Payload, 3), SourceId) = 0 Then Return 0
                        WrittenType = FblintTsvField(Payload, 1)
                        Dim As String DeclaredText = FblintTsvField(Payload, 2)
                        If (DeclaredText <> "0" AndAlso DeclaredText <> "1") OrElse _
                           Schema20Choice(WrittenType, "|as|suffix|implicit|") = 0 Then Return 0
                        Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
                        If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                        DeclaredValue = (DeclaredText = "1")
                    End If
                    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
                    If SymbolRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                    Select Case .KindText
                    Case "signature"
                        If Schema27Number(SymbolRow, 3) <> 4 OrElse Schema27Number(SymbolRow, 11) <> Schema27Number(.OwnerRow, 1) OrElse _
                           FormalSeen(SymbolRow) <> 0 Then Return 0
                        FormalSeen(SymbolRow) = 1: DeclaredValue = -1
                        WrittenType = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "formal-written-type"), 4)
                        If Schema20Choice(WrittenType, "|as|suffix|implicit|vararg|") = 0 OrElse _
                           Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "formal-span-kind") = 0 Then Return 0
                    Case "field"
                        If Schema27Number(SymbolRow, 3) <> 12 OrElse WrittenType <> "as" OrElse DeclaredValue = 0 OrElse FieldSeen(SymbolRow) <> 0 Then Return 0
                        FieldSeen(SymbolRow) = 1
                    Case "redim", "storage"
                        If Schema27Number(SymbolRow, 3) <> 1 AndAlso Schema27Number(SymbolRow, 3) <> 12 Then Return 0
                        If DeclaredValue AndAlso Schema27Number(SymbolRow, 3) <> 1 Then Return 0
                    End Select
                    With Inputs(InputSlot)
                        .PropertyRow = RowIndex: .GroupSlot = Slot: .SymbolRow = SymbolRow
                        .SourceId = SourceId: .WrittenType = WrittenType: .IsDeclaration = DeclaredValue
                    End With
                End If
            End With
        ElseIf Left(KeyText, Len("native-list-count:")) = "native-list-count:" OrElse _
               Left(KeyText, Len("source-signature-count:")) = "source-signature-count:" Then
            Dim As Integer SignatureCount = Left(KeyText, Len("source-signature-count:")) = "source-signature-count:"
            Dim As String Prefix = IIf(SignatureCount, "source-signature-count:", "native-list-count:")
            Dim As LongInt ModuleOrdinal, CountValue, ExpectedCount
            If DeclarationInputInteger(Mid(KeyText, Len(Prefix) + 1), ModuleOrdinal) = 0 OrElse _
               ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(Schema27Find("S", Schema27Value(RowIndex, 2)), 3) <> 8 OrElse _
               DeclarationInputInteger(Schema27Value(RowIndex, 4), CountValue, 0) = 0 Then Return 0
            If SignatureCount Then
                ModuleSignatureClosures(ModuleOrdinal) += 1: ExpectedCount = ModuleSignatures(ModuleOrdinal)
            Else
                ModuleListClosures(ModuleOrdinal) += 1: ExpectedCount = ModuleLists(ModuleOrdinal)
            End If
            If CountValue <> ExpectedCount Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ModuleListClosures(ModuleOrdinal) <> 1 OrElse ModuleSignatureClosures(ModuleOrdinal) <> 1 Then Return 0
    Next ModuleOrdinal
    For Slot As LongInt = 1 To GroupCount
        If Groups(Slot).EndSeen <> 1 Then Return 0
    Next Slot
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).PropertyRow = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "native declaration coverage budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("declared-field:")) = "declared-field:" Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            If SymbolRow = 0 OrElse FieldSeen(SymbolRow) = 0 Then Return 0
        ElseIf KeyText = "formal-written-type" Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If SymbolRow = 0 OrElse FormalSeen(SymbolRow) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_native_declaration_inputs.bi
