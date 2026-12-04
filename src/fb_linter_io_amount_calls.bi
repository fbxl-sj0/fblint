' Project: fb-linter external I/O amount contracts
' File: fb_linter_io_amount_calls.bi
' Purpose: Identify C transfers whose return value is an actual transfer amount.
' Responsibilities: Target ABI contracts, original calls and discarded/local results.
' This file intentionally does NOT match wrappers or assume unknown callees are pure.
#Ifndef FB_LINTER_IO_AMOUNT_CALLS_BI
#Define FB_LINTER_IO_AMOUNT_CALLS_BI

Private Function IoAmountIntegerType(ByVal TypeRow As LongInt, ByVal ByteWidth As LongInt, ByVal IsSigned As Integer) As Integer
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> ByteWidth Then Return 0
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    If IsSigned Then Return (Schema20Choice(PrimitiveText, "|byte|short|long|integer|longint|") <> 0)
    Return (Schema20Choice(PrimitiveText, "|ubyte|ushort|ulong|uinteger|ulongint|") <> 0)
End Function

Private Function IoAmountCSignature(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
    Dim As String SymbolText = Schema27Value(NodeRow, 9)
    Dim As String WrittenAlias = Schema27Value(Schema27Find("T", SymbolText), 15)
    Select Case WrittenAlias
    Case "read", "write", "_read", "_write", "readv", "writev", "recv", "send", "recvmsg", "sendmsg", "fread", "fwrite"
    Case Else: Return 0
    End Select
    If Schema27Find("K", "symbol", SymbolText, "procedure-linkage") = 0 OrElse _
       Schema27Find("K", "node", Schema27Value(NodeRow, 1), "call-kind") = 0 Then
        FailureText = "external I/O selected identity is unavailable": Return 0
    End If
    AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
    If AliasText <> WrittenAlias Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(NodeRow).ModuleOrdinal
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Dim As String Target = Schema27Value(TargetRow, 2)
    Dim As Integer Separator = Instr(Target, "-")
    If Separator Then Target = Left(Target, Separator - 1)
    Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
    Dim As Integer WindowsTarget = (Target = "win32" OrElse Target = "win64")
    Dim As Integer PosixTarget = (Schema20Choice(Target, "|linux|android|darwin|freebsd|netbsd|openbsd|dragonfly|haiku|solaris|") <> 0)
    Dim As String Signature
    Dim As Integer ReturnSigned = -1
    Dim As LongInt ReturnBytes = PointerBytes
    Select Case AliasText
    Case "fread", "fwrite"
        Signature = "pssp": ReturnSigned = 0
    Case "read", "write", "_read", "_write"
        If WindowsTarget Then
            Signature = "ipu": ReturnBytes = 4
        Else
            If PosixTarget = 0 OrElse Left(AliasText, 1) = "_" Then Return 0
            Signature = "ips"
        End If
    Case "readv", "writev", "recvmsg", "sendmsg"
        If PosixTarget = 0 Then Return 0
        Signature = "ipi"
    Case "recv", "send"
        If WindowsTarget Then
            Signature = "spii": ReturnBytes = 4
        Else
            If PosixTarget = 0 Then Return 0
            Signature = "ipsi"
        End If
    End Select
    Dim As LongInt FunctionRow = Schema27Find("F", SymbolText)
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", SymbolText, "value")
    If PointerBytes <> 4 AndAlso PointerBytes <> 8 Then Return 0
    If IoAmountIntegerType(ReturnType, ReturnBytes, ReturnSigned) = 0 OrElse _
       Schema27Number(FunctionRow, 4) <> Len(Signature) Then Return 0
    For Ordinal As Integer = 0 To Len(Signature) - 1
        Dim As LongInt FormalRow = Schema27Find("G", SymbolText, LTrim(Str(Ordinal)))
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
        If FormalRow = 0 OrElse TypeRow = 0 Then Return 0
        Dim As String Code = Mid(Signature, Ordinal + 1, 1), PassingMode = Schema27Value(FormalRow, 4)
        If Code <> "p" AndAlso PassingMode <> "byval" Then Return 0
        Select Case Code
        Case "i": If IoAmountIntegerType(TypeRow, 4, -1) = 0 Then Return 0
        Case "u": If IoAmountIntegerType(TypeRow, 4, 0) = 0 Then Return 0
        Case "s": If IoAmountIntegerType(TypeRow, PointerBytes, 0) = 0 Then Return 0
        Case "p"
            Dim As LongInt Depth = Schema27Number(TypeRow, 6)
            If PassingMode = "byref" Then Depth += 1
            If (PassingMode <> "byval" AndAlso PassingMode <> "byref") OrElse _
               Depth <> 1 OrElse Schema27Value(TypeRow, 4) = "function" Then Return 0
        End Select
    Next Ordinal
    Return -1
End Function

Private Function IoAmountExternalOrigin(ByVal NativeId As LongInt, Heads() As Long, Links() As Long, _
    ByRef Fact As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Heads(NativeId)
    Dim As Integer Found
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As SemanticExpressionFact Current
        If Schema27Value(RowIndex, 3) = "expression" AndAlso SemanticExpressionRead(Schema27Number(RowIndex, 4), Current) Then
            If Current.ClassId = 9 AndAlso Current.OperatorRow = 0 AndAlso Current.SymbolId = ContractNodes(NativeId).SymbolId Then
                If Found AndAlso Fact.Identity <> Current.Identity Then
                    FailureText = "external I/O call has ambiguous original occurrences": Return 0
                End If
                Fact = Current: Found = -1
            End If
        End If
        RowIndex = Links(RowIndex)
    Loop
    If Found = 0 Then FailureText = "external I/O original call is unavailable"
    Return Found
End Function

Private Function IoAmountDiscardedCallLocation(ByRef Context As IoAmountAccessIndex, ByVal NativeId As LongInt, _
    Heads() As Long, Links() As Long, ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = 0
    Dim As LongInt RowIndex = Heads(NativeId), FoundBinding
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NativeId))), 3))
    ' RETURN can lower to a root CALL with a VOID snapshot while forwarding
    ' its result through the procedure's return register. Only an original
    ' call/assignment statement can prove a discarded standalone result.
    Dim As LongInt StatementEnd = Schema27Find("STE", Schema27Value(StatementRow, 1))
    If StatementRow > 0 AndAlso Schema27Value(StatementEnd, 2) <> "call-or-assignment" Then Return -1
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If BindingId < 1 OrElse BindingId > UBound(Context.Accesses) OrElse StatementRow = 0 Then
                FailureText = "discarded I/O call binding is invalid": Return 0
            End If
            With Context.Accesses(BindingId)
                If .SymbolId <> EnumCanonicalSymbolId(ContractNodes(NativeId).SymbolId) OrElse .StatementRow <> StatementRow OrElse _
                   (FoundBinding > 0 AndAlso FoundBinding <> BindingId) Then
                    FailureText = "discarded I/O call binding is ambiguous": Return 0
                End If
                FoundBinding = BindingId
                If .Generated = 0 Then
                    LocationRow = .LocationRow
                    If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "discarded I/O call location is unavailable": Return 0
                End If
            End With
        End If
        RowIndex = Links(RowIndex)
    Loop
    If FoundBinding = 0 Then FailureText = "discarded I/O call has no selected source binding": Return 0
    Return -1
End Function

Private Function IoAmountAssignedLocal(ByVal NativeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ChildId = NativeId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId = 0 Then Return 0
        With ContractNodes(ParentId)
            If .ClassId = 5 AndAlso .LeftId = ChildId Then
                ChildId = ParentId: Continue For
            End If
            If .ClassId <> 2 OrElse .RightId <> ChildId OrElse .LeftId < 1 Then Return 0
            Dim As LongInt LeftId = .LeftId
            If ContractNodes(LeftId).ClassId <> 17 Then Return 0
            Dim As SemanticExpressionFact Target
            Target.ClassId = 17: Target.SymbolId = ContractNodes(LeftId).SymbolId
            Target.PointerDepth = CInt((ContractNodes(LeftId).DataTypeId And &H1E0) Shr 5)
            Return IoAmountLocal(Target)
        End With
    Next Depth
    Return 0
End Function

#EndIf
' end of fb_linter_io_amount_calls.bi
