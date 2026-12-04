' Project: fb-linter
' File: fb_linter_c_format_rules.bi
' Purpose: Check C printf grammar and the types actually passed through varargs.
' Responsibilities: Constant formats, argument slots, promotions and ABI widths.
' This file intentionally does NOT rewrite calls or execute unsafe fixtures.
'
' The original E input supplies compiler-evaluated format bytes. Retained ARG
' children supply the types after vararg promotions, including character
' pointer conversion. INTEGER is not a synonym for the C int ABI. The selected
' call and its argument chain determine membership without parsing source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_C_FORMAT_RULES_BI
#Define FB_LINTER_C_FORMAT_RULES_BI

#Include Once "fb_linter_semantic_producer.bi"

' -------------------------------------------------------------------------
' Format contracts and CRT policy
' -------------------------------------------------------------------------

Const CFMT_INTEGER_VALUE As Integer = 1
Const CFMT_DOUBLE_VALUE As Integer = 2
Const CFMT_NARROW_STRING As Integer = 3
Const CFMT_WIDE_STRING As Integer = 4
Const CFMT_POINTER_VALUE As Integer = 5
Const CFMT_COUNT_POINTER As Integer = 6
Const CFMT_LONG_DOUBLE As Integer = 7

Type CFormatRequirement
    SlotNumber As LongInt
    ValueKind As Integer
    ValueBytes As LongInt
    DirectiveText As String
End Type

Function CFormatWindowsCrt() As Integer
    Return (CFormatTarget = "win32" OrElse CFormatTarget = "win64")
End Function

Function CFormatBsdExtensions() As Integer
    ' Bionic retains BSD D/O/U conversions and errno text. These are not
    ' unknown conversion characters just because GNU uses other spellings.
    Return (CFormatTarget = "freebsd" OrElse CFormatTarget = "android")
End Function

Function CFormatC23Widths() As Integer
    ' Actual fast integer widths still depend on libc; grammar recognition
    ' alone does not supply their promoted types.
    Return (CFormatTarget = "linux" OrElse CFormatBsdExtensions() <> 0)
End Function

' -------------------------------------------------------------------------
' Conversion grammar and ordered argument requirements
' -------------------------------------------------------------------------

Function CFormatReadNumber(ByRef FormatText As String, ByRef Position As Integer) As LongInt
    Dim As LongInt NumberValue
    Dim As Integer DigitValue
    Do While Position <= Len(FormatText)
        DigitValue = Asc(FormatText, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Exit Do
        ' CRT widths and positional indexes are bounded signed C ints.
        If NumberValue > (2147483647ll - DigitValue) \ 10 Then
            NumberValue = -1
        ElseIf NumberValue >= 0 Then
            NumberValue = NumberValue * 10 + DigitValue
        End If
        Position += 1
    Loop
    Return NumberValue
End Function

Function CFormatAddRequirement(Requirements() As CFormatRequirement, _
    ByRef RequirementCount As Integer, ByRef RequiredSlots As LongInt, _
    ByRef NextSlot As LongInt, ByRef SlotMode As Integer, _
    ByVal ExplicitSlot As LongInt, ByVal ValueKind As Integer, _
    ByVal ValueBytes As LongInt, ByRef DirectiveText As String, _
    ByRef InvalidFormat As Integer) As Integer

    Dim As LongInt SlotNumber
    If RequirementCount >= FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
    If ExplicitSlot = 0 Then
        If SlotMode = 2 Then InvalidFormat = -1
        SlotMode = 1
        SlotNumber = NextSlot
        NextSlot += 1
    Else
        If SlotMode = 1 Then InvalidFormat = -1
        SlotMode = 2
        SlotNumber = ExplicitSlot
    End If
    If SlotNumber < 1 OrElse SlotNumber > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        InvalidFormat = -1
        Return -1
    End If
    With Requirements(RequirementCount)
        .SlotNumber = SlotNumber
        .ValueKind = ValueKind
        .ValueBytes = ValueBytes
        .DirectiveText = DirectiveText
    End With
    RequirementCount += 1
    If SlotNumber > RequiredSlots Then RequiredSlots = SlotNumber
    Return -1
End Function

Function CFormatIntegerBytes(ByRef LengthText As String, ByVal CountPointer As Integer) As LongInt
    Select Case LengthText
    Case ""
        Return 4
    Case "h"
        If CountPointer <> 0 Then Return 2
        Return 4
    Case "hh"
        If CountPointer <> 0 Then Return 1
        Return 4
    Case "l"
        ' crt/long.bi selects LLP64 on Windows, native long elsewhere.
        If CFormatWindowsCrt() <> 0 Then Return 4
        Return CFormatPointerBytes
    Case "ll", "j"
        Return 8
    Case "z", "t"
        Return CFormatPointerBytes
    Case "q"
        If CFormatWindowsCrt() = 0 Then Return 8
    Case "L"
        If CFormatTarget = "linux" Then Return 8
    Case "Z"
        If CFormatTarget = "linux" Then Return CFormatPointerBytes
    Case "w8", "w16", "w32", "w64"
        If CFormatC23Widths() = 0 Then Return -1
        If CountPointer <> 0 Then Return Val(Mid(LengthText, 2)) \ 8
        If LengthText = "w64" Then Return 8
        Return 4
    Case "wf8", "wf16", "wf32", "wf64"
        ' int_fast widths depend on the libc, not just Q's pointer width.
        ' Recognize C23 grammar without inventing a platform type contract.
        If CFormatC23Widths() <> 0 Then Return 0
    Case "I", "I32", "I64"
        If CFormatWindowsCrt() = 0 Then Return -1
        If LengthText = "I32" Then Return 4
        If LengthText = "I64" Then Return 8
        Return CFormatPointerBytes
    End Select
    Return -1
End Function

Function CFormatParse(ByRef InputFormat As String, Requirements() As CFormatRequirement, _
    ByRef RequirementCount As Integer, ByRef RequiredSlots As LongInt, _
    ByRef InvalidFormat As Integer, ByRef TruncatedFormat As Integer) As Integer

    Dim As String FormatText = InputFormat
    Dim As String LengthText
    Dim As String ConversionText
    Dim As String DirectiveText
    Dim As Integer Position = 1
    Dim As Integer DirectiveStart
    Dim As Integer NumberStart
    Dim As Integer SlotMode
    Dim As Integer HasFlags
    Dim As Integer HasWidth
    Dim As Integer HasPrecision
    Dim As Integer ValueKind
    Dim As LongInt NextSlot = 1
    Dim As LongInt ValueSlot
    Dim As LongInt StarSlot
    Dim As LongInt NumberValue
    Dim As LongInt ValueBytes
    Dim As LongInt NulPosition = InStr(FormatText, Chr(0))
    RequirementCount = 0
    RequiredSlots = 0
    InvalidFormat = 0
    TruncatedFormat = 0
    If NulPosition > 0 Then FormatText = Left(FormatText, NulPosition - 1)
    If Len(FormatText) > FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_CHARS Then Return 0
    Do While Position <= Len(FormatText)
        If Mid(FormatText, Position, 1) <> "%" Then
            Position += 1
            Continue Do
        End If
        DirectiveStart = Position
        Position += 1
        If Mid(FormatText, Position, 1) = "%" Then
            Position += 1
            Continue Do
        End If
        ValueSlot = 0
        NumberStart = Position
        NumberValue = CFormatReadNumber(FormatText, Position)
        If Position > NumberStart AndAlso Mid(FormatText, Position, 1) = "$" Then
            ValueSlot = NumberValue
            If ValueSlot < 1 Then InvalidFormat = -1
            Position += 1
        Else
            Position = NumberStart
        End If
        HasFlags = 0
        HasWidth = 0
        HasPrecision = 0
        Do While Position <= Len(FormatText)
            If InStr("-+ #0'", Mid(FormatText, Position, 1)) = 0 Then
                If CFormatTarget <> "linux" OrElse Mid(FormatText, Position, 1) <> "I" Then Exit Do
            End If
            HasFlags = -1
            Position += 1
        Loop
        ' Width and precision stars each consume their own promoted C int.
        For FieldIndex As Integer = 0 To 1
            If FieldIndex = 1 Then
                If Mid(FormatText, Position, 1) <> "." Then Exit For
                HasPrecision = -1
                Position += 1
            End If
            If Mid(FormatText, Position, 1) = "*" Then
                If FieldIndex = 0 Then HasWidth = -1
                Position += 1
                NumberStart = Position
                NumberValue = CFormatReadNumber(FormatText, Position)
                StarSlot = 0
                If Position > NumberStart Then
                    If Mid(FormatText, Position, 1) <> "$" OrElse NumberValue < 1 Then
                        InvalidFormat = -1
                    Else
                        StarSlot = NumberValue
                        Position += 1
                    End If
                End If
                DirectiveText = "* width/precision"
                If CFormatAddRequirement(Requirements(), RequirementCount, RequiredSlots, _
                    NextSlot, SlotMode, StarSlot, CFMT_INTEGER_VALUE, 4, DirectiveText, InvalidFormat) = 0 Then Return 0
            Else
                NumberStart = Position
                NumberValue = CFormatReadNumber(FormatText, Position)
                If Position > NumberStart AndAlso FieldIndex = 0 Then HasWidth = -1
                If NumberValue < 0 Then InvalidFormat = -1
            End If
        Next FieldIndex
        LengthText = ""
        Select Case Mid(FormatText, Position, 1)
        Case "h", "l"
            LengthText = Mid(FormatText, Position, 1)
            Position += 1
            If Mid(FormatText, Position, 1) = LengthText Then
                LengthText += LengthText
                Position += 1
            End If
        Case "j", "z", "t", "L", "w"
            LengthText = Mid(FormatText, Position, 1)
            Position += 1
            If LengthText = "w" AndAlso CFormatC23Widths() <> 0 Then
                If Mid(FormatText, Position, 1) = "f" Then
                    LengthText += "f"
                    Position += 1
                End If
                NumberStart = Position
                NumberValue = CFormatReadNumber(FormatText, Position)
                If Position = NumberStart OrElse _
                   (NumberValue <> 8 AndAlso NumberValue <> 16 AndAlso NumberValue <> 32 AndAlso NumberValue <> 64) Then InvalidFormat = -1
                LengthText += Mid(FormatText, NumberStart, Position - NumberStart)
            End If
        Case "Z"
            If CFormatTarget = "linux" Then
                LengthText = "Z"
                Position += 1
            End If
        Case "q"
            If CFormatWindowsCrt() = 0 Then
                LengthText = "q"
                Position += 1
            End If
        Case "I"
            If CFormatWindowsCrt() <> 0 Then
                LengthText = "I"
                Position += 1
                If Mid(FormatText, Position, 2) = "32" OrElse Mid(FormatText, Position, 2) = "64" Then
                    LengthText += Mid(FormatText, Position, 2)
                    Position += 2
                End If
            End If
        End Select
        If Position > Len(FormatText) Then
            TruncatedFormat = -1
            Exit Do
        End If
        ConversionText = Mid(FormatText, Position, 1)
        Position += 1
        DirectiveText = Mid(FormatText, DirectiveStart, Position - DirectiveStart)
        ValueKind = 0
        ValueBytes = 0
        Select Case ConversionText
        Case "d", "i", "o", "u", "x", "X", "n", "b", "B", "D", "O", "U"
            ValueKind = CFMT_INTEGER_VALUE
            If (ConversionText = "b" OrElse ConversionText = "B") AndAlso CFormatC23Widths() = 0 Then InvalidFormat = -1
            If ConversionText = "D" OrElse ConversionText = "O" OrElse ConversionText = "U" Then
                If CFormatBsdExtensions() = 0 Then InvalidFormat = -1
                If LengthText = "" OrElse LengthText = "h" OrElse LengthText = "hh" Then LengthText = "l"
            End If
            If ConversionText = "n" Then ValueKind = CFMT_COUNT_POINTER
            ValueBytes = CFormatIntegerBytes(LengthText, (ConversionText = "n"))
            If ValueBytes < 0 Then InvalidFormat = -1
            If ConversionText = "n" AndAlso (HasFlags Or HasWidth Or HasPrecision) <> 0 Then InvalidFormat = -1
            ' Unlike MS's configurable count output, Bionic forbids %n.
            If ConversionText = "n" AndAlso CFormatTarget = "android" Then InvalidFormat = -1
        Case "f", "F", "e", "E", "g", "G", "a", "A"
            ValueKind = CFMT_DOUBLE_VALUE
            ValueBytes = 8
            If LengthText = "L" Then
                ValueKind = CFMT_LONG_DOUBLE
            ElseIf LengthText <> "" AndAlso LengthText <> "l" Then
                InvalidFormat = -1
            End If
        Case "c", "C", "s", "S"
            If ConversionText = "c" OrElse ConversionText = "C" Then
                ValueKind = CFMT_INTEGER_VALUE
                ValueBytes = 4
            Else
                ValueKind = CFMT_NARROW_STRING
                If LengthText = "l" OrElse LengthText = "w" OrElse _
                   (LengthText = "" AndAlso ConversionText = "S") Then ValueKind = CFMT_WIDE_STRING
            End If
            If LengthText <> "" AndAlso LengthText <> "l" AndAlso _
               (CFormatWindowsCrt() = 0 OrElse (LengthText <> "h" AndAlso LengthText <> "w")) Then InvalidFormat = -1
        Case "p"
            ValueKind = CFMT_POINTER_VALUE
            If Len(LengthText) > 0 Then InvalidFormat = -1
        Case "Z"
            ' MS counted-string structures are accepted grammar, but their
            ' layouts need a separate canonical contract, not a guessed name.
            ValueKind = CFMT_POINTER_VALUE
            If CFormatWindowsCrt() = 0 OrElse _
               (LengthText <> "" AndAlso LengthText <> "h" AndAlso LengthText <> "l" AndAlso LengthText <> "w") Then InvalidFormat = -1
        Case "m"
            ' GNU, FreeBSD and Bionic errno text consumes no value.
            If (CFormatTarget <> "linux" AndAlso CFormatBsdExtensions() = 0) OrElse _
               Len(LengthText) > 0 OrElse ValueSlot <> 0 Then InvalidFormat = -1
        Case Else
            InvalidFormat = -1
        End Select
        If ValueKind <> 0 Then
            If CFormatAddRequirement(Requirements(), RequirementCount, RequiredSlots, _
                NextSlot, SlotMode, ValueSlot, ValueKind, ValueBytes, DirectiveText, InvalidFormat) = 0 Then Return 0
        End If
    Loop
    If SlotMode = 2 Then
        ' POSIX positional conversions cannot mix modes or skip indexes.
        ' Ordinary MS printf is not the separate _printf_p family.
        If CFormatWindowsCrt() <> 0 Then InvalidFormat = -1
        For SlotNumber As LongInt = 1 To RequiredSlots
            Dim As Integer FoundSlot
            FoundSlot = 0
            For RequirementIndex As Integer = 0 To RequirementCount - 1
                If Requirements(RequirementIndex).SlotNumber = SlotNumber Then FoundSlot = -1
            Next RequirementIndex
            If FoundSlot = 0 Then InvalidFormat = -1
        Next SlotNumber
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Compiler caller types and vararg promotions
' -------------------------------------------------------------------------

Function CFormatArgumentMismatch(ByVal DataTypeId As LongInt, _
    ByRef Requirement As CFormatRequirement, ByRef ActualText As String) As Integer

    Dim As Integer BaseType = CInt(DataTypeId And 31)
    Dim As Integer PointerDepth = CInt((DataTypeId And &H1E0) \ 32)
    Dim As Integer IsPointer = (PointerDepth > 0)
    Dim As Integer IsWide
    Dim As Integer IsNarrow
    Dim As LongInt ValueBytes
    Dim As String ValueClass
    ActualText = ""
    If DataTypeId < 0 OrElse BaseType > 26 Then Return 0
    ValueBytes = CFormatTypeBytes(BaseType)
    ValueClass = CFormatTypeClasses(BaseType)
    If IsPointer <> 0 Then
        ActualText = "a pointer"
        IsNarrow = (PointerDepth = 1 AndAlso (BaseType = 2 OrElse BaseType = 3 OrElse BaseType = 4))
        IsWide = (PointerDepth = 1 AndAlso BaseType = 7)
    ElseIf BaseType = 4 OrElse BaseType = 7 OrElse ValueClass = "string" Then
        IsPointer = -1
        IsWide = (BaseType = 7)
        IsNarrow = (BaseType <> 7)
        ActualText = "a compiler-converted character pointer"
    ElseIf ValueClass = "integer" Then
        If ValueBytes < 4 Then ValueBytes = 4
        ActualText = LTrim(Str(ValueBytes * 8)) + "-bit promoted integer"
    ElseIf ValueClass = "float" Then
        ValueBytes = 8
        ActualText = "promoted DOUBLE"
    Else
        ' Unsupported aggregates cannot safely be described as scalar values.
        Return 0
    End If
    Select Case Requirement.ValueKind
    Case CFMT_INTEGER_VALUE
        If Requirement.ValueBytes = 0 Then Return 0
        Return (IsPointer <> 0 OrElse ValueClass <> "integer" OrElse ValueBytes <> Requirement.ValueBytes)
    Case CFMT_DOUBLE_VALUE
        Return (IsPointer <> 0 OrElse ValueClass <> "float")
    Case CFMT_LONG_DOUBLE
        If IsPointer <> 0 OrElse ValueClass <> "float" Then Return -1
        If CFormatWindowsCrt() <> 0 Then Return 0
        ' These ABIs require a representation distinct from FB DOUBLE.
        Select Case CFormatArchitecture
        Case "x86", "x86-64", "aarch64", "riscv64"
            Return -1
        End Select
        Return 0
    Case CFMT_POINTER_VALUE
        Return (IsPointer = 0)
    Case CFMT_NARROW_STRING
        If PointerDepth = 1 AndAlso BaseType = 0 Then Return 0
        Return (IsNarrow = 0)
    Case CFMT_WIDE_STRING
        If PointerDepth = 1 AndAlso BaseType = 0 Then Return 0
        Return (IsWide = 0)
    Case CFMT_COUNT_POINTER
        If PointerDepth = 1 AndAlso BaseType = 0 Then Return 0
        ' Adding an address shifts the pointee's CONST bit from 512 to 1024.
        Return (PointerDepth <> 1 OrElse (DataTypeId And 1024) <> 0 OrElse _
            ValueClass <> "integer" OrElse BaseType = 4 OrElse BaseType = 7 OrElse _
            CFormatTypeBytes(BaseType) <> Requirement.ValueBytes)
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Selected calls, original inputs and compiler argument load order
' -------------------------------------------------------------------------

Type NativeCFormatFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

Private Function CFormatNativeProcedure(ByVal ProcedureId As LongInt, ByRef ProcedureName As String) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        ProcedureName = UCase(.NameText)
        Select Case ProcedureName
        Case "PRINTF", "FPRINTF", "SPRINTF", "SNPRINTF"
        Case Else: Return 0
        End Select
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .ProcedureKind <> "function" OrElse _
           .CallingConvention <> "cdecl" OrElse Len(.BodySourcePath) Then Return 0
        Dim As String IncludePath = FblintFindCompilerIncludePath(FblintSemanticCachedCompiler)
        If Len(IncludePath) = 0 Then Return 0
        Dim As String CrtPath = UCase(ComparablePath(JoinPath(IncludePath, "crt")))
        Dim As LongInt DeclarationSlot = .FirstDeclaration, Visits
        Do While DeclarationSlot > 0
            Visits += 1
            If Visits > ContractDeclarationCount OrElse DeclarationSlot > ContractDeclarationCount Then Return 0
            With ContractDeclarations(DeclarationSlot - 1)
                ' Only the selected SDK declaration establishes this policy's
                ' CRT identity. A user's same-name routine is not printf.
                If UCase(FileNameOnly(.SourcePath)) = "STDIO.BI" Then
                    Dim As String AncestorPath = ParentDirectory(.SourcePath)
                    For Depth As Integer = 0 To FBLINT_MAX_SEMANTIC_PATH_DEPTH
                        If UCase(ComparablePath(AncestorPath)) = CrtPath Then Return -1
                        Dim As String ParentPath = ParentDirectory(AncestorPath)
                        If Len(ParentPath) = 0 OrElse ComparablePath(ParentPath) = ComparablePath(AncestorPath) Then Exit For
                        AncestorPath = ParentPath
                    Next Depth
                End If
                DeclarationSlot = .NextDeclaration
            End With
        Loop
    End With
    Return 0
End Function

Private Function CFormatNativeSite(ByRef RootPath As String, ByVal CallId As LongInt, ByVal BindingOrdinal As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef FailureText As String) As Integer
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(CallId)))
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
    EmptyBodyReportSite RootPath, StatementRow, Site.Path, Site.LineNumber, Site.ColumnNumber
    If BindingOrdinal > 0 Then
        Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
        If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "formatter call binding has no physical range": Return 0
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
        If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "formatter call binding coordinates are unavailable": Return 0
        End If
        Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    End If
    If Site.LineNumber < 1 Then FailureText = "formatter call has no source origin": Return 0
    Return -1
End Function

Private Function CFormatNativeBytes(ByRef Fact As SemanticExpressionFact, ByVal ArgumentId As LongInt, ByRef FormatText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    FormatText = ""
    Dim As String HexText
    If Fact.ValueKind = "bytes" Then
        HexText = Fact.ValueText
    Else
        ' UTF source literals have an original wide E value. astNewARG can
        ' convert them into an immutable narrow literal for the fixed format
        ' parameter. Read that selected storage rather than encoding Unicode
        ' again in the linter or assuming the original units reached printf.
        Dim As LongInt ValueId = MemorySemanticUnwrap(ContractNodes(ArgumentId).LeftId, WorkLeft)
        If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then Return 0
        With ContractNodes(ValueId)
            If .ClassId <> 23 OrElse .ByteOffset <> 0 OrElse .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
            With ContractSymbols(.SymbolId)
                If (.Attributes And &H400) = 0 OrElse Left(.ConstantKey, 6) <> "bytes:" Then Return 0
                HexText = Mid(.ConstantKey, 7)
            End With
        End With
    End If
    Dim As LongInt ByteCount = Len(HexText) \ 2
    If ByteCount > CFMT_MAX_CONSTANT_BYTES Then FailureText = "formatter constant byte limit exceeded": Return 0
    WorkLeft -= ByteCount
    If WorkLeft < 0 Then FailureText = "formatter constant work budget exceeded": Return 0
    FormatText = Space(ByteCount)
    If Len(FormatText) <> ByteCount Then FailureText = "formatter byte allocation failed": Return 0
    For Position As LongInt = 1 To ByteCount
        Mid(FormatText, Position, 1) = Chr(CUInt(Val("&H" + Mid(HexText, Position * 2 - 1, 2))))
    Next Position
    Return -1
End Function

Private Sub CFormatNativeQueue(Pending() As NativeCFormatFinding, ByRef PendingCount As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef RuleId As String, ByRef MessageText As String, ByRef FailureText As String)
    If RuleIsEnabled(RuleId, "format") = 0 Then Exit Sub
    If PendingCount >= UBound(Pending) Then FailureText = "formatter finding limit exceeded": Exit Sub
    PendingCount += 1
    Pending(PendingCount).Site = Site: Pending(PendingCount).RuleId = RuleId: Pending(PendingCount).MessageText = MessageText
End Sub

Sub RunCFormatRuleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCFormatRulesEnabled() = 0 Then Exit Sub
    If FblintSemanticAuthoritative = 0 OrElse FblintSemanticSchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V27 Then Exit Sub
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then Exit Sub
    If CFormatFactsComplete = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: C format policies require complete compiler calls and target types for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Bindings()
    ReDim Bindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(Bindings) Then FailureText = "formatter binding owner is unavailable": Exit Do
            Bindings(NodeId) = CLng(Schema27Number(RowIndex, 4))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As NativeCFormatFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt Arguments(0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As CFormatRequirement Requirements(0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "direct" Then Continue For
            If Schema27Number(MemorySemanticPhase(CallId), 4) <> 1 Then Continue For
            Dim As LongInt ProcedureId = .SymbolId
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
            Dim As String ProcedureName
            If CFormatNativeProcedure(ProcedureId, ProcedureName) = 0 Then
                If TraceEnabled() Then TraceLog "format skipped procedure=" + LTrim(Str(ProcedureId)) + _
                    " name=" + ContractSymbols(ProcedureId).NameText + " body=" + ContractSymbols(ProcedureId).BodySourcePath + _
                    " mode=" + ContractSymbols(ProcedureId).CallingConvention + " declarations=" + LTrim(Str(ContractSymbols(ProcedureId).FirstDeclaration)) + _
                    " compiler=" + FblintSemanticCachedCompiler
                Continue For
            End If
            Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("N", LTrim(Str(CallId)))).ModuleOrdinal
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
                FailureText = "formatter requires original selected argument inputs": Exit For
            End If
            Dim As LongInt ArgumentCount = Schema27Number(Schema27Find("K", "node", LTrim(Str(CallId)), "argument-count"), 4)
            If ArgumentCount < 1 OrElse ArgumentCount > UBound(Arguments) + 1 Then FailureText = "formatter argument count exceeds its domain": Exit For
            Dim As LongInt Current = .RightId, Visits
            Do While Current > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                If Current > UBound(ContractNodes) OrElse Visits >= ArgumentCount OrElse ContractNodes(Current).ClassId <> 22 Then
                    FailureText = "formatter argument chain is inconsistent": Exit Do
                End If
                ' astNewARG appends Pascal arguments, and prepends every other
                ' calling convention. The retained chain and F mode recover
                ' caller order without recognizing commas or physical ranges.
                Dim As LongInt SourceSlot = ArgumentCount - Visits - 1
                If ContractSymbols(ProcedureId).CallingConvention = "pascal" Then SourceSlot = Visits
                Arguments(SourceSlot) = Current: Visits += 1
                Current = ContractNodes(Current).RightId
            Loop
            If Len(FailureText) Then Exit For
            If Visits <> ArgumentCount Then FailureText = "formatter argument chain lacks its declared inputs": Exit For
            Dim As LongInt FormatIndex
            If ProcedureName = "FPRINTF" OrElse ProcedureName = "SPRINTF" Then FormatIndex = 1
            If ProcedureName = "SNPRINTF" Then FormatIndex = 2
            If ArgumentCount <= FormatIndex Then FailureText = "formatter lacks its required format argument": Exit For
            Dim As SemanticExpressionFact FormatFact
            If SemanticCallArgumentInput(Arguments(FormatIndex), FormatFact) = 0 Then
                FailureText = "formatter original format input is unavailable": Exit For
            End If
            Dim As String FormatText
            If CFormatNativeBytes(FormatFact, Arguments(FormatIndex), FormatText, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            Dim As Integer RequirementCount, InvalidFormat, TruncatedFormat
            Dim As LongInt RequiredSlots
            If CFormatParse(FormatText, Requirements(), RequirementCount, RequiredSlots, InvalidFormat, TruncatedFormat) = 0 Then
                FailureText = "formatter grammar limit exceeded": Exit For
            End If
            Dim As FormalSpanFinding Site
            If CFormatNativeSite(RootPath, CallId, Bindings(CallId), Site, FailureText) = 0 Then Exit For
            If TruncatedFormat Then CFormatNativeQueue Pending(), PendingCount, Site, "FBL-FMT-005", _
                "Compiler-constant C printf format ends with an incomplete conversion directive.", FailureText
            If InvalidFormat Then CFormatNativeQueue Pending(), PendingCount, Site, "FBL-FMT-006", _
                "Compiler-constant C printf format has an invalid conversion, modifier or argument-index sequence for the selected CRT.", FailureText
            If InvalidFormat OrElse TruncatedFormat Then Continue For
            If RequiredSlots > ArgumentCount - FormatIndex - 1 Then CFormatNativeQueue Pending(), PendingCount, Site, "FBL-FMT-004", _
                "Compiler-constant C printf format requires " + LTrim(Str(RequiredSlots)) + " variadic arguments but the call supplies " + _
                LTrim(Str(ArgumentCount - FormatIndex - 1)) + ".", FailureText
            If RuleIsEnabled("FBL-FMT-007", "format") = 0 Then Continue For
            Dim As UByte SeenArguments(0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
            Erase SeenArguments
            For RequirementIndex As Integer = 0 To RequirementCount - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                Dim As LongInt ArgumentIndex = FormatIndex + Requirements(RequirementIndex).SlotNumber
                If ArgumentIndex >= ArgumentCount OrElse SeenArguments(ArgumentIndex) Then Continue For
                Dim As LongInt ValueId = ContractNodes(Arguments(ArgumentIndex)).LeftId
                If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then FailureText = "formatter promoted value is unavailable": Exit For
                Dim As String ActualText
                If CFormatArgumentMismatch(ContractNodes(ValueId).DataTypeId, Requirements(RequirementIndex), ActualText) Then
                    CFormatNativeQueue Pending(), PendingCount, Site, "FBL-FMT-007", _
                        "C printf variadic argument " + LTrim(Str(Requirements(RequirementIndex).SlotNumber)) + " is " + _
                        ActualText + "; it does not match " + Requirements(RequirementIndex).DirectiveText + ".", FailureText
                    SeenArguments(ArgumentIndex) = 1
                End If
            Next RequirementIndex
        End With
    Next CallId
    If WorkLeft < 0 Then FailureText = "formatter traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: formatter publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "format"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_c_format_rules.bi
