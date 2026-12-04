' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_value_context.bi
' Purpose: Preserve the value-versus-storage contract of simplification candidates.
' Responsibilities: Selected ByRef uses, transparent wrappers and required copies.
' This file intentionally does NOT prove algebra, parse source or publish findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_VALUE_CONTEXT_BI
#Define FB_LINTER_SEMANTIC_VALUE_CONTEXT_BI

' The caller owns all scratch for one accepted synchronous model epoch.
' No query may race a model reset. A failed build leaves Epoch zero, so even
' partially filled scratch cannot be used to justify a simplification.

' -------------------------------------------------------------------------
' Native value conversions and transparent wrappers
' -------------------------------------------------------------------------

Function SemanticValueSpendWork(ByRef WorkLeft As LongInt, ByVal Failure As String, _
    ByRef FailureText As String) As Integer
    ' Check before subtracting: a caller may supply the signed minimum.
    ' Exhausted budgets must not wrap and become permission to continue.
    If WorkLeft <= 0 Then FailureText = Failure: Return 0
    WorkLeft -= 1
    Return -1
End Function

Function SemanticValueCastMaterializes(ByRef Parent As SemanticExpressionFact, _
    ByRef Child As SemanticExpressionFact, ByRef Materializes As Integer) As Integer
    Materializes = 0
    If SemanticExpressionLive(Parent) = 0 OrElse SemanticExpressionLive(Child) = 0 OrElse _
       Parent.ModuleOrdinal <> Child.ModuleOrdinal Then Return 0
    If SemanticExpressionIsNumeric(Parent) = 0 OrElse SemanticExpressionIsNumeric(Child) = 0 OrElse _
       Parent.HasStorageBytes = 0 OrElse Child.HasStorageBytes = 0 Then Return -1
    If Parent.StorageBytes < 1 OrElse Child.StorageBytes < 1 Then Return 0
    ' FBC's astNewCONV/hConvNeedsConversion leaves same-class, same-size
    ' scalar casts as no-conversion nodes, including sign changes. Only a
    ' size/class change or conversion to/from Boolean computes a new value.
    ' Exact native NT types supply these facts, not the cast's source spelling.
    ' Pointer/nominal casts remain conservatively transparent: no copy proof.
    Dim As Integer ParentFloat = (Parent.Primitive = "single" OrElse Parent.Primitive = "double")
    Dim As Integer ChildFloat = (Child.Primitive = "single" OrElse Child.Primitive = "double")
    If ParentFloat <> ChildFloat OrElse Parent.StorageBytes <> Child.StorageBytes OrElse _
       ((Parent.Primitive = "boolean" OrElse Child.Primitive = "boolean") AndAlso _
        Parent.Primitive <> Child.Primitive) Then Materializes = -1
    Return -1
End Function

' Exact same-type casts return their input in FBC's hCheckSameTypeCONV.
' Unlike a binary identity, they do not introduce a value or reference copy.
' Require the original result shape and symbol as well as full native types;
' a producer that materializes the cast must not inherit this storage proof.
Function SemanticValueCastPreservesStorage(ByRef Parent As SemanticExpressionFact, _
    ByRef Child As SemanticExpressionFact, ByRef Preserves As Integer, ByRef FailureText As String) As Integer
    Preserves = 0
    If SemanticExpressionLive(Parent) = 0 OrElse SemanticExpressionLive(Child) = 0 OrElse _
       Parent.ModuleOrdinal <> Child.ModuleOrdinal Then
        FailureText = "cast storage expression epoch or ownership is invalid": Return 0
    End If
    If Parent.OperatorRow = 0 OrElse Schema27Value(Parent.OperatorRow, 2) <> "cast" OrElse _
       Schema27Number(Parent.OperatorRow, 4) <> Child.Identity Then Return -1
    Dim As String BindingText = Schema27Value(Parent.RowIndex, 11)
    If BindingText <> "builtin" AndAlso BindingText <> "none" Then Return -1
    If SemanticExpressionSameType(Parent, Child) = 0 OrElse Parent.ClassId <> Child.ClassId OrElse _
       Parent.SymbolId <> Child.SymbolId Then Return -1
    If Parent.ClassId = 16 AndAlso (SemanticExpressionIsNumeric(Parent) OrElse _
       (Parent.Primitive = "enum" AndAlso Parent.PointerDepth = 0)) Then
        If ExpressionReceiptNumericConstant(Parent.RowIndex) = 0 OrElse ExpressionReceiptNumericConstant(Child.RowIndex) = 0 Then
            FailureText = "cast storage native constant payload is unavailable": Return 0
        End If
    End If
    If Parent.ValueRow > 0 OrElse Child.ValueRow > 0 Then
        If Parent.ValueRow = 0 OrElse Child.ValueRow = 0 OrElse Parent.ValueKind <> Child.ValueKind OrElse _
           Parent.ValueText <> Child.ValueText Then
            FailureText = "cast storage native constant values disagree": Return 0
        End If
    End If
    Preserves = -1
    Return -1
End Function

' Next is empty when this expression has no transparent value wrapper.
' Original parser children, not mutated lowered pointers, define the chain.
Function SemanticValueTransparentChild(ByRef Fact As SemanticExpressionFact, _
    ByRef NextFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact EmptyFact
    NextFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "value context wrapper budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionLive(Fact) = 0 Then FailureText = "value context expression is stale": Return 0
    If Fact.OperatorRow = 0 Then Return -1
    Dim As String FamilyText = Schema27Value(Fact.OperatorRow, 2)
    If FamilyText <> "group" AndAlso FamilyText <> "cast" Then Return -1
    If FamilyText = "cast" Then
        Dim As String BindingText = Schema27Value(Fact.RowIndex, 11)
        ' CAST and CPTR have native cast ownership even when an eliminated
        ' conversion has no E operator concept. Overloaded casts still stop.
        If BindingText <> "builtin" AndAlso BindingText <> "none" Then Return -1
    End If
    Dim As SemanticExpressionFact Child
    If SemanticExpressionRead(Schema27Number(Fact.OperatorRow, 4), Child) = 0 OrElse _
       Child.Identity >= Fact.Identity OrElse Child.ModuleOrdinal <> Fact.ModuleOrdinal Then
        FailureText = "value context original wrapper input is unavailable": Return 0
    End If
    If FamilyText = "group" Then
        If SemanticExpressionSameType(Fact, Child) = 0 Then
            FailureText = "value context grouping changed its native type": Return 0
        End If
    Else
        Dim As Integer Materializes
        If SemanticValueCastMaterializes(Fact, Child, Materializes) = 0 Then
            FailureText = "value context conversion types are unavailable": Return 0
        End If
        If Materializes Then Return -1
    End If
    NextFact = Child
    Return -1
End Function

Function SemanticValueIsMaterialized(ByRef Fact As SemanticExpressionFact, ByRef Materialized As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Materialized = 0
    Dim As SemanticExpressionFact Current = Fact
    Do
        Dim As SemanticExpressionFact NextFact
        If SemanticValueTransparentChild(Current, NextFact, WorkLeft, FailureText) = 0 Then Return 0
        If NextFact.Identity = 0 Then Exit Do
        Current = NextFact
    Loop
    ' Native BOP, UOP, value CALL, CONST and IIF already supply values.
    ' A ByRef-returning call is represented by DEREF, not value CALL.
    ' Unknown nodes, variables, fields, indexing and dereferences supply no
    ' such proof. IIF owns its result temporary even though it is addressable.
    Select Case Current.ClassId
    Case 3, 4, 9, 16, 26
        Materialized = -1
    Case 5
        If Current.OperatorRow > 0 AndAlso Schema27Value(Current.OperatorRow, 2) = "cast" AndAlso _
           Schema27Value(Current.RowIndex, 11) = "builtin" Then
            Dim As SemanticExpressionFact Child
            If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
               SemanticValueCastMaterializes(Current, Child, Materialized) = 0 Then
                FailureText = "value context conversion input is unavailable": Return 0
            End If
        End If
    End Select
    Return -1
End Function

' -------------------------------------------------------------------------
' Original expression uses at selected native formals
' -------------------------------------------------------------------------

Function SemanticValueReferenceUses(References() As UByte, ByRef Epoch As ULongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Epoch = 0
    If Schema27FactsComplete = 0 OrElse Schema27RowCount < 1 Then
        FailureText = "value context requires an accepted compiler model": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("M")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "value context module budget exceeded", FailureText) = 0 Then Return 0
        If ExpressionReceiptCapability(Schema27Rows(RowIndex).ModuleOrdinal, "selected-call-argument-inputs") = 0 Then
            FailureText = "value context requires native original call arguments": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Bitsets use row indexes. Compiler expression IDs need not be dense.
    ReDim References(0 To Schema27RowCount \ 8)
    Dim As UByte FormalModes()
    ReDim FormalModes(0 To Schema27RowCount)
    RowIndex = Schema27First("G")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "value context formal budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt FormalRow = Schema27Find("S", Schema27Value(RowIndex, 2))
        Dim As LongInt ModeRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-accepted-mode")
        If ModeRow > 0 Then
            ' Parsed formals record their accepted declaration mode. Native G
            ' also covers synthesized runtime formals. Conflicts cannot erase
            ' the value copy required by a real user ByRef declaration.
            Dim As String AcceptedMode
            Select Case Schema27Value(ModeRow, 4)
            Case "1": AcceptedMode = "byval"
            Case "2": AcceptedMode = "byref"
            Case "3": AcceptedMode = "bydesc"
            Case "4": AcceptedMode = "vararg"
            Case Else
                FailureText = "value context accepted formal mode is invalid": Return 0
            End Select
            If AcceptedMode <> Schema27Value(RowIndex, 4) Then
                FailureText = "value context parser and native formal modes disagree": Return 0
            End If
        End If
        Dim As UByte ModeValue = IIf(Schema27Value(RowIndex, 4) = "byref", 2, 1)
        If FormalRow = 0 OrElse (FormalModes(FormalRow) <> 0 AndAlso FormalModes(FormalRow) <> ModeValue) Then
            FailureText = "value context formal argument modes disagree": Return 0
        End If
        FormalModes(FormalRow) = ModeValue
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "value context argument budget exceeded", FailureText) = 0 Then Return 0
        ' Native AST ARG (22) names its selected formal in N field 9.
        ' Lowered passing-mode may be ByVal after taking a temporary's address,
        ' so it does not establish the original source parameter contract.
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As String NodeId = Schema27Value(RowIndex, 1)
            Dim As LongInt InputRow = Schema27Find("K", "node", NodeId, "call-argument-expression")
            If InputRow = 0 AndAlso _
               Schema27Value(Schema27Find("K", "node", NodeId, "default-argument"), 4) = "0" Then
                ' Runtime lowering adds arguments without a parsed input.
                ' Both H and K missing from a real user argument are an error.
                Dim As LongInt CallRow = RowIndex
                Do While Schema27Number(CallRow, 4) = 22
                    If SemanticValueSpendWork(WorkLeft, "value context call-owner budget exceeded", FailureText) = 0 Then Return 0
                    CallRow = Schema27Find("N", Schema27Value(CallRow, 2))
                Loop
                If Schema27Number(CallRow, 4) = 9 Then
                    Dim As LongInt CalleeRow = Schema27Find("T", Schema27Value(CallRow, 9))
                    If Schema27Value(CalleeRow, 18) <> "runtime" Then
                        FailureText = "value context explicit call input is incomplete": Return 0
                    End If
                End If
            End If
            If InputRow > 0 Then
                Dim As LongInt FormalRow = Schema27Find("S", Schema27Value(RowIndex, 9))
                If FormalRow = 0 OrElse FormalModes(FormalRow) = 0 Then
                    FailureText = "value context selected formal mode is unavailable": Return 0
                End If
                If FormalModes(FormalRow) = 2 Then
                    Dim As SemanticExpressionFact Current
                    If SemanticCallArgumentInput(Schema27Number(RowIndex, 1), Current) = 0 Then
                        FailureText = "value context original reference argument is unavailable": Return 0
                    End If
                    Do
                        References(Current.RowIndex \ 8) Or= CUByte(1 Shl (Current.RowIndex And 7))
                        Dim As SemanticExpressionFact NextFact
                        If SemanticValueTransparentChild(Current, NextFact, WorkLeft, FailureText) = 0 Then Return 0
                        If NextFact.Identity = 0 Then Exit Do
                        Current = NextFact
                    Loop
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Epoch = Schema27Epoch
    Return -1
End Function

' This checks only the storage contract. The caller must separately prove
' values, effects, exact types and that Replacement is its chosen operand.
Function SemanticValueReplacementPreservesContext(ByRef Parent As SemanticExpressionFact, _
    ByRef Replacement As SemanticExpressionFact, References() As UByte, ByVal Epoch As ULongInt, _
    ByRef Safe As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Safe = 0
    If SemanticValueSpendWork(WorkLeft, "value context replacement budget exceeded", FailureText) = 0 Then Return 0
    If Epoch = 0 OrElse Epoch <> Schema27Epoch OrElse SemanticExpressionLive(Parent) = 0 OrElse _
       SemanticExpressionLive(Replacement) = 0 OrElse Parent.ModuleOrdinal <> Replacement.ModuleOrdinal Then
        FailureText = "value context replacement epoch or ownership is stale": Return 0
    End If
    If LBound(References) <> 0 OrElse UBound(References) <> Schema27RowCount \ 8 Then
        FailureText = "value context reference-use scratch is invalid": Return 0
    End If
    If (References(Parent.RowIndex \ 8) And CUByte(1 Shl (Parent.RowIndex And 7))) <> 0 Then
        Return SemanticValueIsMaterialized(Replacement, Safe, WorkLeft, FailureText)
    End If
    Safe = -1
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_value_context.bi
