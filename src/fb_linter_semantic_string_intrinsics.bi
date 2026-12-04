' Project: fb-linter compiler integration
' File: fb_linter_semantic_string_intrinsics.bi
' Purpose: Validate original character, MID, trim and formatting inputs before lowering.
' Responsibilities: Complete property groups, module markers and typed ownership.
' This file intentionally does NOT infer character values from source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_STRING_INTRINSICS_BI
#Define FB_LINTER_SEMANTIC_STRING_INTRINSICS_BI

Function Schema27MidSelectionValid(ByVal ExpressionRow As LongInt, ByRef AliasText As String) As Integer
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then Return 0
    ' MID keeps one parser receipt, but FBC selects separate narrow and wide
    ' runtime functions. Both graph and original-expression validators use
    ' this typed selection contract. AliasText is already normalized to upper
    ' case by their runtime-call validation.
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12) And &H1FF
    If (Dtype And &H1E0) <> 0 Then Return 0
    Dim As String Primitive = Schema27PrimitiveName(Dtype, Schema27Rows(ExpressionRow).ModuleOrdinal)
    Select Case Primitive
    Case "string": Return AliasText = "FB_STRMID"
    Case "wstring": Return AliasText = "FB_WSTRMID"
    End Select
    Return 0
End Function

Function Schema27ValidateStringIntrinsic(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "expression" Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    Dim As LongInt KindRow = Schema27Find("K", "expression", Fields(2), "string-intrinsic-kind")
    Dim As LongInt CountRow = Schema27Find("K", "expression", Fields(2), "string-intrinsic-count")
    Dim As LongInt AnyRow = Schema27Find("K", "expression", Fields(2), "string-intrinsic-any")
    Dim As String KindText = Schema27Value(KindRow, 4), CountText = Schema27Value(CountRow, 4), AnyText = Schema27Value(AnyRow, 4)
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If ExpressionRow = 0 OrElse KindRow = 0 OrElse CountRow = 0 OrElse AnyRow = 0 OrElse _
           Schema20Choice(KindText, "|chr|wchr|uchr|trim|ltrim|rtrim|str|str-qb|wstr|mid|") = 0 OrElse _
       Schema20Decimal(CountText, 0) = 0 OrElse Schema20Flag(AnyText) = 0 Then Return 0
    Dim As LongInt ArgumentCount = Schema27Number(CountRow, 4)
    If ArgumentCount < 1 OrElse ArgumentCount > 32 Then Return 0
    Dim As Integer IsTrim = (Schema20Choice(KindText, "|trim|ltrim|rtrim|") <> 0)
    Dim As Integer IsFormat = (Schema20Choice(KindText, "|str|str-qb|wstr|") <> 0)
    Dim As Integer IsMid = (KindText = "mid")
    If IsFormat Then
        If ArgumentCount <> 1 OrElse AnyText <> "0" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-string-format-inputs"), 3) <> "available" Then Return 0
    End If
    If (IsTrim AndAlso ArgumentCount > 2) OrElse _
       (AnyText = "1" AndAlso (IsTrim = 0 OrElse ArgumentCount <> 2)) Then Return 0
    If IsMid AndAlso (ArgumentCount < 2 OrElse ArgumentCount > 3 OrElse AnyText <> "0") Then Return 0
    If Fields(3) <> "string-intrinsic-kind" AndAlso Fields(3) <> "string-intrinsic-count" AndAlso Fields(3) <> "string-intrinsic-any" Then
        If Left(Fields(3), 26) <> "string-intrinsic-argument-" OrElse Schema20Decimal(Mid(Fields(3), 27), 0) = 0 Then Return 0
        Dim As LongInt OrdinalValue = ValLng(Mid(Fields(3), 27))
        If OrdinalValue < 1 OrElse OrdinalValue > ArgumentCount Then Return 0
    End If
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) OrElse _
       Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(KindRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(CountRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(AnyRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-string-intrinsics"), 3) <> "available" Then Return 0
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    For OrdinalValue As LongInt = 1 To ArgumentCount
        Dim As LongInt InputProperty = Schema27Find("K", "expression", Fields(2), "string-intrinsic-argument-" + LTrim(Str(OrdinalValue)))
        Dim As String InputText = Schema27Value(InputProperty, 4)
        Dim As LongInt InputRow = Schema27Subject("expression", InputText)
        If InputProperty = 0 OrElse InputRow = 0 OrElse Schema20Decimal(InputText, 0) = 0 OrElse _
           Schema27Number(InputRow, 1) >= Schema27Number(ExpressionRow, 1) OrElse _
           Schema27Rows(InputProperty).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
    Next OrdinalValue
    Dim As LongInt ResultDtype = Schema27Number(ExpressionRow, 12) And &H1FF
    If (ResultDtype And &H1E0) <> 0 Then Return 0
    Dim As String ResultPrimitive = Schema27PrimitiveName(ResultDtype, ModuleOrdinal)
    If Schema20Choice(ResultPrimitive, "|zstring|wstring|string|ustring|") = 0 Then Return 0
    ' Format receipts retain parser inputs, including string passthroughs and
    ' overloaded conversions. They do not assert that the selected call is pure.
    If IsFormat Then Return -1
    If Schema27Number(ExpressionRow, 8) = 17 Then
        Dim As LongInt LiteralRow = Schema27Find("S", Schema27Value(ExpressionRow, 13))
        If IsTrim OrElse KindText = "uchr" OrElse (Schema27Number(LiteralRow, 7) And &H400) = 0 Then Return 0
        If KindText = "chr" Then
            If Schema27Number(ExpressionRow, 12) <> 4 OrElse _
               Schema27Value(Schema27Find("C", "expression", Fields(2)), 3) <> "bytes" Then Return 0
        ElseIf Schema27Number(ExpressionRow, 12) <> 7 OrElse _
               Schema27Value(Schema27Find("C", "expression", Fields(2)), 3) <> "wide-units" Then
            Return 0
        End If
    ElseIf Schema27Number(ExpressionRow, 8) = 9 Then
        Dim As LongInt ProcedureRow = Schema27Find("T", Schema27Value(ExpressionRow, 13))
        If Schema27Value(ProcedureRow, 18) <> "runtime" OrElse Schema27Value(ProcedureRow, 3) <> "procedure" Then Return 0
        Dim As String AliasText = UCase(Schema27Value(ProcedureRow, 15)), FamilyText = UCase(KindText)
        If IsMid Then
            If Schema27MidSelectionValid(ExpressionRow, AliasText) = 0 Then Return 0
        ElseIf IsTrim Then
            If AnyText = "1" Then
                FamilyText += "ANY"
            ElseIf ArgumentCount = 2 Then
                FamilyText += "EX"
            End If
            If AliasText <> "FB_" + FamilyText AndAlso AliasText <> "FB_WSTR" + FamilyText AndAlso _
               AliasText <> "FB_USTR" + FamilyText Then Return 0
        Else
            Select Case KindText
            Case "chr": If AliasText <> "FB_CHR" Then Return 0
            Case "wchr": If AliasText <> "FB_WSTRCHR" Then Return 0
            Case "uchr": If AliasText <> "FB_USTRCHR" Then Return 0
            End Select
        End If
    Else
        Return 0
    End If
    Return -1
End Function

Function Schema27ValidateStringIntrinsicCoverage() As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "parsed-string-intrinsic" Then
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse OwnerRow = 0 OrElse ExpressionRow = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Marked(ExpressionRow) Then Return 0
            If Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "string-intrinsic-kind") = 0 Then Return 0
            Marked(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "string-intrinsic-kind" Then
            If Marked(Schema27Subject("expression", Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_string_intrinsics.bi
