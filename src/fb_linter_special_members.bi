' Project: fb-linter special member policy
' File: fb_linter_special_members.bi
' Purpose: Review incomplete source-declared copy and destruction interfaces.
' Responsibilities: Canonical lifecycle roles, original declarations and sites.
' This file intentionally does NOT infer ownership or generate member bodies.
#Ifndef FB_LINTER_SPECIAL_MEMBERS_BI
#Define FB_LINTER_SPECIAL_MEMBERS_BI

Const SPECIAL_MEMBER_WORK_LIMIT As LongInt = 64000000
Const SPECIAL_MEMBER_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const SPECIAL_MEMBER_SITE_LIMIT As LongInt = 100000
' FBC distinguishes complete/deleting destructors and generated procedures.
Const SPECIAL_MEMBER_COMPLETE_DTOR As LongInt = &H8
Const SPECIAL_MEMBER_GENERATED As LongInt = &H800000
' Presence bits describe FreeBASIC's three copy/lifetime operations.
Const SPECIAL_MEMBER_DESTRUCTOR As Integer = 1
Const SPECIAL_MEMBER_CONSTRUCTOR As Integer = 2
Const SPECIAL_MEMBER_ASSIGNMENT As Integer = 4

Private Function SpecialMemberRole(ByVal ProcedureId As LongInt, ByRef IsConst As Integer, _
    ByRef FailureText As String) As Integer
    IsConst = 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OwnerId < 1 OrElse _
           ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 Then Return 0
        If .ProcedureKind = "destructor" AndAlso (.ProcedureAttributes And SPECIAL_MEMBER_COMPLETE_DTOR) Then Return SPECIAL_MEMBER_DESTRUCTOR
        If .ExplicitCount <> 1 OrElse (.ProcedureKind <> "constructor" AndAlso _
           (.ProcedureKind <> "operator" OrElse .OperatorText <> "assign")) Then Return 0
        Dim As LongInt ParameterRow = Schema27Find("G", LTrim(Str(ProcedureId)), "0")
        Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(ParameterRow, 2))
        If ParameterId < 1 Then FailureText = "special member formal identity is missing": Return 0
        If Schema27Value(ParameterRow, 4) <> "byref" Then Return 0
        Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId
        Dim As LongInt BaseType = Dtype And &H1FF
        ' A retained forward datatype must resolve through an actual canonical
        ' subtype link. Names do not substitute for the selected self type.
        If BaseType <> 20 AndAlso BaseType <> 23 Then Return 0
        If EnumCanonicalSymbolId(ContractSymbols(ParameterId).SubTypeId) <> EnumCanonicalSymbolId(.OwnerId) Then Return 0
        IsConst = (Dtype And &H200) <> 0
        If .ProcedureKind = "constructor" Then Return SPECIAL_MEMBER_CONSTRUCTOR
        Return SPECIAL_MEMBER_ASSIGNMENT
    End With
End Function

Private Function SpecialMemberSelected(ByVal TypeId As LongInt, ByVal Kind As Integer, ByVal IsConst As Integer) As LongInt
    With ContractSymbols(TypeId)
        Select Case Kind
        Case SPECIAL_MEMBER_DESTRUCTOR: Return .DestructorId
        Case SPECIAL_MEMBER_CONSTRUCTOR
            If IsConst Then Return .ConstCopyConstructorId
            Return .CopyConstructorId
        Case SPECIAL_MEMBER_ASSIGNMENT
            If IsConst Then Return .ConstCopyAssignmentId
            Return .CopyAssignmentId
        End Select
    End With
    Return 0
End Function

Private Function SpecialMemberNames(ByVal Mask As Integer) As String
    Dim As String ResultText
    If Mask And SPECIAL_MEMBER_CONSTRUCTOR Then ResultText = "a copy constructor"
    If Mask And SPECIAL_MEMBER_ASSIGNMENT Then
        If Len(ResultText) Then ResultText += ", "
        ResultText += "a copy assignment operator"
    End If
    If Mask And SPECIAL_MEMBER_DESTRUCTOR Then
        If Len(ResultText) Then ResultText += ", "
        ResultText += "a destructor"
    End If
    Return ResultText
End Function

Sub RunSpecialMembersChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-021"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: special member policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 2) = {"type-declaration-spellings", "formal-passing-modes", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: special member declarations are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = SPECIAL_MEMBER_WORK_LIMIT
    Dim As LongInt MemoryLeft = SPECIAL_MEMBER_MEMORY_LIMIT - CLngInt(Schema27RowCount) * 64 - Bound * 16
    If MemoryLeft < 0 Then RecordAnalysisFailure "fb-linter: special member scratch memory limit exceeded for " + RootPath: Exit Sub
    Dim As String FailureText
    If UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Presence()
    ReDim Presence(0 To Bound)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If ContractSymbols(ProcedureId).CanonicalId <> ProcedureId Then Continue For
        Dim As Integer IsConst, Kind = SpecialMemberRole(ProcedureId, IsConst, FailureText)
        If Len(FailureText) Then Exit For
        If Kind = 0 Then Continue For
        Dim As LongInt TypeId = EnumCanonicalSymbolId(ContractSymbols(ProcedureId).OwnerId)
        If SpecialMemberSelected(TypeId, Kind, IsConst) <> ProcedureId Then
            FailureText = "special member signature disagrees with its selected lifecycle role": Exit For
        End If
        If ContractSymbols(ProcedureId).OriginText = "source" Then
            If ContractSymbols(ProcedureId).Attributes And SPECIAL_MEMBER_GENERATED Then
                FailureText = "special member source origin contradicts generated attributes": Exit For
            End If
            Presence(TypeId) Or= Kind
        End If
    Next ProcedureId
    ' Check every selected lifecycle link as well as the independent signature
    ' inventory. Generated methods do not count as written declarations, while
    ' inherited members keep their actual owner and cannot complete a derived
    ' type's explicit rule-of-three set.
    Dim As String Roles(0 To 4) = {"destructor", "copy-constructor", "const-copy-constructor", "copy-assignment", "const-copy-assignment"}
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "symbol" Then
            For RoleSlot As Integer = 0 To UBound(Roles)
                If Schema27Value(RowIndex, 5) <> Roles(RoleSlot) Then Continue For
                Dim As LongInt TypeId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
                Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 4))
                If TypeId < 1 OrElse ProcedureId < 1 Then FailureText = "special member lifecycle endpoint is missing": Exit For
                Dim As Integer IsConst, Kind = SpecialMemberRole(ProcedureId, IsConst, FailureText)
                Dim As Integer ExpectedKind = IIf(RoleSlot = 0, SPECIAL_MEMBER_DESTRUCTOR, _
                    IIf(RoleSlot < 3, SPECIAL_MEMBER_CONSTRUCTOR, SPECIAL_MEMBER_ASSIGNMENT))
                If Kind <> ExpectedKind OrElse (RoleSlot > 0 AndAlso IsConst <> (RoleSlot = 2 OrElse RoleSlot = 4)) OrElse _
                   SpecialMemberSelected(TypeId, Kind, IsConst) <> ProcedureId Then
                    FailureText = "special member selected lifecycle link is inconsistent": Exit For
                End If
            Next RoleSlot
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As TypeDeclarationSpelling Inputs()
    Dim As LongInt InputCount
    If Len(FailureText) = 0 AndAlso IndexTypeDeclarationSpellings(Inputs(), InputCount) = 0 Then FailureText = "special member type spelling coverage is incomplete"
    Dim As Long BlockIds()
    ReDim BlockIds(0 To Schema27RowCount)
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema20Choice(Schema27Value(RowIndex, 5), "|type|union|") Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow = 0 OrElse BlockIds(HeaderRow) > 0 Then FailureText = "special member aggregate block is inconsistent": Exit Do
            BlockIds(HeaderRow) = CLng(Schema27Number(RowIndex, 1))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "special member identity budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Schema20Choice(Inputs(Slot).KindText, "|type|union|") = 0 Then Continue For
        Dim As LongInt TypeId = EnumCanonicalSymbolId(Schema27Number(Inputs(Slot).SymbolRow, 1))
        If TypeId < 1 OrElse ContractSymbols(TypeId).OriginText <> "source" Then Continue For
        Dim As Integer Mask = Presence(TypeId)
        If Mask = 0 OrElse Mask = 7 Then Continue For
        Dim As LongInt BlockId = BlockIds(Inputs(Slot).StatementRow)
        If BlockId = 0 OrElse Schema27Find("BEND", LTrim(Str(BlockId))) = 0 OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "layout-finalized"), 4) <> "1" Then
            FailureText = "special member aggregate definition is incomplete": Exit For
        End If
        ' Match the upstream whole-record macro exemption. Expanding only a
        ' type name does not mean both aggregate endpoints came from a macro.
        If Options.SpecialMembersIgnoreMacros AndAlso _
           Schema27Find("MR", "construct", LTrim(Str(BlockId)), "start") > 0 AndAlso _
           Schema27Find("MR", "construct", LTrim(Str(BlockId)), "end") > 0 Then Continue For
        If Count >= SPECIAL_MEMBER_SITE_LIMIT Then FailureText = "special member finding limit exceeded": Exit For
        If Count > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Inputs(Slot).LocationRow
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
        If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt PublicationBytes = Len(Inputs(Slot).WrittenName) + Len(Pending(Count).Path) + 768 + _
            2 * (SizeOf(FormalSpanFinding) + SizeOf(String))
        If PublicationBytes > MemoryLeft Then FailureText = "special member publication memory limit exceeded": Exit For
        MemoryLeft -= PublicationBytes: WorkLeft -= PublicationBytes
        Messages(Count) = "Type " + Inputs(Slot).WrittenName + " declares " + SpecialMemberNames(Mask) + _
            " but does not declare " + SpecialMemberNames(7 Xor Mask) + _
            ". Review copy ownership and cleanup together; generated copies remain legal. No automatic member or ABI rewrite."
        Count += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "special member publication budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: special member publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "design"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_special_members.bi
