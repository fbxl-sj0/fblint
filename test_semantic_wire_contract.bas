' Project: fb-linter semantic reader regression tests
' File: test_semantic_wire_contract.bas
' Purpose: Preserve byte-oriented wire scans and numeric failure contracts.
' Responsibilities: Every byte value, escaped fields and overflow boundaries.
' This file intentionally does NOT infer compiler facts or benchmark readers.
#Lang "fb"

Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = FBLINT_TEST_MODEL_IDENTITY_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "test_semantic_wire_reference.bi"

Sub RequireWire(ByVal Actual As LongInt, ByVal Expected As LongInt, _
    ByVal OperationText As String)
    If Actual <> Expected Then
        Print "Semantic wire contract failed: "; OperationText
        End 1
    End If
End Sub

Sub CheckInteger(ByVal TextValue As String, ByVal ExpectedStatus As Integer, _
    ByVal ExpectedValue As LongInt, ByVal SignedValue As Integer = 0)
    Dim As LongInt ActualValue = 12345
    Dim As Integer ActualStatus
    If SignedValue <> 0 Then
        ActualStatus = FblintParseSemanticSignedInteger(TextValue, ActualValue)
    Else
        ActualStatus = FblintParseSemanticInteger(TextValue, ActualValue)
    End If
    RequireWire ActualStatus, ExpectedStatus, "integer status: " + TextValue
    RequireWire ActualValue, ExpectedValue, "integer output: " + TextValue
End Sub

Dim As String TabText = Chr(9)
Dim As String Fields(0 To 18)
Dim As String DecodedText
Dim As String LineText
Dim As LongInt ParsedValue

RequireWire FblintTsvFieldCount(""), 1, "empty field"
RequireWire FblintTsvFieldCount(TabText + TabText), 3, "trailing empty fields"
RequireWire FblintTsvFieldCount("x" + Chr(0) + TabText), 2, "NUL before tab"
CheckInteger "", 0, 12345
CheckInteger "", 0, 0, -1
CheckInteger "0", -1, 0
CheckInteger "00012", -1, 12
CheckInteger "4294967295", -1, 4294967295LL
CheckInteger "4294967296", 0, 429496729
CheckInteger "12x", 0, 12
CheckInteger "-4294967295", -1, -4294967295LL, -1
CheckInteger "-4294967296", 0, 0, -1
CheckInteger "+4294967295", -1, 4294967295LL, -1
CheckInteger "+4294967296", 0, 429496729, -1
CheckInteger "-12x", 0, 0, -1
CheckInteger "+12x", 0, 12, -1
CheckInteger "-", 0, 0, -1
CheckInteger "+", 0, 0, -1
RequireWire Schema20Decimal("00", 0), 0, "canonical leading zero"
RequireWire Schema20Decimal("-0", -1), -1, "canonical signed zero"
RequireWire Schema20Decimal("-00", -1), 0, "signed leading zero"
RequireWire Schema20Decimal("+1", -1), 0, "canonical plus sign rejected"
RequireWire Schema20Hex("", 1), -1, "empty hexadecimal units"
RequireWire Schema20Hex("", 0), 0, "zero hexadecimal unit width"
RequireWire Schema20Hex("ABCD", 2), -1, "two hexadecimal units"
RequireWire Schema20Hex("ABC", 2), 0, "incomplete hexadecimal unit"

For ByteValue As Integer = 0 To 255
    Dim As String ByteText = Chr(ByteValue)
    Dim As Integer IsDigit = (ByteValue >= Asc("0") AndAlso ByteValue <= Asc("9"))
    Dim As Integer IsHex = (IsDigit OrElse _
        (ByteValue >= Asc("A") AndAlso ByteValue <= Asc("F")))
    Dim As Integer IsRaw = (ByteValue >= 32 AndAlso ByteValue < 127 AndAlso _
        ByteValue <> Asc("%"))
    Dim As Integer ExpectedFields
    Dim As String EscapedText = "%" + Right("0" + Hex(ByteValue), 2)
    If IsRaw <> 0 Then ExpectedFields = 2
    RequireWire FblintTsvFieldCount(ByteText), IIf(ByteValue = 9, 2, 1), "byte field count"
    RequireWire Schema20Decimal(ByteText, 0), IsDigit, "byte decimal"
    RequireWire Schema20Decimal(ByteText, -1), IsDigit, "byte signed decimal"
    RequireWire Schema20Hex(ByteText, 1), IsHex, "byte hexadecimal"
    RequireWire Schema20Hex(ByteText, 2), 0, "single byte in two-byte unit"
    ParsedValue = 12345
    RequireWire FblintParseSemanticInteger(ByteText, ParsedValue), IsDigit, "byte integer"
    RequireWire ParsedValue, IIf(IsDigit, ByteValue - Asc("0"), 0), "byte integer output"
    RequireWire FblintSemanticDecodeField(EscapedText, DecodedText), -1, "byte decode"
    If DecodedText <> ByteText Then End 1
    LineText = "M" + TabText + ByteText
    RequireWire Schema20Fields(LineText, Fields(), "20"), ExpectedFields, "raw byte field"
    If ExpectedFields <> 0 AndAlso Fields(1) <> ByteText Then End 1
    LineText = "M" + TabText + EscapedText
    RequireWire Schema20Fields(LineText, Fields(), "20"), 2, "escaped byte field"
    If Fields(1) <> ByteText Then End 1
    Fields(0) = "M": Fields(1) = ByteText
    RequireWire Schema20DecodeFields(Fields(), 2, "20"), ExpectedFields, "binary raw byte field"
    If ExpectedFields <> 0 AndAlso Fields(1) <> ByteText Then End 1
    Fields(0) = "M": Fields(1) = EscapedText
    RequireWire Schema20DecodeFields(Fields(), 2, "20"), 2, "binary escaped byte field"
    If Fields(1) <> ByteText Then End 1
Next ByteValue

Dim As String ReferenceText, ActualText, InputText
For HighByte As Integer = 0 To 255
    RequireWire FblintSemanticHexNibble(Chr(HighByte)), ReferenceWireHexNibble(Chr(HighByte)), "hex byte oracle"
    For LowByte As Integer = 0 To 255
        InputText = "x%" + Chr(HighByte) + Chr(LowByte) + "z"
        Dim As Integer ReferenceStatus = ReferenceWireDecode(InputText, ReferenceText)
        RequireWire FblintSemanticDecodeField(InputText, ActualText), ReferenceStatus, "percent-pair status"
        If ActualText <> ReferenceText Then Print "Percent-pair partial output differs": End 1
    Next LowByte
Next HighByte
Dim As String Truncated(0 To 5) = {"%", "%A", "x%", "x%A", "x%00%", "x%00%A"}
For Index As Integer = 0 To UBound(Truncated)
    Dim As Integer ReferenceStatus = ReferenceWireDecode(Truncated(Index), ReferenceText)
    RequireWire FblintSemanticDecodeField(Truncated(Index), ActualText), ReferenceStatus, "truncated escape status"
    If ActualText <> ReferenceText Then Print "Truncated escape partial output differs": End 1
Next Index

Dim As String LongPath = String(131072, Asc("x"))
LineText = "M" + TabText + LongPath
RequireWire Schema20Fields(LineText, Fields(), "20"), 2, "long path"
If Fields(1) <> LongPath Then End 1
LineText = "M" + TabText + LongPath + "%"
RequireWire Schema20Fields(LineText, Fields(), "20"), 0, "truncated path escape"
LineText = "M" + TabText + LongPath + "%A"
RequireWire Schema20Fields(LineText, Fields(), "20"), 0, "half path escape"
LineText = "M" + TabText
RequireWire Schema20Fields(LineText, Fields(), "20"), 2, "empty module field"
If Fields(1) <> "" Then End 1
LineText = "M" + TabText + LongPath + TabText
RequireWire Schema20Fields(LineText, Fields(), "20"), 0, "extra trailing field"
Print "Semantic wire contracts passed (256 bytes, 65,536 escape pairs and boundaries)."
End 0
' end of test_semantic_wire_contract.bas
