' Project: fb-linter trivial regex policy
' File: fb_linter_trivial_regex.bi
' Purpose: Recognize constant regex languages expressible by simple text tests.
' Responsibilities: Selected dialect, literal/anchor grammar and atomic advice.
' This file intentionally does NOT rewrite matching, offsets or capture consumers.
#Ifndef FB_LINTER_TRIVIAL_REGEX_BI
#Define FB_LINTER_TRIVIAL_REGEX_BI

Const TRIVIAL_REGEX_DEPTH_LIMIT As Integer = 64

' Shapes describe the accepted pattern language, never source spellings:
' L is literal text, S start assertion, E strict end, D newline-aware end,
' and W a standalone boundary assertion. Adjacent literals collapse to L.
' Unsupported constructs remain unknown, even if a library could optimize them.
Declare Function TrivialRegexSequence(Units() As ULong, ByRef Position As LongInt, _
    ByVal Count As LongInt, ByVal Dialect As Integer, ByVal Depth As Integer, _
    ByRef Shape As String, ByRef WorkLeft As LongInt) As Integer

Private Function TrivialRegexEscape(Units() As ULong, ByRef Position As LongInt, _
    ByVal Count As LongInt, ByVal Dialect As Integer, ByRef Shape As String, _
    ByRef WorkLeft As LongInt, ByVal InClass As Integer = 0) As Integer
    If Position >= Count Then Return 0
    Dim As ULong UnitValue = Units(Position): Position += 1
    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
    Dim As Integer IsLetter = (UnitValue >= 65 AndAlso UnitValue <= 90) OrElse _
        (UnitValue >= 97 AndAlso UnitValue <= 122)
    Dim As Integer DigitUnit = (UnitValue >= 48 AndAlso UnitValue <= 57)
    Shape = "L"
    If Dialect <> 1 Then
        ' POSIX BRE escaped grouping/intervals differ from PCRE and ERE.
        ' Undefined letter escapes do not establish a portable literal.
        If IsLetter OrElse DigitUnit Then Return 0
        If Dialect = 3 AndAlso InStr("()+?{}|", Chr(UnitValue)) Then Return 0
        Return (UnitValue < 128)
    End If
    If UnitValue = Asc("A") AndAlso InClass = 0 Then Shape = "S": Return -1
    If UnitValue = Asc("z") AndAlso InClass = 0 Then Shape = "E": Return -1
    If UnitValue = Asc("Z") AndAlso InClass = 0 Then Shape = "D": Return -1
    If (UnitValue = Asc("b") OrElse UnitValue = Asc("B")) AndAlso InClass = 0 Then Shape = "W": Return -1
    If InStr("nrtfae", Chr(UnitValue)) AndAlso UnitValue < 128 Then Return -1
    If UnitValue = Asc("b") AndAlso InClass Then Return -1
    If UnitValue = Asc("0") Then
        For Index As Integer = 1 To 2
            If Position >= Count OrElse Units(Position) < 48 OrElse Units(Position) > 55 Then Exit For
            WorkLeft -= 1: Position += 1
        Next Index
        Return (WorkLeft >= 0)
    End If
    If UnitValue = Asc("c") Then
        If Position >= Count OrElse Units(Position) > 127 Then Return 0
        WorkLeft -= 1: Position += 1: Return (WorkLeft >= 0)
    End If
    If UnitValue = Asc("x") OrElse UnitValue = Asc("o") Then
        Dim As Integer Braced, Digits
        If Position < Count AndAlso Units(Position) = Asc("{") Then Braced = -1: Position += 1
        If UnitValue = Asc("o") AndAlso Braced = 0 Then Return 0
        Do While Position < Count
            Dim As ULong DigitValue = Units(Position)
            Dim As Integer ValidDigit = (DigitValue >= 48 AndAlso DigitValue <= 55)
            If UnitValue = Asc("x") Then ValidDigit = ValidDigit OrElse _
                (DigitValue >= 56 AndAlso DigitValue <= 57) OrElse _
                (DigitValue >= 65 AndAlso DigitValue <= 70) OrElse (DigitValue >= 97 AndAlso DigitValue <= 102)
            If ValidDigit = 0 Then Exit Do
            WorkLeft -= 1: If WorkLeft < 0 OrElse Digits >= 8 Then Return 0
            Digits += 1: Position += 1
            If Braced = 0 AndAlso Digits = 2 Then Exit Do
        Loop
        If Digits = 0 Then Return 0
        If Braced Then
            If Position >= Count OrElse Units(Position) <> Asc("}") Then Return 0
            Position += 1
        End If
        Return -1
    End If
    If IsLetter OrElse DigitUnit OrElse UnitValue > 127 Then Return 0
    Return -1
End Function

Private Function TrivialRegexAtom(Units() As ULong, ByRef Position As LongInt, _
    ByVal Count As LongInt, ByVal Dialect As Integer, ByVal Depth As Integer, _
    ByRef Shape As String, ByRef QuoteUnits As Integer, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1: If WorkLeft < 0 OrElse Position >= Count Then Return 0
    Dim As ULong UnitValue = Units(Position): Position += 1
    Shape = "L": QuoteUnits = -1
    Select Case UnitValue
    Case 94: Shape = "S" ' ^
    Case 36: Shape = "D" ' $
    Case 92 ' Backslash; PCRE quoting makes metacharacters literal.
        If Dialect = 1 AndAlso Position < Count AndAlso Units(Position) = Asc("Q") Then
            Position += 1: Shape = "": QuoteUnits = 0
            Do While Position < Count
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Units(Position) = 92 AndAlso Position + 1 < Count AndAlso Units(Position + 1) = Asc("E") Then
                    Position += 2: Return -1
                End If
                Shape = "L": Position += 1
                If QuoteUnits < 2 Then QuoteUnits += 1
            Loop
            Return -1
        End If
        Return TrivialRegexEscape(Units(), Position, Count, Dialect, Shape, WorkLeft)
    Case 40 ' Only a noncapturing PCRE group can be removed without capture use.
        If Dialect = 3 Then Return -1
        If Dialect <> 1 OrElse Position + 1 >= Count OrElse _
           Units(Position) <> Asc("?") OrElse Units(Position + 1) <> Asc(":") Then Return 0
        Position += 2
        If TrivialRegexSequence(Units(), Position, Count, Dialect, Depth + 1, Shape, WorkLeft) = 0 Then Return 0
        If Position >= Count OrElse Units(Position) <> Asc(")") Then Return 0
        Position += 1
    Case 91 ' A singleton class has the language of one literal unit.
        If Position >= Count OrElse Units(Position) = Asc("^") Then Return 0
        Dim As ULong FirstUnit = Units(Position)
        If FirstUnit = Asc("]") Then
            Position += 1
        ElseIf FirstUnit = 92 AndAlso Dialect = 1 Then
            Position += 1
            If TrivialRegexEscape(Units(), Position, Count, Dialect, Shape, WorkLeft, -1) = 0 OrElse Shape <> "L" Then Return 0
        Else
            If FirstUnit = Asc("[") OrElse FirstUnit = 92 Then Return 0
            Position += 1
            If Position + 1 < Count AndAlso Units(Position) = Asc("-") AndAlso Units(Position + 1) = FirstUnit Then Position += 2
        End If
        If Position >= Count OrElse Units(Position) <> Asc("]") Then Return 0
        Position += 1: Shape = "L"
    Case 46, 42: Return 0 ' Dot and star do not describe literal text.
    Case 43, 63, 123, 125, 41, 124
        If Dialect <> 3 Then Return 0
    End Select
    Return -1
End Function

Function TrivialRegexSequence(Units() As ULong, ByRef Position As LongInt, _
    ByVal Count As LongInt, ByVal Dialect As Integer, ByVal Depth As Integer, _
    ByRef Shape As String, ByRef WorkLeft As LongInt) As Integer
    If Depth >= TRIVIAL_REGEX_DEPTH_LIMIT Then Return 0
    Shape = ""
    Dim As Integer HasAlternative
    Do While Position < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ULong UnitValue = Units(Position)
        If Dialect <> 3 AndAlso UnitValue = Asc(")") Then Exit Do
        If Dialect <> 3 AndAlso UnitValue = Asc("|") Then
            ' Clippy classifies an alternation only when every arm is empty.
            If Len(Shape) Then Return 0
            HasAlternative = -1: Position += 1: Continue Do
        End If
        Dim As String AtomShape
        Dim As Integer QuoteUnits
        If TrivialRegexAtom(Units(), Position, Count, Dialect, Depth, AtomShape, QuoteUnits, WorkLeft) = 0 Then Return 0
        If Dialect <> 3 AndAlso Position < Count AndAlso Units(Position) = Asc("{") Then
            Dim As LongInt StartPosition = Position
            Position += 1
            If Position >= Count OrElse (Units(Position) <> Asc("0") AndAlso Units(Position) <> Asc("1")) Then Return 0
            Dim As ULong RepeatCount = Units(Position): Position += 1
            If Position < Count AndAlso Units(Position) = Asc(",") Then
                Position += 1
                If Position >= Count OrElse Units(Position) <> RepeatCount Then Return 0
                Position += 1
            End If
            If Position >= Count OrElse Units(Position) <> Asc("}") Then Return 0
            Position += 1: WorkLeft -= Position - StartPosition
            ' A quantifier after \Qab\E applies only to b. The quote is a
            ' lexical mode, unlike a noncapturing group. Empty quotes can
            ' expose a preceding atom; do not guess that backward association.
            If QuoteUnits = 0 Then Return 0
            If RepeatCount = Asc("0") Then AtomShape = IIf(QuoteUnits > 1, "L", "")
            If Position < Count AndAlso (Units(Position) = Asc("?") OrElse Units(Position) = Asc("+")) Then Position += 1
        End If
        If HasAlternative AndAlso Len(AtomShape) Then Return 0
        If AtomShape = "L" AndAlso Right(Shape, 1) = "L" Then Continue Do
        Shape += AtomShape
        If Len(Shape) > 4 Then Return 0
    Loop
    Return (WorkLeft >= 0)
End Function

Private Function TrivialRegexClassify(ByRef Memory As String, ByVal Count As ULongInt, _
    ByVal UnitBytes As Integer, ByVal Api As Integer, ByVal Flags As ULong, _
    ByRef Advice As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Dialect = 1, LiteralMode
    Select Case Api
    Case 2, 3
        ' Matching TRE headers: EXTENDED=1, NOSUB=8, LITERAL=16.
        If (Flags And Not &H19UL) Then Return 0
        Dialect = IIf(Flags And 1, 2, 3): LiteralMode = (Flags And &H10UL)
    Case 4
        ' PCRE2's POSIX wrapper always uses Perl syntax; NOSUB is &H20.
        If (Flags And Not &H20UL) Then Return 0
    Case 5 To 10
        ' Legacy UTF and DOLLAR_ENDONLY do not introduce case folding/callouts.
        If (Flags And Not &H820UL) Then Return 0
    Case 11 To 13
        ' PCRE2 UTF, LITERAL and DOLLAR_ENDONLY from the qualified native header.
        If (Flags And Not &H2080010UL) Then Return 0
        LiteralMode = (Flags And &H2000000UL)
    Case Else: Return 0
    End Select
    If Count > 65536 OrElse Count * UnitBytes > CULngInt(Len(Memory)) Then Return 0
    Dim As ULong Units()
    ReDim Units(0 To CLngInt(Count))
    Dim As UShort Marker = 1
    Dim As Integer LittleEndian = (*CPtr(UByte Ptr, @Marker) = 1)
    For Index As LongInt = 0 To CLngInt(Count) - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        For ByteIndex As Integer = 0 To UnitBytes - 1
            Dim As Integer ShiftBytes = IIf(LittleEndian, ByteIndex, UnitBytes - 1 - ByteIndex)
            Units(Index) Or= CULng(CUByte(Memory[Index * UnitBytes + ByteIndex])) Shl (ShiftBytes * 8)
        Next ByteIndex
    Next Index
    ' The native parser already validated UTF. Normalize only for grammar
    ' traversal so quoted character counts follow characters, not UTF bytes
    ' or surrogate halves. Non-UTF APIs deliberately retain raw code units.
    Dim As Integer UtfMode
    If Api >= 11 Then UtfMode = (Flags And &H80000UL)
    If Api >= 5 AndAlso Api <= 10 Then UtfMode = (Flags And &H800UL)
    If UtfMode Then
        Dim As LongInt ReadIndex, OutputCount
        Do While ReadIndex < CLngInt(Count)
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As ULong UnitValue = Units(ReadIndex)
            Dim As Integer Following
            If UnitBytes = 1 AndAlso UnitValue >= &HC0 Then
                If UnitValue < &HE0 Then
                    Following = 1: UnitValue And= &H1F
                ElseIf UnitValue < &HF0 Then
                    Following = 2: UnitValue And= &HF
                Else
                    Following = 3: UnitValue And= &H7
                End If
                If ReadIndex + Following >= CLngInt(Count) Then Return 0
                For Index As Integer = 1 To Following
                    UnitValue = (UnitValue Shl 6) Or (Units(ReadIndex + Index) And &H3F)
                Next Index
            ElseIf UnitBytes = 2 AndAlso UnitValue >= &HD800 AndAlso UnitValue <= &HDBFF Then
                Following = 1
                If ReadIndex + 1 >= CLngInt(Count) Then Return 0
                UnitValue = &H10000UL + ((UnitValue - &HD800UL) Shl 10) + Units(ReadIndex + 1) - &HDC00UL
            End If
            Units(OutputCount) = UnitValue: OutputCount += 1: ReadIndex += Following + 1
        Loop
        Count = CULngInt(OutputCount)
    End If
    Dim As String Shape
    Dim As LongInt Position
    If LiteralMode Then
        If Count Then Shape = "L"
    Else
        If TrivialRegexSequence(Units(), Position, CLngInt(Count), Dialect, 0, Shape, WorkLeft) = 0 OrElse Position <> CLngInt(Count) Then Return 0
    End If
    Select Case Shape
    Case "", "S", "E", "D", "W": Advice = "an empty or assertion-only pattern; review whether a regex is useful"
    Case "L": Advice = "literal text; consider a direct string search"
    Case "SL": Advice = "a start-anchored literal; consider a direct prefix test"
    Case "LE", "LD": Advice = "an end-anchored literal; consider a direct suffix test"
    Case "SLE", "SLD": Advice = "a literal bounded by start/end assertions; consider a direct text comparison"
    Case "SE", "SD": Advice = "only start/end assertions; consider testing the intended empty input directly"
    Case Else: Return 0
    End Select
    If InStr(Shape, "D") Then Advice += "; preserve the engine's final-newline and match-option behavior"
    Return -1
End Function

Sub RunTrivialRegexChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-036"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If SizeOf(RegexValidationResult) <> 272 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: trivial regex checks need complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 3) = {"selected-call-argument-inputs", "procedure-linkage", "string-literal-inputs", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: trivial regex checks need " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RAW_REGEX_WORK_LIMIT
    Dim As String FailureText
    Dim As UByte KnownBodies(0 To RAW_REGEX_API_COUNT)
    Dim As SemanticCallIndex Calls
    If RawRegexBodies(KnownBodies(), WorkLeft, FailureText) = 0 OrElse SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: trivial regex call inventory is incomplete for " + RootPath: Exit Sub
    Dim As FormalSpanFinding Sites(0 To INVALID_REGEX_FINDING_LIMIT - 1)
    Dim As String Messages(0 To INVALID_REGEX_FINDING_LIMIT - 1)
    Dim As LongInt SiteCount
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "trivial regex work budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As Integer Api = RawRegexApi(AliasText), PatternOrdinal
        ' The unqualified C name regcomp does not identify its provider.
        ' TRE, libc and PCRE POSIX wrappers are not interchangeable dialects.
        If Api <= 1 OrElse KnownBodies(Api) Then Continue For
        If RawRegexSignature(Schema27Number(CallRow, 9), Api, PatternOrdinal, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As ULongInt Flags
        Dim As Integer FlagOrdinal = IIf(Api <= 4 OrElse Api >= 11, 2, 1)
        If InvalidRegexNumber(Calls, CallSlot, FlagOrdinal, Flags, WorkLeft, FailureText) = 0 OrElse Flags > &HFFFFFFFFULL Then Continue For
        If Api >= 5 Then
            Dim As Integer ContextOrdinal = IIf(Api >= 11, 5, IIf(Api >= 8, 5, 4))
            Dim As ULongInt ContextValue
            If InvalidRegexNumber(Calls, CallSlot, ContextOrdinal, ContextValue, WorkLeft, FailureText) = 0 OrElse ContextValue <> 0 Then Continue For
        End If
        Dim As Integer UnitBytes = 1
        If Api = 3 Then UnitBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal)), "7"), 4))
        If Api = 6 OrElse Api = 9 OrElse Api = 12 Then UnitBytes = 2
        If Api = 7 OrElse Api = 10 OrElse Api = 13 Then UnitBytes = 4
        Dim As String PatternMemory
        Dim As ULongInt Units
        If InvalidRegexPattern(Calls, CallSlot, PatternOrdinal, UnitBytes, PatternMemory, Units, WorkLeft, FailureText) = 0 Then Continue For
        Dim As Integer NeedsTerminator = (Api < 11)
        If Api >= 11 Then
            Dim As ULongInt LengthValue
            If InvalidRegexNumber(Calls, CallSlot, 1, LengthValue, WorkLeft, FailureText) = 0 Then Continue For
            Dim As LongInt PointerBytes = Schema27Number(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 6)
            Dim As ULongInt ZeroTerminated = IIf(PointerBytes = 4, &HFFFFFFFFULL, &HFFFFFFFFFFFFFFFFULL)
            If LengthValue = ZeroTerminated Then
                NeedsTerminator = -1
            Else
                If LengthValue > Units Then Continue For
                Units = LengthValue
            End If
        End If
        If NeedsTerminator Then
            Dim As LongInt Position
            For Position = 0 To CLngInt(Units) - 1
                Dim As Integer IsZero = -1
                For ByteIndex As Integer = 0 To UnitBytes - 1
                    If PatternMemory[Position * UnitBytes + ByteIndex] <> 0 Then IsZero = 0
                Next ByteIndex
                If IsZero Then Exit For
            Next Position
            ' The native parser's spare terminator is not evidence about the
            ' caller's memory. Require a complete NUL unit in proved storage.
            If Position = CLngInt(Units) Then Continue For
            Units = CULngInt(Position)
        End If
        Dim As RegexValidationResult Result
        Dim As Long Status = RegexValidateNative(Api, UnitBytes, StrPtr(PatternMemory), Units, CULng(Flags), @Result)
        If Status <> Result.Status OrElse Status = -2 Then FailureText = "native regex compiler resource or ABI failure": Exit For
        If Status <> 0 Then Continue For
        Dim As String Advice
        If TrivialRegexClassify(PatternMemory, Units, UnitBytes, Api, CULng(Flags), Advice, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "trivial regex grammar budget exceeded": Exit For
            Continue For
        End If
        If SiteCount >= INVALID_REGEX_FINDING_LIMIT Then FailureText = "trivial regex finding limit exceeded": Exit For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If NativeSecurityCallLocation(Calls, CallSlot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "trivial regex physical site is unavailable": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Sites(SiteCount).Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        Sites(SiteCount).LineNumber = Schema27Number(LocationRow, 5)
        Sites(SiteCount).ColumnNumber = Schema27Number(LocationRow, 6) + 1
        Messages(SiteCount) = "The compiler-proved constant pattern accepted by " + AliasText + " is " + Advice + _
            ". Preserve regex match offsets, character units and capture consumers when changing it; no automatic rewrite."
        SiteCount += 1
    Next CallSlot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index)) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: trivial regex publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Messages(Index), "string", SEVERITY_WARNING
    Next Index
End Sub

#EndIf
' end of fb_linter_trivial_regex.bi
