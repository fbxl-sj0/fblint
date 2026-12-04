' Project: fb-linter native credential checks
' File: fb_linter_hardcoded_credentials.bi
' Purpose: Find non-empty string literals in credential-bearing source contexts.
' Responsibilities: Exact names, compiler-owned contexts, fresh sources and atomic findings.
' FB-LINTER: DISABLE-NEXT-LINE FBL008 REASON: this header documents analysis boundaries, not a sample value
' This file intentionally does NOT infer secret flow, inspect runtime values or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_HARDCODED_CREDENTIALS_BI
#Define FB_LINTER_HARDCODED_CREDENTIALS_BI

Const HARDCODED_CREDENTIAL_WORK_LIMIT As LongInt = 64000000
Const HARDCODED_CREDENTIAL_SITE_LIMIT As LongInt = 250000
Const HARDCODED_CREDENTIAL_TOKEN_BYTE_LIMIT As LongInt = 1048576
Const HARDCODED_CREDENTIAL_MACRO_DEPTH As Integer = 64

Type HardcodedCredentialFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    RuleId As String
    NameText As String
    Generated As Integer
End Type

Type HardcodedCredentialBinding
    KeyText As String
    SymbolId As LongInt
    NextIndex As LongInt
End Type

' -------------------------------------------------------------------------
' Credential names and source identities
' -------------------------------------------------------------------------

Function HardcodedCredentialSegment(ByRef SegmentText As String) As Integer
    Select Case SegmentText
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: this list is analyzer vocabulary, not user data
    Case "PASS", "PASSPHRASE", "PWD", "TOKEN", "SECRET", "SECRETE"
        Return -1
    End Select
    ' FB-LINTER: DISABLE-NEXT-LINE FBL008 REASON: this comment documents a matcher spelling, not a populated value
    ' Ruff's pas+wo?r?d form accepts PASSWORD, PASSWD, PASWD and the
    ' corresponding optional-o/optional-r spellings as one underscore part.
    If Len(SegmentText) < 5 OrElse Left(SegmentText, 2) <> "PA" Then Return 0
    Dim As Integer Position = 3, SCount
    Do While Position <= Len(SegmentText) AndAlso _
             Mid(SegmentText, Position, 1) = "S"
        Position += 1: SCount += 1
    Loop
    If SCount = 0 OrElse Mid(SegmentText, Position, 1) <> "W" Then Return 0
    Position += 1
    If Mid(SegmentText, Position, 1) = "O" Then Position += 1
    If Mid(SegmentText, Position, 1) = "R" Then Position += 1
    Return (Position = Len(SegmentText) AndAlso _
        Mid(SegmentText, Position, 1) = "D")
End Function

Function HardcodedCredentialName(ByRef NameText As String) As Integer
    Dim As String UpperName = UCase(NameText)
    Dim As Integer StartPosition = 1, EndPosition
    Do While StartPosition <= Len(UpperName)
        EndPosition = InStr(StartPosition, UpperName, "_")
        If EndPosition = 0 Then EndPosition = Len(UpperName) + 1
        Dim As String SegmentText = Mid(UpperName, StartPosition, _
            EndPosition - StartPosition)
        If HardcodedCredentialSegment(SegmentText) Then Return -1
        StartPosition = EndPosition + 1
    Loop
    Return 0
End Function

Function HardcodedCredentialSymbolName(ByVal SymbolId As LongInt, _
    ByRef NameText As String) As Integer
    NameText = ""
    If ContractFactsComplete = 0 OrElse SymbolId < 1 OrElse _
       SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" Then Return 0
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
           .HasDeclaredParameterName Then
            NameText = .DeclaredParameterName
        Else
            NameText = .NameText
        End If
    End With
    Return (Len(NameText) > 0)
End Function

Function HardcodedCredentialBuildParameters(ParameterByVariable() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim ParameterByVariable(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "hardcoded-credential parameter budget exceeded": Return 0
        End If
        With ContractParameters(ParameterIndex)
            If .VariableId < 1 Then Continue For
            If .VariableId > UBound(ParameterByVariable) OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(ContractSymbols) Then
                FailureText = "hardcoded-credential parameter identity is invalid": Return 0
            End If
            If ParameterByVariable(.VariableId) <> 0 AndAlso _
               ParameterByVariable(.VariableId) <> .SymbolId Then
                FailureText = "hardcoded-credential parameter storage is ambiguous": Return 0
            End If
            ParameterByVariable(.VariableId) = .SymbolId
        End With
    Next ParameterIndex
    Return -1
End Function

Function HardcodedCredentialSourceNameSymbol(ByVal SymbolId As LongInt, _
    ParameterByVariable() As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(SymbolId).OriginText = "source" Then Return SymbolId
    If ContractSymbols(SymbolId).ClassId <> _
       FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       SymbolId > UBound(ParameterByVariable) Then Return 0
    Dim As LongInt ParameterId = ParameterByVariable(SymbolId)
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ParameterId).OriginText <> "source" Then Return 0
    Return ParameterId
End Function

' -------------------------------------------------------------------------
' Exact reference bindings for lowered name expressions
' -------------------------------------------------------------------------

Function HardcodedCredentialLocationKey(ByVal LocationRow As LongInt) As String
    If LocationRow < 1 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
        Return ""
    ' Byte ranges distinguish exact references without reparsing identifiers.
    Return Schema27Key("credential-binding", Schema27Value(LocationRow, 4), _
        Schema27Value(LocationRow, 9), Schema27Value(LocationRow, 10))
End Function

Function HardcodedCredentialBuildBindings(Heads() As LongInt, _
    Bindings() As HardcodedCredentialBinding, ByRef BindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BindingCount = 0
    ReDim Bindings(0 To Schema27Count("B"))
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then
            FailureText = "hardcoded-credential binding index budget exceeded": Return 0
        End If
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
            Dim As String NameText
            If HardcodedCredentialSymbolName(SymbolId, NameText) AndAlso _
               HardcodedCredentialName(NameText) Then
                Dim As LongInt LocationRow = Schema27Find( _
                    "LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                Dim As String KeyText = HardcodedCredentialLocationKey(LocationRow)
                If Len(KeyText) Then
                    Dim As Integer Bucket = Schema27IndexBucket(KeyText)
                    Dim As LongInt BindingIndex = Heads(Bucket)
                    Do While BindingIndex > 0
                        WorkLeft -= 1
                        If WorkLeft < 0 Then
                            FailureText = "hardcoded-credential binding collision budget exceeded": Return 0
                        End If
                        If Bindings(BindingIndex).KeyText = KeyText Then Exit Do
                        BindingIndex = Bindings(BindingIndex).NextIndex
                    Loop
                    If BindingIndex > 0 Then
                        ' Conflicting identities at one range are unknown, not
                        ' permission to select whichever record appeared first.
                        If Bindings(BindingIndex).SymbolId <> SymbolId Then _
                            Bindings(BindingIndex).SymbolId = 0
                    Else
                        If BindingCount >= HARDCODED_CREDENTIAL_SITE_LIMIT Then
                            FailureText = "hardcoded-credential binding site limit exceeded": Return 0
                        End If
                        BindingCount += 1
                        With Bindings(BindingCount)
                            .KeyText = KeyText: .SymbolId = SymbolId
                            .NextIndex = Heads(Bucket)
                        End With
                        Heads(Bucket) = BindingCount
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function HardcodedCredentialUngroup(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > 128 Then WorkLeft = -1: Return 0
        Dim As LongInt OperationRow = Schema27Find( _
            "EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperationRow, 2) <> "group" Then Return ExpressionRow
        Dim As LongInt ChildRow = Schema27Find( _
            "E", Schema27Value(OperationRow, 4))
        If ChildRow = 0 OrElse _
           Schema27Number(ChildRow, 12) <> Schema27Number(ExpressionRow, 12) OrElse _
           Schema27Number(ChildRow, 14) <> Schema27Number(ExpressionRow, 14) Then Return 0
        ExpressionRow = ChildRow
    Loop
    Return 0
End Function

Function HardcodedCredentialNamedExpression(ByVal ExpressionRow As LongInt, _
    ParameterByVariable() As LongInt, Heads() As LongInt, _
    Bindings() As HardcodedCredentialBinding, ByRef WorkLeft As LongInt) As LongInt
    ExpressionRow = HardcodedCredentialUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 OrElse _
       Schema27Find("EX", Schema27Value(ExpressionRow, 1)) > 0 Then Return 0
    Dim As LongInt SymbolId = HardcodedCredentialSourceNameSymbol( _
        Schema27Number(ExpressionRow, 13), ParameterByVariable())
    If SymbolId > 0 Then Return SymbolId
    Dim As LongInt LocationRow = Schema27Find( _
        "LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
    Dim As String KeyText = HardcodedCredentialLocationKey(LocationRow)
    If Len(KeyText) = 0 Then Return 0
    Dim As LongInt BindingIndex = Heads(Schema27IndexBucket(KeyText))
    Do While BindingIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Bindings(BindingIndex).KeyText = KeyText Then _
            Return Bindings(BindingIndex).SymbolId
        BindingIndex = Bindings(BindingIndex).NextIndex
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Direct literal identity and reporting origin
' -------------------------------------------------------------------------

Function HardcodedCredentialSameLiteral(ByVal LeftRow As LongInt, _
    ByVal RightRow As LongInt) As Integer
    If LeftRow = 0 OrElse RightRow = 0 Then Return 0
    If Schema27Number(LeftRow, 8) <> Schema27Number(RightRow, 8) OrElse _
       Schema27Number(LeftRow, 12) <> Schema27Number(RightRow, 12) OrElse _
       Schema27Number(LeftRow, 13) <> Schema27Number(RightRow, 13) OrElse _
       Schema27Number(LeftRow, 14) <> Schema27Number(RightRow, 14) Then Return 0
    Dim As LongInt LeftValue = Schema27Find( _
        "C", "expression", Schema27Value(LeftRow, 1))
    Dim As LongInt RightValue = Schema27Find( _
        "C", "expression", Schema27Value(RightRow, 1))
    Return (LeftValue > 0 AndAlso RightValue > 0 AndAlso _
        Schema27Value(LeftValue, 3) = Schema27Value(RightValue, 3) AndAlso _
        Schema27Value(LeftValue, 4) = Schema27Value(RightValue, 4))
End Function

Function HardcodedCredentialLiteralSource(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    ExpressionRow = HardcodedCredentialUngroup(ExpressionRow, WorkLeft)
    Do While ExpressionRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Find("EX", Schema27Value(ExpressionRow, 1)) > 0 Then Exit Do
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(OriginHeads) Then Exit Do
        Dim As LongInt RelationRow = OriginHeads(ExpressionId), PreviousId
        Do While RelationRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema27Number(RelationRow, 4) > PreviousId Then _
                PreviousId = Schema27Number(RelationRow, 4)
            RelationRow = NextOrigins(RelationRow)
        Loop
        If PreviousId < 1 OrElse PreviousId >= ExpressionId Then Exit Do
        Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(PreviousId)))
        If HardcodedCredentialSameLiteral(ExpressionRow, PreviousRow) = 0 Then Exit Do
        PreviousRow = HardcodedCredentialUngroup(PreviousRow, WorkLeft)
        If PreviousRow = 0 Then Return 0
        ExpressionRow = PreviousRow
    Loop
    Return ExpressionRow
End Function

Function HardcodedCredentialVerifiedFile(ByVal FileRow As LongInt, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    For Slot As Integer = 1 To FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If VerifiedFiles(Slot) = FileRow Then Return Slot
    Next Slot
    Return 0
End Function

Function HardcodedCredentialLiteralSite(ByVal ExpressionRow As LongInt, _
    ByRef Finding As HardcodedCredentialFinding, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt LocationRow = Schema27Find( _
        "LOC", "expression", IdentityText, "range")
    Dim As LongInt MacroOrigin = Schema27Find( _
        "MR", "expression", IdentityText, "start")
    Dim As LongInt MacroRow
    If MacroOrigin > 0 OrElse Schema27Number(ExpressionRow, 2) = 0 OrElse _
       Schema27Value(LocationRow, 11) <> "mapped" Then
        If MacroOrigin = 0 Then MacroOrigin = Schema27Find( _
            "MR", "expression", IdentityText, "end")
        If MacroOrigin = 0 Then
            FailureText = "hardcoded-credential literal origin is unavailable": Return 0
        End If
        MacroRow = Schema27Find("MI", Schema27Value(MacroOrigin, 3))
        Dim As Integer Depth
        Do While MacroRow > 0
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > HARDCODED_CREDENTIAL_MACRO_DEPTH Then
                FailureText = "hardcoded-credential macro origin limit exceeded": Return 0
            End If
            If Schema27Number(MacroRow, 9) = 1 Then Exit Do
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
        If MacroRow = 0 Then
            FailureText = "hardcoded-credential macro invocation is unavailable": Return 0
        End If
        LocationRow = Schema27Find( _
            "LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        Finding.Generated = -1
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "hardcoded-credential physical coordinates are unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 OrElse _
       Schema27Number(SourceRow, 4) <> Schema27Rows(ExpressionRow).ModuleOrdinal Then
        FailureText = "hardcoded-credential source ownership is unavailable": Return 0
    End If
    Dim As Integer FileSlot = HardcodedCredentialVerifiedFile( _
        FileRow, VerifiedFiles(), FileCount, WorkLeft)
    If FileSlot = 0 Then
        FailureText = "hardcoded-credential source revision is unavailable": Return 0
    End If
    If Finding.Generated = 0 Then
        Dim As LongInt StartByte = Schema27Number(LocationRow, 9)
        Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
        If StartByte < 0 OrElse EndByte <= StartByte OrElse _
           EndByte > Len(SourceBytes(FileSlot)) OrElse _
           EndByte - StartByte > HARDCODED_CREDENTIAL_TOKEN_BYTE_LIMIT Then
            FailureText = "hardcoded-credential literal range is invalid": Return 0
        End If
        WorkLeft -= EndByte - StartByte
        If WorkLeft < 0 Then
            FailureText = "hardcoded-credential literal decoding budget exceeded": Return 0
        End If
        Dim As String PhysicalText = Mid(SourceBytes(FileSlot), _
            CInt(StartByte + 1), CInt(EndByte - StartByte))
        Dim As String Marker, DecodedText
        Select Case Schema27Value(FileRow, 5)
        Case "utf-16le": Marker = Chr(255, 254)
        Case "utf-16be": Marker = Chr(254, 255)
        Case "utf-32le": Marker = Chr(255, 254, 0, 0)
        Case "utf-32be": Marker = Chr(0, 0, 254, 255)
        End Select
        If Len(Marker) Then
            PhysicalText = Marker + PhysicalText
            If SourceUnicodeDecodeWide(PhysicalText, DecodedText, _
                FailureText) = 0 Then Return 0
            PhysicalText = DecodedText
        End If
        If Len(PhysicalText) = 0 Then
            FailureText = "hardcoded-credential literal has an empty physical range": Return 0
        End If
    End If
    Dim As LongInt LineNumber = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnNumber = Schema27Number(LocationRow, 6)
    If LineNumber < 1 OrElse LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnNumber < 0 OrElse ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "hardcoded-credential reporting coordinates are invalid": Return 0
    End If
    Finding.Path = Schema27Value(FileRow, 2)
    Finding.LineNumber = LineNumber: Finding.ColumnNumber = ColumnNumber + 1
    Return -1
End Function

Function HardcodedCredentialDirectLiteral(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef Finding As HardcodedCredentialFinding, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByRef Eligible As Integer) As Integer
    Eligible = 0
    ExpressionRow = HardcodedCredentialLiteralSource( _
        ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then
        If WorkLeft < 0 Then FailureText = _
            "hardcoded-credential literal provenance budget exceeded"
        Return (WorkLeft >= 0)
    End If
    If Schema27Find("EX", Schema27Value(ExpressionRow, 1)) > 0 OrElse _
       Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       Schema27Number(ExpressionRow, 13) < 1 OrElse _
       (Schema27Number(ExpressionRow, 12) And &h1e0) <> 0 OrElse _
       Schema27Number(ExpressionRow, 14) <> 0 Then Return -1
    Select Case Schema27Number(ExpressionRow, 12) And 31
    Case 4, 7, 17, 26
    Case Else: Return -1
    End Select
    Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId > UBound(ContractSymbols) Then Return -1
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "compiler" OrElse (.Attributes And &h400) = 0 Then Return -1
    End With
    Dim As LongInt ValueRow = Schema27Find( _
        "C", "expression", Schema27Value(ExpressionRow, 1))
    If ValueRow = 0 Then
        FailureText = "hardcoded-credential string literal value is unavailable": Return 0
    End If
    If Schema20Choice(Schema27Value(ValueRow, 3), _
        "|bytes|wide-units|") = 0 OrElse Len(Schema27Value(ValueRow, 4)) = 0 Then Return -1
    If HardcodedCredentialLiteralSite(ExpressionRow, Finding, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Eligible = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic collection and publication
' -------------------------------------------------------------------------

Function HardcodedCredentialStage(ByVal ExpressionRow As LongInt, _
    ByVal SymbolId As LongInt, ByRef RuleId As String, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, _
    Pending() As HardcodedCredentialFinding, ByRef PendingCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String NameText
    If HardcodedCredentialSymbolName(SymbolId, NameText) = 0 OrElse _
       HardcodedCredentialName(NameText) = 0 Then Return -1
    Dim As HardcodedCredentialFinding Finding
    Dim As Integer Eligible
    If HardcodedCredentialDirectLiteral(ExpressionRow, OriginHeads(), NextOrigins(), _
        Finding, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, _
        FailureText, Eligible) = 0 Then Return 0
    If Eligible = 0 Then Return -1
    For Slot As LongInt = 0 To PendingCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "hardcoded-credential staging budget exceeded": Return 0
        End If
        With Pending(Slot)
            If .RuleId = RuleId AndAlso .LineNumber = Finding.LineNumber AndAlso _
               .ColumnNumber = Finding.ColumnNumber AndAlso _
               ComparablePath(.Path) = ComparablePath(Finding.Path) Then Return -1
        End With
    Next Slot
    If PendingCount >= HARDCODED_CREDENTIAL_SITE_LIMIT Then
        FailureText = "hardcoded-credential site limit exceeded": Return 0
    End If
    If PendingCount > UBound(Pending) Then _
        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Finding.RuleId = RuleId: Finding.NameText = NameText
    Pending(PendingCount) = Finding
    PendingCount += 1
    Return -1
End Function

Sub RunHardcodedCredentialChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       SemanticHardcodedCredentialRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: hardcoded-credential checks require complete compiler contracts for " + RootPath
        Exit Sub
    End If
    Dim As Integer CheckAssignment = RuleIsEnabled("FBL-SEC-016", "sec")
    Dim As Integer CheckArgument = RuleIsEnabled("FBL-SEC-017", "sec")
    Dim As Integer CheckDefault = RuleIsEnabled("FBL-SEC-018", "sec")
    Dim As LongInt WorkLeft = HARDCODED_CREDENTIAL_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "hardcoded-credential capability budget exceeded": Exit Do
        End If
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If Schema27CredentialCapability(ModuleOrdinal, _
               "typed-source-expressions") = 0 OrElse _
           Schema27CredentialCapability(ModuleOrdinal, _
               "parsed-expression-origins") = 0 OrElse _
           (CheckAssignment AndAlso Schema27CredentialCapability(ModuleOrdinal, _
               "source-assignment-targets") = 0) OrElse _
           (CheckArgument AndAlso _
               (Schema27CredentialCapability(ModuleOrdinal, _
                    "selected-call-argument-inputs") = 0 OrElse _
                Schema27CredentialCapability(ModuleOrdinal, "lowered-ast") = 0)) OrElse _
           (CheckDefault AndAlso Schema27CredentialCapability(ModuleOrdinal, _
               "formal-default-inputs") = 0) Then
            FailureText = "hardcoded-credential source contexts are unavailable": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
        ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt ParameterByVariable()
    If HardcodedCredentialBuildParameters(ParameterByVariable(), WorkLeft, _
        FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), _
        NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: hardcoded-credential provenance budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As LongInt BindingHeads(0 To SCHEMA27_HASH_SIZE - 1), BindingCount
    Dim As HardcodedCredentialBinding CredentialBindings()
    If HardcodedCredentialBuildBindings(BindingHeads(), CredentialBindings(), _
        BindingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As HardcodedCredentialFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)

    If CheckAssignment Then
        Dim As UByte SeenAssignments(0 To MaxExpressionId)
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then
                FailureText = "hardcoded-credential assignment budget exceeded": Exit Do
            End If
            If Schema27Value(RowIndex, 1) = "expression" AndAlso _
               Schema27Value(RowIndex, 3) = "source-assignment-symbol" Then
                Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
                Dim As LongInt TargetId = Schema27Number(RowIndex, 4)
                If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
                   TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then
                    FailureText = "hardcoded-credential assignment identity is unavailable": Exit Do
                End If
                If SeenAssignments(ExpressionId) = 0 Then
                    SeenAssignments(ExpressionId) = 1
                    ' A parameter default is an initializer, but S107 owns
                    ' that context. Body writes use its generated variable.
                    If ContractSymbols(TargetId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                        Dim As LongInt NameId = HardcodedCredentialSourceNameSymbol( _
                            TargetId, ParameterByVariable())
                        Dim As LongInt ExpressionRow = Schema27Find( _
                            "E", LTrim(Str(ExpressionId)))
                        If NameId = 0 OrElse ExpressionRow = 0 Then
                            FailureText = "hardcoded-credential assignment target is unavailable": Exit Do
                        End If
                        If HardcodedCredentialStage(ExpressionRow, NameId, _
                            "FBL-SEC-016", OriginHeads(), NextOrigins(), Pending(), _
                            PendingCount, SourceBytes(), VerifiedFiles(), FileCount, _
                            WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        RowIndex = Schema27First("EX")
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then
                FailureText = "hardcoded-credential comparison budget exceeded": Exit Do
            End If
            If Schema27Value(RowIndex, 2) = "binary" AndAlso _
               (Schema27Value(RowIndex, 3) = "equal" OrElse _
                Schema27Value(RowIndex, 3) = "not-equal") Then
                Dim As LongInt LeftRow = Schema27Find( _
                    "E", Schema27Value(RowIndex, 4))
                Dim As LongInt RightRow = Schema27Find( _
                    "E", Schema27Value(RowIndex, 5))
                Dim As LongInt NameId = HardcodedCredentialNamedExpression( _
                    LeftRow, ParameterByVariable(), BindingHeads(), _
                    CredentialBindings(), WorkLeft)
                If NameId > 0 Then
                    If HardcodedCredentialStage(RightRow, NameId, _
                        "FBL-SEC-016", OriginHeads(), NextOrigins(), Pending(), _
                        PendingCount, SourceBytes(), VerifiedFiles(), FileCount, _
                        WorkLeft, FailureText) = 0 Then Exit Do
                End If
                NameId = HardcodedCredentialNamedExpression(RightRow, _
                    ParameterByVariable(), BindingHeads(), CredentialBindings(), WorkLeft)
                If NameId > 0 Then
                    If HardcodedCredentialStage(LeftRow, NameId, _
                        "FBL-SEC-016", OriginHeads(), NextOrigins(), Pending(), _
                        PendingCount, SourceBytes(), VerifiedFiles(), FileCount, _
                        WorkLeft, FailureText) = 0 Then Exit Do
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If

    If CheckArgument AndAlso Len(FailureText) = 0 Then
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then
                FailureText = "hardcoded-credential argument budget exceeded": Exit Do
            End If
            If Schema27Value(RowIndex, 1) = "node" AndAlso _
               Schema27Value(RowIndex, 3) = "call-argument-expression" Then
                Dim As LongInt NodeRow = Schema27Find( _
                    "N", Schema27Value(RowIndex, 2))
                Dim As LongInt ParameterId = Schema27Number(NodeRow, 9)
                Dim As LongInt ExpressionRow = Schema27Find( _
                    "E", Schema27Value(RowIndex, 4))
                If NodeRow = 0 OrElse ParameterId < 1 OrElse _
                   ParameterId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(ParameterId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
                   ExpressionRow = 0 Then
                    FailureText = "hardcoded-credential selected formal is unavailable": Exit Do
                End If
                If HardcodedCredentialStage(ExpressionRow, ParameterId, _
                    "FBL-SEC-017", OriginHeads(), NextOrigins(), Pending(), _
                    PendingCount, SourceBytes(), VerifiedFiles(), FileCount, _
                    WorkLeft, FailureText) = 0 Then Exit Do
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If

    If CheckDefault AndAlso Len(FailureText) = 0 Then
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then
                FailureText = "hardcoded-credential default budget exceeded": Exit Do
            End If
            If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
               Schema27Value(RowIndex, 3) = "formal-default-expression" Then
                Dim As LongInt ParameterId = Schema27Number(RowIndex, 2)
                Dim As LongInt ExpressionRow = Schema27Find( _
                    "E", Schema27Value(RowIndex, 4))
                If ParameterId < 1 OrElse _
                   ParameterId > UBound(ContractSymbols) OrElse ExpressionRow = 0 Then
                    FailureText = "hardcoded-credential default input is unavailable": Exit Do
                End If
                If HardcodedCredentialStage(ExpressionRow, ParameterId, _
                    "FBL-SEC-018", OriginHeads(), NextOrigins(), Pending(), _
                    PendingCount, SourceBytes(), VerifiedFiles(), FileCount, _
                    WorkLeft, FailureText) = 0 Then Exit Do
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If

    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If PendingCount > 0 AndAlso _
       PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: hardcoded-credential publication budget exceeded for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText
        Select Case Pending(Slot).RuleId
        Case "FBL-SEC-016"
            MessageText = "Non-empty string literal is assigned to or compared with credential-like name '" + _
                Pending(Slot).NameText
            ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: fixed diagnostic guidance contains no sample value
            MessageText = MessageText + "'. Avoid embedding secrets in source."
        Case "FBL-SEC-017"
            MessageText = "Non-empty string literal is passed to credential-like formal '" + _
                Pending(Slot).NameText
            ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: fixed diagnostic guidance contains no sample value
            MessageText = MessageText + "'. Avoid embedding secrets in source."
        Case "FBL-SEC-018"
            MessageText = "Credential-like formal '" + Pending(Slot).NameText + _
                "' has a non-empty string literal default. Avoid embedding secrets in source."
        End Select
        If Pending(Slot).Generated Then _
            MessageText = "Macro expansion at this invocation: " + MessageText
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, Pending(Slot).RuleId, MessageText, "sec"
    Next Slot
End Sub

#EndIf
' end of fb_linter_hardcoded_credentials.bi
