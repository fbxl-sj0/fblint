' Project: fb-linter configured type infrastructure
' File: fb_linter_primitive_type_inputs.bi
' Purpose: Validate complete compiler-owned primitive type occurrences.
' Responsibilities: Module closure, native keywords/types and physical/macro sites.
' This file intentionally does NOT tokenize type syntax or infer types from values.
#Ifndef FB_LINTER_PRIMITIVE_TYPE_INPUTS_BI
#Define FB_LINTER_PRIMITIVE_TYPE_INPUTS_BI
#Include Once "fb_linter_denied_api.bi"
#Include Once "fb_linter_semantic_keywords.bi"

Const PRIMITIVE_TYPE_INPUT_LIMIT As LongInt = 1000000
Const PRIMITIVE_TYPE_INPUT_PREFIX As String = "primitive-type-input:"
Const PRIMITIVE_TYPE_COUNT_PREFIX As String = "accepted-primitive-type-count:"

Type PrimitiveTypeInput
    PolicyName As String
    WrittenName As String
    LocationRow As LongInt
    MacroId As LongInt
End Type

Function PrimitiveTypePolicyName(ByRef NameText As String) As String
    Dim As String Normalized = UCase(NameText)
    If Schema20Choice(Normalized, "|ANY|BOOLEAN|BYTE|UBYTE|SHORT|USHORT|INTEGER|UINTEGER|LONG|ULONG|LONGINT|ULONGINT|SINGLE|DOUBLE|STRING|ZSTRING|WSTRING|USTRING|") Then Return Normalized
    Return ""
End Function

Private Function PrimitiveTypeNumber(ByRef NumberText As String, ByVal Minimum As LongInt, ByRef Value As LongInt) As Integer
    If Len(NumberText) > 10 OrElse Schema20Decimal(NumberText, 0) = 0 Then Return 0
    If FblintParseSemanticInteger(NumberText, Value) = 0 Then Return 0
    If Value < Minimum OrElse Value > &h7fffffff Then Return 0
    Return (NumberText = LTrim(Str(Value)))
End Function

Private Function PrimitiveTypeCompatible(ByRef KeywordText As String, ByVal BaseType As LongInt) As Integer
    ' INTEGER<bits> can select any native integer width. Ordinary primitive
    ' keywords keep their base family; UNSIGNED only changes signed families.
    Select Case KeywordText
    Case "ANY": Return (BaseType = 0)
    Case "BOOLEAN": Return (BaseType = 1)
    Case "BYTE": Return (BaseType = 2 OrElse BaseType = 3)
    Case "UBYTE": Return (BaseType = 3)
    Case "SHORT": Return (BaseType = 5 OrElse BaseType = 6)
    Case "USHORT": Return (BaseType = 6)
    Case "INTEGER": Return (BaseType = 2 OrElse BaseType = 3 OrElse BaseType = 5 OrElse BaseType = 6 OrElse _
        BaseType = 8 OrElse BaseType = 9 OrElse (BaseType >= 11 AndAlso BaseType <= 14) OrElse BaseType = 27 OrElse BaseType = 28)
    Case "UINTEGER": Return (BaseType = 3 OrElse BaseType = 6 OrElse BaseType = 9 OrElse BaseType = 12 OrElse BaseType = 14 OrElse BaseType = 28)
    Case "LONG": Return (BaseType = 11 OrElse BaseType = 12)
    Case "ULONG": Return (BaseType = 12)
    Case "LONGINT": Return (BaseType = 13 OrElse BaseType = 14)
    Case "ULONGINT": Return (BaseType = 14)
    Case "SINGLE": Return (BaseType = 15)
    Case "DOUBLE": Return (BaseType = 16)
    Case "STRING": Return (BaseType = 17 OrElse BaseType = 18)
    Case "ZSTRING": Return (BaseType = 4)
    Case "WSTRING": Return (BaseType = 7)
    Case "USTRING": Return (BaseType = 26)
    End Select
    Return 0
End Function

Function PrimitiveTypeRead(Inputs() As PrimitiveTypeInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Counts(), Closures()
    ReDim Counts(0 To ModuleCount), Closures(0 To ModuleCount)
    Dim As Byte Claimed()
    ReDim Claimed(0 To Schema27RowCount)
    Dim As UByte DetailIds()
    ReDim DetailIds(0 To Schema27RowCount)
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then FailureText = "primitive type keyword identities are unavailable": Return 0
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closures(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "accepted-primitive-type-inputs") = 0 Then
            FailureText = "configured primitive types require complete accepted primitive type inputs": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer IsInput = Left(KeyText, Len(PRIMITIVE_TYPE_INPUT_PREFIX)) = PRIMITIVE_TYPE_INPUT_PREFIX
        Dim As Integer IsClosure = Left(KeyText, Len(PRIMITIVE_TYPE_COUNT_PREFIX)) = PRIMITIVE_TYPE_COUNT_PREFIX
        If IsInput OrElse IsClosure Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Identity = 0
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 2)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 160 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse _
               ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                FailureText = "primitive type input owner or shape is invalid": Return 0
            End If
            If ContractSymbols(OwnerId).ClassId <> 8 OrElse ContractSymbols(OwnerId).OwnerId <> 0 Then
                FailureText = "primitive type input does not belong to the module namespace": Return 0
            End If
            If IsClosure Then
                Dim As String Suffix = Mid(KeyText, Len(PRIMITIVE_TYPE_COUNT_PREFIX) + 1)
                If PrimitiveTypeNumber(Suffix, 1, Identity) = 0 OrElse Identity <> ModuleOrdinal OrElse _
                   Closures(ModuleOrdinal) <> -1 OrElse PrimitiveTypeNumber(Payload, 0, Closures(ModuleOrdinal)) = 0 OrElse _
                   Closures(ModuleOrdinal) > PRIMITIVE_TYPE_INPUT_LIMIT Then
                    FailureText = "primitive type module closure is invalid": Return 0
                End If
            Else
                Dim As String Suffix = Mid(KeyText, Len(PRIMITIVE_TYPE_INPUT_PREFIX) + 1)
                If PrimitiveTypeNumber(Suffix, 1, Identity) = 0 OrElse FblintTsvFieldCount(Payload) <> 5 OrElse _
                   InputCount >= PRIMITIVE_TYPE_INPUT_LIMIT Then
                    FailureText = "primitive type identity, payload or input count is invalid": Return 0
                End If
                If Identity > Schema27RowCount OrElse DetailIds(Identity) Then
                    FailureText = "primitive type detail identity is repeated or outside the model": Return 0
                End If
                DetailIds(Identity) = 1
                Dim As LongInt Values(0 To 4)
                For FieldIndex As Integer = 0 To 4
                    Dim As String NumberText = FblintTsvField(Payload, FieldIndex)
                    If PrimitiveTypeNumber(NumberText, IIf(FieldIndex = 3, 0, 1), Values(FieldIndex)) = 0 Then
                        FailureText = "primitive type payload contains an invalid number": Return 0
                    End If
                Next FieldIndex
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(0))))
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(1))))
                If Values(4) <> Counts(ModuleOrdinal) + 1 OrElse Values(4) > PRIMITIVE_TYPE_INPUT_LIMIT OrElse _
                   StatementRow < 1 OrElse SourceRow < 1 OrElse Schema27Number(StatementRow, 7) <> ModuleOrdinal OrElse _
                   Schema27Number(StatementRow, 5) <> Values(1) OrElse Schema27Number(SourceRow, 4) <> ModuleOrdinal OrElse _
                   Values(2) > UBound(Keywords) Then
                    FailureText = "primitive type occurrence contradicts statement/source/module ownership": Return 0
                End If
                Dim As String WrittenName = Keywords(Values(2)), PolicyName
                PolicyName = WrittenName
                ' Legacy dialects expose unavailable modern keywords with the
                ' compiler-owned __ prefix. This is not source-name guessing.
                If Left(PolicyName, 2) = "__" Then PolicyName = Mid(PolicyName, 3)
                PolicyName = PrimitiveTypePolicyName(PolicyName)
                ' Native dtype: base bits 0..4, pointer bits 5..8, const bits
                ' 9..17, ByRef-mangling bit 19 and builtin C-mangling bits 20..24.
                Const AllowedDtypeMask As LongInt = &h1fbffff
                Dim As LongInt BaseType = Values(3) And 31
                If Len(PolicyName) = 0 OrElse (Values(3) And Not AllowedDtypeMask) <> 0 OrElse _
                   ((Values(3) And &h1e0) Shr 5) > 8 OrElse BaseType > 28 OrElse _
                   PrimitiveTypeCompatible(PolicyName, BaseType) = 0 Then
                    FailureText = "primitive type keyword or selected dtype is invalid": Return 0
                End If
                ' UNSIGNED is a separate accepted modifier. Preserve its
                ' selected unsigned family without scanning preceding text.
                If Schema20Choice(PolicyName, "|BYTE|SHORT|INTEGER|LONG|LONGINT|") AndAlso _
                   (BaseType = 3 OrElse BaseType = 6 OrElse BaseType = 9 OrElse BaseType = 12 OrElse BaseType = 14 OrElse BaseType = 28) Then
                    PolicyName = "U" + PolicyName
                End If
                Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(1))), KeyText)
                Dim As LongInt MacroRow = Schema27Find("MR", "symbol", LTrim(Str(OwnerId)), KeyText)
                Dim As LongInt MacroId = Schema27Number(MacroRow, 3)
                If LocationRow > 0 Then
                    If Claimed(LocationRow) OrElse Schema27Number(LocationRow, 4) <> Values(1) Then
                        FailureText = "primitive type location is repeated or belongs to another source": Return 0
                    End If
                    Claimed(LocationRow) = -1
                End If
                If MacroRow > 0 Then
                    Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(MacroId)))
                    If Claimed(MacroRow) OrElse InvocationRow < 1 OrElse Schema27Number(InvocationRow, 4) <> Values(1) Then
                        FailureText = "primitive type macro origin is invalid": Return 0
                    End If
                    Claimed(MacroRow) = -1
                ElseIf LocationRow < 1 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
                    FailureText = "primitive type has neither a physical nor macro origin": Return 0
                End If
                If InputCount > UBound(Inputs) Then
                    Dim As LongInt Capacity = (UBound(Inputs) + 1) * 2
                    If Capacity > PRIMITIVE_TYPE_INPUT_LIMIT Then Capacity = PRIMITIVE_TYPE_INPUT_LIMIT
                    ReDim Preserve Inputs(0 To Capacity - 1)
                End If
                With Inputs(InputCount)
                    .PolicyName = PolicyName: .WrittenName = WrittenName
                    .LocationRow = LocationRow: .MacroId = MacroId
                End With
                InputCount += 1: Counts(ModuleOrdinal) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closures(ModuleOrdinal) <> Counts(ModuleOrdinal) Then FailureText = "primitive type occurrence inventory is incomplete": Return 0
    Next ModuleOrdinal
    For RowIndex = 1 To Schema27RowCount
        WorkLeft -= 1
        Dim As String KeyText
        Select Case Schema27Value(RowIndex, 0)
        Case "LOC": KeyText = Schema27Value(RowIndex, 3)
        Case "MR": KeyText = Schema27Value(RowIndex, 4)
        Case Else: Continue For
        End Select
        If Left(KeyText, Len(PRIMITIVE_TYPE_INPUT_PREFIX)) = PRIMITIVE_TYPE_INPUT_PREFIX AndAlso Claimed(RowIndex) = 0 Then
            FailureText = "primitive type inventory omits an independent source opening": Return 0
        End If
    Next RowIndex
    If WorkLeft < 0 Then FailureText = "primitive type verification budget exceeded": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_primitive_type_inputs.bi
