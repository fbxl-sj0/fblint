' Project: fb-linter native string value queries
' File: fb_linter_semantic_string_values.bi
' Purpose: Read constant character units without decoding source literals again.
' Responsibilities: Native payloads, target character widths and bounded storage.
' This file intentionally does NOT guess runtime locale conversions or variable values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_STRING_VALUES_BI
#Define FB_LINTER_SEMANTIC_STRING_VALUES_BI
#Include Once "fb_linter_semantic_expression_facts.bi"
#Include Once "fb_linter_semantic_value_context.bi"

' This exceeds the lexer token limit to allow compiler-folded concatenations,
' while keeping externally supplied constant payloads within bounded storage.
Const SEMANTIC_STRING_UNIT_LIMIT As Integer = 65536

Function SemanticStringConstructorPayload(ByRef Fact As SemanticExpressionFact, _
    ByRef ValueKind As String, ByRef ValueText As String, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Known = 0: ValueKind = "": ValueText = ""
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(Fact, Current, WorkLeft) = 0 Then FailureText = "string constructor grouping is unavailable": Return 0
    Dim As SemanticStringIntrinsic Intrinsic
    ' Outer parser observations can retain a call without its intrinsic marker.
    ' Follow only an identical original observation, not arbitrary equal values.
    For Depth As Integer = 0 To 127
        If SemanticValueSpendWork(WorkLeft, "string constructor provenance budget exceeded", FailureText) = 0 Then Return 0
        If SemanticExpressionGetStringIntrinsic(Current, Intrinsic) Then Exit For
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 OrElse SemanticExpressionPredecessor(Current, Previous) = 0 Then Return -1
        If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 OrElse _
           Current.ClassId <> Previous.ClassId OrElse Current.SymbolId <> Previous.SymbolId OrElse _
           Current.ValueKind <> Previous.ValueKind OrElse Current.ValueText <> Previous.ValueText Then Return -1
        Current = Previous
        If Depth = 127 Then FailureText = "string constructor provenance depth exceeded": Return 0
    Next Depth
    If Intrinsic.Kind <> "chr" AndAlso Intrinsic.Kind <> "wchr" Then Return -1
    ' FBC deliberately leaves constructors containing NUL as runtime calls.
    ' Their parsed constant arguments still determine their units. The narrow
    ' runtime casts each unsigned-int argument to one byte; WChr uses the
    ' target wchar width. This is not the constant folder's clamping policy.
    If Current.ClassId <> 9 Then Return -1
    Dim As Integer UnitChars = 2
    Dim As ULongInt UnitMask = &hffULL
    ValueKind = "bytes"
    If Intrinsic.Kind = "wchr" Then
        Dim As LongInt NativeWideBytes = Schema27Number(Schema27Find("Y", LTrim(Str(Current.ModuleOrdinal)), "7"), 4)
        If NativeWideBytes <> 1 AndAlso NativeWideBytes <> 2 AndAlso NativeWideBytes <> 4 Then FailureText = "string constructor wchar width is unavailable": Return 0
        UnitChars = 8: ValueKind = "wide-units"
        Select Case NativeWideBytes
        Case 1: UnitMask = &hffULL
        Case 2: UnitMask = &hffffULL
        Case Else: UnitMask = &hffffffffULL
        End Select
    End If
    ' The parser owns a 32-argument constructor table, not an unbounded list.
    If Intrinsic.ArgumentCount < 1 OrElse Intrinsic.ArgumentCount > 32 Then FailureText = "string constructor argument count is invalid": Return 0
    For Ordinal As Integer = 1 To Intrinsic.ArgumentCount
        If SemanticValueSpendWork(WorkLeft, "string constructor argument budget exceeded", FailureText) = 0 Then Return 0
        Dim As SemanticExpressionFact ArgumentFact
        If SemanticStringIntrinsicArgument(Intrinsic, Ordinal, ArgumentFact) = 0 Then FailureText = "string constructor argument is unavailable": Return 0
        If ArgumentFact.PointerDepth <> 0 OrElse ArgumentFact.ClassId <> 16 Then Return -1
        Dim As ULongInt Bits
        Select Case ArgumentFact.ValueKind
        Case "signed": Bits = CULngInt(ValLng(ArgumentFact.ValueText))
        Case "unsigned": Bits = ValULng(ArgumentFact.ValueText)
        Case Else: Return -1
        End Select
        ValueText += Hex(Bits And UnitMask, UnitChars)
    Next Ordinal
    Known = -1
    Return -1
End Function

' Original string inputs retain builtin ADD and constructor identities even
' when astNewARG later lowers the value into runtime temporaries. Only these
' accepted inputs justify byte composition; a runtime/user call stays unknown.
' Bound recursion independently of work so input depth cannot exhaust the host stack.
Const SEMANTIC_STRING_BYTE_DEPTH As Integer = 64

Private Function SemanticStringOriginalBytesAtDepth(ByRef Original As SemanticExpressionFact, _
    ByRef ValueText As String, ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal ByteLimit As LongInt, ByVal Depth As Integer) As Integer
    Known = 0: ValueText = ""
    If Depth >= SEMANTIC_STRING_BYTE_DEPTH Then FailureText = "string byte composition depth exceeded": Return 0
    If SemanticValueSpendWork(WorkLeft, "string byte composition budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionLive(Original) = 0 Then FailureText = "string byte input handle is stale": Return 0
    Dim As SemanticExpressionFact Current
    If SemanticExpressionRead(Original.Identity, Current) = 0 Then FailureText = "string byte input is unavailable": Return 0
    If Original.RowIndex <> Current.RowIndex OrElse SemanticExpressionSameType(Original, Current) = 0 OrElse _
       Original.ClassId <> Current.ClassId OrElse Original.SymbolId <> Current.SymbolId OrElse _
       Original.OperatorRow <> Current.OperatorRow OrElse Original.ValueRow <> Current.ValueRow OrElse _
       Original.ValueKind <> Current.ValueKind OrElse Original.ValueText <> Current.ValueText Then
        FailureText = "string byte handle disagrees with its accepted input": Return 0
    End If
    If Current.PointerDepth <> 0 OrElse Current.SubtypeId <> 0 OrElse _
       (Current.Primitive <> "string" AndAlso Current.Primitive <> "zstring") Then Return -1
    Dim As SemanticExpressionFact Ungrouped
    If SemanticExpressionUngroup(Current, Ungrouped, WorkLeft) = 0 Then FailureText = "string byte grouping is unavailable": Return 0
    Current = Ungrouped
    If Current.ValueRow > 0 Then
        If Current.ValueKind <> "bytes" Then Return -1
        ' Validate the accepted payload before making another owned string copy.
        If Len(Current.ValueText) \ 2 > ByteLimit Then FailureText = "string byte composition length exceeded": Return 0
        If Schema20Hex(Current.ValueText, 2) = 0 Then FailureText = "string byte payload is invalid": Return 0
        If WorkLeft < Len(Current.ValueText) \ 2 Then FailureText = "string byte composition budget exceeded": Return 0
        ValueText = Current.ValueText
    Else
        Dim As String ConstructorKind, ConstructorText
        Dim As Integer ConstructorKnown
        If SemanticStringConstructorPayload(Current, ConstructorKind, ConstructorText, ConstructorKnown, WorkLeft, FailureText) = 0 Then Return 0
        If ConstructorKnown Then
            If ConstructorKind <> "bytes" Then Return -1
            ValueText = ConstructorText
        Else
            ' A predecessor is provenance, not equality. Preserve the selected
            ' type, class, symbol, value and builtin operation before following
            ' an outer parser observation to its original ADD receipt.
            For ObservationDepth As Integer = 0 To SEMANTIC_STRING_BYTE_DEPTH - 1
                If Current.OperatorRow > 0 OrElse Current.ValueRow > 0 Then Exit For
                If SemanticValueSpendWork(WorkLeft, "string byte predecessor budget exceeded", FailureText) = 0 Then Return 0
                Dim As SemanticExpressionFact Previous
                If SemanticExpressionPredecessor(Current, Previous) = 0 Then Exit For
                If Previous.Identity >= Current.Identity Then FailureText = "string byte predecessor cycle": Return 0
                If SemanticExpressionSameType(Current, Previous) = 0 OrElse Current.ClassId <> Previous.ClassId OrElse _
                   Current.SymbolId <> Previous.SymbolId OrElse Current.ValueKind <> Previous.ValueKind OrElse _
                   Current.ValueText <> Previous.ValueText OrElse _
                   Schema27Value(Current.RowIndex, 9) <> Schema27Value(Previous.RowIndex, 9) OrElse _
                   Schema27Value(Current.RowIndex, 10) <> Schema27Value(Previous.RowIndex, 10) OrElse _
                   Schema27Value(Current.RowIndex, 11) <> Schema27Value(Previous.RowIndex, 11) Then Return -1
                Current = Previous
                If ObservationDepth = SEMANTIC_STRING_BYTE_DEPTH - 1 Then FailureText = "string byte predecessor depth exceeded": Return 0
            Next ObservationDepth
            If Current.OperatorRow = 0 OrElse Current.ClassId <> 3 OrElse _
               Schema27Value(Current.RowIndex, 11) <> "builtin" Then Return -1
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionGetOperation(Current, Operation) = 0 Then FailureText = "string byte operands are unavailable": Return 0
            If Operation.Family <> "binary" OrElse Operation.OperatorText <> "add" Then Return -1
            If Operation.OriginalLeft.Identity < 1 OrElse Operation.OriginalRight.Identity < 1 OrElse _
               Operation.OriginalLeft.Identity >= Current.Identity OrElse Operation.OriginalRight.Identity >= Current.Identity OrElse _
               Operation.OriginalLeft.ModuleOrdinal <> Current.ModuleOrdinal OrElse Operation.OriginalRight.ModuleOrdinal <> Current.ModuleOrdinal Then
                FailureText = "string byte operands have an invalid owner": Return 0
            End If
            Dim As String LeftText, RightText
            Dim As Integer LeftKnown, RightKnown
            If SemanticStringOriginalBytesAtDepth(Operation.OriginalLeft, LeftText, LeftKnown, WorkLeft, FailureText, ByteLimit, Depth + 1) = 0 Then Return 0
            If LeftKnown = 0 Then Return -1
            If SemanticStringOriginalBytesAtDepth(Operation.OriginalRight, RightText, RightKnown, WorkLeft, FailureText, ByteLimit, Depth + 1) = 0 Then Return 0
            If RightKnown = 0 Then Return -1
            If Len(LeftText) \ 2 > ByteLimit - Len(RightText) \ 2 Then
                FailureText = "string byte composition length exceeded": Return 0
            End If
            ValueText = LeftText + RightText
        End If
    End If
    Dim As LongInt ByteCount = Len(ValueText) \ 2
    If ByteCount > ByteLimit Then FailureText = "string byte composition length exceeded": Return 0
    If Schema20Hex(ValueText, 2) = 0 Then FailureText = "string byte payload is invalid": Return 0
    If WorkLeft < ByteCount Then FailureText = "string byte composition budget exceeded": Return 0
    WorkLeft -= ByteCount
    ' FBSTRING concatenation preserves NUL. C consumers decide termination.
    Known = -1
    Return -1
End Function

Function SemanticStringOriginalBytes(ByRef Fact As SemanticExpressionFact, _
    ByRef ValueText As String, ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal ByteLimit As LongInt = SEMANTIC_STRING_UNIT_LIMIT) As Integer
    If ByteLimit < 0 OrElse ByteLimit > SEMANTIC_STRING_UNIT_LIMIT Then
        Known = 0: ValueText = "": FailureText = "string byte composition limit is invalid": Return 0
    End If
    Return SemanticStringOriginalBytesAtDepth(Fact, ValueText, Known, WorkLeft, FailureText, ByteLimit, 0)
End Function

Function SemanticStringConstantUnits(ByRef Fact As SemanticExpressionFact, _
    ByVal WideBytes As Integer, Units() As ULong, ByRef UnitCount As Integer, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    UnitCount = 0: Known = 0: Erase Units
    If SemanticExpressionLive(Fact) = 0 Then FailureText = "string value handle is stale": Return 0
    If WideBytes <> 0 AndAlso WideBytes <> 1 AndAlso WideBytes <> 2 AndAlso WideBytes <> 4 Then
        FailureText = "string value target character width is unavailable": Return 0
    End If
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 Then Return -1
    Dim As String ValueKind = Fact.ValueKind, ValueText = Fact.ValueText
    If Fact.ValueRow = 0 Then
        ' Compiler literal variables must have a value receipt. An ordinary
        ' runtime string variable does not become constant from its initializer.
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(Fact.SymbolId)))
        If Fact.ClassId = 17 AndAlso (Schema27Number(SymbolRow, 7) And &h400) Then
            FailureText = "string literal value is unavailable": Return 0
        End If
        Dim As Integer ConstructorKnown
        If SemanticStringConstructorPayload(Fact, ValueKind, ValueText, ConstructorKnown, WorkLeft, FailureText) = 0 Then Return 0
        If ConstructorKnown = 0 Then Return -1
    End If
    Dim As Integer HexWidth
    Select Case ValueKind
    Case "bytes": HexWidth = 2
    Case "wide-units": HexWidth = 8
    Case Else: Return -1
    End Select
    Dim As LongInt SourceWideBytes
    If ValueKind = "wide-units" Then
        SourceWideBytes = Schema27Number(Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), "7"), 4)
        If SourceWideBytes <> 1 AndAlso SourceWideBytes <> 2 AndAlso SourceWideBytes <> 4 Then
            FailureText = "string value source wchar width is unavailable": Return 0
        End If
    End If
    If Schema20Hex(ValueText, HexWidth) = 0 Then FailureText = "string constant payload is invalid": Return 0
    Dim As Integer PayloadCount = Len(ValueText) \ HexWidth
    If PayloadCount > SEMANTIC_STRING_UNIT_LIMIT Then FailureText = "string constant unit limit exceeded": Return 0
    Dim As Integer Capacity = PayloadCount
    If WideBytes = 2 Then Capacity *= 2
    If Capacity > SEMANTIC_STRING_UNIT_LIMIT Then Capacity = SEMANTIC_STRING_UNIT_LIMIT
    If Capacity = 0 Then Known = -1: Return -1
    ReDim Units(0 To Capacity - 1)
    For Position As Integer = 1 To Len(ValueText) Step HexWidth
        If SemanticValueSpendWork(WorkLeft, "string constant query budget exceeded", FailureText) = 0 Then Return 0
        Dim As ULong UnitValue = CULng(ValULng("&H" + Mid(ValueText, Position, HexWidth)))
        ' DOS implements WString with byte units and memcpy-like conversions.
        ' Its backend truncates wide literal units before the runtime sees them;
        ' a truncated NUL also terminates the effective pattern.
        If SourceWideBytes = 1 Then UnitValue And= &hffUL
        ' Narrow FBSTRING arguments are length-delimited, including NUL.
        ' Wide runtime arguments are zero-terminated character arrays.
        If (WideBytes <> 0 OrElse ValueKind = "wide-units") AndAlso UnitValue = 0 Then Exit For
        If (ValueKind = "bytes" AndAlso WideBytes > 1 AndAlso UnitValue > 127) OrElse _
           (ValueKind = "wide-units" AndAlso SourceWideBytes > 1 AndAlso WideBytes = 0 AndAlso UnitValue > 127) Then
            ' Non-ASCII narrow/wide conversion depends on the runtime locale.
            UnitCount = 0: Erase Units: Return -1
        End If
        If ValueKind = "wide-units" AndAlso WideBytes = 4 AndAlso _
           UnitValue >= &hd800UL AndAlso UnitValue <= &hdfffUL Then
            ' C payloads use producer-host wide units. A UTF-16 producer cannot
            ' distinguish an explicitly written surrogate from a flattened
            ' supplementary character for a UTF-32 target. Do not guess.
            UnitCount = 0: Erase Units: Return -1
        End If
        If WideBytes = 2 AndAlso UnitValue > &hffffUL Then
            If UnitValue > &h10ffffUL Then UnitCount = 0: Erase Units: Return -1
            If UnitCount > Capacity - 2 Then FailureText = "string constant unit limit exceeded": Return 0
            UnitValue -= &h10000UL
            Units(UnitCount) = (UnitValue Shr 10) + &hd800UL: UnitCount += 1
            Units(UnitCount) = (UnitValue And &h3ffUL) + &hdc00UL: UnitCount += 1
        Else
            If UnitCount >= Capacity Then FailureText = "string constant unit limit exceeded": Return 0
            Units(UnitCount) = UnitValue: UnitCount += 1
        End If
    Next Position
    Known = -1
    Return -1
End Function

Function SemanticStringUnitsHaveDuplicate(Units() As ULong, ByVal UnitCount As Integer, _
    ByRef HasDuplicate As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    HasDuplicate = 0
    If UnitCount < 0 OrElse UnitCount > SEMANTIC_STRING_UNIT_LIMIT Then FailureText = "string duplicate unit count is invalid": Return 0
    If UnitCount < 2 Then Return -1
    If LBound(Units) <> 0 OrElse UBound(Units) < UnitCount - 1 Then FailureText = "string duplicate units are unavailable": Return 0
    Dim As Integer Capacity = 4
    Do While Capacity < UnitCount * 2
        Capacity *= 2
    Loop
    Dim As ULongInt Seen()
    ReDim Seen(0 To Capacity - 1)
    For Position As Integer = 0 To UnitCount - 1
        ' A nonzero key preserves character zero without reserving a character.
        Dim As ULongInt KeyValue = CULngInt(Units(Position)) + 1
        ' Knuth's 32-bit multiplicative hash spreads adjacent character values.
        ' The multiplication is widened so even the largest character fits.
        Dim As Integer Bucket = CInt((KeyValue * 2654435761ULL) Mod CULngInt(Capacity))
        Do
            If SemanticValueSpendWork(WorkLeft, "string duplicate query budget exceeded", FailureText) = 0 Then Return 0
            If Seen(Bucket) = KeyValue Then HasDuplicate = -1: Return -1
            If Seen(Bucket) = 0 Then Seen(Bucket) = KeyValue: Exit Do
            Bucket += 1
            If Bucket = Capacity Then Bucket = 0
        Loop
    Next Position
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_string_values.bi
