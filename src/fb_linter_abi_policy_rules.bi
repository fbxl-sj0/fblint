' Project: fb-linter ABI checks
' File: fb_linter_abi_policy_rules.bi
' Purpose: Review parser-owned external declaration boundary choices.
' Responsibilities: Library prototypes, typed ABI boundaries and selected C names.
' This file intentionally does NOT search declaration text or infer contracts from parameter names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ABI_POLICY_RULES_BI
#Define FB_LINTER_ABI_POLICY_RULES_BI
#Include Once "fb_linter_semantic_source_policy.bi"

Type AbiPolicyFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

Private Function AbiPolicyNativeType(ByVal DataTypeId As LongInt) As Integer
    ' symb.bi assigns INTEGER/UINTEGER base codes 8/9. LONG/ULONG are
    ' fixed 32-bit types, while INTEGER and opaque ANY pointers depend on
    ' the target ABI. CONST bits do not change that storage choice.
    Dim As LongInt BaseType = DataTypeId And 31
    Return BaseType = 8 OrElse BaseType = 9 OrElse _
        (BaseType = 0 AndAlso (DataTypeId And 480) <> 0)
End Function

Private Function AbiPolicyNativeBoundary(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If AbiPolicyNativeType(ContractSymbols(ProcedureId).DataTypeId) Then Return -1
    Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter, Visits
    Do While ParameterSlot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then WorkLeft = -1: Return 0
        Dim As LongInt ParameterId = ContractParameters(ParameterSlot - 1).SymbolId
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
        If AbiPolicyNativeType(ContractSymbols(ParameterId).DataTypeId) Then Return -1
        ParameterSlot = ContractParameters(ParameterSlot - 1).NextParameter
    Loop
    Return 0
End Function

Private Function AbiPolicyCName(ByVal ProcedureId As LongInt) As String
    With ContractSymbols(ProcedureId)
        If .ProcedureKind <> "function" OrElse .CallingConvention <> "cdecl" OrElse Len(.BodySourcePath) Then Return ""
        Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ProcedureId)), "procedure-linkage"), 4)
        If Linkage <> "basic" AndAlso Linkage <> "c" Then Return ""
        ' T.alias is the compiler-selected external name and retains case.
        ' A BASIC name resembling memcpy, or a C++ mangled name, is not the
        ' reserved C identifier. This also covers EXTERN "C" declarations.
        Select Case .AliasText
        Case "memcpy", "memmove", "memset", "memcmp", "strlen": Return .AliasText
        End Select
    End With
    Return ""
End Function

Private Function AbiPolicyMissingConst(ByVal ProcedureId As LongInt, ByRef CName As String, ByRef WorkLeft As LongInt) As Integer
    ' These pointee contracts match crt/mem.bi and crt/string.bi. memcpy
    ' and memmove modify only their first argument; memset modifies its
    ' destination. Names such as SRC in an arbitrary API imply no contract.
    Dim As LongInt ExpectedCount = 3
    If CName = "strlen" Then ExpectedCount = 1
    If ContractSymbols(ProcedureId).ExplicitCount <> ExpectedCount OrElse CName = "memset" Then Return 0
    Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter, Visits
    Dim As Integer MissingConst
    Do While ParameterSlot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then WorkLeft = -1: Return 0
        With ContractParameters(ParameterSlot - 1)
            Dim As Integer ReadOnlyArgument = (CName = "strlen" AndAlso .Ordinal = 0) OrElse _
                (CName = "memcmp" AndAlso (.Ordinal = 0 OrElse .Ordinal = 1)) OrElse _
                ((CName = "memcpy" OrElse CName = "memmove") AndAlso .Ordinal = 1)
            If ReadOnlyArgument Then
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
                Dim As LongInt DataTypeId = ContractSymbols(.SymbolId).DataTypeId
                ' Pointee CONST occupies bit 10 for a single pointer. Bit 9
                ' instead qualifies the pointer itself and is insufficient.
                If .ModeText = "byval" AndAlso (DataTypeId And 480) = 32 AndAlso (DataTypeId And 1024) = 0 Then MissingConst = -1
            End If
            ParameterSlot = .NextParameter
        End With
    Loop
    Return MissingConst
End Function

Sub RunSemanticAbiPolicyChecks(ByRef RootPath As String)
    Dim As Integer CheckStrings = RuleIsEnabled("FBL-ABI-002", "abi")
    Dim As Integer CheckConvention = RuleIsEnabled("FBL-ABI-004", "abi")
    Dim As Integer CheckNative = RuleIsEnabled("FBL320", "bindings")
    Dim As Integer CheckAlias = PortableRulesEnabled() AndAlso RuleIsEnabled("FBL931", "bindings")
    Dim As Integer CheckTarget = TargetInList("js,android,wii,xbox,dos,nuttx,embedded") AndAlso RuleIsEnabled("FBL932", "bindings")
    Dim As Integer CheckBuiltin = RuleIsEnabled("FBL970", "generated-c")
    Dim As Integer CheckConst = RuleIsEnabled("FBL971", "generated-c")
    If Options.SemanticAnalysis = 0 OrElse (CheckStrings = 0 AndAlso CheckConvention = 0 AndAlso CheckNative = 0 AndAlso _
        CheckAlias = 0 AndAlso CheckTarget = 0 AndAlso CheckBuiltin = 0 AndAlso CheckConst = 0) Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "ABI policy checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-abi-policy-inputs"), 3) <> "available" Then
                FailureText = "original ABI header policy observations are unavailable": Exit For
            End If
            If (CheckAlias OrElse CheckBuiltin OrElse CheckConst) AndAlso ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 Then
                FailureText = "compiler-selected procedure linkage is unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount, WorkLeft = FormalSpanWorkBudget()
    If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
        RecordAnalysisFailure "fb-linter: ABI policy header coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As AbiPolicyFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To PolicyCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Policies(Slot)
            Dim As LongInt ProcedureId = Schema27Number(.Header.SymbolRow, 1)
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then FailureText = "ABI policy procedure is unavailable": Exit For
            Dim As Integer LibraryPrototype = .Header.RoleText = "prototype" AndAlso .Header.HasLibrary
            Dim As String RuleIds(0 To 6), Messages(0 To 6)
            If LibraryPrototype AndAlso CheckStrings AndAlso .HasDynamicString Then
                RuleIds(0) = "FBL-ABI-002"
                Messages(0) = "LIBRARY prototype uses a compiler-recorded dynamic String; review the imported ABI. C APIs commonly use ZString Ptr."
            End If
            If LibraryPrototype AndAlso CheckConvention AndAlso .HasWrittenConvention = 0 Then
                RuleIds(1) = "FBL-ABI-004"
                Messages(1) = "LIBRARY prototype omits an explicit calling-convention clause; verify the imported API ABI and declare the matching convention."
            End If
            If LibraryPrototype AndAlso CheckNative AndAlso AbiPolicyNativeBoundary(ProcedureId, WorkLeft) Then
                RuleIds(2) = "FBL320"
                Messages(2) = "Compiler-resolved external ABI uses target-sized Integer or opaque pointer storage; document the native ABI requirement."
            End If
            Dim As String Convention = ContractSymbols(ProcedureId).CallingConvention
            Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ProcedureId)), "procedure-linkage"), 4)
            If CheckAlias AndAlso .Header.RoleText = "prototype" AndAlso .Header.HasAlias = 0 AndAlso _
                (.Header.HasLibrary OrElse .HasWrittenConvention OrElse Linkage = "c" OrElse Linkage = "c++") Then
                RuleIds(3) = "FBL931"
                Messages(3) = "Compiler-resolved external declaration relies on its default exported name; review the target's symbol naming contract."
            End If
            If CheckTarget AndAlso .HasWrittenConvention AndAlso (Convention = "cdecl" OrElse Convention = "stdcall") Then
                RuleIds(4) = "FBL932"
                Messages(4) = "Explicit compiler-resolved calling convention requires support on the selected target."
            End If
            If .Header.RoleText = "prototype" AndAlso (CheckBuiltin OrElse CheckConst) Then
                Dim As String CName = AbiPolicyCName(ProcedureId)
                If Len(CName) Then
                    If CheckBuiltin AndAlso CName <> "memmove" Then
                        RuleIds(5) = "FBL970"
                        Messages(5) = "Selected C declaration redeclares reserved runtime builtin `" + CName + "`; use the compiler's CRT binding."
                    End If
                    If CheckConst AndAlso AbiPolicyMissingConst(ProcedureId, CName, WorkLeft) Then
                        RuleIds(6) = "FBL971"
                        Messages(6) = "Selected C prototype for `" + CName + "` omits pointee Const required by its read-only argument contract."
                    End If
                End If
            End If
            Dim As Integer HasFinding
            For Kind As Integer = 0 To 6
                HasFinding Or= Len(RuleIds(Kind)) <> 0
            Next Kind
            If HasFinding = 0 Then Continue For
            Dim As String StatementId = Schema27Value(.Header.StatementRow, 1)
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementId, "start")
            Dim As FormalSpanFinding Site
            If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then
                FailureText = "external declaration has no physical reporting origin": Exit For
            End If
            For Kind As Integer = 0 To 6
                If Len(RuleIds(Kind)) = 0 Then Continue For
                If Kind >= 2 AndAlso CompilerPolicySdkSource(Site.Path) Then Continue For
                WorkLeft -= Len(Site.Path) + Len(Messages(Kind)) + SizeOf(AbiPolicyFinding): If WorkLeft < 0 Then Exit For
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount).Site = Site
                Pending(PendingCount).RuleId = RuleIds(Kind)
                Pending(PendingCount).MessageText = Messages(Kind)
                PendingCount += 1
            Next Kind
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "ABI policy traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: ABI policy publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = "abi"
            Select Case .RuleId
            Case "FBL320", "FBL931", "FBL932": CategoryText = "bindings"
            Case "FBL970", "FBL971": CategoryText = "generated-c"
            End Select
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_abi_policy_rules.bi
