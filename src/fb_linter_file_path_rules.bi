' Project: fb-linter
' File: fb_linter_file_path_rules.bi
' Purpose: Review fixed separators contributing to selected filesystem paths.
' Responsibilities: Actual path arguments, typed concatenation and decoded values.
' This file intentionally does NOT classify paths by variable or procedure names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_PATH_RULES_BI
#Define FB_LINTER_FILE_PATH_RULES_BI

Private Function FilePathArgument(ByRef RuntimeText As String, ByVal PathIndex As Integer) As Integer
    Select Case RuntimeText
    Case "fb_FileOpen", "fb_FileOpenEncod", "fb_FileKill", "fb_Dir", "fb_Dir64", "fb_ChDir", "fb_MkDir", "fb_RmDir"
        If PathIndex = 0 Then Return 0
    Case "fb_FileOpenShort"
        If PathIndex = 0 Then Return 2
    Case "fb_FileRename"
        If PathIndex < 2 Then Return PathIndex
    End Select
    Return -1
End Function

' EX preserves the parsed concatenation before literal folding and runtime
' lowering. Only a built-in String result establishes concatenation; numeric
' pointer addition and source-defined operators do not establish path joining.
Private Function FilePathSeparator(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow < 1 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt DataTypeId = Schema27Number(ExpressionRow, 12)
    If (DataTypeId And &H1E0) <> 0 Then Return 0
    Select Case DataTypeId And &H1FF
    Case 4, 7, 17, 18, 26
    Case Else: Return 0
    End Select
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(OperandRow, 3) <> "add" Then Return 0
    For OperandField As Integer = 4 To 5
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, OperandField))
        InputRow = ExpressionParsedResult(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
        InputRow = NumericUngroup(InputRow, WorkLeft)
        Dim As String Contents
        If FileCallAscii(InputRow, Contents, WorkLeft) AndAlso (Contents = "/" OrElse Contents = Chr(92)) Then Return -1
        If FilePathSeparator(InputRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then Return -1
    Next OperandField
    Return 0
End Function

Sub RunFilePathChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-IO-012", "io") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected filesystem path inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        For PathIndex As Integer = 0 To 1
            Dim As Integer Ordinal = FilePathArgument(RuntimeText, PathIndex)
            If Ordinal < 0 Then Exit For
            If FilePathSeparator(MemorySemanticArgumentExpression(NodeId, Ordinal, WorkLeft), OriginHeads(), NextOrigins(), WorkLeft) Then Pending(NodeId) = 1
        Next PathIndex
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: filesystem path traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-IO-012", _
            "selected filesystem path concatenates a compiler-valued separator; review path joining and repeated or missing separators.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_path_rules.bi
