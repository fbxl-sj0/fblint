' Project: fb-linter performance policy
' File: fb_linter_for_range_copy_rules.bi
' Purpose: Find expensive array-element copies made during exact traversal.
' Responsibilities: Loop and element identity, copy cost, read-only use,
' stable storage lifetime and atomic diagnostic publication.
' This file intentionally does NOT rewrite declarations, infer container protocols,
' infer through calls or remove lifetime operations automatically.

#Ifndef FB_LINTER_FOR_RANGE_COPY_RULES_BI
#Define FB_LINTER_FOR_RANGE_COPY_RULES_BI
#Include Once "fb_linter_native_lifetime.bi"
#Include Once "fb_linter_native_copy_inputs.bi"
#Include Once "fb_linter_native_copy_access.bi"

Const FOR_RANGE_COPY_RULE As String = "FBL-PERF-003"
Const FOR_RANGE_COPY_CATEGORY As String = "performance"
Const FOR_RANGE_COPY_FINDING_LIMIT As LongInt = 4096

Const FOR_RANGE_COPY_ACCESS_READ As UByte = 1
Const FOR_RANGE_COPY_ACCESS_WRITE As UByte = 2
Const FOR_RANGE_COPY_ACCESS_READ_WRITE As UByte = 3
Const FOR_RANGE_COPY_ACCESS_ADDRESS As UByte = 4
Const FOR_RANGE_COPY_ACCESS_BYREF As UByte = 5
Const FOR_RANGE_COPY_ACCESS_CALLEE As UByte = 6

Type ForRangeCopyBinding
    RowIndex As LongInt
    SymbolId As LongInt
    StatementRow As LongInt
    NextForSymbol As LongInt
    RoleCode As UByte
End Type

Type ForRangeCopyFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    TargetName As String
    ArrayName As String
End Type

' -------------------------------------------------------------------------
' Stable symbol and type boundaries
' -------------------------------------------------------------------------

Private Function ForRangeCopyOwnerProcedure(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId, Visits
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function

Private Function ForRangeCopySourceOutlivesTarget(ByVal SourceId As LongInt, _
    ByVal TargetId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If SourceId < 1 OrElse SourceId > UBound(ContractSymbols) OrElse _
       TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt SourceOwner = ContractSymbols(SourceId).OwnerId
    Dim As LongInt OwnerId = ContractSymbols(TargetId).OwnerId, Visits
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) Then Return 0
        If OwnerId = SourceOwner Then Return -1
        If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function

Private Function ForRangeCopyTargetLocal(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Const REJECTED_ATTRIBUTES As LongInt = _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
    With ContractSymbols(SymbolId)
        Return .CanonicalId = SymbolId AndAlso _
            .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ArrayRank = 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And REJECTED_ATTRIBUTES) = 0 AndAlso _
            .FirstDeclaration > 0
    End With
End Function

Private Function ForRangeCopyFormalArray(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        Return .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .OriginText = "source" AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC) <> 0 AndAlso _
            (.ArrayRank = 1 OrElse .ArrayRank = -1)
    End With
End Function

Private Function ForRangeCopySourceArray(ByVal SymbolId As LongInt, _
    OneDimension() As UByte) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       SymbolId > UBound(OneDimension) OrElse OneDimension(SymbolId) <> 1 Then Return 0
    If ForRangeCopyFormalArray(SymbolId) Then Return -1
    Const REJECTED_ATTRIBUTES As LongInt = _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
    With ContractSymbols(SymbolId)
        Return .CanonicalId = SymbolId AndAlso _
            .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ArrayRank = 1 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And REJECTED_ATTRIBUTES) = 0 AndAlso _
            .FirstDeclaration > 0
    End With
End Function


Private Function ForRangeCopyTypeEligible(ByVal TargetId As LongInt, _
    ByVal ArrayId As LongInt, States() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    With ContractSymbols(TargetId)
        If (.DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) <> _
           (ContractSymbols(ArrayId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) OrElse _
           .SubTypeId <> ContractSymbols(ArrayId).SubTypeId OrElse _
           .ElementBytes <> ContractSymbols(ArrayId).ElementBytes Then Return 0
        Return NativeCopyTypeCost(TargetId, States(), WorkLeft, FailureText)
    End With
End Function

' -------------------------------------------------------------------------
' Complete loop, array and binding indices
' -------------------------------------------------------------------------

Private Function ForRangeCopyIndexArrays(OneDimension() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim OneDimension(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId < 1 OrElse SymbolId > UBound(OneDimension) Then _
            FailureText = "for-range-copy array identity is invalid": Return 0
        Dim As Integer FixedShape = (Schema27Number(RowIndex, 3) = 0 AndAlso Schema27Value(RowIndex, 4) = "fixed")
        Dim As Integer RuntimeShape = (Schema27Number(RowIndex, 3) = -1 AndAlso Schema27Value(RowIndex, 4) = "runtime")
        If Schema27Number(RowIndex, 2) <> 1 OrElse (FixedShape = 0 AndAlso RuntimeShape = 0) Then
            OneDimension(SymbolId) = 2
        ElseIf OneDimension(SymbolId) <> 2 Then
            ' Bounds are repeated at each accepted use. Identical rank-one
            ' records confirm the same shape rather than adding dimensions.
            OneDimension(SymbolId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "for-range-copy formal shape budget exceeded": Return 0
        With ContractParameters(Slot)
            If .ModeText <> "bydesc" OrElse (.DescriptorRank <> -1 AndAlso .DescriptorRank <> 1) Then Continue For
            Dim As LongInt VariableId = EnumCanonicalSymbolId(.VariableId)
            If VariableId > 0 AndAlso ForRangeCopyFormalArray(VariableId) Then OneDimension(VariableId) = 1
        End With
    Next Slot
    Return -1
End Function

Private Function ForRangeCopyAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return FOR_RANGE_COPY_ACCESS_READ
    Case "write": Return FOR_RANGE_COPY_ACCESS_WRITE
    Case "read-write": Return FOR_RANGE_COPY_ACCESS_READ_WRITE
    Case "address": Return FOR_RANGE_COPY_ACCESS_ADDRESS
    Case "byref": Return FOR_RANGE_COPY_ACCESS_BYREF
    Case "callee": Return FOR_RANGE_COPY_ACCESS_CALLEE
    End Select
    Return 0
End Function

Private Function ForRangeCopyIndexBindings(Bindings() As ForRangeCopyBinding, _
    FirstBindings() As LongInt, ByRef BindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then _
        FailureText = "for-range-copy binding count is invalid": Return 0
    ReDim Bindings(0 To BindingCount)
    ReDim FirstBindings(0 To UBound(ContractSymbols))

    Dim As LongInt BindingOrdinal, RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then Return 0
        If BindingOrdinal > BindingCount Then _
            FailureText = "for-range-copy binding index exceeded its bound": Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId < 1 OrElse SymbolId > UBound(FirstBindings) Then _
            FailureText = "for-range-copy binding symbol is invalid": Return 0
        With Bindings(BindingOrdinal)
            .RowIndex = RowIndex
            .SymbolId = SymbolId
            .StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                "OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
            .NextForSymbol = FirstBindings(SymbolId)
        End With
        FirstBindings(SymbolId) = BindingOrdinal
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingOrdinal <> BindingCount Then _
        FailureText = "for-range-copy binding inventory is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal = Schema27Number(RowIndex, 1)
        If BindingOrdinal < 1 OrElse BindingOrdinal > BindingCount Then _
            FailureText = "for-range-copy access binding is invalid": Return 0
        Dim As UByte RoleCode = ForRangeCopyAccessCode(Schema27Value(RowIndex, 2))
        If RoleCode = 0 Then _
            FailureText = "for-range-copy access role is invalid": Return 0
        If Bindings(BindingOrdinal).RoleCode <> 0 AndAlso _
           Bindings(BindingOrdinal).RoleCode <> RoleCode Then _
            FailureText = "for-range-copy access role conflicts": Return 0
        Bindings(BindingOrdinal).RoleCode = RoleCode
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ForRangeCopyIndexHeaders(HeaderCounters() As LongInt, _
    HeaderCounterCounts() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim HeaderCounters(0 To Schema27RowCount)
    ReDim HeaderCounterCounts(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(KeyText, 12) = "for-counter:" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Mid(KeyText, 13))
            Dim As LongInt CounterId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            If HeaderRow < 1 OrElse HeaderRow > Schema27RowCount OrElse _
               CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then _
                FailureText = "for-range-copy counter relationship is invalid": Return 0
            If HeaderCounterCounts(HeaderRow) = 255 Then _
                FailureText = "for-range-copy counter count overflow": Return 0
            HeaderCounterCounts(HeaderRow) += 1
            If HeaderCounters(HeaderRow) = 0 Then HeaderCounters(HeaderRow) = CounterId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ForRangeCopyDestructiveArrayHelper(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As String NameText = UCase(ContractSymbols(SymbolId).NameText)
    Return (NameText = "FB_ARRAYDESTRUCTOBJ" OrElse _
        NameText = "FB_ARRAYDESTRUCTSTR" OrElse _
        NameText = "FB_ARRAYERASE" OrElse _
        NameText = "FB_ARRAYERASEOBJ" OrElse _
        NameText = "FB_ARRAYSTRERASE")
End Function

Private Function ForRangeCopyIndexDestructiveStatements( _
    DestructiveStatements() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim DestructiveStatements(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               .CallKind <> "runtime" OrElse _
               (ForRangeCopyDestructiveArrayHelper(.SymbolId) = 0 AndAlso ArrayResizeRuntime(NodeId) = 0) Then Continue For
        End With
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
            "OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then _
            FailureText = "for-range-copy destructive array owner is invalid": Return 0
        DestructiveStatements(StatementRow) = 1
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact traversal and source initializer proof
' -------------------------------------------------------------------------

Private Function ForRangeCopyExpressionVariable(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow < 1 OrElse Schema27Number(ExpressionRow, 8) <> _
       FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt PropertyRow = Schema27Find("K", "expression", _
        Schema27Value(ExpressionRow, 1), "bound-value-symbol")
    Return EnumCanonicalSymbolId(Schema27Number(PropertyRow, 4))
End Function

Private Function ForRangeCopyElement(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, Unevaluated() As UByte, _
    ByRef ArrayId As LongInt, ByRef CounterId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow < 1 Then Return 0
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) OrElse _
       Unevaluated(ExpressionId) Then Return 0
    Dim As String ExpressionText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt ArrayProperty = Schema27Find("K", "expression", _
        ExpressionText, "array-subscript-symbol")
    If ArrayProperty = 0 OrElse _
       Schema27Number(Schema27Find("K", "expression", ExpressionText, _
           "array-subscript-rank"), 4) <> 1 OrElse _
       Schema27Value(Schema27Find("K", "expression", ExpressionText, _
           "array-storage-kind"), 4) <> "variable" OrElse _
       Schema27Number(Schema27Find("K", "expression", ExpressionText, _
           "array-storage-receiver"), 4) <> 0 Then Return 0
    ArrayId = EnumCanonicalSymbolId(Schema27Number(ArrayProperty, 4))
    Dim As LongInt IndexRow = Schema27Find("E", Schema27Value(Schema27Find( _
        "K", "expression", ExpressionText, "array-subscript-index:0"), 4))
    CounterId = ForRangeCopyExpressionVariable(IndexRow, OriginHeads(), NextOrigins(), WorkLeft)
    Return (ArrayId > 0 AndAlso CounterId > 0)
End Function

Private Function ForRangeCopyHeader(ByVal StatementRow As LongInt, ByVal CounterId As LongInt, _
    HeaderCounters() As LongInt, HeaderCounterCounts() As UByte, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Schema27Value(BlockRow, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If HeaderRow > 0 AndAlso HeaderCounterCounts(HeaderRow) = 1 AndAlso _
               HeaderCounters(HeaderRow) = CounterId Then Return HeaderRow
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ForRangeCopyOwnedByHeader(ByVal StatementRow As LongInt, _
    ByVal HeaderRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    If StatementRow < 1 OrElse HeaderRow < 1 Then Return 0
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Schema27Value(BlockRow, 5) = "for" AndAlso _
           Schema27Find("ST", Schema27Value(BlockRow, 3)) = HeaderRow Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ForRangeCopyBoundMatches(ByVal CounterId As LongInt, _
    ByVal HeaderRow As LongInt, ByVal ArrayId As LongInt, ByRef KindText As String, _
    ByRef PropertyPrefix As String, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String CounterText = LTrim(Str(CounterId))
    Dim As String HeaderText = Schema27Value(HeaderRow, 1)
    Dim As String PropertyName = PropertyPrefix + HeaderText
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(Schema27Find( _
        "K", "symbol", CounterText, PropertyName), 4))
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow < 1 Then Return 0
    Dim As String ExpressionText = Schema27Value(ExpressionRow, 1)
    If Schema27Value(Schema27Find("K", "expression", ExpressionText, _
       "array-bound-kind"), 4) <> KindText OrElse _
       EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", _
           ExpressionText, "array-bound-symbol"), 4)) <> ArrayId Then Return 0
    Dim As LongInt DimensionRow = Schema27Find("E", Schema27Value(Schema27Find( _
        "K", "expression", ExpressionText, "array-bound-selected-dimension"), 4))
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(DimensionRow, Magnitude, NegativeValue) = 0 Then Return 0
    Return (NegativeValue = 0 AndAlso Magnitude = 1)
End Function

Private Function ForRangeCopyTraversal(ByVal CounterId As LongInt, _
    ByVal HeaderRow As LongInt, ByVal ArrayId As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, UnsafeLoops() As UByte, _
    Escapes() As UByte, ByRef WorkLeft As LongInt) As Integer
    If HeaderRow < 1 OrElse HeaderRow > UBound(UnsafeLoops) OrElse UnsafeLoops(HeaderRow) OrElse _
       CounterId < 1 OrElse CounterId > UBound(Escapes) OrElse Escapes(CounterId) Then Return 0
    Dim As String CounterText = LTrim(Str(CounterId))
    Dim As String HeaderText = Schema27Value(HeaderRow, 1)
    Dim As LongInt StepRow = Schema27Find("E", Schema27Value(Schema27Find( _
        "K", "symbol", CounterText, "for-step-selected-expression:" + HeaderText), 4))
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(StepRow, Magnitude, NegativeValue) = 0 Then Return 0
    If Magnitude <> 1 Then Return 0
    ' Copy advice does not alter counter arithmetic. Runtime bounds need
    ' not be constant; the original lower/upper storage identities suffice.
    Dim As String StartProperty = "for-start-expression:"
    Dim As String LimitProperty = "for-limit-expression:"
    Dim As String StartKind = IIf(NegativeValue, "upper", "lower")
    Dim As String LimitKind = IIf(NegativeValue, "lower", "upper")
    Return (ForRangeCopyBoundMatches(CounterId, HeaderRow, ArrayId, StartKind, _
        StartProperty, OriginHeads(), NextOrigins(), WorkLeft) AndAlso _
        ForRangeCopyBoundMatches(CounterId, HeaderRow, ArrayId, LimitKind, _
        LimitProperty, OriginHeads(), NextOrigins(), WorkLeft))
End Function

' -------------------------------------------------------------------------
' Read-only and lifetime closure
' -------------------------------------------------------------------------

Private Function ForRangeCopyDeclaration(ByVal SymbolId As LongInt, _
    ByVal StatementId As LongInt, ByRef DeclarationIndex As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    DeclarationIndex = -1
    Dim As LongInt DeclarationLink = ContractSymbols(SymbolId).FirstDeclaration, Visits
    Do While DeclarationLink > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > ContractDeclarationCount Then Return 0
        Dim As LongInt IndexValue = DeclarationLink - 1
        If IndexValue < 0 OrElse IndexValue >= ContractDeclarationCount OrElse _
           ContractDeclarations(IndexValue).SymbolId <> SymbolId Then Return 0
        If DeclarationIndex >= 0 Then Return 0
        DeclarationIndex = IndexValue
        DeclarationLink = ContractDeclarations(IndexValue).NextDeclaration
    Loop
    Return DeclarationIndex >= 0 AndAlso _
        ContractDeclarations(DeclarationIndex).StatementId = StatementId
End Function

Private Function ForRangeCopyUseSafe(ByVal TargetId As LongInt, _
    ByVal ArrayId As LongInt, ByVal HeaderRow As LongInt, _
    Bindings() As ForRangeCopyBinding, FirstBindings() As LongInt, _
    DestructiveStatements() As UByte, ReadBindings() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationCount, ReferenceCount
    Dim As LongInt BindingOrdinal = FirstBindings(TargetId)
    Do While BindingOrdinal > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Bindings(BindingOrdinal)
            Select Case Schema27Value(.RowIndex, 2)
            Case "declaration"
                DeclarationCount += 1
            Case "reference"
                ReferenceCount += 1
                If .RoleCode = 0 Then _
                    FailureText = "for-range-copy target access role is missing": Return 0
                If ReadBindings(BindingOrdinal) = 0 OrElse _
                   ForRangeCopyOwnedByHeader(.StatementRow, HeaderRow, WorkLeft) = 0 Then Return 0
            Case Else
                Return 0
            End Select
            BindingOrdinal = .NextForSymbol
        End With
    Loop
    If DeclarationCount <> 1 OrElse ReferenceCount < 1 Then Return 0
    If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TargetId)), _
       "direct-source-write"), 4) <> "0" Then Return 0

    DeclarationCount = 0
    BindingOrdinal = FirstBindings(ArrayId)
    Do While BindingOrdinal > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Bindings(BindingOrdinal)
            Select Case Schema27Value(.RowIndex, 2)
            Case "declaration"
                DeclarationCount += 1
            Case "reference"
                If .RoleCode = 0 Then _
                    FailureText = "for-range-copy array access role is missing": Return 0
                If .RoleCode = FOR_RANGE_COPY_ACCESS_ADDRESS OrElse _
                   .RoleCode = FOR_RANGE_COPY_ACCESS_BYREF Then Return 0
                If ForRangeCopyOwnedByHeader(.StatementRow, HeaderRow, WorkLeft) Then
                    If .RoleCode <> FOR_RANGE_COPY_ACCESS_READ OrElse _
                       (.StatementRow > 0 AndAlso _
                        .StatementRow <= UBound(DestructiveStatements) AndAlso _
                        DestructiveStatements(.StatementRow)) Then Return 0
                End If
            Case Else
                Return 0
            End Select
            BindingOrdinal = .NextForSymbol
        End With
    Loop
    Return (DeclarationCount = IIf(ForRangeCopyFormalArray(ArrayId), 0, 1))
End Function

' -------------------------------------------------------------------------
' Atomic diagnostic pass
' -------------------------------------------------------------------------

Sub RunForRangeCopyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(FOR_RANGE_COPY_RULE, FOR_RANGE_COPY_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: for-range-copy compiler facts are unavailable for " + RootPath
        Exit Sub
    End If
    Dim As String Capabilities(0 To 10) = {"aggregate-field-order", _
        "array-bound-query-inputs", "array-subscript-inputs", _
        "assignment-initializers", "bound-expression-symbols", _
        "direct-source-writes", "for-counter-identities", _
        "scalar-for-bound-inputs", "scalar-for-selected-steps", _
        "source-assignment-inputs", "source-access-roles"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        For CapabilityIndex As Integer = 0 To UBound(Capabilities)
            Dim As String Coverage = Schema27Value(Schema27Find( _
                "CAP", ModuleText, Capabilities(CapabilityIndex)), 3)
            If (Capabilities(CapabilityIndex) = "source-access-roles" AndAlso _
                Schema20Choice(Coverage, "|partial|available|") = 0) OrElse _
               (Capabilities(CapabilityIndex) <> "source-access-roles" AndAlso _
                Coverage <> "available") Then
                RecordAnalysisFailure "fb-linter: for-range-copy source contracts are incomplete for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = 16 * SCHEMA27_ROW_LIMIT
    Dim As String FailureText
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated(), OneDimension(), UnsafeLoops(), Escapes()
    Dim As LongInt OriginHeads(), NextOrigins(), HeaderCounters(), Aliases()
    Dim As UByte HeaderCounterCounts()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), _
        OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then FailureText = "for-range-copy expression provenance budget exceeded"
    If Len(FailureText) = 0 AndAlso ForRangeCopyIndexArrays( _
       OneDimension(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "for-range-copy array index budget exceeded"

    Dim As ForRangeCopyBinding Bindings()
    Dim As LongInt FirstBindings(), BindingCount
    If Len(FailureText) = 0 AndAlso ForRangeCopyIndexBindings(Bindings(), _
       FirstBindings(), BindingCount, WorkLeft, FailureText) = 0 AndAlso _
       Len(FailureText) = 0 Then FailureText = "for-range-copy binding budget exceeded"
    If Len(FailureText) = 0 AndAlso ForRangeCopyIndexHeaders(HeaderCounters(), _
       HeaderCounterCounts(), WorkLeft, FailureText) = 0 AndAlso _
       Len(FailureText) = 0 Then FailureText = "for-range-copy header budget exceeded"
    Dim As UByte DestructiveStatements()
    If Len(FailureText) = 0 AndAlso ForRangeCopyIndexDestructiveStatements( _
       DestructiveStatements(), WorkLeft, FailureText) = 0 AndAlso _
       Len(FailureText) = 0 Then _
        FailureText = "for-range-copy destructive statement budget exceeded"
    If Len(FailureText) = 0 Then
        ArrayLoopIndex HeaderCounters(), UnsafeLoops(), Escapes(), Aliases(), WorkLeft
        If WorkLeft < 0 Then FailureText = "for-range-copy loop safety budget exceeded"
    End If

    Dim As LongInt Bound = UBound(ContractSymbols)
    Dim As UByte CopyTypeStates()
    ReDim CopyTypeStates(0 To Bound)
    Dim As Long CandidateArrays(), CandidateHeaders(), CandidateStatements(), _
        CandidateExpressions(), CandidateCounters()
    Dim As UByte CandidateUnsafe()
    ReDim CandidateArrays(0 To Bound), CandidateHeaders(0 To Bound)
    ReDim CandidateStatements(0 To Bound), CandidateExpressions(0 To Bound)
    ReDim CandidateCounters(0 To Bound), CandidateUnsafe(0 To Bound)

    Dim As LongInt InitializerExpressions(), InitializerStatements()
    If NativeCopyInitializers(InitializerExpressions(), InitializerStatements(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For TargetId As LongInt = 1 To Bound
        If Len(FailureText) > 0 Then Exit For
        Dim As LongInt ExpressionRow = InitializerExpressions(TargetId)
        If ExpressionRow < 1 Then Continue For
        Dim As LongInt StatementRow = InitializerStatements(TargetId)
        Dim As LongInt StatementId = Schema27Number(StatementRow, 1)
        Dim As LongInt ArrayId, CounterId
        If TargetId > 0 AndAlso StatementRow > 0 AndAlso _
           Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 2) = "declaration" AndAlso _
           ForRangeCopyElement(ExpressionRow, OriginHeads(), NextOrigins(), _
               Unevaluated(), ArrayId, CounterId, WorkLeft) AndAlso _
           ForRangeCopyTargetLocal(TargetId) AndAlso _
           ForRangeCopySourceArray(ArrayId, OneDimension()) AndAlso _
           ForRangeCopyTypeEligible(TargetId, ArrayId, CopyTypeStates(), WorkLeft, FailureText) AndAlso _
           ForRangeCopySourceOutlivesTarget(ArrayId, TargetId, WorkLeft) Then
            Dim As LongInt TargetProcedure = ForRangeCopyOwnerProcedure(TargetId, WorkLeft)
            Dim As LongInt ArrayProcedure = ForRangeCopyOwnerProcedure(ArrayId, WorkLeft)
            Dim As LongInt HeaderRow = ForRangeCopyHeader(StatementRow, CounterId, _
                HeaderCounters(), HeaderCounterCounts(), WorkLeft)
            If TargetProcedure > 0 AndAlso TargetProcedure = ArrayProcedure AndAlso _
               ContractSymbols(TargetProcedure).BodyHasOpaqueCode = 0 AndAlso _
               HeaderRow > 0 AndAlso ForRangeCopyTraversal(CounterId, HeaderRow, _
                ArrayId, OriginHeads(), NextOrigins(), UnsafeLoops(), Escapes(), WorkLeft) Then
                If CandidateArrays(TargetId) <> 0 AndAlso _
                   (CandidateArrays(TargetId) <> ArrayId OrElse _
                    CandidateStatements(TargetId) <> StatementId) Then
                    CandidateUnsafe(TargetId) = 1
                ElseIf CandidateArrays(TargetId) = 0 Then
                    CandidateArrays(TargetId) = CLng(ArrayId)
                    CandidateHeaders(TargetId) = CLng(HeaderRow)
                    CandidateStatements(TargetId) = CLng(StatementId)
                    CandidateExpressions(TargetId) = CLng(Schema27Number(ExpressionRow, 1))
                    CandidateCounters(TargetId) = CLng(CounterId)
                End If
            End If
        End If
    Next TargetId

    Dim As UByte AccessCandidates(), ReadBindings(), NativeUnsafe()
    ReDim AccessCandidates(0 To Bound)
    For TargetId As LongInt = 1 To Bound
        If CandidateArrays(TargetId) > 0 Then AccessCandidates(TargetId) = 1
    Next TargetId
    If Len(FailureText) = 0 AndAlso NativeCopyReadAccess(AccessCandidates(), ReadBindings(), _
       NativeUnsafe(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "for-range-copy native use index is incomplete"

    Dim As ForRangeCopyFinding Findings(0 To FOR_RANGE_COPY_FINDING_LIMIT - 1)
    Dim As LongInt FindingCount
    If Len(FailureText) = 0 Then
        For TargetId As LongInt = 1 To Bound
            If CandidateArrays(TargetId) = 0 OrElse CandidateUnsafe(TargetId) OrElse NativeUnsafe(TargetId) Then Continue For
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt ArrayId = CandidateArrays(TargetId)
            Dim As LongInt DeclarationIndex
            If ForRangeCopyDeclaration(TargetId, CandidateStatements(TargetId), _
               DeclarationIndex, WorkLeft) = 0 OrElse _
               ForRangeCopyUseSafe(TargetId, ArrayId, CandidateHeaders(TargetId), _
                   Bindings(), FirstBindings(), DestructiveStatements(), ReadBindings(), _
                   WorkLeft, FailureText) = 0 Then Continue For
            Dim As LongInt BindingOrdinal = ContractDeclarations(DeclarationIndex).BindingOrdinal
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", _
                LTrim(Str(BindingOrdinal)), "range")
            If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" OrElse _
               Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") > 0 OrElse _
               Schema27Find("MR", "statement", LTrim(Str(CandidateStatements(TargetId))), "start") > 0 OrElse _
               Schema27Find("MR", "expression", LTrim(Str(CandidateExpressions(TargetId))), "start") > 0 Then Continue For
            If FindingCount >= FOR_RANGE_COPY_FINDING_LIMIT Then _
                FailureText = "for-range-copy finding limit exceeded": Exit For
            With Findings(FindingCount)
                .Path = ContractDeclarations(DeclarationIndex).SourcePath
                .LineNumber = ContractDeclarations(DeclarationIndex).LineNumber
                .ColumnNumber = ContractDeclarations(DeclarationIndex).StartColumn + 1
                .TargetName = ContractSymbols(TargetId).NameText
                .ArrayName = ContractSymbols(ArrayId).NameText
            End With
            FindingCount += 1
        Next TargetId
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "for-range-copy work budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            Dim As String MessageText = "loop-local '" + .TargetName + _
                "' copies an element of '" + .ArrayName + _
                "' on each iteration but is only read; review a readonly alias while preserving copy and lifetime effects."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                FOR_RANGE_COPY_RULE, MessageText, FOR_RANGE_COPY_CATEGORY
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_for_range_copy_rules.bi
