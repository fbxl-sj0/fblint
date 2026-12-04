' Project: fb-linter
' File: fb_linter_method_rules.bi
' Purpose: Diagnose statically dispatched method hiding from compiler contracts.
' Responsibilities: Callable shapes, ancestry, exact sites and bounded indexing.
' This file intentionally does NOT parse signatures, infer virtual overrides,
' resolve overload calls or automatically change an object's ABI.
'
' Contract metadata belongs to one accepted root. All indexes below are local
' to that root; no symbol identity survives another compiler model.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_METHOD_RULES_BI
#Define FB_LINTER_METHOD_RULES_BI

' FBC symb.bi: CONST qualifies the receiver independently of parameter types.
Const METHOD_SYMBOL_ATTRIB_CONST As LongInt = &H00000800
Const METHOD_HASH_SIZE As Integer = 8191
' Bound repeated ancestor/overload work even for generated adversarial inputs.
Const METHOD_MAX_SIGNATURE_WORK As LongInt = 500000

' -------------------------------------------------------------------------
' Compiler signature shapes and indexed parameter slots
' -------------------------------------------------------------------------

Function MethodIsNamedMember(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt OwnerId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        OwnerId = .OwnerId
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "source" OrElse OwnerId < 1 OrElse _
           OwnerId > UBound(ContractSymbols) Then Return 0
        Select Case .ProcedureKind
        Case "sub", "function", "property-get", "property-set", "operator"
        Case Else
            Return 0
        End Select
    End With
    Return (ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT)
End Function

Function MethodHashBucket(ByVal OwnerId As LongInt, ByVal MethodId As LongInt) As Integer
    Dim As LongInt HashValue = OwnerId Mod METHOD_HASH_SIZE
    With ContractSymbols(MethodId)
        For Position As Integer = 1 To Len(.NameText)
            HashValue = (HashValue * 33 + Asc(.NameText, Position)) Mod METHOD_HASH_SIZE
        Next Position
        For Position As Integer = 1 To Len(.OperatorText)
            HashValue = (HashValue * 33 + Asc(.OperatorText, Position)) Mod METHOD_HASH_SIZE
        Next Position
        HashValue = (HashValue * 33 + .ExplicitCount) Mod METHOD_HASH_SIZE
    End With
    Return CInt(HashValue)
End Function

Function MethodCallableShapesAgree(ByVal DerivedId As LongInt, ByVal BaseId As LongInt, _
    ParameterStarts() As LongInt, ParameterSlots() As LongInt, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt DerivedParameter, BaseParameter, DerivedType, BaseType
    Dim As LongInt DerivedSlot, BaseSlot
    Dim As String DerivedKind = ContractSymbols(DerivedId).ProcedureKind
    Dim As String BaseKind = ContractSymbols(BaseId).ProcedureKind

    With ContractSymbols(DerivedId)
        If .NameText <> ContractSymbols(BaseId).NameText OrElse _
           .OperatorText <> ContractSymbols(BaseId).OperatorText OrElse _
           .ExplicitCount <> ContractSymbols(BaseId).ExplicitCount OrElse _
           ((.Attributes Xor ContractSymbols(BaseId).Attributes) And METHOD_SYMBOL_ATTRIB_CONST) <> 0 Then Return 0
    End With
    ' Result types do not disambiguate ordinary calls. Property accessors and
    ' operators are distinct callable operations, even when their arity agrees.
    If DerivedKind <> BaseKind Then
        If (DerivedKind <> "sub" AndAlso DerivedKind <> "function") OrElse _
           (BaseKind <> "sub" AndAlso BaseKind <> "function") Then Return 0
    End If
    For Ordinal As LongInt = 0 To ContractSymbols(DerivedId).ExplicitCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        DerivedSlot = ParameterSlots(ParameterStarts(DerivedId) + Ordinal) - 1
        BaseSlot = ParameterSlots(ParameterStarts(BaseId) + Ordinal) - 1
        If DerivedSlot < 0 OrElse BaseSlot < 0 Then Return 0
        DerivedParameter = ContractParameters(DerivedSlot).SymbolId
        BaseParameter = ContractParameters(BaseSlot).SymbolId
        If ContractSymbols(DerivedParameter).SubTypeId <> ContractSymbols(BaseParameter).SubTypeId Then Return 0
        With ContractParameters(DerivedSlot)
            If .ModeText = "vararg" OrElse ContractParameters(BaseSlot).ModeText = "vararg" Then
                If .ModeText <> ContractParameters(BaseSlot).ModeText Then Return 0
                Continue For
            End If
            If (.ModeText = "bydesc") <> (ContractParameters(BaseSlot).ModeText = "bydesc") Then Return 0
            If .ModeText = "bydesc" Then
                ' FBC permits overloads by known array rank, but an unknown
                ' rank overlaps every descriptor of the same element type.
                If .DescriptorRank > 0 AndAlso ContractParameters(BaseSlot).DescriptorRank > 0 AndAlso _
                   .DescriptorRank <> ContractParameters(BaseSlot).DescriptorRank Then Return 0
            End If
            DerivedType = ContractSymbols(DerivedParameter).DataTypeId
            BaseType = ContractSymbols(BaseParameter).DataTypeId
            ' As in FBC's overload check, BYVAL versus BYREF alone cannot
            ' distinguish scalar overloads. Two BYREF parameters can differ
            ' by constness; otherwise discard only the outer const qualifier.
            If .ModeText <> "byref" OrElse ContractParameters(BaseSlot).ModeText <> "byref" Then
                DerivedType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
                BaseType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
            End If
        End With
        If DerivedType <> BaseType Then Return 0
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Physical declaration sites, including decoded source and macro ownership
' -------------------------------------------------------------------------

Function ContractSourceNameAt(ByRef SourcePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, ByRef NameText As String) As Integer
    Dim As LongInt CacheIndex, Position = 1, ColumnNumber = 0, StartByte = 0
    Dim As Integer ByteLength
    Dim As UInteger CodePoint
    Dim As String SourceLine

    NameText = ""
    CacheIndex = SourceCacheLoad(SourcePath) - 1
    If CacheIndex < 0 Then Return 0
    If SourceCacheFiles(CacheIndex).HasWideEncoding Then
        If Len(SourceCacheFiles(CacheIndex).UnicodeError) <> 0 OrElse _
           LineNumber < 1 OrElse LineNumber > SourceCacheFiles(CacheIndex).UnicodeLineCount Then Return 0
        SourceLine = SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + LineNumber - 1)
    Else
        If LineNumber < 1 OrElse LineNumber > SourceCacheFiles(CacheIndex).LineCount Then Return 0
        SourceLine = SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + LineNumber - 1)
    End If
    Do While Position <= Len(SourceLine)
        If ColumnNumber = StartColumn Then StartByte = Position
        If ColumnNumber = EndColumn Then Exit Do
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then Return 0
        ColumnNumber += 1
        If SizeOf(WString) = 2 AndAlso CodePoint > &HFFFF Then ColumnNumber += 1
        Position += ByteLength
    Loop
    If StartByte < 1 OrElse ColumnNumber <> EndColumn Then Return 0
    NameText = UCase(Mid(SourceLine, StartByte, Position - StartByte))
    Return (Len(NameText) > 0)
End Function

Function MethodDeclarationName(ByVal DeclarationIndex As LongInt, ByRef NameText As String) As Integer
    If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then Return 0
    With ContractDeclarations(DeclarationIndex)
        Return ContractSourceNameAt(.SourcePath, .LineNumber, .StartColumn, .EndColumn, NameText)
    End With
End Function

Function MethodFirstDeclaration(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt EntryIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    Dim As LongInt Visited = 0, ResultIndex = -1
    Dim As String WrittenName
    Do While EntryIndex >= 0
        If EntryIndex >= ContractDeclarationCount Then Return -1
        Visited += 1
        If Visited > ContractDeclarationCount Then Return -1
        If MethodDeclarationName(EntryIndex, WrittenName) AndAlso _
           WrittenName = ContractSymbols(SymbolId).NameText Then ResultIndex = EntryIndex
        EntryIndex = ContractDeclarations(EntryIndex).NextDeclaration - 1
    Loop
    Return ResultIndex
End Function

Sub MethodReportShadow(ByRef RootPath As String, ByVal DerivedId As LongInt, ByVal BaseId As LongInt, _
    ParameterStarts() As LongInt, ParameterSlots() As LongInt)

    Dim As LongInt DeclarationIndex = MethodFirstDeclaration(DerivedId)
    Dim As LongInt OwnerId = ContractSymbols(DerivedId).OwnerId
    Dim As LongInt BaseOwner = ContractSymbols(BaseId).OwnerId
    Dim As LongInt SlotIndex, ParameterId
    Dim As String MethodName = ContractSymbols(DerivedId).NameText
    Dim As String SignatureText, MessageText

    If ContractSymbols(DerivedId).ProcedureKind = "operator" Then _
        MethodName = "operator " + ContractSymbols(DerivedId).OperatorText
    For Ordinal As LongInt = 0 To ContractSymbols(DerivedId).ExplicitCount - 1
        SlotIndex = ParameterSlots(ParameterStarts(DerivedId) + Ordinal) - 1
        If SlotIndex < 0 Then Exit Sub
        ParameterId = ContractParameters(SlotIndex).SymbolId
        If Ordinal > 0 Then SignatureText += ", "
        If ContractParameters(SlotIndex).ModeText = "vararg" Then
            SignatureText += "..."
        Else
            SignatureText += ContractParameters(SlotIndex).ModeText + " " + ContractSymbols(ParameterId).TypeText
        End If
        If ContractParameters(SlotIndex).ModeText = "bydesc" Then _
            SignatureText += " rank " + LTrim(Str(ContractParameters(SlotIndex).DescriptorRank))
    Next Ordinal
    MessageText = ContractSymbols(OwnerId).NameText + "." + MethodName + "(" + SignatureText + _
        ") hides the accessible nonvirtual method in " + ContractSymbols(BaseOwner).NameText + _
        "; calls through the base type still select its implementation."
    If DeclarationIndex < 0 Then
        ' Operators and macro-generated methods may lack a written name
        ' binding. A compiler-bound owning TYPE is still an honest source site.
        DeclarationIndex = MethodFirstDeclaration(OwnerId)
        If DeclarationIndex >= 0 Then MessageText += " The finding is anchored to its owning type."
    End If
    If DeclarationIndex >= 0 Then
        ContractReport RootPath, DeclarationIndex, "FBL-METH-003", "method", MessageText
    Else
        ' A wholly expanded type has no editable token. Preserve the proven
        ' root-module finding without inventing a precise declaration range.
        MessageText += " The compiler supplied no physical declaration range."
        ContractReportAt RootPath, RootPath, 0, 0, "FBL-METH-003", "method", MessageText
    End If
End Sub

' -------------------------------------------------------------------------
' Root-local ancestry and signature indexes
' -------------------------------------------------------------------------

Sub MethodCheckShadowing(ByRef RootPath As String)
    Dim As LongInt Heads(0 To METHOD_HASH_SIZE - 1)
    Dim As LongInt NextMethods(), ParameterStarts(), ParameterSlots()
    Dim As LongInt SymbolId, OwnerId, BaseOwner, CandidateId, EntryIndex, SlotOffset = 0
    Dim As LongInt WorkLeft = METHOD_MAX_SIGNATURE_WORK, Visits
    Dim As Integer Bucket, InvalidIndex = 0

    ReDim NextMethods(0 To UBound(ContractSymbols)) As LongInt
    ReDim ParameterStarts(0 To UBound(ContractSymbols)) As LongInt
    ReDim ParameterSlots(0 To ContractParameterCount) As LongInt
    For SymbolId = 1 To UBound(ContractSymbols)
        If MethodIsNamedMember(SymbolId) = 0 Then Continue For
        ParameterStarts(SymbolId) = SlotOffset
        If SlotOffset + ContractSymbols(SymbolId).ExplicitCount > ContractParameterCount Then
            InvalidIndex = -1
            Exit For
        End If
        EntryIndex = ContractSymbols(SymbolId).FirstParameter - 1
        Visits = 0
        Do While EntryIndex >= 0
            Visits += 1
            If EntryIndex >= ContractParameterCount OrElse Visits > ContractParameterCount Then
                InvalidIndex = -1
                Exit Do
            End If
            With ContractParameters(EntryIndex)
                If .Ordinal < 0 OrElse .Ordinal >= ContractSymbols(SymbolId).ExplicitCount Then
                    InvalidIndex = -1
                    Exit Do
                End If
                ParameterSlots(SlotOffset + .Ordinal) = EntryIndex + 1
                EntryIndex = .NextParameter - 1
            End With
        Loop
        If InvalidIndex Then Exit For
        For Ordinal As LongInt = 0 To ContractSymbols(SymbolId).ExplicitCount - 1
            If ParameterSlots(SlotOffset + Ordinal) = 0 Then InvalidIndex = -1
        Next Ordinal
        If InvalidIndex Then Exit For
        SlotOffset += ContractSymbols(SymbolId).ExplicitCount
        Bucket = MethodHashBucket(ContractSymbols(SymbolId).OwnerId, SymbolId)
        NextMethods(SymbolId) = Heads(Bucket)
        Heads(Bucket) = SymbolId
    Next SymbolId
    If InvalidIndex Then
        RecordAnalysisFailure "fb-linter: incomplete method-signature index for " + RootPath
        Exit Sub
    End If
    For SymbolId = 1 To UBound(ContractSymbols)
        If MethodIsNamedMember(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            If .VisibilityText = "private" OrElse .OverrideId <> 0 OrElse _
               (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 Then Continue For
            OwnerId = .OwnerId
        End With
        BaseOwner = ContractSymbols(OwnerId).BaseTypeId
        Do While BaseOwner > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse BaseOwner > UBound(ContractSymbols) Then Exit Do
            Bucket = MethodHashBucket(BaseOwner, SymbolId)
            CandidateId = Heads(Bucket)
            Do While CandidateId > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                With ContractSymbols(CandidateId)
                    If .OwnerId = BaseOwner AndAlso .VisibilityText <> "private" AndAlso _
                       .VirtualSlot = 0 AndAlso (.ProcedureAttributes And _
                       (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) = 0 Then
                        If MethodCallableShapesAgree(SymbolId, CandidateId, ParameterStarts(), ParameterSlots(), WorkLeft) Then
                            MethodReportShadow RootPath, SymbolId, CandidateId, ParameterStarts(), ParameterSlots()
                            Exit Do
                        End If
                    End If
                End With
                CandidateId = NextMethods(CandidateId)
            Loop
            If CandidateId > 0 OrElse WorkLeft < 0 Then Exit Do
            BaseOwner = ContractSymbols(BaseOwner).BaseTypeId
        Loop
        If WorkLeft < 0 Then Exit For
    Next SymbolId
    If WorkLeft < 0 Then RecordAnalysisFailure _
        "fb-linter: method-signature work limit exceeded for " + RootPath
End Sub

#EndIf
' end of fb_linter_method_rules.bi
