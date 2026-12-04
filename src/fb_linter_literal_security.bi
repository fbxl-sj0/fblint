' Project: fb-linter original literal security policies
' File: fb_linter_literal_security.bi
' Purpose: Review possible wildcard addresses and configured temporary prefixes.
' Responsibilities: Native literal groups, decoded values and atomic findings.
' This file intentionally does NOT prove binding, file creation, taint or safety.
#Ifndef FB_LINTER_LITERAL_SECURITY_BI
#Define FB_LINTER_LITERAL_SECURITY_BI
#Include Once "fb_linter_literal_group_inputs.bi"

' All scratch belongs to one synchronous accepted context. The borrowed frozen
' provider supplies counted token/group closure; it is not a source quote scan.
Const LITERAL_SECURITY_WORK_LIMIT As LongInt = 134217728
Const LITERAL_SECURITY_VALUE_LIMIT As Integer = 1048576
Const LITERAL_SECURITY_PREFIX_BYTES As Integer = 65536

' -------------------------------------------------------------------------
' Explicit prefix configuration
' -------------------------------------------------------------------------

Sub LiteralSecurityAddPrefix(ByRef PrefixText As String, ByVal IsExtension As Integer, ByVal FromCli As Integer = 0)
    If InStr(PrefixText, Chr(0)) OrElse Len(PrefixText) > LITERAL_SECURITY_PREFIX_BYTES Then
        Print "fb-linter: literal temporary prefix contains NUL or exceeds its byte limit": End 2
    End If
    Dim As Integer Position = 1, ByteLength
    Dim As UInteger Scalar
    Do While Position <= Len(PrefixText)
        If SourceLengthReadScalar(PrefixText, Position, -1, Scalar, ByteLength) = 0 OrElse Scalar > &H10FFFF Then
            Print "fb-linter: literal temporary prefix is not valid UTF-8": End 2
        End If
        Position += ByteLength
    Loop
    If IsExtension Then
        If FromCli AndAlso Options.LiteralTempExtendCliSeen = 0 Then Options.LiteralTempExtendPrefixes = ""
        If FromCli Then Options.LiteralTempExtendCliSeen = -1
        If Len(Options.LiteralTempExtendPrefixes) > LITERAL_SECURITY_PREFIX_BYTES - Len(PrefixText) - 1 Then
            Print "fb-linter: literal temporary extension prefixes exceed their byte limit": End 2
        End If
        Options.LiteralTempExtendPrefixes += PrefixText + Chr(0)
    Else
        If FromCli AndAlso Options.LiteralTempCliSeen = 0 Then Options.LiteralTempPrefixes = ""
        If FromCli Then Options.LiteralTempCliSeen = -1
        Options.LiteralTempPrefixesSet = -1
        If Len(Options.LiteralTempPrefixes) > LITERAL_SECURITY_PREFIX_BYTES - Len(PrefixText) - 1 Then
            Print "fb-linter: literal temporary prefixes exceed their byte limit": End 2
        End If
        Options.LiteralTempPrefixes += PrefixText + Chr(0)
    End If
End Sub

Function LiteralSecurityPrefixes() As String
    Dim As String Prefixes = Options.LiteralTempPrefixes
    If Options.LiteralTempPrefixesSet = 0 Then Prefixes = "/tmp" + Chr(0) + "/var/tmp" + Chr(0) + "/dev/shm" + Chr(0)
    Return Prefixes + Options.LiteralTempExtendPrefixes
End Function

Private Function LiteralSecurityTemporary(ByRef ValueText As String, ByRef Prefixes As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Position = 1
    Do While Position <= Len(Prefixes)
        Dim As Integer After = InStr(Position, Prefixes, Chr(0))
        If After = 0 Then WorkLeft = -1: Return 0
        Dim As String PrefixText = Mid(Prefixes, Position, After - Position)
        WorkLeft -= Len(PrefixText) + 1
        If WorkLeft < 0 Then Return 0
        ' Like upstream, this is a literal, case-sensitive starts-with check.
        ' No separator boundary, filesystem normalization or target guess is added.
        If Left(ValueText, Len(PrefixText)) = PrefixText Then Return -1
        Position = After + 1
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Full decoded values, including embedded NUL and wide surrogate pairs
' -------------------------------------------------------------------------

Private Function LiteralSecurityValue(ByVal ExpressionRow As LongInt, ByRef ValueText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(ValueRow, 3), HexText = Schema27Value(ValueRow, 4)
    Dim As Integer HexWidth = IIf(KindText = "bytes", 2, 8)
    If ValueRow = 0 OrElse (KindText <> "bytes" AndAlso KindText <> "wide-units") OrElse _
       Len(HexText) > LITERAL_SECURITY_VALUE_LIMIT * HexWidth OrElse Schema20Hex(HexText, HexWidth) = 0 Then
        FailureText = "literal security decoded value is unavailable or invalid": Return 0
    End If
    ValueText = Space((Len(HexText) \ HexWidth) * IIf(HexWidth = 2, 1, 4))
    Dim As Integer Written, Position = 1
    Do While Position <= Len(HexText)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal security value budget exceeded": Return 0
        Dim As ULong UnitValue = CULng(ValULng("&H" + Mid(HexText, Position, HexWidth)))
        Position += HexWidth
        If HexWidth = 2 Then
            ValueText[Written] = CUByte(UnitValue): Written += 1
        Else
            If UnitValue >= &HD800UL AndAlso UnitValue <= &HDBFFUL AndAlso Position <= Len(HexText) Then
                Dim As ULong LowUnit = CULng(ValULng("&H" + Mid(HexText, Position, 8)))
                If LowUnit >= &HDC00UL AndAlso LowUnit <= &HDFFFUL Then
                    UnitValue = &H10000UL + ((UnitValue - &HD800UL) Shl 10) + LowUnit - &HDC00UL
                    Position += 8
                End If
            End If
            Dim As Integer ByteLength = SourceUnicodeWriteScalar(ValueText, Written, UnitValue)
            If ByteLength = 0 Then
                ' An invalid scalar cannot equal a valid UTF-8 prefix. Preserve
                ' an opaque unit instead of dropping it or terminating at NUL.
                ValueText[Written] = &HFF: ByteLength = 1
            End If
            Written += ByteLength
        End If
    Loop
    ValueText = Left(ValueText, Written)
    Return -1
End Function

Private Function LiteralSecurityRoot(ByVal RowIndex As LongInt, Parents() As Long, Roots() As Long, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt RootRow = RowIndex
    Do While Parents(RootRow) > 0 AndAlso Roots(RootRow) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        RootRow = Parents(RootRow)
    Loop
    If Roots(RootRow) > 0 Then RootRow = Roots(RootRow)
    Do While RowIndex <> RootRow AndAlso Roots(RowIndex) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt NextRow = Parents(RowIndex)
        Roots(RowIndex) = CLng(RootRow): RowIndex = NextRow
    Loop
    Return RootRow
End Function

' -------------------------------------------------------------------------
' Complete original groups and staged possible-hazard publication
' -------------------------------------------------------------------------

Sub RunLiteralSecurityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer AddressEnabled = RuleIsEnabled("FBL-SEC-035", "sec")
    Dim As Integer TemporaryEnabled = RuleIsEnabled("FBL-SEC-036", "sec")
    If AddressEnabled = 0 AndAlso TemporaryEnabled = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: literal security needs complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 3) = {"string-literal-inputs", "string-literal-lexemes", "string-literal-adjacency-inputs", "parsed-macro-expressions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: literal security needs " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = LITERAL_SECURITY_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As LiteralAdjacencyIndex Adjacency
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then RecordAnalysisFailure "fb-linter: literal security input closure incomplete": Exit Sub
    If LiteralAdjacencyBuild(Adjacency, Inputs(), InputCount, WorkLeft, FailureText) = 0 OrElse _
       ImplicitLiteralCoverage(Adjacency, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Parents(), Roots(), Heads(), Tails(), NextToken(), GroupRows()
    ReDim Parents(0 To Schema27RowCount): ReDim Roots(0 To Schema27RowCount)
    ReDim Heads(0 To Schema27RowCount): ReDim Tails(0 To Schema27RowCount)
    ReDim NextToken(0 To InputCount): ReDim GroupRows(0 To InputCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal security group budget exceeded": Exit Do
        If Adjacency.LeftRows(RowIndex) > 0 Then
            For Side As Integer = 0 To 1
                Dim As LongInt ChildRow = IIf(Side = 0, Adjacency.LeftRows(RowIndex), Adjacency.RightRows(RowIndex))
                If Parents(ChildRow) > 0 Then FailureText = "literal security token has multiple group parents": Exit For
                Parents(ChildRow) = CLng(RowIndex)
            Next Side
            If Len(FailureText) Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Sites()
    ReDim Sites(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        If Len(FailureText) Then Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow, ExpressionRow = Schema27Find("E", LTrim(Str(Inputs(Slot).ExpressionId)))
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Inputs(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 OrElse _
           QuoteEscapeSite(Inputs(Slot), Unnecessary, Sites(Slot), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt RootRow = LiteralSecurityRoot(ExpressionRow, Parents(), Roots(), WorkLeft)
        If RootRow = 0 Then FailureText = "literal security group root unavailable": Exit For
        GroupRows(Slot) = CLng(RootRow)
        If Heads(RootRow) = 0 Then
            Heads(RootRow) = CLng(Slot)
        Else
            NextToken(Tails(RootRow)) = CLng(Slot)
        End If
        Tails(RootRow) = CLng(Slot)
    Next Slot
    Dim As OriginalNameFinding Pending()
    ReDim Pending(0 To InputCount * 2)
    Dim As Integer PendingCount
    Dim As String Prefixes = LiteralSecurityPrefixes()
    For Slot As LongInt = 1 To InputCount
        If Len(FailureText) Then Exit For
        If GroupRows(Slot) = 0 Then Continue For
        Dim As LongInt RootRow = GroupRows(Slot)
        If Heads(RootRow) <> Slot Then Continue For
        Dim As String ValueText
        If Schema27Find("C", "expression", Schema27Value(RootRow, 1)) > 0 Then
            If LiteralSecurityValue(RootRow, ValueText, WorkLeft, FailureText) = 0 Then Exit For
        Else
            ' A mixed byte/wide adjacent group can lower to a runtime concat.
            ' Its original literal components still prove ASCII prefixes. Do
            ' not invent locale-dependent widening for non-ASCII byte values.
            Dim As LongInt TokenSlot = Slot
            Do While TokenSlot > 0
                Dim As String PartText
                Dim As LongInt TokenRow = Schema27Find("E", LTrim(Str(Inputs(TokenSlot).ExpressionId)))
                If LiteralSecurityValue(TokenRow, PartText, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(TokenRow, 1))
                If Schema27Value(ValueRow, 3) = "bytes" Then
                    For ByteIndex As Integer = 0 To Len(PartText) - 1
                        If PartText[ByteIndex] > 127 Then PartText[ByteIndex] = &HFF
                    Next ByteIndex
                End If
                If Len(PartText) > LITERAL_SECURITY_VALUE_LIMIT - Len(ValueText) Then FailureText = "literal security group value limit exceeded": Exit Do
                WorkLeft -= Len(PartText)
                ValueText += PartText
                TokenSlot = NextToken(TokenSlot)
            Loop
        End If
        If Len(FailureText) Then Exit For
        Dim As Integer AddressHit = AddressEnabled AndAlso ValueText = "0.0.0.0"
        Dim As Integer TemporaryHit = TemporaryEnabled AndAlso LiteralSecurityTemporary(ValueText, Prefixes, WorkLeft)
        For Kind As Integer = 0 To 1
            If (Kind = 0 AndAlso AddressHit = 0) OrElse (Kind = 1 AndAlso TemporaryHit = 0) Then Continue For
            With Pending(PendingCount)
                .Site = Sites(Slot)
                .RuleId = IIf(Kind = 0, "FBL-SEC-035", "FBL-SEC-036")
                .MessageText = IIf(Kind = 0, _
                    "Compiler-decoded literal is the IPv4 wildcard address; possible binding to all interfaces requires an exposure review. This is not proof that a socket is bound.", _
                    "Compiler-decoded literal begins with a configured temporary-directory prefix; review secure unique creation and permissions. This is not proof that a file is created.")
            End With
            PendingCount += 1
        Next Kind
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "literal security work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: literal security publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "sec"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_literal_security.bi
