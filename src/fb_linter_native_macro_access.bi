' Project: fb-linter native macro access inputs
' File: fb_linter_native_macro_access.bi
' Purpose: Validate compiler-selected variable access roles in macro expansions.
' Responsibilities: Exact MR membership, role masks and per-module counted closure.
' This file intentionally does NOT infer node associations, alias effects or policy findings.

#Ifndef FB_LINTER_NATIVE_MACRO_ACCESS_BI
#Define FB_LINTER_NATIVE_MACRO_ACCESS_BI

' The producer publishes one role for each selected generated occurrence.
' Aggregate masks belong to one accepted model and preserve uncertainty: a read
' does not cancel a write or an address/reference escape elsewhere in a macro.
' BYREF is accepted only after an exact node association reaches a selected formal.
Const NATIVE_MACRO_ACCESS_READ As UByte = 1
Const NATIVE_MACRO_ACCESS_WRITE As UByte = 2
Const NATIVE_MACRO_ACCESS_READ_WRITE As UByte = 4
Const NATIVE_MACRO_ACCESS_ADDRESS As UByte = 8
Const NATIVE_MACRO_ACCESS_BYREF As UByte = 16
Const NATIVE_MACRO_ACCESS_CALLEE As UByte = 32
Const NATIVE_MACRO_ACCESS_COPY_UNSAFE As UByte = _
    NATIVE_MACRO_ACCESS_WRITE Or NATIVE_MACRO_ACCESS_READ_WRITE Or _
    NATIVE_MACRO_ACCESS_ADDRESS Or NATIVE_MACRO_ACCESS_CALLEE

Private Function NativeMacroAccessRole(ByRef RoleText As String, ByRef FailureText As String) As UByte
    Select Case RoleText
    Case "read": Return NATIVE_MACRO_ACCESS_READ
    Case "write": Return NATIVE_MACRO_ACCESS_WRITE
    Case "read-write": Return NATIVE_MACRO_ACCESS_READ_WRITE
    Case "address": Return NATIVE_MACRO_ACCESS_ADDRESS
    Case "byref": Return NATIVE_MACRO_ACCESS_BYREF
    Case "callee": Return NATIVE_MACRO_ACCESS_CALLEE
    End Select
    FailureText = "macro access source role is unavailable or invalid"
    Return 0
End Function

Private Function NativeMacroAccessCanonical(ByVal SymbolId As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "macro access source symbol is missing": Return 0
    End If
    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then
        FailureText = "macro access canonical symbol is missing": Return 0
    End If
    Return CanonicalId
End Function

Private Function NativeMacroAccessIndex(Roles() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Closed(), Observed()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount)
    ReDim Roles(0 To UBound(ContractSymbols))
    Dim As UByte Seen()
    ReDim Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Closed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-source-access-roles") = 0 Then
            FailureText = "macro access requires macro-source-access-roles": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex
    Const RolePrefix As String = "macro-source-access:"
    Const CountPrefix As String = "macro-source-access-count:"
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len(RolePrefix)) = RolePrefix Then
            Dim As LongInt Reference, SymbolId = Schema27Number(RowIndex, 2)
            Dim As String ReferenceText = Mid(KeyText, Len(RolePrefix) + 1)
            If Schema20Decimal(ReferenceText, 0) = 0 OrElse FblintParseSemanticInteger(ReferenceText, Reference) = 0 OrElse _
               Reference < 1 OrElse Reference >= 1000000 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Rows(RowIndex).AliasIndex <> 0 Then
                FailureText = "macro access identity is invalid": Return 0
            End If
            Dim As LongInt CanonicalId = NativeMacroAccessCanonical(SymbolId, FailureText)
            If Len(FailureText) Then Return 0
            Dim As LongInt ClassId = ContractSymbols(SymbolId).ClassId
            Dim As String SymbolText = LTrim(Str(SymbolId))
            Dim As LongInt MacroRow = Schema27Find("MR", "symbol", SymbolText, "reference-" + ReferenceText)
            If (ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) OrElse _
               MacroRow = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal OrElse Seen(MacroRow) Then
                FailureText = "macro access has no unique selected reference": Return 0
            End If
            Seen(MacroRow) = 1: Observed(ModuleOrdinal) += 1
            Dim As String RoleText = Schema27Value(RowIndex, 4)
            Dim As UByte RoleMask = NativeMacroAccessRole(RoleText, FailureText)
            Roles(CanonicalId) Or= RoleMask
            If Len(FailureText) Then Return 0
        ElseIf Left(KeyText, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String CountText = Schema27Value(RowIndex, 4)
            If Mid(KeyText, Len(CountPrefix) + 1) <> LTrim(Str(ModuleOrdinal)) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Rows(RowIndex).AliasIndex <> 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse Closed(ModuleOrdinal) <> -1 OrElse _
               Schema20Decimal(CountText, 0) = 0 OrElse FblintParseSemanticInteger(CountText, Closed(ModuleOrdinal)) = 0 OrElse _
               Closed(ModuleOrdinal) > 1000000 Then
                FailureText = "macro access count is invalid": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2), CanonicalId = NativeMacroAccessCanonical(SymbolId, FailureText)
            If Len(FailureText) Then Return 0
            Dim As LongInt ClassId = ContractSymbols(SymbolId).ClassId
            If (ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) AndAlso Seen(RowIndex) = 0 Then
                FailureText = "macro access macro variable reference lacks its source access role": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then
            FailureText = "macro access coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Private Function NativeMacroAccessValueNode(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    ' ByRef variables and array/member expressions can retain their parser tag
    ' on a transparent wrapper. Follow only its value edge to the actual symbol.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit For
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
            Select Case ContractSymbols(SymbolId).ClassId
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD
                Return NodeId
            End Select
        End If
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, 18
            NodeId = ContractNodes(NodeId).LeftId
        Case Else
            Exit For
        End Select
    Next Depth
    FailureText = "macro access native value identity is unavailable"
    Return 0
End Function

Private Function NativeMacroAccessNodes(NodeRoles() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' Call after NativeMacroAccessIndex has accepted every role/MR pair. The
    ' producer counts surviving associations independently of source occurrences:
    ' lowering can clone an occurrence or remove it, and cleanup has no tag.
    Const CountPrefix As String = "macro-source-access-node-count:"
    Dim As LongInt ModuleCount = Schema27Count("M"), Closed(), Observed()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount)
    ReDim NodeRoles(0 To UBound(ContractNodes))
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Closed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-source-access-node-bindings") = 0 Then
            FailureText = "macro access requires macro-source-access-node-bindings": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If KeyText = "macro-source-access-reference" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ReferenceId
            Dim As String ReferenceText = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Rows(RowIndex).AliasIndex <> 0 OrElse _
               Schema20Decimal(ReferenceText, 0) = 0 OrElse FblintParseSemanticInteger(ReferenceText, ReferenceId) = 0 OrElse _
               ReferenceId < 1 OrElse ReferenceId >= 1000000 OrElse ReferenceText <> LTrim(Str(ReferenceId)) OrElse _
               NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
                FailureText = "macro access native association is invalid": Return 0
            End If
            Dim As LongInt ValueNode = NativeMacroAccessValueNode(NodeId, WorkLeft, FailureText)
            If ValueNode = 0 Then Return 0
            Dim As String SymbolText = LTrim(Str(ContractNodes(ValueNode).SymbolId))
            Dim As LongInt MacroRow = Schema27Find("MR", "symbol", SymbolText, "reference-" + ReferenceText)
            Dim As LongInt RoleRow = Schema27Find("K", "symbol", SymbolText, "macro-source-access:" + ReferenceText)
            Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
            If MacroRow = 0 OrElse RoleRow = 0 OrElse NodeRow = 0 OrElse _
               Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(RoleRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "macro access native association has no selected source occurrence": Return 0
            End If
            Dim As UByte RoleCode
            Select Case Schema27Value(RoleRow, 4)
            Case "read": RoleCode = 1
            Case "write": RoleCode = 2
            Case "read-write": RoleCode = 3
            Case "address": RoleCode = 4
            Case "byref": RoleCode = 5
            Case "callee": RoleCode = 6
            Case Else: FailureText = "macro access native role is invalid": Return 0
            End Select
            If NodeRoles(ValueNode) <> 0 AndAlso NodeRoles(ValueNode) <> RoleCode Then
                FailureText = "macro access native roles conflict": Return 0
            End If
            NodeRoles(ValueNode) = RoleCode
            Observed(ModuleOrdinal) += 1
        ElseIf Left(KeyText, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String CountText = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Rows(RowIndex).AliasIndex <> 0 OrElse _
               Mid(KeyText, Len(CountPrefix) + 1) <> LTrim(Str(ModuleOrdinal)) OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse Closed(ModuleOrdinal) <> -1 OrElse _
               Schema20Decimal(CountText, 0) = 0 OrElse FblintParseSemanticInteger(CountText, Closed(ModuleOrdinal)) = 0 OrElse _
               Closed(ModuleOrdinal) > 1000000 Then
                FailureText = "macro access native association count is invalid": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then
            FailureText = "macro access native association coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

#EndIf
' end of fb_linter_native_macro_access.bi
