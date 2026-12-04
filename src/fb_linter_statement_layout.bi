' Project: fb-linter
' File: fb_linter_statement_layout.bi
' Purpose: Review physical statement layout from native parser ownership.
' Responsibilities: Verified source ranges, nested statements and macro sites.
' This file intentionally does NOT parse statements, expand macros or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STATEMENT_LAYOUT_BI
#Define FB_LINTER_STATEMENT_LAYOUT_BI

' The accepted model and this pass are single-threaded. All interval and event
' arrays belong to this invocation; shared ST/BLK metric scratch is untouched.
' A parent dispatch can contain whole TYPE, ENUM, ASM or inline-IF bodies.
' Native opening and ending tokens describe physical co-location without
' treating a block's interior, inactive text or comments as its own statement.
' Shared ending tokens belong to the innermost native dispatch. Ignored labels,
' enumerators and assembly lines still obscure their enclosing dispatch.
Const STATEMENT_LAYOUT_INTERVAL_LIMIT As Integer = 750000
Const STATEMENT_LAYOUT_SITE_LIMIT As Integer = 250000
Const STATEMENT_LAYOUT_WORK_LIMIT As LongInt = 268435456

Type StatementLayoutInterval
    SourceRow As LongInt
    FirstByte As LongInt
    AfterByte As LongInt
    FirstLine As Integer
    FirstColumn As Integer
    AfterLine As Integer
    AfterColumn As Integer
    OwnerRow As LongInt
    Ignored As Integer
    EndingPoint As Integer
    NextPoint As Integer
End Type

Type StatementLayoutMacroOwner
    MacroRow As LongInt
    OwnerRow As LongInt
    NextHash As Integer
End Type

Type StatementLayoutSite
    FileRow As LongInt
    LineNumber As Integer
    ColumnNumber As Integer
    NextHash As Integer
End Type

Function SemanticStatementLayoutEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-STYLE-004", "style"))
End Function

' -------------------------------------------------------------------------
' Parser-owned physical fragments, never guessed complete statement ranges
' -------------------------------------------------------------------------

Function StatementLayoutAdd(ByVal LocationRow As LongInt, ByVal OwnerRow As LongInt, _
    ByVal Ignored As Integer, Intervals() As StatementLayoutInterval, _
    ByRef IntervalCount As Integer, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As LongInt FirstByte = Schema27Number(LocationRow, 9)
    Dim As LongInt AfterByte = Schema27Number(LocationRow, 10)
    If AfterByte = FirstByte Then Return -1
    If IntervalCount >= STATEMENT_LAYOUT_INTERVAL_LIMIT Then
        FailureText = "physical statement interval limit exceeded": Return 0
    End If
    If IntervalCount > UBound(Intervals) Then ReDim Preserve Intervals(0 To (UBound(Intervals) + 1) * 2 - 1)
    With Intervals(IntervalCount)
        .SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        .FirstByte = FirstByte: .AfterByte = AfterByte
        .FirstLine = Schema27Number(LocationRow, 5): .FirstColumn = Schema27Number(LocationRow, 6)
        .AfterLine = Schema27Number(LocationRow, 7): .AfterColumn = Schema27Number(LocationRow, 8)
        .OwnerRow = OwnerRow: .Ignored = Ignored
    End With
    IntervalCount += 1
    Return -1
End Function

Function StatementLayoutEnding(ByVal RangeRow As LongInt, _
    ByVal OwnerRow As LongInt, ByVal Ignored As Integer, Intervals() As StatementLayoutInterval, _
    PointHeads() As Integer, ByRef IntervalCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' LOC owns the last consumed physical boundary. Do not subtract STE's
    ' nominal token width: its decoder columns are host-dependent for Unicode.
    ' The sweep associates this boundary with the preceding complete scalar.
    ' Parents and children may end at the same token; native ancestry selects
    ' the child rather than counting a block again on its final body line.
    If Schema27Value(RangeRow, 11) <> "mapped" Then Return -1
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RangeRow, 4)), AfterByte = Schema27Number(RangeRow, 10)
    Dim As Integer Bucket = CInt((CULngInt(SourceRow) * 131u + CULngInt(AfterByte)) Mod 65536)
    Dim As Integer PreviousPoint = PointHeads(Bucket) - 1
    Do While PreviousPoint >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "statement ending index budget exceeded": Return 0
        If Intervals(PreviousPoint).SourceRow = SourceRow AndAlso Intervals(PreviousPoint).AfterByte = AfterByte Then Exit Do
        PreviousPoint = Intervals(PreviousPoint).NextPoint - 1
    Loop
    Dim As LongInt PreviousOwner
    If PreviousPoint >= 0 Then PreviousOwner = Intervals(PreviousPoint).OwnerRow
    If PreviousOwner > 0 AndAlso PreviousOwner <> OwnerRow Then
        Dim As LongInt Ancestor = OwnerRow, Visits
        Do While Ancestor > 0 AndAlso Ancestor <> PreviousOwner
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse Visits > Schema27Count("ST") Then
                FailureText = "statement ending ancestry budget exceeded": Return 0
            End If
            Ancestor = Schema27Find("ST", Schema27Value(Ancestor, 2))
        Loop
        If Ancestor <> PreviousOwner Then FailureText = "unrelated native statements share an ending boundary": Return 0
    End If
    If StatementLayoutAdd(RangeRow, OwnerRow, Ignored, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
    With Intervals(IntervalCount - 1)
        .EndingPoint = -1
        .FirstByte = .AfterByte
        .FirstLine = .AfterLine: .FirstColumn = .AfterColumn
        .NextPoint = PointHeads(Bucket)
    End With
    PointHeads(Bucket) = IntervalCount
    Return -1
End Function

Function StatementLayoutEndingOwner(ByVal SourceRow As LongInt, ByVal AfterByte As LongInt, _
    Intervals() As StatementLayoutInterval, PointHeads() As Integer, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Bucket = CInt((CULngInt(SourceRow) * 131u + CULngInt(AfterByte)) Mod 65536)
    Dim As Integer Index = PointHeads(Bucket) - 1
    Do While Index >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Intervals(Index)
            If .SourceRow = SourceRow AndAlso .AfterByte = AfterByte Then Return .OwnerRow
            Index = .NextPoint - 1
        End With
    Loop
    Return 0
End Function

Function StatementLayoutMacroOwnerAt(ByVal MacroRow As LongInt, Owners() As StatementLayoutMacroOwner, _
    Heads() As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Index = Heads(MacroRow Mod 65536) - 1
    Do While Index >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
        If Owners(Index).MacroRow = MacroRow Then Return Index
        Index = Owners(Index).NextHash - 1
    Loop
    Return -1
End Function

Function StatementLayoutSetMacroOwner(ByVal MacroRow As LongInt, ByVal OwnerRow As LongInt, _
    Owners() As StatementLayoutMacroOwner, Heads() As Integer, ByRef OwnerCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Index = StatementLayoutMacroOwnerAt(MacroRow, Owners(), Heads(), WorkLeft)
    If WorkLeft < 0 Then FailureText = "macro owner lookup budget exceeded": Return 0
    If Index >= 0 Then
        ' A statement-producing invocation takes precedence over an enclosing
        ' dispatch whose ending happens to come from that same expansion.
        If Owners(Index).OwnerRow <> MacroRow Then Owners(Index).OwnerRow = OwnerRow
        Return -1
    End If
    If OwnerCount >= STATEMENT_LAYOUT_INTERVAL_LIMIT Then FailureText = "macro owner limit exceeded": Return 0
    If OwnerCount > UBound(Owners) Then ReDim Preserve Owners(0 To (UBound(Owners) + 1) * 2 - 1)
    With Owners(OwnerCount)
        .MacroRow = MacroRow: .OwnerRow = OwnerRow: .NextHash = Heads(MacroRow Mod 65536)
    End With
    Heads(MacroRow Mod 65536) = OwnerCount + 1: OwnerCount += 1
    Return -1
End Function

Function StatementLayoutMacro(ByVal OriginRow As LongInt, ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    LocationRow = 0
    If OriginRow = 0 Then Return 0
    Dim As String NameText
    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, NameText, WorkLeft, FailureText) = 0 Then Return 0
    Return Schema27Find("MI", Schema27Value(LocationRow, 2))
End Function

Function StatementLayoutIntervals(Intervals() As StatementLayoutInterval, _
    PointHeads() As Integer, ByRef IntervalCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As StatementLayoutMacroOwner MacroOwners(Any)
    Dim As Integer MacroHeads(Any), MacroCount
    ReDim MacroOwners(0 To 255): ReDim MacroHeads(0 To 65535)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "statement ownership budget exceeded": Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt EndingRow = Schema27Find("STE", IdentityText)
        If Schema27Value(EndingRow, 3) = "parsed" Then
            Dim As String RouteText = Schema27Value(EndingRow, 2)
            Dim As Integer Ignored = (RouteText = "label" OrElse RouteText = "enumerator" OrElse RouteText = "assembly-line")
            Dim As LongInt RangeRow = Schema27Find("LOC", "statement", IdentityText, "range")
            Dim As LongInt OwnerRow = RowIndex, MacroLocation, MacroRow
            If Schema27Value(RangeRow, 11) = "mapped" Then
                If StatementLayoutAdd(Schema27Find("LOC", "statement", IdentityText, "opening-token"), _
                    OwnerRow, Ignored, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
                If StatementLayoutEnding(RangeRow, OwnerRow, Ignored, Intervals(), PointHeads(), IntervalCount, WorkLeft, FailureText) = 0 Then Return 0
            Else
                MacroRow = StatementLayoutMacro(Schema27Find("MR", "statement", IdentityText, "start"), _
                    MacroLocation, WorkLeft, FailureText)
                If Len(FailureText) Then Return 0
                If MacroRow > 0 Then
                    ' One physical invocation is one written unit, even if
                    ' its replacement contains several parser dispatches.
                    OwnerRow = MacroRow
                    If Ignored = 0 Then
                        Dim As Integer ExistingMacro = StatementLayoutMacroOwnerAt(MacroRow, MacroOwners(), MacroHeads(), WorkLeft)
                        If WorkLeft < 0 Then FailureText = "macro layout index budget exceeded": Return 0
                        If ExistingMacro < 0 OrElse MacroOwners(ExistingMacro).OwnerRow <> MacroRow Then
                            If StatementLayoutSetMacroOwner(MacroRow, OwnerRow, MacroOwners(), MacroHeads(), MacroCount, WorkLeft, FailureText) = 0 Then Return 0
                            If StatementLayoutAdd(MacroLocation, OwnerRow, 0, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
                        End If
                    End If
                Else
                    ' An opening-token receipt remains useful when a macro
                    ' operand makes the complete range nonphysical. It must
                    ' not be promoted into a fabricated whole-statement span.
                    If StatementLayoutAdd(Schema27Find("LOC", "statement", IdentityText, "opening-token"), _
                        OwnerRow, Ignored, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
                End If
                Dim As LongInt EndMacroLocation, EndMacro
                EndMacro = StatementLayoutMacro(Schema27Find("MR", "statement", IdentityText, "end"), _
                    EndMacroLocation, WorkLeft, FailureText)
                If Len(FailureText) Then Return 0
                If EndMacro > 0 AndAlso EndMacro <> MacroRow Then
                    If StatementLayoutAdd(EndMacroLocation, OwnerRow, Ignored, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
                    If Ignored = 0 AndAlso StatementLayoutSetMacroOwner(EndMacro, OwnerRow, _
                        MacroOwners(), MacroHeads(), MacroCount, WorkLeft, FailureText) = 0 Then Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Argument ranges are native physical fragments too. They retain a
    ' continued invocation's written end line without examining replacement
    ' text or pretending that the macro name spans its argument list.
    RowIndex = Schema27First("MA")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro argument ownership budget exceeded": Return 0
        Dim As String MacroIdentity = Schema27Value(RowIndex, 1)
        Dim As Integer MacroIndex = StatementLayoutMacroOwnerAt(Schema27Find("MI", MacroIdentity), MacroOwners(), MacroHeads(), WorkLeft)
        If WorkLeft < 0 Then FailureText = "macro argument layout lookup budget exceeded": Return 0
        If MacroIndex >= 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "macro-argument", MacroIdentity, "formal-" + Schema27Value(RowIndex, 2))
            If StatementLayoutAdd(LocationRow, MacroOwners(MacroIndex).OwnerRow, 0, Intervals(), IntervalCount, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded native-range sweep
' -------------------------------------------------------------------------

Function StatementLayoutEventBefore(ByVal LeftEvent As Integer, ByVal RightEvent As Integer, _
    Intervals() As StatementLayoutInterval) As Integer
    Dim As Integer LeftIndex = Abs(LeftEvent) - 1, RightIndex = Abs(RightEvent) - 1
    If Intervals(LeftIndex).SourceRow <> Intervals(RightIndex).SourceRow Then _
        Return Intervals(LeftIndex).SourceRow < Intervals(RightIndex).SourceRow
    Dim As Integer LeftLine, LeftColumn, RightLine, RightColumn
    With Intervals(LeftIndex)
        If LeftEvent > 0 Then LeftLine = .FirstLine: LeftColumn = .FirstColumn Else LeftLine = .AfterLine: LeftColumn = .AfterColumn
    End With
    With Intervals(RightIndex)
        If RightEvent > 0 Then RightLine = .FirstLine: RightColumn = .FirstColumn Else RightLine = .AfterLine: RightColumn = .AfterColumn
    End With
    If LeftLine <> RightLine Then Return LeftLine < RightLine
    If LeftColumn <> RightColumn Then Return LeftColumn < RightColumn
    If (LeftEvent < 0) <> (RightEvent < 0) Then Return LeftEvent < 0
    If LeftEvent > 0 Then
        If Intervals(LeftIndex).EndingPoint <> Intervals(RightIndex).EndingPoint Then Return Intervals(LeftIndex).EndingPoint <> 0
        If Intervals(LeftIndex).AfterLine <> Intervals(RightIndex).AfterLine Then _
            Return Intervals(LeftIndex).AfterLine > Intervals(RightIndex).AfterLine
        If Intervals(LeftIndex).AfterColumn <> Intervals(RightIndex).AfterColumn Then _
            Return Intervals(LeftIndex).AfterColumn > Intervals(RightIndex).AfterColumn
        Return LeftIndex < RightIndex
    End If
    If Intervals(LeftIndex).FirstLine <> Intervals(RightIndex).FirstLine Then _
        Return Intervals(LeftIndex).FirstLine > Intervals(RightIndex).FirstLine
    If Intervals(LeftIndex).FirstColumn <> Intervals(RightIndex).FirstColumn Then _
        Return Intervals(LeftIndex).FirstColumn > Intervals(RightIndex).FirstColumn
    Return LeftIndex > RightIndex
End Function

Function StatementLayoutSort(Events() As Integer, ByVal EventCount As Integer, _
    Intervals() As StatementLayoutInterval, ByRef WorkLeft As LongInt) As Integer
    ' Bottom-up merge sort bounds work and stack depth independently of input.
    Dim As Integer Scratch(Any)
    ReDim Scratch(0 To EventCount - 1)
    Dim As Integer MergeWidth = 1
    Do While MergeWidth < EventCount
        Dim As Integer First = 0
        Do While First < EventCount
            Dim As Integer Middle = First + MergeWidth, After = First + MergeWidth * 2
            If Middle > EventCount Then Middle = EventCount
            If After > EventCount Then After = EventCount
            Dim As Integer LeftIndex = First, RightIndex = Middle
            For TargetIndex As Integer = First To After - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If LeftIndex < Middle AndAlso (RightIndex >= After OrElse _
                    StatementLayoutEventBefore(Events(LeftIndex), Events(RightIndex), Intervals())) Then
                    Scratch(TargetIndex) = Events(LeftIndex): LeftIndex += 1
                Else
                    Scratch(TargetIndex) = Events(RightIndex): RightIndex += 1
                End If
            Next TargetIndex
            First = After
        Loop
        For Index As Integer = 0 To EventCount - 1: Events(Index) = Scratch(Index): Next Index
        MergeWidth *= 2
    Loop
    Return -1
End Function

Function StatementLayoutRemember(ByVal FileRow As LongInt, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, Sites() As StatementLayoutSite, Heads() As Integer, _
    ByRef SiteCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Bucket = CInt((CULngInt(FileRow) * 131u + CULngInt(LineNumber)) Mod 65536)
    Dim As Integer Index = Heads(Bucket) - 1
    Do While Index >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "statement finding lookup budget exceeded": Return 0
        With Sites(Index)
            If .FileRow = FileRow AndAlso .LineNumber = LineNumber Then
                If ColumnNumber < .ColumnNumber Then .ColumnNumber = ColumnNumber
                Return -1
            End If
            Index = .NextHash - 1
        End With
    Loop
    If SiteCount >= STATEMENT_LAYOUT_SITE_LIMIT Then FailureText = "physical statement finding limit exceeded": Return 0
    If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2 - 1)
    With Sites(SiteCount)
        .FileRow = FileRow: .LineNumber = LineNumber: .ColumnNumber = ColumnNumber
        .NextHash = Heads(Bucket)
    End With
    Heads(Bucket) = SiteCount + 1: SiteCount += 1
    Return -1
End Function

Function StatementLayoutSweep(ByVal SourceRow As LongInt, ByVal FileRow As LongInt, _
    ByRef RawText As String, ByRef EventIndex As Integer, Events() As Integer, _
    ByVal EventCount As Integer, Intervals() As StatementLayoutInterval, PointHeads() As Integer, _
    Sites() As StatementLayoutSite, Heads() As Integer, ByRef SiteCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Text = RawText, EncodingText = Schema27Value(FileRow, 5)
    Dim As Integer DeclaredUtf8, RawWidth, BomBytes
    Select Case EncodingText
    Case "utf-8-bom": DeclaredUtf8 = -1: BomBytes = 3: Text = Mid(RawText, 4)
    Case "utf-16le", "utf-16be"
        RawWidth = 2: BomBytes = 2: DeclaredUtf8 = -1
        If SourceUnicodeDecodeWide(RawText, Text, FailureText) = 0 Then Return 0
    Case "utf-32le", "utf-32be"
        RawWidth = 4: BomBytes = 4: DeclaredUtf8 = -1
        If SourceUnicodeDecodeWide(RawText, Text, FailureText) = 0 Then Return 0
    Case "unmarked-bytes"
    Case Else: FailureText = "statement source encoding unavailable": Return 0
    End Select
    If InStr(Text, Chr(0)) Then FailureText = "statement source contains NUL": Return 0
    Dim As Integer Stack(Any)
    ReDim Stack(0 To EventCount \ 2)
    Dim As Integer StackCount, Position = 1, LineNumber = 1
    Dim As LongInt RawOffset = BomBytes
    Do While Position <= Len(Text)
        If LineNumber > SOURCE_UNICODE_MAX_LINES Then FailureText = "statement physical line limit exceeded": Return 0
        Dim As Integer AfterLine = Position
        Do While AfterLine <= Len(Text)
            Dim As Integer ByteValue = Asc(Text, AfterLine)
            If ByteValue = 10 OrElse ByteValue = 13 Then Exit Do
            AfterLine += 1
        Loop
        Dim As String SourceLine = Mid(Text, Position, AfterLine - Position)
        WorkLeft -= CLngInt(Len(SourceLine)) * 2
        If WorkLeft < 0 Then FailureText = "statement source validation budget exceeded": Return 0
        Dim As Integer ColumnNumber = 1, PreviousColumn, Cursor = 1, ByteLength
        Dim As UInteger CodePoint
        Dim As LongInt FirstOwner
        Do While Cursor <= Len(SourceLine)
            Do While EventIndex < EventCount
                Dim As Integer IntervalIndex = Abs(Events(EventIndex)) - 1
                If Intervals(IntervalIndex).SourceRow <> SourceRow Then Exit Do
                Dim As Integer BoundaryLine, BoundaryColumn
                Dim As LongInt BoundaryByte
                With Intervals(IntervalIndex)
                    If Events(EventIndex) > 0 Then
                        BoundaryLine = .FirstLine: BoundaryColumn = .FirstColumn: BoundaryByte = .FirstByte
                    Else
                        BoundaryLine = .AfterLine: BoundaryColumn = .AfterColumn: BoundaryByte = .AfterByte
                    End If
                End With
                If BoundaryLine > LineNumber OrElse (BoundaryLine = LineNumber AndAlso BoundaryColumn > ColumnNumber - 1) Then Exit Do
                If BoundaryLine <> LineNumber OrElse BoundaryColumn <> ColumnNumber - 1 OrElse _
                   (BoundaryByte >= 0 AndAlso BoundaryByte <> RawOffset) Then
                    FailureText = "native statement endpoint disagrees with verified physical source": Return 0
                End If
                If Events(EventIndex) > 0 Then
                    With Intervals(IntervalIndex)
                        If .EndingPoint Then
                            If .Ignored = 0 AndAlso StatementLayoutEndingOwner(SourceRow, .AfterByte, Intervals(), PointHeads(), WorkLeft) = .OwnerRow Then
                                If PreviousColumn = 0 Then FailureText = "native ending has no preceding source scalar": Return 0
                                If FirstOwner = 0 Then
                                    FirstOwner = .OwnerRow
                                ElseIf FirstOwner <> .OwnerRow Then
                                    If StatementLayoutRemember(FileRow, LineNumber, PreviousColumn, Sites(), Heads(), SiteCount, WorkLeft, FailureText) = 0 Then Return 0
                                End If
                            End If
                        Else
                            Stack(StackCount) = IntervalIndex: StackCount += 1
                        End If
                    End With
                Else
                    If StackCount = 0 OrElse Stack(StackCount - 1) <> IntervalIndex Then
                        FailureText = "native statement ownership is not nested": Return 0
                    End If
                    StackCount -= 1
                End If
                EventIndex += 1
            Loop
            If SourceLengthReadScalar(SourceLine, Cursor, DeclaredUtf8, CodePoint, ByteLength) = 0 Then
                FailureText = "statement source scalar unavailable": Return 0
            End If
            Dim As String Ch = Mid(SourceLine, Cursor, ByteLength)
            If StackCount > 0 AndAlso Len(Trim(Ch, Any Chr(9, 12, 32))) Then
                Dim As Integer CurrentInterval = Stack(StackCount - 1)
                If Intervals(CurrentInterval).Ignored = 0 Then
                    Dim As LongInt OwnerRow = Intervals(CurrentInterval).OwnerRow
                    If FirstOwner = 0 Then
                        FirstOwner = OwnerRow
                    ElseIf OwnerRow <> FirstOwner Then
                        If StatementLayoutRemember(FileRow, LineNumber, ColumnNumber, Sites(), Heads(), SiteCount, WorkLeft, FailureText) = 0 Then Return 0
                    End If
                End If
            End If
            Dim As Integer Units = IIf(CodePoint > &HFFFF AndAlso CodePoint <= &H10FFFF, 2, 1)
            If RawWidth = 2 Then
                RawOffset += Units * 2
            ElseIf RawWidth = 4 Then
                RawOffset += 4
            Else
                RawOffset += ByteLength
            End If
            PreviousColumn = ColumnNumber
            Cursor += ByteLength: ColumnNumber += Units
        Loop
        ' Endpoints on line endings must be consumed before advancing. No
        ' statement range may open on newline bytes in an accepted program.
        Do While EventIndex < EventCount
            Dim As Integer IntervalIndex = Abs(Events(EventIndex)) - 1
            If Intervals(IntervalIndex).SourceRow <> SourceRow OrElse _
               Intervals(IntervalIndex).AfterLine <> LineNumber OrElse _
               Intervals(IntervalIndex).AfterColumn <> ColumnNumber - 1 Then Exit Do
            If Events(EventIndex) > 0 AndAlso Intervals(IntervalIndex).EndingPoint = 0 Then Exit Do
            If Intervals(IntervalIndex).AfterByte <> RawOffset Then
                FailureText = "native statement ending byte offset disagrees with verified source": Return 0
            End If
            With Intervals(IntervalIndex)
                If .EndingPoint Then
                    If .Ignored = 0 AndAlso StatementLayoutEndingOwner(SourceRow, .AfterByte, Intervals(), PointHeads(), WorkLeft) = .OwnerRow Then
                        If PreviousColumn = 0 Then FailureText = "native ending has no preceding source scalar": Return 0
                        If FirstOwner = 0 Then
                            FirstOwner = .OwnerRow
                        ElseIf FirstOwner <> .OwnerRow Then
                            If StatementLayoutRemember(FileRow, LineNumber, PreviousColumn, Sites(), Heads(), SiteCount, WorkLeft, FailureText) = 0 Then Return 0
                        End If
                    End If
                Else
                    If StackCount = 0 OrElse Stack(StackCount - 1) <> IntervalIndex Then
                        FailureText = "native statement ending ownership unavailable": Return 0
                    End If
                    StackCount -= 1
                End If
            End With
            EventIndex += 1
        Loop
        Position = AfterLine
        If Position <= Len(Text) Then
            Dim As Integer EndingBytes = 1
            If Mid(Text, Position, 2) = Chr(13, 10) Then EndingBytes = 2
            Position += EndingBytes
            RawOffset += EndingBytes * IIf(RawWidth = 0, 1, RawWidth)
        End If
        LineNumber += 1
    Loop
    If StackCount <> 0 OrElse (EventIndex < EventCount AndAlso _
       Intervals(Abs(Events(EventIndex)) - 1).SourceRow = SourceRow) Then
        FailureText = "native statement endpoints exceed verified source": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic publication with physical included-source suppressions
' -------------------------------------------------------------------------

Sub RunStatementLayoutChecks(ByRef FilePath As String)
    If SemanticStatementLayoutEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        ' Implicit style review can run on fragments or without a compiler.
        ' Explicit selection and the semantic CI gate must expose missing facts.
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: statement layout requires a complete accepted native model for " + FilePath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = STATEMENT_LAYOUT_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(Any)
    Dim As LongInt VerifiedFiles(Any)
    Dim As Integer FileCount
    ReDim SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT): ReDim VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: statement layout " + FailureText: Exit Sub
    End If
    Dim As StatementLayoutInterval Intervals(Any)
    Dim As Integer IntervalCount, PointHeads(Any)
    ReDim Intervals(0 To 255): ReDim PointHeads(0 To 65535)
    If StatementLayoutIntervals(Intervals(), PointHeads(), IntervalCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: statement layout " + FailureText: Exit Sub
    End If
    If IntervalCount = 0 Then Exit Sub
    Dim As Integer Events(Any), EventCount
    ReDim Events(0 To IntervalCount * 2 - 1)
    For Index As Integer = 0 To IntervalCount - 1
        Events(EventCount) = Index + 1: EventCount += 1
        If Intervals(Index).EndingPoint = 0 Then Events(EventCount) = -Index - 1: EventCount += 1
    Next Index
    If StatementLayoutSort(Events(), EventCount, Intervals(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: statement layout event sort budget exceeded": Exit Sub
    End If
    Dim As StatementLayoutSite Sites(Any)
    Dim As Integer Heads(Any), SiteCount, EventIndex
    ReDim Sites(0 To 255): ReDim Heads(0 To 65535)
    Do While EventIndex < EventCount
        Dim As LongInt SourceRow = Intervals(Abs(Events(EventIndex)) - 1).SourceRow
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer Slot = 1
        Do While Slot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "statement source lookup budget exceeded": Exit Do
            If VerifiedFiles(Slot) = FileRow Then Exit Do
            Slot += 1
        Loop
        If Slot > FileCount Then FailureText = "statement physical revision unavailable"
        If Len(FailureText) Then Exit Do
        If StatementLayoutSweep(SourceRow, FileRow, SourceBytes(Slot), EventIndex, Events(), EventCount, _
            Intervals(), PointHeads(), Sites(), Heads(), SiteCount, WorkLeft, FailureText) = 0 Then Exit Do
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "statement layout work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: statement layout " + FailureText: Exit Sub
    If SiteCount > 0 AndAlso SiteCount > WorkLeft \ (CLngInt(FindingCount) + SiteCount) Then
        RecordAnalysisFailure "fb-linter: statement layout publication budget exceeded": Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Index As Integer = 0 To SiteCount - 1
        With Sites(Index)
            ConstantReportAt Schema27Value(.FileRow, 2), .LineNumber, .ColumnNumber, "FBL-STYLE-004", _
                "multiple compiler-recognized statements share one physical line; expand inline branches and put separate statements on separate lines.", "style"
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_statement_layout.bi
