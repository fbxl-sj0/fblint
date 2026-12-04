' Project: fb-linter translation lookup ordering
' File: fb_linter_translation_inputs.bi
' Purpose: Resolve native translation APIs and their original message values.
' Responsibilities: Exact ABI contracts, source-body exclusions and string provenance.
' This file intentionally does NOT infer APIs from BASIC identifier spelling.
#Ifndef FB_LINTER_TRANSLATION_INPUTS_BI
#Define FB_LINTER_TRANSLATION_INPUTS_BI

Const TRANSLATION_WORK_LIMIT As LongInt = 64000000
Const TRANSLATION_SITE_LIMIT As LongInt = 250000

Private Function TranslationNarrow(ByRef Fact As SemanticExpressionFact) As Integer
    Return Fact.PointerDepth = 0 AndAlso Fact.SubtypeId = 0 AndAlso _
        Schema20Choice(Fact.Primitive, "|string|fixed-string|fixstr|zstring|")
End Function

Private Function TranslationMessage(ByRef Argument As SemanticExpressionFact, ByRef Value As SemanticExpressionFact, _
    ByVal NarrowCarrier As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = Argument
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If TranslationNarrow(Current) Then Value = Current: Return -1
        ' A selected character parameter converts a scalar WSTRING to STRING
        ' before extracting its address. USTRING supplies its UTF-8 storage.
        ' Require the actual character-pointer ABI carrier too. A BYVAL address
        ' override can bypass normal conversion on targets where wchar_t and a
        ' pointer have the same width. Pointer reinterpretations stay below.
        If NarrowCarrier AndAlso Current.PointerDepth = 0 AndAlso Current.SubtypeId = 0 AndAlso _
           (Current.Primitive = "wstring" OrElse Current.Primitive = "ustring") Then Value = Current: Return -1
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        Dim As LongInt KindRow = Schema27Find("K", "expression", IdentityText, "pointer-address-kind")
        If KindRow Then
            Dim As SemanticExpressionFact Storage
            If SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, "pointer-address-operand"), Storage) = 0 Then
                FailureText = "translation message address operand is unavailable": Return 0
            End If
            If TranslationNarrow(Storage) = 0 Then Return 0
            If Storage.Primitive = "string" AndAlso Schema27Value(KindRow, 4) <> "strptr" Then Return 0
            ' Temporary string storage is valid during its owning call. Unlike
            ' persistent path advice, this policy inspects the original value.
            Value = Storage: Return -1
        End If
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) Then
            If Operation.Family = "group" Then
                Current = Operation.OriginalLeft
            ElseIf Operation.Family = "cast" AndAlso Schema27Value(Current.RowIndex, 11) <> "overloaded" AndAlso _
                   Current.PointerDepth = 1 AndAlso Operation.OriginalLeft.PointerDepth = 1 AndAlso _
                   Current.SubtypeId = 0 AndAlso Operation.OriginalLeft.SubtypeId = 0 Then
                Current = Operation.OriginalLeft
            Else
                Return 0
            End If
        Else
            Dim As SemanticExpressionFact Previous
            If SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
            If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 Then Return 0
            Current = Previous
        End If
    Next Depth
    FailureText = "translation message provenance budget exceeded": Return 0
End Function

Private Function TranslationGettextContract(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByRef FirstMessage As Integer, ByRef MessageCount As Integer) As Integer
    Dim As String Stem = AliasText, Signature
    If Left(Stem, 8) = "libintl_" Then Stem = Mid(Stem, 9)
    FirstMessage = 0: MessageCount = 1
    Select Case Stem
    Case "gettext": Signature = "c"
    Case "dgettext": Signature = "cc": FirstMessage = 1
    Case "dcgettext": Signature = "cci": FirstMessage = 1
    Case "ngettext": Signature = "ccu": MessageCount = 2
    Case "dngettext": Signature = "cccu": FirstMessage = 1: MessageCount = 2
    Case "dcngettext": Signature = "cccui": FirstMessage = 1: MessageCount = 2
    Case Else: Return 0
    End Select
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Number(ProcedureRow, 4) <> Len(Signature) OrElse Schema27Number(ReturnType, 5) <> 0 OrElse _
       Schema27Number(ReturnType, 6) <> 1 OrElse Schema20Choice(Schema27Value(ReturnType, 4), "|byte|ubyte|zstring|") = 0 Then Return 0
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
    Dim As LongInt CountBytes = Schema27Number(TargetRow, 6)
    If Schema27Value(TargetRow, 2) = "win64" Then CountBytes = 4 ' Windows C unsigned long remains 32 bits.
    For Ordinal As Integer = 0 To Len(Signature) - 1
        Select Case Mid(Signature, Ordinal + 1, 1)
        Case "c": If SemanticCallFormal(ProcedureId, Ordinal, "char") = 0 Then Return 0
        Case "i": If SemanticCallFormal(ProcedureId, Ordinal, "int") = 0 Then Return 0
        Case "u"
            Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
            If Schema27Value(FormalRow, 4) <> "byval" OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 9) <> CountBytes OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), "|ulong|uinteger|ulongint|") = 0 Then Return 0
        End Select
    Next Ordinal
    Return -1
End Function

Private Function TranslationFormatContract(ByVal ProcedureId As LongInt) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
    Dim As String ModeText = Schema27Value(ProcedureRow, 3)
    If Schema27Value(TargetRow, 2) = "win32" Then
        If ModeText <> "stdcall" Then Return 0 ' The Windows FB runtime uses its standard FBCALL ABI.
    ElseIf ModeText <> "cdecl" AndAlso (ModeText <> "stdcall" OrElse Schema27Value(TargetRow, 2) <> "win64") Then
        Return 0
    End If
    Dim As String AliasText = Schema27Value(Schema27Find("T", ProcedureText), 15), PrimitiveText
    Select Case AliasText
    Case "fb_StrFormat": PrimitiveText = "string"
    Case "fb_TextFormat_w": PrimitiveText = "wstring"
    Case "fb_UStrFormat": PrimitiveText = "ustring"
    Case Else: Return 0
    End Select
    If Schema27Number(ProcedureRow, 4) <> 2 OrElse Schema27Value(ReturnType, 4) <> PrimitiveText OrElse _
       Schema27Number(ReturnType, 5) <> 0 OrElse Schema27Number(ReturnType, 6) <> 0 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("G", ProcedureText, "0"), MaskRow = Schema27Find("G", ProcedureText, "1")
    Dim As LongInt ValueType = Schema27Find("NT", "symbol", Schema27Value(ValueRow, 2), "value")
    Dim As LongInt MaskType = Schema27Find("NT", "symbol", Schema27Value(MaskRow, 2), "value")
    Return Schema27Value(ValueRow, 4) = "byval" AndAlso Schema27Value(ValueType, 4) = "double" AndAlso _
        Schema27Number(ValueType, 5) = 0 AndAlso Schema27Number(ValueType, 6) = 0 AndAlso _
        Schema27Value(MaskRow, 4) = "byref" AndAlso Schema27Value(MaskType, 4) = PrimitiveText AndAlso _
        Schema27Number(MaskType, 5) = 0 AndAlso Schema27Number(MaskType, 6) = 0 AndAlso Schema27Value(MaskType, 8) = "1"
End Function

Private Function TranslationFormatterAlias(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    Dim As String SymbolText = Schema27Value(CallRow, 9), IdentityText = Schema27Value(CallRow, 1)
    If Calls.Nodes(Slot).LeftSlot <> 0 OrElse Schema27Property(IdentityText, "call-kind") <> "direct" OrElse _
       Schema27Find("G", SymbolText, "-1") <> 0 OrElse Schema27Number(Schema27Find("F", SymbolText), 6) <> 0 Then Return ""
    Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "procedure-linkage"), 4)
    ' string.bi uses EXTERN RTLIB. Its exact FBCALL prototype is checked by
    ' TranslationFormatContract; ordinary C API lookup intentionally excludes
    ' that distinct linkage category.
    If LinkageText = "rtlib" Then Return Schema27Value(Schema27Find("T", SymbolText), 15)
    Return SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, 0, -1)
End Function

Private Function TranslationAliasHasBody(ByRef AliasText As String, ByVal ModuleOrdinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "translation body inventory budget exceeded": Return -1
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal Then
            Dim As String SymbolText = Schema27Value(RowIndex, 1)
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "procedure-linkage"), 4)
            If (LinkageText = "c" OrElse LinkageText = "basic" OrElse LinkageText = "rtlib") AndAlso _
               Schema27Value(Schema27Find("T", SymbolText), 15) = AliasText Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

' A C-string lookup cannot observe text after its first NUL. Establish whether
' that terminator precedes every runtime contribution, using native units only.
Private Function TranslationConstantPrefix(ByRef Fact As SemanticExpressionFact, ByRef Stopped As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    Stopped = 0
    If Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH Then FailureText = "translation constant prefix depth exceeded": Return 0
    Dim As ULong Units()
    Dim As Integer Count, Known
    Dim As Integer WideBytes
    If Fact.Primitive = "wstring" Then WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), "7"), 4))
    If SemanticStringConstantUnits(Fact, WideBytes, Units(), Count, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known Then
        For Index As Integer = 0 To Count - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Units(Index) = 0 Then Stopped = -1: Exit For
        Next Index
        Return -1
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 Then Return 0
    If Operation.Family = "group" Then Return TranslationConstantPrefix(Operation.OriginalLeft, Stopped, WorkLeft, FailureText, Depth + 1)
    If Operation.Family <> "binary" OrElse Operation.OperatorText <> "concatenate" OrElse _
       Schema27Value(Fact.RowIndex, 11) <> "builtin" Then Return 0
    If TranslationConstantPrefix(Operation.OriginalLeft, Stopped, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    ' Wide concatenation transcodes its narrow operands as terminated text too.
    ' An embedded NUL therefore ends that operand, not the concatenation.
    If Fact.Primitive = "wstring" Then Stopped = 0
    Dim As Integer PrefixKnown = -1
    If Stopped = 0 Then PrefixKnown = TranslationConstantPrefix(Operation.OriginalRight, Stopped, WorkLeft, FailureText, Depth + 1)
    ' A WSTRING child is consumed as a terminated value by its next operation.
    ' Its known prefix is complete, but its terminator cannot block text later
    ' appended by a parent concatenation. STRING/USTRING retain embedded NUL.
    If Fact.Primitive = "wstring" Then Stopped = 0
    Return PrefixKnown
End Function

#EndIf
' end of fb_linter_translation_inputs.bi
