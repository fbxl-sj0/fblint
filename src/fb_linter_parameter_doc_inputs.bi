' Project: fb-linter parameter documentation
' File: fb_linter_parameter_doc_inputs.bi
' Purpose: Bind accepted comment regions to original native procedure headers.
' Responsibilities: Closed parameter snapshots, fresh ranges and bounded ordering.
' This file intentionally does NOT parse declarations or documentation tags.
#Ifndef FB_LINTER_PARAMETER_DOC_INPUTS_BI
#Define FB_LINTER_PARAMETER_DOC_INPUTS_BI

Const PARAMETER_DOC_WORK_LIMIT As LongInt = 64000000
Const PARAMETER_DOC_ITEM_LIMIT As Integer = 250000

Type ParameterDocHeader
    Names As String
    HasAnonymous As Integer
    HasInstance As Integer
    HasVararg As Integer
End Type

Type ParameterDocRegion
    Cursor As KeywordContinuationCursor
    FirstByte As LongInt
    LastByte As LongInt
    LastLine As Integer
    LastColumn As Integer
    HeaderSlot As Integer
    OwnLine As Integer
    IsBlock As Integer
    GroupId As Integer
    NextComment As Integer
End Type

Private Function ParameterDocHeaders(Headers() As ProcedureTypeInput, Names() As ParameterDocHeader, _
    ByRef HeaderCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then FailureText = "parameter documentation headers are incomplete": Return 0
    ReDim Names(0 To HeaderCount)
    Dim As LongInt HeaderSlots(), Counts(), Observed()
    Dim As UByte CountSeen(), InstanceSeen()
    ReDim HeaderSlots(0 To Schema27RowCount), Counts(0 To HeaderCount), Observed(0 To HeaderCount)
    ReDim CountSeen(0 To HeaderCount), InstanceSeen(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String SymbolText = Schema27Value(Headers(Slot).PropertyRow, 2)
        Dim As String StatementText = Schema27Value(Headers(Slot).StatementRow, 1)
        HeaderSlots(Headers(Slot).StatementRow) = Slot
        Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter-count:" + StatementText)
        Dim As LongInt InstanceRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-instance:" + StatementText)
        If CountRow = 0 OrElse InstanceRow = 0 OrElse _
           FblintParseSemanticInteger(Schema27Value(CountRow, 4), Counts(Slot)) = 0 OrElse _
           Counts(Slot) < 0 OrElse Counts(Slot) > Schema27RowCount OrElse _
           Schema20Choice(Schema27Value(InstanceRow, 4), "|0|1|") = 0 Then
            FailureText = "parameter documentation header count is incomplete": Return 0
        End If
        Names(Slot).HasInstance = (Schema27Value(InstanceRow, 4) = "1")
        Names(Slot).Names = Chr(0)
        For Ordinal As LongInt = 0 To Counts(Slot) - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt ParameterRow = Schema27Find("K", "symbol", SymbolText, _
                "procedure-header-parameter:" + StatementText + ":" + LTrim(Str(Ordinal)))
            Dim As String Payload = Schema27Value(ParameterRow, 4)
            If ParameterRow = 0 OrElse FblintTsvFieldCount(Payload) <> 2 Then
                FailureText = "parameter documentation original formal is missing": Return 0
            End If
            Dim As String ModeText = FblintTsvField(Payload, 0), NameText = FblintTsvField(Payload, 1)
            If Schema20Choice(ModeText, "|byval|byref|bydesc|vararg|") = 0 OrElse InStr(NameText, Chr(0)) Then
                FailureText = "parameter documentation original formal is invalid": Return 0
            End If
            If ModeText = "vararg" Then
                Names(Slot).HasVararg = -1
            ElseIf Len(NameText) = 0 Then
                ' An unnamed prototype slot has no compiler-owned label to
                ' disprove a chosen documentation name. Do not invent one.
                Names(Slot).HasAnonymous = -1
            Else
                WorkLeft -= Len(NameText)
                Names(Slot).Names += UCase(NameText) + Chr(0)
            End If
        Next Ordinal
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("procedure-header-")) = "procedure-header-" Then
            Dim As String TailText, KindText
            If Left(KeyText, Len("procedure-header-parameter:")) = "procedure-header-parameter:" Then
                KindText = "parameter": TailText = Mid(KeyText, Len("procedure-header-parameter:") + 1)
            ElseIf Left(KeyText, Len("procedure-header-parameter-count:")) = "procedure-header-parameter-count:" Then
                KindText = "count": TailText = Mid(KeyText, Len("procedure-header-parameter-count:") + 1)
            ElseIf Left(KeyText, Len("procedure-header-instance:")) = "procedure-header-instance:" Then
                KindText = "instance": TailText = Mid(KeyText, Len("procedure-header-instance:") + 1)
            Else
                FailureText = "parameter documentation header property is unknown": Return 0
            End If
            Dim As Integer ColonPosition = InStr(TailText, ":")
            Dim As String StatementText = TailText
            If ColonPosition Then StatementText = Left(TailText, ColonPosition - 1)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText), Slot
            If StatementRow Then Slot = HeaderSlots(StatementRow)
            If Slot = 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Value(RowIndex, 2) <> Schema27Value(Headers(Slot).PropertyRow, 2) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "parameter documentation property has no owning header": Return 0
            End If
            If KindText = "parameter" Then
                Dim As LongInt Ordinal
                If ColonPosition = 0 OrElse FblintParseSemanticInteger(Mid(TailText, ColonPosition + 1), Ordinal) = 0 OrElse _
                   Ordinal < 0 OrElse Ordinal >= Counts(Slot) Then
                    FailureText = "parameter documentation formal ordinal is invalid": Return 0
                End If
                Observed(Slot) += 1
            ElseIf ColonPosition Then
                FailureText = "parameter documentation header key is invalid": Return 0
            ElseIf KindText = "count" Then
                If CountSeen(Slot) Then FailureText = "parameter documentation header count is repeated": Return 0
                CountSeen(Slot) = 1
            Else
                If InstanceSeen(Slot) Then FailureText = "parameter documentation receiver flag is repeated": Return 0
                InstanceSeen(Slot) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To HeaderCount
        If Counts(Slot) <> Observed(Slot) OrElse CountSeen(Slot) = 0 OrElse InstanceSeen(Slot) = 0 Then
            FailureText = "parameter documentation formal count disagrees": Return 0
        End If
    Next Slot
    Return WorkLeft >= 0
End Function

Private Function ParameterDocAppend(Regions() As ParameterDocRegion, ByRef Count As Integer, _
    ByRef Region As ParameterDocRegion, ByRef FailureText As String) As Integer
    If Count >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "parameter documentation region limit exceeded": Return 0
    Count += 1
    If Count > UBound(Regions) Then ReDim Preserve Regions(0 To (UBound(Regions) + 1) * 2 - 1)
    Regions(Count) = Region
    Return -1
End Function

Private Function ParameterDocOwnLine(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor) As Integer
    Dim As LongInt Offset = Cursor.Offset
    Dim As Integer UnitBytes = IIf(Cursor.UnitBytes = 0, 1, Cursor.UnitBytes)
    Dim As Integer BOMBytes = IIf(Cursor.UnitBytes > 0, Cursor.UnitBytes, IIf(Cursor.DeclaredUtf8, 3, 0))
    Do While Offset > BOMBytes
        If Offset < UnitBytes Then Return 0
        Offset -= UnitBytes
        Dim As UInteger CodePoint = SourceUnicodeUnit(RawText, CInt(Offset + 1), UnitBytes, Cursor.BigEndian)
        If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
        If CodePoint <> 9 AndAlso CodePoint <> 32 Then Return 0
    Loop
    Return -1
End Function

Private Function ParameterDocBlock(ByVal RowIndex As LongInt, ByRef Region As ParameterDocRegion, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Payload = Schema27Value(RowIndex, 4)
    If FblintTsvFieldCount(Payload) <> 8 OrElse FblintTsvField(Payload, 7) <> "mapped" Then
        FailureText = "parameter documentation block range is unavailable": Return 0
    End If
    Dim As LongInt Values(0 To 6)
    For Index As Integer = 0 To 6
        If FblintParseSemanticInteger(FblintTsvField(Payload, Index), Values(Index)) = 0 Then
            FailureText = "parameter documentation block coordinate is invalid": Return 0
        End If
    Next Index
    With Region
        .IsBlock = -1
        .Cursor.SourceRow = Schema27Find("SRC", LTrim(Str(Values(0))))
        .Cursor.FileRow = Schema27Find("FILE", Schema27Value(.Cursor.SourceRow, 3))
        If .Cursor.SourceRow = 0 OrElse Schema27Rows(.Cursor.SourceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
           Values(1) < 1 OrElse Values(1) > SOURCE_UNICODE_MAX_LINES OrElse Values(2) < 0 OrElse _
           Values(2) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Values(3) < Values(1) OrElse _
           Values(3) > SOURCE_UNICODE_MAX_LINES OrElse Values(4) < 0 OrElse Values(4) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Values(5) < 0 OrElse Values(6) <= Values(5) Then
            FailureText = "parameter documentation block has no physical owner": Return 0
        End If
        For Slot As Integer = 1 To FileCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If VerifiedFiles(Slot) = .Cursor.FileRow Then .Cursor.FileSlot = Slot: Exit For
        Next Slot
        If .Cursor.FileSlot = 0 Then FailureText = "parameter documentation block revision is unavailable": Return 0
        KeywordContinuationEncoding .Cursor.FileRow, .Cursor
        .Cursor.Offset = Values(5): .Cursor.Limit = Values(6)
        .Cursor.LineNumber = CInt(Values(1)): .Cursor.ColumnNumber = CInt(Values(2))
        .FirstByte = Values(5): .LastByte = Values(6)
        .LastLine = CInt(Values(3)): .LastColumn = CInt(Values(4))
        If .LastByte > Len(SourceBytes(.Cursor.FileSlot)) Then FailureText = "parameter documentation block exceeds its revision": Return 0
        .OwnLine = ParameterDocOwnLine(SourceBytes(.Cursor.FileSlot), .Cursor)
    End With
    Return -1
End Function

Private Function ParameterDocRegions(Headers() As ProcedureTypeInput, ByVal HeaderCount As LongInt, _
    Regions() As ParameterDocRegion, ByRef Count As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Regions(0 To 31)
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt HeaderSlots()
    Dim As UByte Written()
    ReDim HeaderSlots(0 To Schema27RowCount), Written(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount: HeaderSlots(Headers(Slot).StatementRow) = Slot: Next Slot
    Dim As LongInt DeclarationRow = Schema27First("DCL")
    Do While DeclarationRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(DeclarationRow, 3)
        If RoleText = "procedure-prototype" OrElse RoleText = "procedure-definition" Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "declaration", Schema27Value(DeclarationRow, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If StatementRow Then
                Dim As LongInt Slot = HeaderSlots(StatementRow)
                If Slot AndAlso Schema27Number(DeclarationRow, 11) <> 0 Then Written(Slot) = 1
            End If
        End If
        DeclarationRow = Schema27Rows(DeclarationRow).NextTag
    Loop
    For Slot As LongInt = 1 To HeaderCount
        Dim As String StatementText = Schema27Value(Headers(Slot).StatementRow, 1)
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "range")
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            If Written(Slot) Then FailureText = "parameter documentation written header range is missing": Return 0
            Continue For
        End If
        Dim As ParameterDocRegion Region
        If KeywordContinuationLocation(LocationRow, Region.Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        Region.FirstByte = Region.Cursor.Offset: Region.LastByte = Schema27Number(LocationRow, 10)
        Region.LastLine = CInt(Schema27Number(LocationRow, 7)): Region.LastColumn = CInt(Schema27Number(LocationRow, 8))
        Region.HeaderSlot = CInt(Slot)
        If ParameterDocAppend(Regions(), Count, Region, FailureText) = 0 Then Return 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("COM")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ParameterDocRegion Region
        Dim As LongInt LocationRow = Schema27Find("LOC", "comment", Schema27Value(RowIndex, 1), "marker")
        If KeywordContinuationLocation(LocationRow, Region.Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        Region.FirstByte = Region.Cursor.Offset
        If EmptyCommentStart(SourceBytes(Region.Cursor.FileSlot), Region.Cursor, VerifiedCursors(Region.Cursor.FileSlot), WorkLeft, FailureText) = 0 Then Return 0
        Region.OwnLine = ParameterDocOwnLine(SourceBytes(Region.Cursor.FileSlot), Region.Cursor)
        Dim As String ExpectedMarker = IIf(Schema27Value(RowIndex, 3) = "rem", "rem", "'")
        Dim As FormalSpanFinding Site
        Dim As String MarkerText
        If UnusedRoundingLocation(LocationRow, Site, MarkerText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        If LCase(MarkerText) <> ExpectedMarker Then FailureText = "parameter documentation marker disagrees": Return 0
        Dim As KeywordContinuationCursor Ending = Region.Cursor
        Do While Ending.Offset < Ending.Limit
            Dim As UInteger CodePoint
            Dim As Integer ByteLength
            If KeywordContinuationScalar(SourceBytes(Ending.FileSlot), Ending, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
            If KeywordContinuationAdvance(SourceBytes(Ending.FileSlot), Ending, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        Region.LastByte = Ending.Offset: Region.LastLine = Ending.LineNumber: Region.LastColumn = Ending.ColumnNumber
        Do While Region.Cursor.Offset < Schema27Number(LocationRow, 10)
            If KeywordContinuationAdvance(SourceBytes(Region.Cursor.FileSlot), Region.Cursor, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        Region.Cursor.Limit = Region.LastByte
        If ParameterDocAppend(Regions(), Count, Region, FailureText) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt Closed(), Observed()
    ReDim Closed(0 To Schema27Count("M")), Observed(0 To Schema27Count("M"))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M"): Closed(ModuleOrdinal) = -1: Next ModuleOrdinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("accepted-block-comment-count:")) = "accepted-block-comment-count:" Then
            If Closed(ModuleOrdinal) <> -1 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(Schema27Find("S", Schema27Value(RowIndex, 2)), 3) <> 8 OrElse _
               Mid(KeyText, Len("accepted-block-comment-count:") + 1) <> LTrim(Str(ModuleOrdinal)) OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Closed(ModuleOrdinal)) = 0 OrElse Closed(ModuleOrdinal) < 0 Then
                FailureText = "parameter documentation block count is invalid": Return 0
            End If
        ElseIf Left(KeyText, Len("accepted-block-comment:")) = "accepted-block-comment:" Then
            Dim As LongInt Identity
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(Schema27Find("S", Schema27Value(RowIndex, 2)), 3) <> 8 Then
                FailureText = "parameter documentation block owner is invalid": Return 0
            End If
            If FblintParseSemanticInteger(Mid(KeyText, Len("accepted-block-comment:") + 1), Identity) = 0 OrElse Identity < 1 OrElse _
               Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), KeyText) <> RowIndex Then
                FailureText = "parameter documentation block identity is invalid or repeated": Return 0
            End If
            Dim As ParameterDocRegion Region
            If ParameterDocBlock(RowIndex, Region, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            If EmptyCommentStart(SourceBytes(Region.Cursor.FileSlot), Region.Cursor, VerifiedCursors(Region.Cursor.FileSlot), WorkLeft, FailureText) = 0 Then Return 0
            Dim As KeywordContinuationCursor CheckCursor = Region.Cursor
            Dim As String Delimiters
            Do While CheckCursor.Offset < CheckCursor.Limit
                Dim As UInteger CodePoint
                Dim As Integer ByteLength
                If KeywordContinuationScalar(SourceBytes(CheckCursor.FileSlot), CheckCursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
                If CheckCursor.Offset < Region.FirstByte + 2 * IIf(CheckCursor.UnitBytes = 0, 1, CheckCursor.UnitBytes) OrElse _
                   CheckCursor.Offset >= Region.LastByte - 2 * IIf(CheckCursor.UnitBytes = 0, 1, CheckCursor.UnitBytes) Then Delimiters += Chr(CodePoint)
                If KeywordContinuationAdvance(SourceBytes(CheckCursor.FileSlot), CheckCursor, WorkLeft, FailureText) = 0 Then Return 0
            Loop
            If CheckCursor.LineNumber <> Region.LastLine OrElse CheckCursor.ColumnNumber <> Region.LastColumn OrElse Delimiters <> "/''/" Then
                FailureText = "parameter documentation block range disagrees with its revision": Return 0
            End If
            For Index As Integer = 1 To 2
                If KeywordContinuationAdvance(SourceBytes(Region.Cursor.FileSlot), Region.Cursor, WorkLeft, FailureText) = 0 Then Return 0
            Next Index
            Region.Cursor.Limit = Region.LastByte - 2 * IIf(Region.Cursor.UnitBytes = 0, 1, Region.Cursor.UnitBytes)
            If ParameterDocAppend(Regions(), Count, Region, FailureText) = 0 Then Return 0
            Observed(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then FailureText = "parameter documentation block count disagrees": Return 0
    Next ModuleOrdinal
    Return -1
End Function

#EndIf
' end of fb_linter_parameter_doc_inputs.bi
