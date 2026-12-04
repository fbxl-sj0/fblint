' Project: fb-linter unchecked C numeric input
' File: fb_linter_unchecked_c_conversions.bi
' Purpose: Classify selected C conversion APIs and actual scanf format units.
' Responsibilities: C ABI, constant byte grammar, physical sites and staged advice.
' This file intentionally does NOT infer validation by user code or rewrite calls.
#Ifndef FB_LINTER_UNCHECKED_C_CONVERSIONS_BI
#Define FB_LINTER_UNCHECKED_C_CONVERSIONS_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_string_values.bi"

Const UNCHECKED_CONVERSION_FINDING_LIMIT As LongInt = 8192

Type UncheckedConversionSite
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    MessageText As String
End Type

Private Function UncheckedConversionAppend(Sites() As UncheckedConversionSite, ByRef Count As LongInt, _
    ByRef Site As UncheckedConversionSite, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(Site.MessageText) + Len(Site.Path) + 1
    If WorkLeft < 0 OrElse Count >= UNCHECKED_CONVERSION_FINDING_LIMIT Then
        FailureText = "unchecked conversion finding storage exceeds work limit": Return 0
    End If
    If Count > UBound(Sites) Then
        Dim As LongInt Capacity = (UBound(Sites) + 1) * 2
        If Capacity > UNCHECKED_CONVERSION_FINDING_LIMIT Then Capacity = UNCHECKED_CONVERSION_FINDING_LIMIT
        ReDim Preserve Sites(0 To Capacity - 1)
    End If
    Sites(Count) = Site: Count += 1: Return -1
End Function

Private Function UncheckedConversionApi(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef FormatOrdinal As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
    Dim As Integer Api
    Select Case AliasText
    Case "atoi": Api = 1
    Case "atol": Api = 2
    Case "atoll": Api = 3
    Case "atof": Api = 4
    Case "scanf": Api = 5
    Case "sscanf": Api = 6
    Case "fscanf": Api = 7
    Case "vscanf": Api = 8
    Case "vsscanf": Api = 9
    Case "vfscanf": Api = 10
    Case Else: Return 0
    End Select
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(RowIndex, 9)
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As ConversionNumericType ResultType
    ' This rule uses the accepted schema index directly. Its existing selection
    ' does not request the optional legacy ContractSymbols/ContractNodes capture.
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(ProcedureId)))
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If SymbolRow = 0 OrElse ProcedureRow = 0 Then Return 0
    If NumericSemanticType(Schema27Number(SymbolRow, 6), Schema27Number(SymbolRow, 7), _
       ResultType, ModuleOrdinal) = 0 Then Return 0
    Dim As Integer ResultBits = 32
    If Api = 2 Then
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        Dim As String Target = Schema27Value(TargetRow, 2)
        Dim As Integer Separator = InStr(Target, "-")
        If Separator > 0 Then Target = Left(Target, Separator - 1)
        If Schema20Choice(Target, "|win32|win64|wince|dos|xbox|") = 0 Then _
            ResultBits = CInt(Schema27Number(TargetRow, 6) * 8)
    End If
    If Api = 3 OrElse Api = 4 Then ResultBits = 64
    If ResultType.BitWidth <> ResultBits OrElse ResultType.IsBoolean Then Return 0
    If Api = 4 Then
        If ResultType.IsFloating = 0 Then Return 0
    Else
        If ResultType.IsFloating OrElse ResultType.IsSigned = 0 Then Return 0
    End If
    If Api <= 4 Then
        If Schema27Number(ProcedureRow, 4) <> 1 OrElse SemanticCallFormal(ProcedureId, 0, "char") = 0 Then Return 0
        Return Api
    End If
    FormatOrdinal = IIf(Api = 5 OrElse Api = 8, 0, 1)
    Dim As Integer FixedCount = FormatOrdinal + 1
    If SemanticCallFormal(ProcedureId, FormatOrdinal, "char") = 0 Then Return 0
    If FormatOrdinal = 1 Then
        Dim As String FirstKind = IIf(Api = 6 OrElse Api = 9, "char", "ptr")
        If SemanticCallFormal(ProcedureId, 0, FirstKind) = 0 Then Return 0
    End If
    If Schema27Number(ProcedureRow, 4) <> FixedCount + 1 Then Return 0
    Dim As LongInt TailRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(FixedCount)))
    If Api <= 7 Then
        If Schema27Value(TailRow, 4) <> "vararg" Then Return 0
    Else
        ' C va_list is passed as an ABI address on the supported scalar
        ' prototypes. Do not guess a descriptor or aggregate-by-value layout.
        If Schema27Value(TailRow, 4) <> "byval" OrElse _
           SemanticCallFormal(ProcedureId, FixedCount, "ptr") = 0 Then Return 0
    End If
    Return Api
End Function

Private Function UncheckedFormatText(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByVal Ordinal As Integer, ByRef Text As String, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Text = "": Known = 0
    Dim As LongInt ArgumentSlot
    Dim As SemanticExpressionFact Fact
    If SemanticCallArgument(Calls, Slot, Ordinal, ArgumentSlot, Fact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As ULong Units()
    Dim As Integer UnitCount
    If SemanticStringConstantUnits(Fact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known Then
        Text = Space(UnitCount)
        For Position As Integer = 0 To UnitCount - 1
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "scanf constant work limit exceeded": Return 0
            If Units(Position) = 0 Then Text = Left(Text, Position): Return -1
            If Units(Position) > 255 Then Known = 0: Text = "": Return -1
            Text[Position] = CUByte(Units(Position))
        Next Position
        Return -1
    End If
    ' UTF input can lower to immutable narrow literal storage for char*.
    ' Read those actual selected bytes instead of guessing the locale encoding.
    Dim As LongInt ValueSlot = Calls.Nodes(ArgumentSlot).LeftSlot
    For Depth As Integer = 0 To 127
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "scanf literal provenance budget exceeded": Return 0
        If ValueSlot < 1 OrElse ValueSlot > Calls.NodeCount Then Return -1
        Dim As LongInt ValueRow = Calls.Nodes(ValueSlot).RowIndex
        If Schema27Number(ValueRow, 4) <> 5 Then Exit For
        ValueSlot = Calls.Nodes(ValueSlot).LeftSlot
        If Depth = 127 Then FailureText = "scanf literal provenance depth exceeded": Return 0
    Next Depth
    Dim As LongInt ValueRow = Calls.Nodes(ValueSlot).RowIndex
    If Schema27Number(ValueRow, 4) <> 23 Then Return -1
    Dim As LongInt OffsetRow = Schema27Find("K", "node", Schema27Value(ValueRow, 1), "byte-offset")
    If OffsetRow = 0 OrElse Schema27Number(OffsetRow, 4) <> 0 Then Return -1
    Dim As String SymbolText = Schema27Value(ValueRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    If (Schema27Number(SymbolRow, 10) And &H400) = 0 Then Return -1
    Dim As LongInt ConstantRow = Schema27Find("C", "symbol", SymbolText)
    If Schema27Value(ConstantRow, 3) <> "bytes" Then Return -1
    Dim As String HexText = Schema27Value(ConstantRow, 4)
    If Schema20Hex(HexText, 2) = 0 Then FailureText = "selected scanf literal payload is invalid": Return 0
    Dim As Integer Count = Len(HexText) \ 2
    If Count > SEMANTIC_STRING_UNIT_LIMIT Then FailureText = "scanf literal size limit exceeded": Return 0
    Text = Space(Count): Known = -1
    For Position As Integer = 0 To Count - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "scanf payload work limit exceeded": Return 0
        Dim As ULong Value = CULng(ValULng("&H" + Mid(HexText, Position * 2 + 1, 2)))
        If Value = 0 Then Text = Left(Text, Position): Return -1
        Text[Position] = CUByte(Value)
    Next Position
    Return -1
End Function

Private Function UncheckedScanNumber(ByRef Text As String, ByRef Position As Integer, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Value
    Do While Position < Len(Text)
        Dim As Integer Digit = Text[Position] - Asc("0")
        If Digit < 0 OrElse Digit > 9 Then Exit Do
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        If Value > (2147483647LL - Digit) \ 10 Then Return -1
        Value = Value * 10 + Digit: Position += 1
    Loop
    Return Value
End Function

Private Function UncheckedScanKind(ByRef Text As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Position
    Do While Position < Len(Text)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Text[Position] <> Asc("%") Then Position += 1: Continue Do
        Position += 1
        If Position >= Len(Text) Then Return 0
        If Text[Position] = Asc("%") Then Position += 1: Continue Do
        Dim As Integer StartNumber = Position
        Dim As LongInt NumberValue = UncheckedScanNumber(Text, Position, WorkLeft)
        If NumberValue < 0 Then Return 0
        If Position < Len(Text) AndAlso Text[Position] = Asc("$") Then
            If NumberValue = 0 Then Return 0
            Position += 1
        Else
            Position = StartNumber
        End If
        Dim As Integer Suppressed
        If Position < Len(Text) AndAlso Text[Position] = Asc("*") Then Suppressed = -1: Position += 1
        Dim As Integer WidthStart = Position
        NumberValue = UncheckedScanNumber(Text, Position, WorkLeft)
        If NumberValue < 0 OrElse (Position > WidthStart AndAlso NumberValue = 0) Then Return 0
        Dim As String LengthText
        If Position < Len(Text) Then
            Select Case Chr(Text[Position])
            Case "h", "l"
                LengthText = Chr(Text[Position]): Position += 1
                If Position < Len(Text) AndAlso Chr(Text[Position]) = LengthText Then LengthText += LengthText: Position += 1
            Case "j", "z", "t", "L", "q"
                LengthText = Chr(Text[Position]): Position += 1
            End Select
        End If
        If Position >= Len(Text) Then Return 0
        Dim As String Conversion = Chr(Text[Position]): Position += 1
        If Conversion = "[" Then
            If Len(LengthText) AndAlso LengthText <> "l" Then Return 0
            If Position < Len(Text) AndAlso Text[Position] = Asc("^") Then Position += 1
            If Position < Len(Text) AndAlso Text[Position] = Asc("]") Then Position += 1
            Do While Position < Len(Text) AndAlso Text[Position] <> Asc("]")
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Position += 1
            Loop
            If Position >= Len(Text) Then Return 0
            Position += 1: Continue Do
        End If
        Dim As Integer Kind
        If Conversion = "d" OrElse Conversion = "i" Then Kind = 1
        If Schema20Choice(Conversion, "|o|u|x|X|") Then Kind = 2
        If Schema20Choice(Conversion, "|a|A|e|E|f|F|g|G|") Then Kind = 3
        If Kind <= 2 AndAlso Kind > 0 AndAlso LengthText = "L" Then Return 0
        If Kind = 3 AndAlso Len(LengthText) AndAlso LengthText <> "l" AndAlso LengthText <> "L" Then Return 0
        If Kind AndAlso Suppressed = 0 Then Return Kind
        If Kind = 0 Then
            Select Case Conversion
            Case "c", "s"
                If Len(LengthText) AndAlso LengthText <> "l" Then Return 0
            Case "p"
                If Len(LengthText) Then Return 0
            Case "n"
                If LengthText = "L" Then Return 0
            Case Else: Return 0
            End Select
        End If
    Loop
    Return 0
End Function

Private Function CollectUncheckedCConversions(ByRef RootPath As String, Sites() As UncheckedConversionSite, _
    ByRef Count As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Required(0 To 5) = {"lowered-ast", "selected-call-argument-inputs", "procedure-linkage", _
        "formal-passing-modes", "string-literal-inputs", "statement-opening-tokens"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                FailureText = "unchecked C conversions need " + Required(Index): Return 0
            End If
        Next Index
    Next ModuleOrdinal
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unchecked C call work budget exceeded": Return 0
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(NodeRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt NodeId = Schema27Number(NodeRow, 1), PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", LTrim(Str(NodeId))), 2))
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As String AliasText
        Dim As Integer FormatOrdinal, Api = UncheckedConversionApi(Calls, Slot, AliasText, FormatOrdinal, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Api = 0 Then Continue For
        Dim As Integer Kind = IIf(Api = 4, 3, 1)
        If Api >= 5 Then
            Dim As String FormatText
            Dim As Integer Known
            If UncheckedFormatText(Calls, Slot, FormatOrdinal, FormatText, Known, WorkLeft, FailureText) = 0 Then Return 0
            If Known = 0 Then Continue For
            Kind = UncheckedScanKind(FormatText, WorkLeft)
            If WorkLeft < 0 Then FailureText = "scanf grammar work budget exceeded": Return 0
            If Kind = 0 Then Continue For
        End If
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt LocationRow = ForBoundLocation(StatementRow, WorkLeft)
        If LocationRow = 0 Then FailureText = "unchecked C conversion physical site is unavailable": Return 0
        Dim As UncheckedConversionSite Site
        Site.Path = Schema27Value(Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3)), 2)
        Site.LineNumber = CInt(Schema27Number(LocationRow, 5)): Site.ColumnNumber = CInt(Schema27Number(LocationRow, 6) + 1)
        Dim As String ValueKind = "an integer"
        If Kind = 2 Then ValueKind = "an unsigned integer"
        If Kind = 3 Then ValueKind = "a floating-point number"
        Site.MessageText = "ABI-verified C " + AliasText + " converts a string to " + ValueKind + _
            " without a complete conversion-error channel; use parsing with end-position and range reporting."
        If Api >= 5 Then Site.MessageText += " Checking the match count does not establish range safety."
        If UncheckedConversionAppend(Sites(), Count, Site, WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_unchecked_c_conversions.bi
