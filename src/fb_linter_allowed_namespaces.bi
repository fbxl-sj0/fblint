' Project: fb-linter namespace import policy
' File: fb_linter_allowed_namespaces.bi
' Purpose: Apply explicit exceptions to resolved broad USING operands.
' Responsibilities: Bounded project names, complete native proof and mixed imports.
' This file intentionally does NOT infer namespaces from source text or rename uses.
#Ifndef FB_LINTER_ALLOWED_NAMESPACES_BI
#Define FB_LINTER_ALLOWED_NAMESPACES_BI

Const ALLOWED_NAMESPACE_LIMIT As Integer = 128
Const ALLOWED_NAMESPACE_PATH_LIMIT As Integer = 4096

' -------------------------------------------------------------------------
' Explicit canonical namespace names, independent of caller lookup scope
' -------------------------------------------------------------------------

Private Function AllowedNamespaceParse(ByRef ValueText As String, Names() As String, _
    ByRef NameCount As Integer, ByRef FailureText As String) As Integer
    ReDim Names(0 To ALLOWED_NAMESPACE_LIMIT - 1): NameCount = 0
    If Len(ValueText) > 32768 Then FailureText = "allowed namespace list exceeds its input limit": Return 0
    Dim As Integer First = 1
    Do While First <= Len(ValueText)
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String NameText = UCase(Trim(Mid(ValueText, First, Last - First)))
        First = Last + 1
        If Len(NameText) = 0 Then Continue Do
        ' A leading root qualifier is optional in configuration, but names
        ' are matched against their complete native ancestry, never a suffix.
        If Left(NameText, 1) = "." Then NameText = Mid(NameText, 2)
        If Len(NameText) = 0 OrElse Len(NameText) > ALLOWED_NAMESPACE_PATH_LIMIT OrElse NameCount >= ALLOWED_NAMESPACE_LIMIT Then
            FailureText = "allowed namespace count or path length is invalid": Return 0
        End If
        Dim As Integer PartLength
        For Position As Integer = 1 To Len(NameText)
            Dim As Integer Code = Asc(NameText, Position)
            If Code = 46 Then
                If PartLength = 0 Then FailureText = "allowed namespace has an empty component": Return 0
                PartLength = 0: Continue For
            End If
            If ((Code < 65 OrElse Code > 90) AndAlso Code <> 95 AndAlso Code < 128) Then
                If Code < 48 OrElse Code > 57 OrElse PartLength = 0 Then
                    FailureText = "allowed namespace contains an invalid identifier component": Return 0
                End If
            End If
            PartLength += 1
            ' FBC accepts at most 128 identifier bytes in each name component.
            If PartLength > 128 Then FailureText = "allowed namespace component exceeds the compiler name limit": Return 0
        Next Position
        If PartLength = 0 Then FailureText = "allowed namespace has an empty component": Return 0
        For Slot As Integer = 0 To NameCount - 1
            If Names(Slot) = NameText Then FailureText = "duplicate allowed namespace": Return 0
        Next Slot
        Names(NameCount) = NameText: NameCount += 1
    Loop
    Return -1
End Function

Function ParseAllowedUsingNamespaces(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Names(), FailureText, Normalized
    Dim As Integer NameCount
    If AllowedNamespaceParse(ValueText, Names(), NameCount, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    For Slot As Integer = 0 To NameCount - 1
        If Slot Then Normalized += ";"
        Normalized += Names(Slot)
    Next Slot
    Return Normalized
End Function

' -------------------------------------------------------------------------
' Reuse the complete import/lookup proof before trusting an exemption
' -------------------------------------------------------------------------

Function NamespaceImportApplyAllowances(Pending() As NamespaceImportFinding, ByVal PendingCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByVal ByteCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If PendingCount = 0 Then Return -1
    Dim As String Names()
    Dim As Integer NameCount
    If AllowedNamespaceParse(Options.AllowedUsingNamespaces, Names(), NameCount, FailureText) = 0 Then Return 0
    Dim As LongInt ModuleCount = Schema27Count("M")
    If ModuleCount < 1 OrElse ModuleCount > 4096 Then FailureText = "allowed USING module count exceeds its limit": Return 0
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String Features(0 To 5) = {"applied-namespace-lookup-inputs", "native-name-lookups", _
            "namespace-import-observations", "source-header-policy-inputs", "macro-reference-origins", "namespace-import-recipient-inputs"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                FailureText = "allowed USING requires " + Features(Slot): Return 0
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt SourceSlotsBytes = (CLngInt(FORMAL_SPAN_FILE_LIMIT) + 1) * (SizeOf(String) + SizeOf(LongInt))
    Dim As LongInt BaseBytes = SourceSlotsBytes + ByteCount + 1024 * SizeOf(Long) + _
        CLngInt(Schema27RowCount + 1) * (SizeOf(UByte) + SizeOf(Long)) + _
        (CLngInt(UBound(ContractSymbols)) + 1) * 7 * SizeOf(Long) + _
        (ModuleCount + 1) * (UNUSED_NAMESPACE_FAMILY_STRIDE + 2) * SizeOf(Long) + _
        (PendingCount + 1) * SizeOf(NamespaceImportFinding)
    If BaseBytes > UNUSED_NAMESPACE_SCRATCH_LIMIT Then FailureText = "allowed USING indexes exceed their scratch limit": Return 0
    Dim As UByte Marks()
    Dim As Long Owners(), Families(), Targets(), Heads(), ReceiverHeads(), Cache(), BindingCounts(), ReverseMarks(), ForwardMarks(), Queue(), PendingSlots()
    ReDim Marks(0 To Schema27RowCount), PendingSlots(0 To Schema27RowCount)
    ReDim Owners(0 To ModuleCount), BindingCounts(0 To ModuleCount)
    ReDim Families(0 To (ModuleCount + 1) * UNUSED_NAMESPACE_FAMILY_STRIDE - 1)
    ReDim Targets(0 To UBound(ContractSymbols)), Heads(0 To UBound(ContractSymbols)), Cache(0 To UBound(ContractSymbols))
    ReDim ReceiverHeads(0 To UBound(ContractSymbols)), ReverseMarks(0 To UBound(ContractSymbols)), _
        ForwardMarks(0 To UBound(ContractSymbols)), Queue(0 To UBound(ContractSymbols))
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As LongInt StatementRow = Pending(Slot).StatementRow
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount OrElse PendingSlots(StatementRow) Then
            FailureText = "allowed USING statement ownership is not unique": Return 0
        End If
        PendingSlots(StatementRow) = CLng(Slot + 1)
        Pending(Slot).NamespaceExempt = -1
    Next Slot
    If UnusedNamespaceIndex(Owners(), Families(), Marks(), Targets(), WorkLeft) = 0 OrElse _
       UnusedNamespaceOperations(Marks(), Owners(), WorkLeft) = 0 Then
        FailureText = "allowed USING observation indexes are incomplete": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "allowed USING binding budget exceeded": Return 0
        BindingCounts(Schema27Rows(RowIndex).ModuleOrdinal) += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long Observed()
    ReDim Observed(0 To PendingCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As UnusedNamespaceUsing Inputs()
        If BindingCounts(ModuleOrdinal) <> Families(ModuleOrdinal * UNUSED_NAMESPACE_FAMILY_STRIDE + 8) Then
            FailureText = "allowed USING binding-scope observations are incomplete": Return 0
        End If
        Dim As LongInt ProofBytes = BaseBytes + (PendingCount + 1) * SizeOf(Long)
        If UnusedNamespaceModule(ModuleOrdinal, Owners(ModuleOrdinal), Families(), Marks(), Targets(), Heads(), ReceiverHeads(), Cache(), _
            ReverseMarks(), ForwardMarks(), Queue(), Inputs(), ProofBytes, WorkLeft, FailureText) = 0 Then Return 0
        FailureText = ""
        For UsingId As LongInt = 1 To UBound(Inputs)
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "allowed USING operand budget exceeded": Return 0
            Dim As LongInt Slot = PendingSlots(Inputs(UsingId).StatementRow)
            If Slot = 0 Then FailureText = "allowed USING operand has no accepted import statement": Return 0
            Observed(Slot) += 1
            ' Exempt operands must be fresh too. Use the validated native
            ' binding/outer invocation site, not a text match of USING names.
            Dim As UnusedNamespaceFinding Staged
            If UnusedNamespaceStage(Inputs(UsingId), Staged, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) = 0 Then FailureText = "allowed USING operand has no physical source proof"
                Return 0
            End If
            Dim As String QualifiedName
            If UnusedNamespaceQualifiedName(Inputs(UsingId).NamespaceId, QualifiedName, WorkLeft) = 0 Then
                FailureText = "allowed USING namespace ancestry unavailable": Return 0
            End If
            QualifiedName = UCase(QualifiedName)
            Dim As Integer IsAllowed
            For NameSlot As Integer = 0 To NameCount - 1
                WorkLeft -= Len(QualifiedName) + Len(Names(NameSlot)) + 1
                If WorkLeft < 0 Then FailureText = "allowed USING name budget exceeded": Return 0
                If QualifiedName = Names(NameSlot) Then IsAllowed = -1: Exit For
            Next NameSlot
            ' A comma statement is exempt only when every actual operand is
            ' allowed. Repeated and transitively supplied imports still count.
            If IsAllowed = 0 Then Pending(Slot - 1).NamespaceExempt = 0
        Next UsingId
    Next ModuleOrdinal
    For Slot As LongInt = 1 To PendingCount
        If Observed(Slot) = 0 Then FailureText = "allowed USING statement has no native operands": Return 0
    Next Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "allowed USING journal budget exceeded": Return 0
        If Marks(RowIndex) = 1 OrElse ((Marks(RowIndex) And 32) AndAlso (Marks(RowIndex) And 64) = 0) Then
            FailureText = "allowed USING journal or lookup lifetime closure incomplete": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "allowed USING statement budget exceeded": Return 0
        If (Marks(RowIndex) And 8) AndAlso (Marks(RowIndex) And 16) = 0 Then
            FailureText = "allowed USING statement lacks accepted operands": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_allowed_namespaces.bi
