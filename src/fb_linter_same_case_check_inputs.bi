' Project: fb-linter SELECT body comparison
' File: fb_linter_same_case_check_inputs.bi
' Purpose: Separate compiler diagnostic locations from checked operands.
' Responsibilities: Exact checking-node, RTL signature and literal contracts.
' This file intentionally does NOT exempt source calls or discard check values.
#Ifndef FB_LINTER_SAME_CASE_CHECK_INPUTS_BI
#Define FB_LINTER_SAME_CASE_CHECK_INPUTS_BI

' ast-node-check.bas gives BOUNDCHK/PTRCHK a checked value on the left and
' a compiler-generated RTL call on the right. rtl-array.bas and rtl-mem.bas
' define the selected helper contracts. Line/file arguments describe where
' a check failed, rather than a difference in the written arm operation.
Private Function SameCaseCheckContract(ByVal ProcedureId As LongInt, ByVal PointerCheck As Integer, _
    ByRef Count As Integer, ByRef LineOrdinal As Integer, ByRef FailureText As String) As Integer
    Dim As Integer Family
    Dim As String AliasText
    With ContractSymbols(ProcedureId)
        Select Case .NameText
        Case "FB_ARRAYBOUNDCHKEX": Count = 6: LineOrdinal = 3: Family = 1: AliasText = "fb_ArrayBoundChkEx"
        Case "FB_ARRAYSNGBOUNDCHKEX": Count = 5: LineOrdinal = 2: Family = 2: AliasText = "fb_ArraySngBoundChkEx"
        Case "FB_ARRAYDIMENSIONCHK": Count = 5: LineOrdinal = 2: Family = 3: AliasText = "fb_ArrayDimensionChk"
        Case "FB_NULLPTRCHK": Count = 3: LineOrdinal = 1: Family = 4: AliasText = "fb_NullPtrChk"
        Case Else: FailureText = "SELECT body checking node has an unknown RTL target": Return 0
        End Select
        If .ClassId <> 3 OrElse .OriginText <> "runtime" OrElse (.StatusFlags And &H20) = 0 OrElse _
           .AliasText <> AliasText OrElse .ProcedureKind <> "function" OrElse .DataTypeId <> 32 OrElse _
           .ExplicitCount <> Count OrElse .ReturnByRef OrElse ((Family = 4) <> (PointerCheck <> 0)) Then
            FailureText = "SELECT body checking RTL identity is inconsistent": Return 0
        End If
    End With
    For Ordinal As Integer = 0 To Count - 1
        Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
        Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(FormalRow, 2))
        Dim As LongInt Dtype = 520 ' Const native INTEGER.
        Dim As String ModeText = "byval"
        If Family = 2 Then Dtype = 521 ' Const native UINTEGER.
        If Family = 4 AndAlso Ordinal = 0 Then Dtype = 1056 ' Const Any Ptr.
        If Family = 3 AndAlso Ordinal = 1 Then Dtype = 512: ModeText = "bydesc" ' Const Any array descriptor.
        If Ordinal = LineOrdinal Then Dtype = 523 ' Const 32-bit LONG line number.
        If Ordinal > LineOrdinal Then Dtype = 1060 ' Const ZString Ptr: filename and, for arrays, variable name.
        If ParameterId < 1 OrElse ContractSymbols(ParameterId).DataTypeId <> Dtype OrElse _
           ContractSymbols(ParameterId).OwnerId <> ProcedureId OrElse Schema27Value(FormalRow, 4) <> ModeText OrElse _
           Schema27Value(FormalRow, 5) <> "0" OrElse Schema27Value(FormalRow, 8) <> "0" Then
            FailureText = "SELECT body checking RTL signature is inconsistent": Return 0
        End If
    Next Ordinal
    Return -1
End Function

Private Function SameCaseDiagnosticFile(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> 23 OrElse .LeftId < 1 OrElse .RightId > 0 Then Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
        If SymbolId < 1 OrElse Left(ContractSymbols(SymbolId).ConstantKey, 6) <> "bytes:" Then Return 0
        Return ContractNodes(.LeftId).ClassId = 17 AndAlso EnumCanonicalSymbolId(ContractNodes(.LeftId).SymbolId) = SymbolId AndAlso _
            ContractNodes(.LeftId).LeftId = 0 AndAlso ContractNodes(.LeftId).RightId = 0
    End With
End Function

Private Function SameCaseIndexCheckInputs(ByRef Graph As SameCaseNativeIndex, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "SELECT body checking-input budget exceeded": Return 0
        With ContractNodes(NodeId)
            If .ClassId <> 31 AndAlso .ClassId <> 32 Then Continue For
            If .RootId < 1 OrElse Graph.Position(.RootId) = 0 Then Continue For
            Dim As LongInt CallId = .RightId
            If .LeftId < 1 OrElse CallId < 1 OrElse ContractNodes(CallId).ClassId <> 9 OrElse _
               ContractNodes(CallId).CallKind <> "runtime" OrElse ContractNodes(CallId).LeftId > 0 Then
                FailureText = "SELECT body checking call is missing": Return 0
            End If
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ContractNodes(CallId).SymbolId)
            Dim As Integer Count, LineOrdinal
            If ProcedureId < 1 Then FailureText = "SELECT body checking target is missing": Return 0
            If SameCaseCheckContract(ProcedureId, .ClassId = 32, Count, LineOrdinal, FailureText) = 0 Then Return 0
            Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
            Dim As Integer Seen(0 To 5), Observed
            Do While ArgumentId > 0
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "SELECT body checking argument budget exceeded": Return 0
                If ContractNodes(ArgumentId).ClassId <> 22 Then FailureText = "SELECT body checking argument chain is invalid": Return 0
                Dim As LongInt ParameterId = EnumCanonicalSymbolId(ContractNodes(ArgumentId).SymbolId)
                Dim As Integer Ordinal = -1
                For Position As Integer = 0 To Count - 1
                    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Position)))
                    If EnumCanonicalSymbolId(Schema27Number(FormalRow, 2)) = ParameterId Then Ordinal = Position: Exit For
                Next Position
                If Ordinal < 0 OrElse Seen(Ordinal) Then FailureText = "SELECT body checking argument formal is inconsistent": Return 0
                Seen(Ordinal) = 1: Observed += 1
                If Ordinal = LineOrdinal Then
                    Dim As LongInt ValueId = ContractNodes(ArgumentId).LeftId
                    ' Casting the generated argument to its Const LONG formal
                    ' can retain the top-level Const bit on the literal node.
                    If ValueId < 1 OrElse ContractNodes(ValueId).ClassId <> 16 OrElse _
                       (ContractNodes(ValueId).DataTypeId And Not &H200) <> 11 Then
                        FailureText = "SELECT body checking line is not a compiler literal": Return 0
                    End If
                    Graph.DiagnosticInput(ArgumentId) = 1
                ElseIf Ordinal = LineOrdinal + 1 Then
                    If SameCaseDiagnosticFile(ContractNodes(ArgumentId).LeftId) = 0 Then
                        FailureText = "SELECT body checking filename is not a compiler literal": Return 0
                    End If
                    Graph.DiagnosticInput(ArgumentId) = 1
                End If
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
            If Observed <> Count Then FailureText = "SELECT body checking argument count is inconsistent": Return 0
        End With
    Next NodeId
    Return -1
End Function

#EndIf
' end of fb_linter_same_case_check_inputs.bi
