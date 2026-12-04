' Project: fb-linter native random API policies
' File: fb_linter_native_random_calls.bi
' Purpose: Review C rand and explicit selection of the FreeBASIC CRT generator.
' Responsibilities: Native API identity, selected CRT mode and independent advice.
' This file intentionally does NOT infer seeding intent or the global Rnd state.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_RANDOM_CALLS_BI
#Define FB_LINTER_NATIVE_RANDOM_CALLS_BI
#Include Once "fb_linter_semantic_known_bits.bi"

Function NativeRandomSignature(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByRef RuleText As String) As Integer
    RuleText = ""
    If AliasText <> "rand" Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    ' C rand has no parameters and returns a signed C int. External linkage,
    ' the calling convention, lack of a body and indirect targets are checked
    ' by the shared native-call query before this signature is considered.
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 4) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 OrElse Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") = 0 Then Return 0
    RuleText = "FBL-NUM-045"
    Return -1
End Function

Function NativeRandomRuntimeAlias(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt) As String
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return ""
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As String SymbolText = Schema27Value(RowIndex, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText), ProcedureRow = Schema27Find("F", SymbolText)
    If Schema27Number(RowIndex, 4) <> 9 OrElse Snapshot.Nodes(Slot).LeftSlot <> 0 OrElse _
       Schema27Property(Schema27Value(RowIndex, 1), "call-kind") <> "runtime" OrElse _
       Schema27Value(SymbolRow, 18) <> "runtime" OrElse Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       Schema27Value(SymbolRow, 15) <> "fb_Randomize" OrElse Schema27Value(ProcedureRow, 2) <> "sub" OrElse _
       Schema27Number(ProcedureRow, 4) <> 2 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Find("G", SymbolText, "-1") <> 0 Then Return ""
    Dim As LongInt FormalRow = Schema27Find("G", SymbolText, "0")
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Value(FormalRow, 4) <> "byval" OrElse Schema27Value(TypeRow, 4) <> "double" OrElse _
       Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 8 OrElse SemanticCallFormal(Schema27Number(SymbolRow, 1), 1, "int") = 0 Then Return ""
    Return "fb_Randomize"
End Function

Function NativeRandomCallMessage(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    MessageText = ""
    If AliasText = "fb_Randomize" Then
        Dim As LongInt ArgumentSlot
        Dim As SemanticKnownBits AlgorithmValue
        If SemanticCallSelectedArgument(Snapshot, Slot, 1, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
        If SemanticNativeKnownBits(Snapshot, Snapshot.Nodes(ArgumentSlot).LeftSlot, AlgorithmValue, WorkLeft, FailureText) = 0 Then Return 0
        ' FB_RND_CRT is 1 in the FreeBASIC runtime ABI. AUTO is deliberately
        ' not inferred from a module's dialect: the linked program's main
        ' dialect owns the global runtime default. Other algorithms and an
        ' unknown runtime mode do not prove a C rand selection.
        If AlgorithmValue.Bits <> 32 OrElse _
           (AlgorithmValue.OneBits Or AlgorithmValue.ZeroBits) <> SemanticKnownBitsMask(32) OrElse _
           AlgorithmValue.OneBits <> 1ull Then Return -1
        MessageText = "Explicit FB_RND_CRT mode selects the C rand generator. "
    ElseIf AliasText = "rand" Then
        MessageText = "The C rand generator has implementation-dependent statistical quality and predictable output. "
    Else
        Return -1
    End If
    MessageText += "Review a generator suited to the required distribution and unpredictability; " + _
        "use an audited cryptographic provider when values must remain secret. Deliberate non-security uses may be valid."
    Return -1
End Function

#EndIf
' end of fb_linter_native_random_calls.bi
