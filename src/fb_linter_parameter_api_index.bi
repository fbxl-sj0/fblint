' Project: fb-linter
' File: fb_linter_parameter_api_index.bi
' Purpose: Index compiler-owned procedure interfaces for API policies.
' Responsibilities: Canonical slots, adjacent types, defaults and report sites.
' This file intentionally does NOT parse signatures or resolve names from text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_API_INDEX_BI
#Define FB_LINTER_PARAMETER_API_INDEX_BI

Type ParameterApiIndex
    Owners(Any) As LongInt
    Slots(Any) As LongInt
    Following(Any) As LongInt
    Declarations(Any) As LongInt
    BooleanDefaults(Any) As UByte
End Type

Private Function ParameterApiProcedure(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            .OriginText = "source" AndAlso .ProcedureKind <> "procedure-pointer" AndAlso _
            Len(.ProcedureKind) > 0 AndAlso (.StatusFlags And DECLARATION_BUDGET_SYNTHETIC_ROUTINE) = 0)
    End With
End Function

Private Function ParameterApiBooleanPolicy(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        Return ((.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) = 0 AndAlso _
            (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
             FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
             FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) = 0)
    End With
End Function

Private Function ParameterApiCanonical(ByVal SymbolId As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return ContractSymbols(SymbolId).CanonicalId
End Function

Private Function IndexParameterApis(ByRef Context As ParameterApiIndex, ByVal CheckDefaults As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal IncludeSignatures As Integer = 0) As Integer
    Dim As LongInt SymbolBound = UBound(ContractSymbols)
    If SymbolBound < 0 OrElse SymbolBound > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES OrElse ContractParameterCount < 0 OrElse _
       ContractParameterCount > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES OrElse ContractParameterCount > UBound(ContractParameters) + 1 Then
        FailureText = "API interface identity budget exceeded": Return 0
    End If
    ReDim Context.Owners(0 To SymbolBound): ReDim Context.Slots(0 To SymbolBound)
    ReDim Context.Declarations(0 To SymbolBound): ReDim Context.BooleanDefaults(0 To SymbolBound)
    ReDim Context.Following(0 To ContractParameterCount)
    Dim As LongInt Ordinals()
    For ProcedureId As LongInt = 1 To SymbolBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API procedure work budget exceeded": Return 0
        If ParameterApiProcedure(ProcedureId) = 0 Then
            ' Virtual ARG nodes name the compiler's pointer signature slots.
            ' Call consumers also index those interfaces, while declaration
            ' policies keep their existing source-procedure boundary.
            If IncludeSignatures = 0 OrElse ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               ContractSymbols(ProcedureId).ProcedureKind <> "procedure-pointer" Then Continue For
        End If
        Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
        If Count < 0 OrElse Count > ContractParameterCount OrElse Count > WorkLeft Then
            FailureText = "API formal count exceeds retained slots or work budget": Return 0
        End If
        WorkLeft -= Count
        ReDim Ordinals(0 To Count)
        Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter, SeenCount
        Do While Slot > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Slot > ContractParameterCount OrElse SeenCount >= Count Then
                FailureText = "API formal chain is incomplete or exceeds work budget": Return 0
            End If
            With ContractParameters(Slot - 1)
                If .Ordinal < 0 OrElse .Ordinal >= Count OrElse .SymbolId < 1 OrElse .SymbolId > SymbolBound Then
                    FailureText = "API formal identity or ordinal is invalid": Return 0
                End If
                If Ordinals(.Ordinal) > 0 OrElse Context.Owners(.SymbolId) > 0 Then
                    FailureText = "API formal identity or ordinal is repeated": Return 0
                End If
                If ContractSymbols(.SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
                   Schema20Choice(.ModeText, "|byval|byref|bydesc|vararg|") = 0 Then
                    FailureText = "API accepted formal type or mode is unavailable": Return 0
                End If
                Ordinals(.Ordinal) = Slot: Context.Owners(.SymbolId) = ProcedureId
                Context.Slots(.SymbolId) = Slot
                SeenCount += 1: Slot = .NextParameter
            End With
        Loop
        If SeenCount <> Count Then FailureText = "API signature lacks an accepted formal slot": Return 0
        For Ordinal As LongInt = 0 To Count - 2
            Context.Following(Ordinals(Ordinal)) = Ordinals(Ordinal + 1)
        Next Ordinal
    Next ProcedureId

    ' DCL records name an original parser occurrence. Canonical merging does
    ' not turn its prototype coordinates into a guessed definition signature.
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API declaration work budget exceeded": Return 0
        Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
        If SymbolId > 0 Then
            Select Case Schema27Value(RowIndex, 3)
            Case "parameter-definition", "procedure-definition"
                Context.Declarations(SymbolId) = RowIndex
            Case "parameter-prototype", "procedure-prototype"
                If Context.Declarations(SymbolId) = 0 Then Context.Declarations(SymbolId) = RowIndex
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CheckDefaults = 0 Then Return -1
    Dim As UByte DefaultInputs()
    ReDim DefaultInputs(0 To SymbolBound)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API default-input work budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "formal-default-expression" Then
            Dim As LongInt ParameterId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If ParameterId < 1 OrElse ParameterId > SymbolBound OrElse ExpressionRow = 0 Then
                FailureText = "API original default input is unavailable": Return 0
            End If
            Dim As LongInt ParameterSlot = Context.Slots(ParameterId)
            ' Procedure-pointer signatures are intentionally outside this API
            ' policy. Their own optional inputs remain valid compiler metadata.
            If ParameterSlot > 0 Then
                DefaultInputs(ParameterId) = 1
                If ContractParameters(ParameterSlot - 1).OptionalFlag = 0 OrElse _
                   ContractParameters(ParameterSlot - 1).ModeText = "vararg" OrElse _
                   ContractSymbols(ParameterId).DefaultNodeId = 0 Then
                    FailureText = "API original default disagrees with accepted optional slot": Return 0
                End If
                If (Schema27Number(ExpressionRow, 12) And &H1FF) = 1 Then Context.BooleanDefaults(ParameterId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ParameterId As LongInt = 1 To SymbolBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API optional-slot closure exceeds work budget": Return 0
        Dim As LongInt ParameterSlot = Context.Slots(ParameterId)
        If ParameterSlot > 0 Then
            If ContractParameters(ParameterSlot - 1).OptionalFlag AndAlso DefaultInputs(ParameterId) = 0 Then
                FailureText = "API optional slot lacks its original default input": Return 0
            End If
        End If
    Next ParameterId
    Return -1
End Function

Private Function ParameterApiSameType(ByVal LeftSlot As LongInt, ByVal RightSlot As LongInt) As Integer
    With ContractParameters(LeftSlot - 1)
        If .ModeText = "vararg" OrElse .ModeText <> ContractParameters(RightSlot - 1).ModeText OrElse _
           .DescriptorRank <> ContractParameters(RightSlot - 1).DescriptorRank Then Return 0
        Dim As LongInt LeftId = .SymbolId, RightId = ContractParameters(RightSlot - 1).SymbolId
        With ContractSymbols(LeftId)
            ' FBC datatype 18 is fixed String storage, whose capacity is part
            ' of its value representation rather than a scalar argument type.
            If (.DataTypeId And &H1FF) = 18 Then Return 0
            Return (.DataTypeId = ContractSymbols(RightId).DataTypeId AndAlso _
                .SubTypeId = ContractSymbols(RightId).SubTypeId AndAlso _
                .ElementBytes = ContractSymbols(RightId).ElementBytes)
        End With
    End With
End Function

Private Function ParameterApiAnyPointer(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        ' VOID is datatype zero. The pointer depth and qualifier bits are
        ' separate; Any Ptr Ptr remains an untyped pointer interface.
        Return ((.DataTypeId And &H1F) = 0 AndAlso _
            (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 AndAlso .SubTypeId = 0)
    End With
End Function

Private Function ParameterApiName(ByVal SymbolId As LongInt, ByVal Ordinal As LongInt) As String
    With ContractSymbols(SymbolId)
        If .HasDeclaredParameterName Then
            If Len(.DeclaredParameterName) Then Return .DeclaredParameterName
        ElseIf Len(.NameText) Then
            Return .NameText
        End If
    End With
    Return "argument " + LTrim(Str(Ordinal + 1))
End Function

Private Function ParameterApiSite(ByRef RootPath As String, ByRef Context As ParameterApiIndex, _
    ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationRow = Context.Declarations(SymbolId)
    If DeclarationRow = 0 Then DeclarationRow = Context.Declarations(ProcedureId)
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(DeclarationRow, 1), "range")
    Site.Path = RootPath: Site.LineNumber = 0: Site.ColumnNumber = 1
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value( _
        Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "API declaration reporting coordinates are invalid": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

#EndIf
' end of fb_linter_parameter_api_index.bi
