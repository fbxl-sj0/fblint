' Project: fb-linter
' File: fb_linter_binary_documentation_rules.bi
' Purpose: Associate binary documentation with actual records and raw transfers.
' Responsibilities: Selected types, target sizes and typed disk OPEN requests.
' This file intentionally does NOT infer record use from names or comment markers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINARY_DOCUMENTATION_RULES_BI
#Define FB_LINTER_BINARY_DOCUMENTATION_RULES_BI

' Documentation is a source policy. Compiler identities choose its subjects;
' decoded comments describe them. Thirty-two lines bound a nearby declaration
' comment block; a code line ends the block. This is not a size/value parser.
Const BINARY_DOCUMENTATION_COMMENT_LIMIT As Integer = 32

Private Function BinaryDocumentationLine(ByRef SourcePath As String, ByVal LineNumber As LongInt) As String
    Dim As Integer CacheIndex = SourceCacheLoad(SourcePath) - 1
    If CacheIndex < 0 Then Return ""
    Dim As LongInt LineCount = SourceCacheFiles(CacheIndex).LineCount
    If SourceCacheFiles(CacheIndex).HasWideEncoding Then LineCount = SourceCacheFiles(CacheIndex).UnicodeLineCount
    If LineNumber < 1 OrElse LineNumber > LineCount Then Return ""
    With SourceCacheFiles(CacheIndex)
        If .HasWideEncoding Then Return SourceCacheUnicodeLines(.FirstUnicodeLineIndex + LineNumber - 1)
        Return SourceCacheLines(.FirstLineIndex + LineNumber - 1)
    End With
End Function

Private Function BinaryDocumentationComments(ByRef SourcePath As String, ByVal LineNumber As LongInt, _
    ByVal Nearby As Integer, ByRef WorkLeft As LongInt) As String
    Dim As String SourceLine = BinaryDocumentationLine(SourcePath, LineNumber)
    Dim As String CommentsText = UCase(MaintenanceCommentText(SourceLine))
    WorkLeft -= Len(SourceLine)
    If Nearby = 0 Then Return CommentsText
    Dim As Integer InBlock
    For Offset As Integer = 1 To BINARY_DOCUMENTATION_COMMENT_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse LineNumber <= Offset Then Exit For
        SourceLine = Trim(BinaryDocumentationLine(SourcePath, LineNumber - Offset))
        WorkLeft -= Len(SourceLine)
        If SourceLine = "'/" Then InBlock = -1: Continue For
        If Left(SourceLine, 2) = "/'" Then
            CommentsText += Chr(10) + UCase(Mid(SourceLine, 3))
            Exit For
        End If
        If InBlock Then
            CommentsText += Chr(10) + UCase(SourceLine)
        ElseIf Len(SourceLine) = 0 Then
            Continue For
        ElseIf Left(SourceLine, 1) = "'" OrElse UCase(Left(SourceLine, 4)) = "REM " Then
            CommentsText += Chr(10) + UCase(MaintenanceCommentText(SourceLine))
        Else
            Exit For
        End If
    Next Offset
    Return CommentsText
End Function

Private Function BinaryDocumentationLayout(ByRef CommentsText As String) As Integer
    Return (InStr(CommentsText, "LAYOUT:") > 0 OrElse InStr(CommentsText, "BINARY LAYOUT:") > 0 OrElse _
        InStr(CommentsText, "LAYOUT DOCUMENTED") > 0 OrElse InStr(CommentsText, "RECORD SIZE:") > 0)
End Function

' Record-size comments accept one unsigned decimal byte count. Reject an
' incomplete, ambiguous or overflowing number instead of converting it with
' VAL. No claim about an undocumented external wire size follows from LEN.
Private Function BinaryDocumentationSize(ByRef CommentsText As String, ByRef ByteCount As ULongInt) As Integer
    Dim As Integer Marker = InStr(CommentsText, "RECORD SIZE:")
    If Marker = 0 OrElse InStr(Marker + 12, CommentsText, "RECORD SIZE:") > 0 Then Return 0
    Dim As Integer Position = Marker + Len("RECORD SIZE:")
    Do While Position <= Len(CommentsText) AndAlso (Mid(CommentsText, Position, 1) = " " OrElse Mid(CommentsText, Position, 1) = Chr(9))
        Position += 1
    Loop
    Dim As Integer StartPosition = Position
    ByteCount = 0
    Do While Position <= Len(CommentsText)
        Dim As Integer DigitValue = Asc(Mid(CommentsText, Position, 1)) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Exit Do
        If ByteCount > (&HFFFFFFFFFFFFFFFFULL - CULngInt(DigitValue)) \ 10 Then Return 0
        ByteCount = ByteCount * 10 + CULngInt(DigitValue)
        Position += 1
    Loop
    If Position = StartPosition Then Return 0
    If Position <= Len(CommentsText) Then
        Dim As String FollowingChar = Mid(CommentsText, Position, 1)
        If FollowingChar = "." AndAlso Position < Len(CommentsText) Then
            Dim As String AfterPoint = Mid(CommentsText, Position + 1, 1)
            If AfterPoint >= "0" AndAlso AfterPoint <= "9" Then Return 0
        End If
        If FollowingChar <> " " AndAlso FollowingChar <> Chr(9) AndAlso FollowingChar <> Chr(10) AndAlso FollowingChar <> "," AndAlso FollowingChar <> "." Then Return 0
    End If
    Return -1
End Function

Private Function BinaryDocumentationTypeComments(ByVal TypeId As LongInt, ByRef WorkLeft As LongInt) As String
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return ""
    Dim As LongInt DeclarationIndex = ContractSymbols(TypeId).FirstDeclaration - 1
    If DeclarationIndex < 0 Then Return ""
    With ContractDeclarations(DeclarationIndex)
        Return BinaryDocumentationComments(.SourcePath, .LineNumber, -1, WorkLeft)
    End With
End Function

#Include Once "fb_linter_binary_documentation_transfers.bi"

Sub RunBinaryDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL-DOC-BIN-001", "doc-bin") = 0 AndAlso RuleIsEnabled("FBL-DOC-BIN-002", "doc-bin") = 0 AndAlso _
       RuleIsEnabled("FBL-DOC-BIN-003", "doc-bin") = 0 AndAlso RuleIsEnabled("FBL014", "documentation") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "file-transfer-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: binary documentation inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileModeContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: binary documentation " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Flow.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: binary documentation reachability is incomplete for " + RootPath: Exit Sub
    FileBufferIndex Context.Flow, WorkLeft
    FileModeEscapes Context, WorkLeft
    FileModeTemporaries Context, WorkLeft
    Dim As LongInt Aliases(), MaxExpressionId
    Dim As UByte LiveCalls(), RawTypes(), PendingExpressions(), PendingTypes()
    BinaryIoTransferIndex Aliases(), LiveCalls(), MaxExpressionId, WorkLeft
    ReDim RawTypes(0 To UBound(ContractSymbols)): ReDim PendingTypes(0 To UBound(ContractSymbols))
    ReDim PendingExpressions(0 To MaxExpressionId)
    BinaryDocumentationTransfers RootPath, Context, Aliases(), LiveCalls(), RawTypes(), PendingExpressions(), Reachable(), UnknownPhases(), WorkLeft
    For TypeId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(TypeId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .OriginText <> "source" Then Continue For
            Dim As String CommentsText = BinaryDocumentationTypeComments(TypeId, WorkLeft)
            If RawTypes(TypeId) AndAlso BinaryDocumentationLayout(CommentsText) = 0 Then PendingTypes(TypeId) Or= 1
            Dim As ULongInt DocumentedBytes
            If .ElementBytes > 0 AndAlso BinaryDocumentationSize(CommentsText, DocumentedBytes) Then
                If DocumentedBytes <> CULngInt(.ElementBytes) Then PendingTypes(TypeId) Or= 2
            End If
        End With
    Next TypeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: binary documentation work budget exhausted for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(PendingExpressions)
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If PendingExpressions(ExpressionId) And 1 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-DOC-BIN-001", "record transferred raw has no associated layout comment at its declaration or transfer site.", "doc-bin"
        If PendingExpressions(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-DOC-BIN-002", "documented record byte count differs from the compiler's selected target storage size.", "doc-bin"
        If PendingExpressions(ExpressionId) And 4 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-DOC-BIN-003", "raw transfer through a preceding binary disk OPEN has no file-format comment at the OPEN or transfer site.", "doc-bin"
    Next ExpressionId
    For TypeId As LongInt = 1 To UBound(PendingTypes)
        Dim As LongInt DeclarationIndex = ContractSymbols(TypeId).FirstDeclaration - 1
        If DeclarationIndex < 0 OrElse PendingTypes(TypeId) = 0 Then Continue For
        With ContractDeclarations(DeclarationIndex)
            If PendingTypes(TypeId) And 1 Then ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, "FBL014", "documentation", "record used by an actual raw transfer should document its layout."
            If PendingTypes(TypeId) And 2 Then ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, "FBL-DOC-BIN-002", "doc-bin", "documented record byte count differs from the compiler's selected target storage size."
        End With
    Next TypeId
End Sub

#EndIf
' end of fb_linter_binary_documentation_rules.bi
