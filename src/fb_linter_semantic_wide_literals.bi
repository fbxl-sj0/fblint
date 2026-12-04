' Project: fb-linter compiler integration
' File: fb_linter_semantic_wide_literals.bi
' Purpose: Validate selected target wide-literal prefix observations.
' Responsibilities: Coverage, literal identities, target units and termination.
' This file intentionally does NOT decode compiler-internal escape strings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_WIDE_LITERALS_BI
#Define FB_LINTER_SEMANTIC_WIDE_LITERALS_BI

Const WIDE_LITERAL_VALIDATION_WORK_LIMIT As LongInt = 8000000
Const WIDE_LITERAL_MAX_UNITS As LongInt = 1048576

Private Function Schema27WideLiteralIdentity(ByVal SymbolRow As LongInt) As Integer
    Return (Schema27Number(SymbolRow, 3) = 1 AndAlso (Schema27Number(SymbolRow, 4) And &H1FF) = 7 AndAlso _
        (Schema27Number(SymbolRow, 7) And &H400) <> 0)
End Function

Private Function Schema27WideLiteralGroup(ByVal PropertyRow As LongInt, ByVal SymbolRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String SymbolId = Schema27Value(SymbolRow, 1)
    Dim As LongInt ModuleOrdinal = Schema27Rows(SymbolRow).ModuleOrdinal
    Dim As LongInt BytesRow = Schema27Find("K", "symbol", SymbolId, "literal-target-wide-unit-bytes")
    Dim As LongInt PrefixRow = Schema27Find("K", "symbol", SymbolId, "literal-target-wide-prefix")
    Dim As LongInt KindRow = Schema27Find("K", "symbol", SymbolId, "literal-target-wide-kind")
    If Schema27WideLiteralIdentity(SymbolRow) = 0 OrElse BytesRow = 0 OrElse PrefixRow = 0 OrElse KindRow = 0 Then Return 0
    If Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(BytesRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(PrefixRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(KindRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "c-target-wide-literal-prefixes"), 3) <> "available" AndAlso _
        Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "target-wide-literal-prefixes"), 3) <> "available") Then Return 0
    If Schema20Choice(Schema27Value(BytesRow, 4), "|1|2|4|") = 0 OrElse _
       Schema27Value(BytesRow, 4) <> Schema27Value(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "7"), 4) OrElse _
       Schema20Choice(Schema27Value(KindRow, 4), "|terminated|unterminated|") = 0 Then Return 0
    Dim As LongInt ConstantRow = Schema27Find("C", "symbol", SymbolId)
    If Schema27Value(ConstantRow, 3) <> "wide-units" OrElse Schema27Rows(ConstantRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If PropertyRow <> PrefixRow Then Return -1
    Dim As String PrefixText = Schema27Value(PrefixRow, 4)
    WorkLeft -= Len(PrefixText)
    If WorkLeft < 0 OrElse Len(PrefixText) > WIDE_LITERAL_MAX_UNITS * 8 OrElse Schema20Hex(PrefixText, 8) = 0 Then Return 0
    Dim As Integer UnitBytes = CInt(Schema27Number(BytesRow, 4))
    Dim As ULongInt UnitLimit = &HFFFFFFFFULL
    If UnitBytes = 1 Then UnitLimit = &HFF
    If UnitBytes = 2 Then UnitLimit = &HFFFF
    For Position As LongInt = 1 To Len(PrefixText) Step 8
        Dim As ULongInt UnitValue = ValULng("&H" + Mid(PrefixText, Position, 8))
        If UnitValue = 0 OrElse UnitValue > UnitLimit Then Return 0
    Next Position
    Return -1
End Function

Function Schema27ValidateWideLiterals() As Integer
    Dim As LongInt WorkLeft = WIDE_LITERAL_VALIDATION_WORK_LIMIT
    Dim As UByte Observed()
    ReDim Observed(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KindText = Schema27Value(RowIndex, 3)
        If Left(KindText, 20) = "literal-target-wide-" Then
            Dim As UByte PropertyBit
            Select Case KindText
            Case "literal-target-wide-prefix": PropertyBit = 1
            Case "literal-target-wide-unit-bytes": PropertyBit = 2
            Case "literal-target-wide-kind": PropertyBit = 4
            Case Else: Return 0
            End Select
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse SymbolRow = 0 OrElse (Observed(SymbolRow) And PropertyBit) Then Return 0
            If Schema27WideLiteralGroup(RowIndex, SymbolRow, WorkLeft) = 0 Then Return 0
            Observed(SymbolRow) Or= PropertyBit
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("S")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
        If Schema27WideLiteralIdentity(RowIndex) AndAlso _
           (Schema27Value(Schema27Find("CAP", ModuleText, "c-target-wide-literal-prefixes"), 3) = "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, "target-wide-literal-prefixes"), 3) = "available") Then
            If Observed(RowIndex) <> 7 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_semantic_wide_literals.bi
