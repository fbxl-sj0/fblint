' Project: fb-linter semantic model reader
' File: fb_linter_semantic_c_formats.bi
' Purpose: Retain compiler-selected target widths for C format policies.
' Responsibilities: One-root target metadata and exact scalar ABI widths.
' This file intentionally does NOT parse calls, decode literals or fold values.
'
' The validated model owns calls and original expression values. These small
' tables retain only the target layout needed by the C conversion grammar.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_C_FORMATS_BI
#Define FB_LINTER_SEMANTIC_C_FORMATS_BI

#Include Once "fb_linter_semantic_producer.bi"

' Bound the format grammar and decoded constant storage independently of source.
Const CFMT_MAX_CONSTANT_BYTES As LongInt = 8388608

' One synchronous root owns these tables. Reset before changing model epochs.
Dim Shared CFormatTypeBytes(0 To 26) As LongInt
Dim Shared CFormatTypeClasses(0 To 26) As String
Dim Shared As Integer CFormatFactsComplete
Dim Shared As String CFormatTarget
Dim Shared As String CFormatArchitecture
Dim Shared As LongInt CFormatPointerBytes

Function SemanticCFormatRulesEnabled() As Integer
    Return ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-FMT-004", "format") OrElse _
         RuleIsEnabled("FBL-FMT-005", "format") OrElse _
         RuleIsEnabled("FBL-FMT-006", "format") OrElse _
         RuleIsEnabled("FBL-FMT-007", "format")))
End Function

Sub ResetSemanticCFormats()
    CFormatFactsComplete = 0
    CFormatTarget = ""
    CFormatArchitecture = ""
    CFormatPointerBytes = 0
    For TypeIndex As Integer = 0 To 26
        CFormatTypeBytes(TypeIndex) = 0
        CFormatTypeClasses(TypeIndex) = ""
    Next TypeIndex
End Sub

Function CaptureSemanticCFormats(ByRef ModelPath As String) As Integer
    ResetSemanticCFormats
    If Schema27FactsComplete = 0 OrElse Schema27Count("M") <> 1 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then Return 0
    Dim As LongInt TargetRow = Schema27First("Q")
    CFormatTarget = Schema27Value(TargetRow, 2)
    ' Q already records architecture separately. Some target names append it,
    ' while conversion extensions are selected by the platform's CRT family.
    If InStr(CFormatTarget, "-") > 0 Then _
        CFormatTarget = Left(CFormatTarget, InStr(CFormatTarget, "-") - 1)
    CFormatArchitecture = Schema27Value(TargetRow, 3)
    CFormatPointerBytes = Schema27Number(TargetRow, 6)
    If CFormatPointerBytes <= 0 Then Return 0
    For TypeIndex As Integer = 0 To 26
        Dim As LongInt TypeRow = Schema27Find("Y", "1", LTrim(Str(TypeIndex)))
        If TypeRow = 0 Then Return 0
        CFormatTypeClasses(TypeIndex) = Schema27Value(TypeRow, 3)
        If Len(Schema27Value(TypeRow, 4)) Then CFormatTypeBytes(TypeIndex) = Schema27Number(TypeRow, 4)
    Next TypeIndex
    CFormatFactsComplete = -1
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_c_formats.bi
