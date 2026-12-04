' Project: fb-linter semantic model reader
' File: fb_linter_semantic_schema20.bi
' Purpose: Validate the completed metadata and identity graph in schema 20.
' Responsibilities: Check records, references, snapshots and completion totals.
' This file intentionally does NOT infer program behavior or launch compilers.
'
' The record contract and independent reference reader are maintained in FBC's
' doc/compiler-semantic-model.md and tests/semantic-sidecar/sidecar.py. Full
' models must pass this validation before older rule consumers receive facts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_SCHEMA20_BI
#Define FB_LINTER_SEMANTIC_SCHEMA20_BI

Type Schema20Identity
    Seen As Integer
    Referenced As Integer
    ClassId As Integer
    HasMetadata As Integer
    HasSignature As Integer
    HasLayout As Integer
    HasConstant As Integer
    HasNodeKind As Integer
    ChildEdges As Integer
    CanonicalId As LongInt
    LexicalOwner As LongInt
    ExplicitCount As LongInt
    OptionalCount As LongInt
    FirstParameter As LongInt
End Type

Type Schema20Parameter
    ProcedureId As LongInt
    ParameterId As LongInt
    VariableId As LongInt
    Ordinal As LongInt
    OptionalFlag As Integer
    InstanceFlag As Integer
    NextIndex As LongInt
End Type

Function Schema20Choice(ByRef ValueText As String, ByRef Choices As String) As Integer
    ' The separators delimit alternatives, not combinations of alternatives.
    If Len(ValueText) = 0 OrElse InStr(ValueText, "|") <> 0 Then Return 0
    Return (InStr(Choices, "|" + ValueText + "|") > 0)
End Function

Function Schema20Decimal(ByRef ValueText As String, ByVal SignedValue As Integer) As Integer
    Dim As Integer Position
    Dim As Integer CharacterCode
    Dim As UByte Ptr ValueBytes

    If Len(ValueText) = 0 Then Return 0
    ValueBytes = StrPtr(ValueText)
    If SignedValue <> 0 AndAlso ValueBytes[0] = Asc("-") Then Position += 1
    If Position >= Len(ValueText) Then Return 0
    If ValueBytes[Position] = Asc("0") AndAlso Position < Len(ValueText) - 1 Then Return 0
    Do While Position < Len(ValueText)
        CharacterCode = ValueBytes[Position]
        If CharacterCode < Asc("0") OrElse CharacterCode > Asc("9") Then Return 0
        Position += 1
    Loop
    Return -1
End Function

Function Schema20Hex(ByRef ValueText As String, ByVal UnitWidth As Integer) As Integer
    Dim As Integer Position
    Dim As Integer CharacterCode

    If UnitWidth < 1 OrElse Len(ValueText) Mod UnitWidth <> 0 Then Return 0
    For Position = 1 To Len(ValueText)
        CharacterCode = Asc(ValueText, Position)
        If (CharacterCode < Asc("0") OrElse CharacterCode > Asc("9")) AndAlso _
           (CharacterCode < Asc("A") OrElse CharacterCode > Asc("F")) Then Return 0
    Next Position
    Return -1
End Function

Function Schema20Flag(ByRef ValueText As String) As Integer
    Return (ValueText = "0" OrElse ValueText = "1")
End Function

Function Schema20Domain(ByRef DomainText As String) As Integer
    Select Case DomainText
    Case "symbol": Return 0
    Case "node": Return 1
    Case "expression": Return 2
    End Select
    Return -1
End Function

Function Schema20IdentityCapacity(ByVal IdentityId As LongInt, _
    Identities() As Schema20Identity) As Integer

    Dim As LongInt NewUpperBound = UBound(Identities, 1)

    If IdentityId < 1 OrElse IdentityId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then Return 0
    If IdentityId <= NewUpperBound Then Return -1
    If NewUpperBound < 63 Then NewUpperBound = 63
    Do While NewUpperBound < IdentityId
        If NewUpperBound >= FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES \ 2 Then
            NewUpperBound = FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
        Else
            NewUpperBound = NewUpperBound * 2 + 1
        End If
    Loop
    ReDim Preserve Identities(0 To NewUpperBound, 0 To 2) As Schema20Identity
    Return -1
End Function

Function Schema20Reference(ByRef DomainText As String, ByRef ValueText As String, _
    ByVal Nullable As Integer, Identities() As Schema20Identity) As Integer

    Dim As Integer DomainId
    Dim As LongInt IdentityId
    Dim As LongInt IdentityLimit

    DomainId = Schema20Domain(DomainText)
    If DomainId < 0 Then Return 0
    IdentityLimit = FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
    If DomainId = 0 Then IdentityLimit = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
    If DomainId < 0 OrElse Schema20Decimal(ValueText, 0) = 0 OrElse _
       FblintParseSemanticInteger(ValueText, IdentityId) = 0 OrElse _
       IdentityId > IdentityLimit Then Return 0
    If IdentityId = 0 Then Return Nullable
    If Schema20IdentityCapacity(IdentityId, Identities()) = 0 Then Return 0
    Identities(IdentityId, DomainId).Referenced = -1
    Return -1
End Function

Function Schema20Range(Fields() As String, ByVal PathField As Integer) As Integer
    Dim As LongInt StartLine
    Dim As LongInt EndLine
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn

    If Len(Fields(PathField)) = 0 OrElse _
       FblintParseSemanticInteger(Fields(PathField + 1), StartLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(PathField + 2), StartColumn) = 0 OrElse _
       FblintParseSemanticInteger(Fields(PathField + 3), EndLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(PathField + 4), EndColumn) = 0 OrElse _
       StartLine < 1 OrElse EndLine < StartLine OrElse _
       (StartLine = EndLine AndAlso EndColumn <= StartColumn) Then Return 0
    Return -1
End Function

Function Schema20ClassId(ByRef ClassText As String) As Integer
    Dim As String ClassNames = "variable|constant|procedure|parameter|define|keyword|" + _
        "label|namespace|enum|type|class|field|typedef|forward-type|scope|reserved|namespace-import"
    Dim As Integer Position = 1
    Dim As Integer NextPosition
    Dim As Integer ClassId = 1

    If ClassText = "union" Then Return 10
    Do
        NextPosition = InStr(Position, ClassNames, "|")
        If NextPosition = 0 Then NextPosition = Len(ClassNames) + 1
        If Mid(ClassNames, Position, NextPosition - Position) = ClassText Then Return ClassId
        Position = NextPosition + 1
        ClassId += 1
    Loop While Position <= Len(ClassNames)
    Return 0
End Function

Function Schema20Shape(ByRef TagText As String, ByVal SchemaVersion As String = "20") As Integer
    Select Case TagText
    Case "FBCSEM", "R": Return 3
    Case "M", "D": Return 2
    Case "S", "I", "U": Return 12
    Case "B", "P", "G": Return 9
    Case "V", "C", "K", "J", "Z": Return 5
    Case "N", "F", "END": Return 13
    Case "E": Return 16
    Case "T": Return 19
    Case "A", "H", "Y": Return 7
    Case "O", "Q": Return 10
    End Select
    If SchemaVersion <> "27" Then Return 0
    Select Case TagText
    Case "ASM", "MT", "CE": Return 6
    Case "DCL", "PPT", "ME", "ML", "EX": Return 13
    Case "CTX", "SRE", "NP", "ACC", "SOP": Return 3
    Case "OPT", "MR", "PH", "EV": Return 5
    Case "USE", "ORIG", "OWN", "CAP", "CB", "CN", "CL", "COM": Return 4
    Case "FILE": Return 7
    Case "SRC", "PPB", "BLK": Return 14
    Case "INC", "LOC", "MA", "DI": Return 12
    Case "MAP", "PPD", "NT": Return 11
    Case "PPE", "BEND": Return 9
    Case "PPS", "MD", "STE": Return 10
    Case "MI": Return 15
    Case "MS": Return 8
    Case "MC": Return 5
    Case "ST": Return 17
    End Select
    Return 0
End Function

' Binary and text transports share exactly the same encoded-field rules.
' Validate before percent decoding so controls cannot forge field boundaries.
Function Schema20WireFieldValid(ByRef RawText As String) As Integer
    Dim As Integer Position = 1, CharacterCode
    Dim As Const UByte Ptr RawBytes = StrPtr(RawText)
    Do While Position <= Len(RawText)
        CharacterCode = RawBytes[Position - 1]
        If CharacterCode < 32 OrElse CharacterCode >= 127 Then Return 0
        If CharacterCode = Asc("%") Then
            If Position + 2 > Len(RawText) OrElse _
               Schema20Hex(Mid(RawText, Position + 1, 2), 2) = 0 Then Return 0
            Position += 3
        Else
            Position += 1
        End If
    Loop
    Return -1
End Function

' The sequential binary reader already owns individual encoded fields. Reuse
' their descriptors where no escaping is present, while preserving the text
' reader's arity, ASCII and percent-escape checks before a row is indexed.
Function Schema20DecodeFields(Fields() As String, ByVal Count As Integer, _
    ByVal SchemaVersion As String = "20") As Integer
    If LBound(Fields) <> 0 OrElse Count < 1 OrElse Count > UBound(Fields) + 1 Then Return 0
    If Count <> Schema20Shape(Fields(0), SchemaVersion) Then Return 0
    Dim As String RawText
    For FieldIndex As Integer = 0 To Count - 1
        Swap RawText, Fields(FieldIndex)
        If Schema20WireFieldValid(RawText) = 0 Then Return 0
        If InStr(RawText, "%") = 0 Then
            Swap RawText, Fields(FieldIndex)
        ElseIf FblintSemanticDecodeField(RawText, Fields(FieldIndex)) = 0 Then
            Return 0
        End If
    Next FieldIndex
    Return Count
End Function

Function Schema20Fields(ByRef LineText As String, Fields() As String, _
    ByVal SchemaVersion As String = "20") As Integer
    Dim As Integer Count
    Dim As Integer FieldIndex
    Dim As Integer StartPosition
    Dim As Integer TabPosition
    Dim As String RawText

    If UBound(Fields) < 0 Then Return 0

    ' Split the record in one forward pass. Counting all tabs and then
    ' restarting the search for every field multiplies work on large models.
    StartPosition = 1
    TabPosition = InStr(StartPosition, LineText, Chr(9))
    If TabPosition = 0 Then
        RawText = LineText
    Else
        RawText = Left(LineText, TabPosition - 1)
    End If
    Count = Schema20Shape(RawText, SchemaVersion)
    If Count < 1 OrElse Count > UBound(Fields) + 1 Then Return 0

    For FieldIndex = 0 To Count - 1
        If FieldIndex > 0 Then
            If StartPosition > Len(LineText) + 1 Then Return 0
            TabPosition = InStr(StartPosition, LineText, Chr(9))
            If TabPosition = 0 Then
                RawText = Mid(LineText, StartPosition)
            Else
                RawText = Mid(LineText, StartPosition, _
                    TabPosition - StartPosition)
            End If
        End If
        If FieldIndex < Count - 1 Then
            If TabPosition = 0 Then Return 0
        ElseIf TabPosition <> 0 Then
            Return 0
        End If
        If Schema20WireFieldValid(RawText) = 0 Then Return 0
        If FblintSemanticDecodeField(RawText, Fields(FieldIndex)) = 0 Then Return 0
        If TabPosition <> 0 Then StartPosition = TabPosition + 1
    Next FieldIndex
    Return Count
End Function

' -------------------------------------------------------------------------
' Metadata snapshots and explicit parameter slots
' -------------------------------------------------------------------------

Function Schema20TypeRecord(Fields() As String, ByRef LineText As String, _
    Identities() As Schema20Identity, LatestTypes() As String) As Integer

    Dim As LongInt SymbolId
    Dim As LongInt OwnerId
    Dim As Integer ClassId
    Dim As Integer I

    If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
       Schema20Choice(Fields(4), "|pointer|numeric|dynamic-string|fixed-string|aggregate|procedure|other|") = 0 _
        Then Return 0
    ClassId = Schema20ClassId(Fields(3))
    If ClassId = 0 OrElse _
       Schema20Choice(Fields(16), "|private|protected|public|") = 0 OrElse _
       Schema20Choice(Fields(17), "|parameter|field|constant|external|static|local|shared|global|none|") = 0 OrElse _
       Schema20Choice(Fields(18), "|source|compiler|runtime|") = 0 Then Return 0
    For I = 6 To 14
        If Schema20Decimal(Fields(I), -1) = 0 Then Return 0
    Next I
    For I = 7 To 9
        If Schema20Reference("symbol", Fields(I), -1, Identities()) = 0 Then Return 0
    Next I
    If FblintParseSemanticInteger(Fields(1), SymbolId) = 0 OrElse _
       FblintParseSemanticInteger(Fields(8), OwnerId) = 0 Then Return 0
    With Identities(SymbolId, 0)
        If .ClassId <> 0 AndAlso .ClassId <> ClassId Then Return 0
        .ClassId = ClassId
        .LexicalOwner = OwnerId
        .HasMetadata = -1
    End With
    If SymbolId > UBound(LatestTypes) Then
        ReDim Preserve LatestTypes(0 To UBound(Identities, 1)) As String
    End If
    LatestTypes(SymbolId) = LineText
    Return -1
End Function

Function Schema20SignatureRecord(Fields() As String, _
    Identities() As Schema20Identity) As Integer

    Dim As LongInt SymbolId
    Dim As LongInt ExplicitCount
    Dim As LongInt OptionalCount
    Dim As LongInt VtableIndex

    If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
       Schema20Choice(Fields(2), "|sub|function|constructor|destructor|property-get|property-set|operator|procedure-pointer|") = 0 OrElse _
       Schema20Choice(Fields(3), "|cdecl|stdcall|stdcall-ms|pascal|thiscall|fastcall|") = 0 OrElse _
       Schema20Flag(Fields(6)) = 0 OrElse _
       Schema20Reference("symbol", Fields(8), -1, Identities()) = 0 OrElse _
       Schema20Reference("symbol", Fields(11), -1, Identities()) = 0 OrElse _
       FblintParseSemanticInteger(Fields(1), SymbolId) = 0 OrElse _
       FblintParseSemanticInteger(Fields(4), ExplicitCount) = 0 OrElse _
       FblintParseSemanticInteger(Fields(5), OptionalCount) = 0 OrElse _
       FblintParseSemanticInteger(Fields(12), VtableIndex) = 0 OrElse _
       ExplicitCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
       OptionalCount > ExplicitCount OrElse _
       Schema20Decimal(Fields(7), -1) = 0 OrElse _
       Schema20Decimal(Fields(9), -1) = 0 Then Return 0
    With Identities(SymbolId, 0)
        .HasSignature = -1
        .ExplicitCount = ExplicitCount
        .OptionalCount = OptionalCount
    End With
    Return -1
End Function

Function Schema20ParameterRecord(Fields() As String, _
    Identities() As Schema20Identity, Parameters() As Schema20Parameter, _
    ByRef ParameterCount As LongInt, ByRef ParameterCapacity As LongInt) As Integer

    Dim As LongInt ProcedureId
    Dim As LongInt ParameterId
    Dim As LongInt Ordinal
    Dim As LongInt Rank
    Dim As LongInt IndexPlusOne
    Dim As LongInt ParameterIndex
    Dim As LongInt NewCapacity

    If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
       Schema20Reference("symbol", Fields(2), 0, Identities()) = 0 OrElse _
       Schema20Reference("symbol", Fields(7), -1, Identities()) = 0 OrElse _
       Schema20Choice(Fields(4), "|byval|byref|bydesc|vararg|") = 0 OrElse _
       Schema20Flag(Fields(5)) = 0 OrElse Schema20Flag(Fields(8)) = 0 OrElse _
       FblintParseSemanticInteger(Fields(1), ProcedureId) = 0 OrElse _
       FblintParseSemanticInteger(Fields(2), ParameterId) = 0 OrElse _
       FblintParseSemanticSignedInteger(Fields(3), Ordinal) = 0 OrElse _
       FblintParseSemanticSignedInteger(Fields(6), Rank) = 0 OrElse _
       Ordinal < -1 OrElse Ordinal >= FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
       Rank < -1 OrElse ((Ordinal = -1) <> (Fields(8) = "1")) Then Return 0
    IndexPlusOne = Identities(ProcedureId, 0).FirstParameter
    Do While IndexPlusOne > 0
        ParameterIndex = IndexPlusOne - 1
        If ParameterIndex >= ParameterCount Then Return 0
        If Parameters(ParameterIndex).Ordinal = Ordinal Then Exit Do
        IndexPlusOne = Parameters(ParameterIndex).NextIndex
    Loop
    If IndexPlusOne = 0 Then
        If ParameterCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then Return 0
        If ParameterCount >= ParameterCapacity Then
            NewCapacity = ParameterCapacity * 2
            If NewCapacity = 0 Then NewCapacity = 64
            If NewCapacity > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then _
                NewCapacity = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
            ReDim Preserve Parameters(0 To NewCapacity - 1) As Schema20Parameter
            ParameterCapacity = NewCapacity
        End If
        ParameterIndex = ParameterCount
        Parameters(ParameterIndex).NextIndex = Identities(ProcedureId, 0).FirstParameter
        Identities(ProcedureId, 0).FirstParameter = ParameterIndex + 1
        ParameterCount += 1
    End If
    With Parameters(ParameterIndex)
        .ProcedureId = ProcedureId
        .ParameterId = ParameterId
        ' A refreshed prototype has no lowered body variable. It must not
        ' erase the definition link that a completed snapshot already gave.
        If Fields(7) <> "0" Then .VariableId = ValLng(Fields(7))
        .Ordinal = Ordinal
        .OptionalFlag = (Fields(5) = "1")
        .InstanceFlag = (Fields(8) = "1")
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Primary identities and metadata payloads
' -------------------------------------------------------------------------

Function Schema20UntypedVaStatement(Fields() As String) As Integer
    ' Schema 27 validates the matching EX runtime-macro record before this
    ' compatibility reader sees the E row. GCC retains the non-value Cva
    ' statements as AST macro nodes with FB_DATATYPE_INVALID, so they have no
    ' printable type name. All value-producing expressions remain typed.
    If Fields(0) <> "E" OrElse Len(Fields(15)) <> 0 OrElse _
       Fields(8) <> "44" OrElse Fields(9) <> "-1" OrElse _
       Schema20Choice(Fields(10), "|va-start|va-copy|va-end|") = 0 OrElse _
       Fields(11) <> "builtin" OrElse Fields(12) <> "2147483648" Then Return 0
    Return -1
End Function

Function Schema20PrimaryRecord(Fields() As String, _
    Identities() As Schema20Identity, ByVal ExtendedFacts As Integer = 0) As Integer

    Dim As String TagText = Fields(0)
    Dim As LongInt IdentityId
    Dim As LongInt ParentId
    Dim As LongInt ClassId
    Dim As Integer DomainId
    Dim As Integer EdgeBit
    Dim As Integer I
    Dim As Integer CodeField

    Select Case TagText
    Case "S", "N", "E"
        DomainId = IIf(TagText = "S", 0, IIf(TagText = "N", 1, 2))
        If Schema20Decimal(Fields(1), 0) = 0 OrElse _
           FblintParseSemanticInteger(Fields(1), IdentityId) = 0 OrElse _
           IdentityId < 1 Then Return 0
        If (TagText = "S" AndAlso IdentityId > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES) OrElse _
           (TagText <> "S" AndAlso IdentityId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES) Then Return 0
        If Schema20IdentityCapacity(IdentityId, Identities()) = 0 Then Return 0
        If Identities(IdentityId, DomainId).Seen <> 0 Then Return 0
        Identities(IdentityId, DomainId).Seen = -1
        If TagText = "S" Then
            For I = 3 To 11
                If Schema20Decimal(Fields(I), -1) = 0 Then Return 0
            Next I
            If FblintParseSemanticInteger(Fields(3), ClassId) = 0 OrElse _
               ClassId < 1 OrElse ClassId > 17 OrElse _
               Schema20Reference("symbol", Fields(5), -1, Identities()) = 0 OrElse _
               Schema20Reference("symbol", Fields(11), -1, Identities()) = 0 Then Return 0
            If Identities(IdentityId, 0).ClassId <> 0 AndAlso _
               Identities(IdentityId, 0).ClassId <> ClassId Then Return 0
            Identities(IdentityId, 0).ClassId = CInt(ClassId)
        ElseIf TagText = "N" Then
            If Schema20Choice(Fields(3), "|root|left|right|") = 0 AndAlso _
               (ExtendedFacts = 0 OrElse Schema20Choice(Fields(3), _
                   "|copyback|profile-begin|profile-end|") = 0) Then Return 0
            If Fields(3) = "root" Then
                If Schema20Reference("symbol", Fields(2), 0, Identities()) = 0 Then Return 0
            Else
                If Schema20Reference("node", Fields(2), 0, Identities()) = 0 OrElse _
                   FblintParseSemanticInteger(Fields(2), ParentId) = 0 OrElse _
                   ParentId >= IdentityId Then Return 0
                EdgeBit = 0
                If Fields(3) = "left" Then EdgeBit = 1
                If Fields(3) = "right" Then EdgeBit = 2
                If (Identities(ParentId, 1).ChildEdges And EdgeBit) <> 0 Then Return 0
                Identities(ParentId, 1).ChildEdges Or= EdgeBit
            End If
            For I = 4 To 5
                If Schema20Decimal(Fields(I), -1) = 0 Then Return 0
            Next I
            If Schema20Decimal(Fields(8), -1) = 0 OrElse _
               Schema20Decimal(Fields(11), 0) = 0 OrElse _
               Schema20Reference("symbol", Fields(9), -1, Identities()) = 0 OrElse _
               Schema20Reference("symbol", Fields(10), -1, Identities()) = 0 Then Return 0
            CodeField = 6
        Else
            If Schema20Flag(Fields(2)) = 0 OrElse Schema20Range(Fields(), 3) = 0 OrElse _
               (Len(Fields(15)) = 0 AndAlso _
                (ExtendedFacts = 0 OrElse Schema20UntypedVaStatement(Fields()) = 0)) OrElse _
               Schema20Decimal(Fields(8), -1) = 0 OrElse _
               Schema20Decimal(Fields(9), -1) = 0 OrElse _
               Schema20Decimal(Fields(12), -1) = 0 OrElse _
               Schema20Reference("symbol", Fields(13), -1, Identities()) = 0 OrElse _
               Schema20Reference("symbol", Fields(14), -1, Identities()) = 0 Then Return 0
            CodeField = 10
        End If
        If CodeField > 0 Then
            If Schema20Choice(Fields(CodeField + 1), "|none|builtin|overloaded|") = 0 OrElse _
               ((Len(Fields(CodeField)) = 0) <> (Fields(CodeField + 1) = "none")) Then Return 0
        End If
    Case "B"
        If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
           Schema20Choice(Fields(2), "|declaration|reference|") = 0 OrElse _
           Schema20Flag(Fields(3)) = 0 OrElse Schema20Range(Fields(), 4) = 0 Then Return 0
    Case "I"
        For I = 1 To 3
            If Schema20Reference("symbol", Fields(I), 0, Identities()) = 0 Then Return 0
        Next I
        If Schema20Choice(Fields(4), "|default-constructor|initializer-constructor|new-constructor|destructor-call|argument-constructor|temporary-destructor|scope-exit-destructor|delete-destructor|return-constructor|redim-constructor|") = 0 OrElse _
           Left(Fields(11), 4) <> "sig2" OrElse Schema20Flag(Fields(5)) = 0 OrElse _
           Schema20Range(Fields(), 6) = 0 Then Return 0
    Case "P"
        If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
           Schema20Reference("symbol", Fields(5), -1, Identities()) = 0 Then Return 0
        For I = 3 To 7
            If Schema20Decimal(Fields(I), -1) = 0 Then Return 0
        Next I
    Case "V"
        If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
           Len(Fields(3)) = 0 OrElse Schema20Choice(Fields(4), _
               "|pointer|numeric|dynamic-string|fixed-string|aggregate|procedure|other|") = 0 Then Return 0
    Case Else
        Return 0
    End Select
    Return -1
End Function

Function Schema20ArrayRecord(Fields() As String, _
    Identities() As Schema20Identity) As Integer

    Dim As LongInt Rank
    Dim As LongInt Dimension

    If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
       FblintParseSemanticSignedInteger(Fields(2), Rank) = 0 OrElse _
       FblintParseSemanticSignedInteger(Fields(3), Dimension) = 0 OrElse _
       Rank < -1 OrElse Dimension < -1 Then Return 0
    Select Case Fields(4)
    Case "runtime"
        If Dimension <> -1 OrElse Len(Fields(5)) <> 0 OrElse Len(Fields(6)) <> 0 Then Return 0
    Case "fixed", "unknown"
        If Dimension < 0 OrElse Dimension >= Rank OrElse _
           Schema20Decimal(Fields(5), -1) = 0 Then Return 0
        If Fields(4) = "fixed" Then
            If Schema20Decimal(Fields(6), -1) = 0 Then Return 0
        ElseIf Len(Fields(6)) <> 0 Then
            Return 0
        End If
    Case Else
        Return 0
    End Select
    Return -1
End Function

Function Schema20LayoutRecord(Fields() As String, _
    Identities() As Schema20Identity) As Integer

    Dim As LongInt SymbolId
    Dim As Integer I

    If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
       Schema20Reference("symbol", Fields(3), -1, Identities()) = 0 OrElse _
       Schema20Choice(Fields(2), "|type|union|enum|scope|") = 0 OrElse _
       FblintParseSemanticInteger(Fields(1), SymbolId) = 0 Then Return 0
    For I = 4 To 11
        If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
    Next I
    Identities(SymbolId, 0).HasLayout = -1
    Return -1
End Function

Function Schema20ValueRecord(Fields() As String, _
    Identities() As Schema20Identity) As Integer

    Dim As Integer DomainId
    Dim As LongInt IdentityId

    If Schema20Reference(Fields(1), Fields(2), 0, Identities()) = 0 OrElse _
       FblintParseSemanticInteger(Fields(2), IdentityId) = 0 Then Return 0
    DomainId = Schema20Domain(Fields(1))
    Select Case Fields(3)
    Case "signed"
        If Schema20Decimal(Fields(4), -1) = 0 Then Return 0
        ' Integral AST constants have a 64-bit carrier. Compare decimal
        ' magnitudes before conversion so an oversized field cannot wrap.
        Dim As String MagnitudeText = Fields(4)
        Dim As String MaximumText = "9223372036854775807"
        If Left(MagnitudeText, 1) = "-" Then
            MagnitudeText = Mid(MagnitudeText, 2)
            MaximumText = "9223372036854775808"
        End If
        If Len(MagnitudeText) > 19 Then Return 0
        If Len(MagnitudeText) = 19 AndAlso MagnitudeText > MaximumText Then Return 0
    Case "unsigned"
        If Schema20Decimal(Fields(4), 0) = 0 Then Return 0
        If Len(Fields(4)) > 20 Then Return 0
        If Len(Fields(4)) = 20 AndAlso Fields(4) > "18446744073709551615" Then Return 0
    Case "bytes"
        If Schema20Hex(Fields(4), 2) = 0 Then Return 0
    Case "wide-units"
        If Schema20Hex(Fields(4), 8) = 0 Then Return 0
    Case "float64-bits"
        If Len(Fields(4)) <> 18 OrElse Left(Fields(4), 2) <> "0x" OrElse _
           Schema20Hex(Mid(Fields(4), 3), 16) = 0 Then Return 0
    Case Else
        Return 0
    End Select
    Identities(IdentityId, DomainId).HasConstant = -1
    Return -1
End Function

Function Schema20RelationshipRecord(Fields() As String, _
    Identities() As Schema20Identity, ByVal ExtendedFacts As Integer = 0) As Integer

    Dim As LongInt SourceId
    Dim As LongInt TargetId

    If ExtendedFacts <> 0 AndAlso Fields(3) = "binding" Then
        ' Binding identities are record ordinals, not compiler symbol IDs.
        ' The schema-27 graph validator checks that ordinal's actual owner.
        Return (Schema20Reference(Fields(1), Fields(2), 0, Identities()) <> 0 AndAlso _
            Schema20Decimal(Fields(4), 0) <> 0 AndAlso Fields(4) <> "0" AndAlso _
            Len(Fields(5)) > 0 AndAlso Schema20Decimal(Fields(6), 0) <> 0)
    End If
    If (Schema20Choice(Fields(1), "|symbol|node|") = 0 AndAlso _
        (ExtendedFacts = 0 OrElse Fields(1) <> "expression")) OrElse _
       (Schema20Choice(Fields(3), "|symbol|node|") = 0 AndAlso _
        (ExtendedFacts = 0 OrElse Fields(3) <> "expression")) OrElse Len(Fields(5)) = 0 OrElse _
       Schema20Decimal(Fields(6), 0) = 0 OrElse _
       Schema20Reference(Fields(1), Fields(2), 0, Identities()) = 0 OrElse _
       Schema20Reference(Fields(3), Fields(4), 0, Identities()) = 0 Then Return 0
    If Fields(5) = "canonical-symbol" Then
        If Fields(1) <> "symbol" OrElse Fields(3) <> "symbol" OrElse _
           FblintParseSemanticInteger(Fields(2), SourceId) = 0 OrElse _
           FblintParseSemanticInteger(Fields(4), TargetId) = 0 OrElse SourceId = TargetId Then Return 0
        If Identities(SourceId, 0).CanonicalId > 0 AndAlso _
           Identities(SourceId, 0).CanonicalId <> TargetId Then Return 0
        Identities(SourceId, 0).CanonicalId = TargetId
    End If
    Return -1
End Function

Function Schema20OtherDetail(Fields() As String, _
    Identities() As Schema20Identity, ByVal ExtendedFacts As Integer = 0) As Integer

    Dim As LongInt IdentityId
    Dim As Integer DomainId

    Select Case Fields(0)
    Case "K"
        If (Schema20Choice(Fields(1), "|symbol|node|") = 0 AndAlso _
            (ExtendedFacts = 0 OrElse Fields(1) <> "expression")) OrElse Len(Fields(3)) = 0 OrElse _
           Schema20Reference(Fields(1), Fields(2), 0, Identities()) = 0 OrElse _
           FblintParseSemanticInteger(Fields(2), IdentityId) = 0 Then Return 0
        DomainId = Schema20Domain(Fields(1))
        If DomainId = 1 AndAlso Fields(3) = "kind" Then
            If Len(Fields(4)) = 0 Then Return 0
            Identities(IdentityId, 1).HasNodeKind = -1
        End If
    Case "J"
        If Schema20Reference("node", Fields(1), 0, Identities()) = 0 OrElse _
           Schema20Reference("symbol", Fields(4), 0, Identities()) = 0 OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse Schema20Decimal(Fields(3), 0) = 0 Then Return 0
    Case "O"
        If Len(Fields(1)) = 0 OrElse _
           Schema20Choice(Fields(2), "|builtin|overloaded|") = 0 OrElse _
           Schema20Reference("symbol", Fields(3), (Fields(2) = "builtin"), Identities()) = 0 OrElse _
           (Fields(2) = "builtin" AndAlso Fields(3) <> "0") OrElse _
           Schema20Flag(Fields(4)) = 0 OrElse Schema20Range(Fields(), 5) = 0 Then Return 0
    Case "Z"
        If Schema20Reference("symbol", Fields(1), 0, Identities()) = 0 OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse Schema20Choice(Fields(3), _
               "|parameter|parameter-reference|stringify-reference|text|wide-text|") = 0 Then Return 0
        If Fields(3) = "parameter-reference" OrElse Fields(3) = "stringify-reference" Then
            If Schema20Decimal(Fields(4), 0) = 0 Then Return 0
        End If
        If Fields(3) = "wide-text" AndAlso Schema20Hex(Fields(4), 8) = 0 Then Return 0
    Case Else
        Return 0
    End Select
    Return -1
End Function

' -------------------------------------------------------------------------
' Target tables and completion validation
' -------------------------------------------------------------------------

Function Schema20PrimitiveName(ByVal TypeId As Integer, ByVal ExtendedAbi As Integer = 0) As String
    Dim As String NamesText
    If ExtendedAbi Then
        NamesText = "any|boolean|byte|ubyte|zstring|short|ushort|wstring|" + _
            "integer|uinteger|enum|long|ulong|longint|ulongint|integer128|uinteger128|" + _
            "single|double|string|fixed-string|va_list|type|namepace|function|fwdref|pointer|xmmword|ustring"
    Else
        NamesText = "any|boolean|byte|ubyte|zstring|short|ushort|wstring|" + _
            "integer|uinteger|enum|long|ulong|longint|ulongint|single|double|string|" + _
            "fixed-string|va_list|type|namepace|function|fwdref|pointer|xmmword|ustring|integer128|uinteger128"
    End If
    Dim As Integer I
    Dim As Integer Position = 1
    Dim As Integer NextPosition

    For I = 0 To TypeId
        NextPosition = InStr(Position, NamesText, "|")
        If NextPosition = 0 Then NextPosition = Len(NamesText) + 1
        If I = TypeId Then Return Mid(NamesText, Position, NextPosition - Position)
        Position = NextPosition + 1
    Next I
    Return ""
End Function

Function Schema20PrimitiveRecord(Fields() As String, ByVal PointerBytes As LongInt, _
    ByRef SeenMask As UInteger, ByVal AllowExtendedTypes As Integer = 0, _
    ByVal ExtendedAbi As Integer = 0) As Integer

    Dim As LongInt TypeId
    Dim As LongInt StorageBytes
    Dim As LongInt Alignment
    Dim As UInteger TypeBit

    If FblintParseSemanticInteger(Fields(1), TypeId) = 0 OrElse TypeId < 0 OrElse _
       TypeId > IIf(AllowExtendedTypes, 28, 26) OrElse _
       Fields(2) <> Schema20PrimitiveName(CInt(TypeId), ExtendedAbi) OrElse _
       Schema20Choice(Fields(3), "|integer|float|string|aggregate|procedure|unknown|") = 0 OrElse _
       Schema20Flag(Fields(6)) = 0 Then Return 0
    If Len(Fields(4)) > 0 AndAlso FblintParseSemanticInteger(Fields(4), StorageBytes) = 0 Then Return 0
    If Len(Fields(5)) > 0 AndAlso FblintParseSemanticInteger(Fields(5), Alignment) = 0 Then Return 0
    ' Native 128-bit integers occupy two additional ABI slots. This is
    ' transport validation only; numeric consumers may support fewer widths.
    If Fields(2) = "integer128" OrElse Fields(2) = "uinteger128" Then
        If Fields(3) <> "integer" OrElse StorageBytes <> 16 OrElse _
           Alignment < 1 OrElse Alignment > 16 OrElse _
           (Alignment And (Alignment - 1)) <> 0 OrElse _
           Fields(6) <> IIf(Fields(2) = "integer128", "1", "0") Then Return 0
    End If
    TypeBit = CUInt(1) Shl TypeId
    If (SeenMask And TypeBit) <> 0 Then Return 0
    SeenMask Or= TypeBit
    If Fields(2) = "pointer" OrElse Fields(2) = "integer" OrElse Fields(2) = "uinteger" Then
        If StorageBytes <> PointerBytes Then Return 0
    End If
    If Fields(2) = "string" OrElse Fields(2) = "ustring" Then
        If StorageBytes <> PointerBytes * 3 OrElse Alignment <> PointerBytes Then Return 0
    End If
    Return -1
End Function

' Schema 20 has 27 primitive slots. Schema 27 also accepts the complete
' 29-slot table from newer compilers. An explicit extended-ABI capability
' prevents a damaged new table from masquerading as a legacy producer.
Function Schema20PrimitiveMaskComplete(ByVal SeenMask As UInteger, _
    ByVal AllowExtendedTypes As Integer, ByVal RequireExtendedTypes As Integer) As Integer

    Const LegacyMask As UInteger = (CUInt(1) Shl 27) - 1
    Const ExtendedMask As UInteger = (CUInt(1) Shl 29) - 1
    If AllowExtendedTypes AndAlso SeenMask = ExtendedMask Then Return -1
    If RequireExtendedTypes Then Return 0
    Return (SeenMask = LegacyMask)
End Function

Function Schema20MetadataComplete(Identities() As Schema20Identity, _
    Parameters() As Schema20Parameter, ByVal ParameterCount As LongInt, _
    Counts() As LongInt, CanonicalIds() As LongInt) As Integer

    Dim As Integer DomainId
    Dim As LongInt DomainCount
    Dim As LongInt IdentityId
    Dim As LongInt CurrentId
    Dim As LongInt TargetId
    Dim As LongInt NextId
    Dim As LongInt IndexPlusOne
    Dim As LongInt ParameterIndex
    Dim As LongInt ExplicitCount
    Dim As LongInt OptionalCount
    Dim As LongInt VariableId
    Dim As LongInt VisitMarks()

    ' Keep the identity-sized work table off the process stack. Windows builds
    ' may have a smaller default stack than this graph needs on large inputs.
    ReDim VisitMarks(0 To Counts(4)) As LongInt

    For DomainId = 0 To 2
        DomainCount = IIf(DomainId = 0, Counts(4), IIf(DomainId = 1, Counts(6), Counts(7)))
        If DomainCount > UBound(Identities, 1) Then Return 0
        For IdentityId = 1 To UBound(Identities, 1)
            With Identities(IdentityId, DomainId)
                If (.Seen <> 0) <> (IdentityId <= DomainCount) Then Return 0
                If .Referenced <> 0 AndAlso .Seen = 0 Then Return 0
                If DomainId = 1 AndAlso .Seen <> 0 AndAlso .HasNodeKind = 0 Then Return 0
            End With
        Next IdentityId
    Next DomainId

    ' Compress canonical chains after checking for cycles. Each identity is
    ' resolved once, including retired headers with no completed T snapshot.
    For IdentityId = 1 To Counts(4)
        If CanonicalIds(IdentityId) > 0 Then Continue For
        CurrentId = IdentityId
        Do While Identities(CurrentId, 0).CanonicalId > 0 AndAlso CanonicalIds(CurrentId) = 0
            If VisitMarks(CurrentId) = IdentityId Then Return 0
            VisitMarks(CurrentId) = IdentityId
            CurrentId = Identities(CurrentId, 0).CanonicalId
        Loop
        TargetId = CurrentId
        If CanonicalIds(CurrentId) > 0 Then TargetId = CanonicalIds(CurrentId)
        CurrentId = IdentityId
        Do While CanonicalIds(CurrentId) = 0
            CanonicalIds(CurrentId) = TargetId
            NextId = Identities(CurrentId, 0).CanonicalId
            If NextId = 0 Then Exit Do
            CurrentId = NextId
        Loop
    Next IdentityId

    For IdentityId = 1 To Counts(4)
        With Identities(IdentityId, 0)
            If .HasMetadata = 0 Then
                If Identities(CanonicalIds(IdentityId), 0).HasMetadata = 0 Then Return 0
                Continue For
            End If
            If .ClassId = 3 AndAlso .HasSignature = 0 Then Return 0
            If (.ClassId = 9 OrElse .ClassId = 10 OrElse .ClassId = 15) AndAlso _
               .HasLayout = 0 Then Return 0
            If .ClassId = 2 AndAlso .HasConstant = 0 Then Return 0
            If .HasSignature = 0 Then Continue For
            If .ClassId <> 3 Then Return 0
            ExplicitCount = 0
            OptionalCount = 0
            IndexPlusOne = .FirstParameter
            Do While IndexPlusOne > 0
                ParameterIndex = IndexPlusOne - 1
                If ParameterIndex >= ParameterCount Then Return 0
                With Parameters(ParameterIndex)
                    If .Ordinal >= 0 Then
                        If .Ordinal >= Identities(IdentityId, 0).ExplicitCount Then Return 0
                        ExplicitCount += 1
                        If .OptionalFlag <> 0 Then OptionalCount += 1
                    End If
                    If Identities(.ParameterId, 0).HasMetadata = 0 OrElse _
                       Identities(.ParameterId, 0).ClassId <> 4 OrElse _
                       Identities(.ParameterId, 0).LexicalOwner <> IdentityId Then Return 0
                    If .VariableId > 0 Then
                        VariableId = CanonicalIds(.VariableId)
                        ' S class 1 is a variable, not the formal parameter
                        ' (class 4). Both must belong to this actual routine.
                        If Identities(VariableId, 0).HasMetadata = 0 OrElse _
                           Identities(VariableId, 0).ClassId <> 1 OrElse _
                           CanonicalIds(Identities(VariableId, 0).LexicalOwner) <> CanonicalIds(IdentityId) Then Return 0
                    End If
                    IndexPlusOne = .NextIndex
                End With
            Loop
            If ExplicitCount <> .ExplicitCount OrElse OptionalCount <> .OptionalCount Then Return 0
        End With
    Next IdentityId
    Return -1
End Function

Function FblintValidateSchema20Metadata(ByRef ModelPath As String, _
    LatestTypes() As String, CanonicalIds() As LongInt, _
    ByVal SchemaVersion As String = "20") As Integer

    Dim As Integer FileNumber
    Dim As Integer I
    Dim As Integer FirstLine = -1
    Dim As Integer FooterSeen
    Dim As Integer ContextSeen
    Dim As Integer Valid
    Dim As LongInt FileSize
    Dim As UByte FinalByte
    Dim As LongInt PointerBytes
    Dim As LongInt WcharBytes
    Dim As LongInt DefaultIntegerType
    Dim As LongInt DetailCount
    Dim As LongInt FooterValue
    Dim As LongInt ParameterCount
    Dim As LongInt ParameterCapacity
    Dim As LongInt Counts(0 To 12)
    Dim As LongInt CountIndex
    Dim As UInteger PrimitiveMask
    Dim As Integer RequireExtendedTypes
    Dim As String LineText
    Dim As String ModulePath
    Dim As String DependencyPaths()
    Dim As String Fields(0 To 18)
    Dim As Schema20Identity Identities()
    Dim As Schema20Parameter Parameters()

    Erase LatestTypes
    Erase CanonicalIds
    If SchemaVersion <> "20" AndAlso SchemaVersion <> "27" Then Return 0
    FileNumber = FreeFile
    If Open(ModelPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    FileSize = Lof(FileNumber)
    If FileSize > 0 Then Get #FileNumber, FileSize, FinalByte
    Close #FileNumber
    If FileSize = 0 OrElse FinalByte <> 10 Then Return 0
    If Open(ModelPath For Input As #FileNumber) <> 0 Then Return 0
    ' Small modules should not allocate or scan the maximum-sized identity
    ' graph. Identity rows grow with the three fixed domains kept together.
    ReDim Identities(0 To 63, 0 To 2) As Schema20Identity
    ReDim LatestTypes(0 To 63) As String

    Do While Eof(FileNumber) = 0
        Line Input #FileNumber, LineText
        If FooterSeen <> 0 OrElse Schema20Fields(LineText, Fields(), SchemaVersion) = 0 Then
            FooterSeen = 0
            Exit Do
        End If
        If FirstLine <> 0 Then
            FirstLine = 0
            If Fields(0) <> "FBCSEM" OrElse Fields(1) <> SchemaVersion OrElse Len(Fields(2)) = 0 Then Exit Do
            Continue Do
        End If
        Valid = -1
        CountIndex = 0
        Select Case Fields(0)
        Case "M"
            If Len(ModulePath) > 0 AndAlso (ContextSeen = 0 OrElse Schema20PrimitiveMaskComplete(PrimitiveMask, SchemaVersion = "27", RequireExtendedTypes) = 0) Then Exit Do
            If Len(Fields(1)) = 0 Then Exit Do
            ModulePath = Fields(1)
            ContextSeen = 0
            PrimitiveMask = 0
            RequireExtendedTypes = 0
            CountIndex = 2
        Case "Q"
            If Len(ModulePath) = 0 OrElse ContextSeen <> 0 OrElse Fields(1) <> ModulePath Then Exit Do
            For I = 1 To 5
                If Len(Fields(I)) = 0 Then Valid = 0
            Next I
            If Schema20Choice(Fields(6), "|4|8|") = 0 OrElse _
               Schema20Choice(Fields(7), "|little|big|") = 0 OrElse _
               FblintParseSemanticInteger(Fields(6), PointerBytes) = 0 OrElse _
               FblintParseSemanticInteger(Fields(8), WcharBytes) = 0 OrElse WcharBytes = 0 OrElse _
               FblintParseSemanticInteger(Fields(9), DefaultIntegerType) = 0 Then Valid = 0
            ContextSeen = -1
            DetailCount += 1
        Case "Y"
            If ContextSeen = 0 Then Exit Do
            Valid = Schema20PrimitiveRecord(Fields(), PointerBytes, PrimitiveMask, SchemaVersion = "27")
            DetailCount += 1
        Case "S", "P", "V", "N", "E", "B", "I"
            Valid = Schema20PrimaryRecord(Fields(), Identities(), SchemaVersion = "27")
            Select Case Fields(0)
            Case "P": CountIndex = 3
            Case "S": CountIndex = 4
            Case "V": CountIndex = 5
            Case "N": CountIndex = 6
            Case "E": CountIndex = 7
            Case "B": CountIndex = 8
            Case "I": CountIndex = 9
            End Select
        Case "D"
            If Len(Fields(1)) = 0 Then Exit Do
            ' Duplicate dependency records make the closure count ambiguous.
            ' The compiler caps its dependency list at 5,000 opened paths.
            If Counts(10) >= 5000 Then Exit Do
            For I = 0 To Counts(10) - 1
                If DependencyPaths(I) = Fields(1) Then Valid = 0
            Next I
            If Valid = 0 Then Exit Do
            ReDim Preserve DependencyPaths(0 To Counts(10)) As String
            DependencyPaths(Counts(10)) = Fields(1)
            CountIndex = 10
        Case "T"
            Valid = Schema20TypeRecord(Fields(), LineText, Identities(), LatestTypes())
            DetailCount += 1
        Case "F"
            Valid = Schema20SignatureRecord(Fields(), Identities())
            DetailCount += 1
        Case "G"
            Valid = Schema20ParameterRecord(Fields(), Identities(), Parameters(), ParameterCount, ParameterCapacity)
            DetailCount += 1
        Case "A"
            Valid = Schema20ArrayRecord(Fields(), Identities())
            DetailCount += 1
        Case "U"
            Valid = Schema20LayoutRecord(Fields(), Identities())
            DetailCount += 1
        Case "C"
            Valid = Schema20ValueRecord(Fields(), Identities())
            DetailCount += 1
        Case "H"
            Valid = Schema20RelationshipRecord(Fields(), Identities(), SchemaVersion = "27")
            DetailCount += 1
        Case "K", "J", "O", "Z"
            Valid = Schema20OtherDetail(Fields(), Identities(), SchemaVersion = "27")
            DetailCount += 1
        Case "CAP"
            If SchemaVersion <> "27" Then Exit Do
            If Fields(2) = "extended-integer-type-abi" AndAlso Fields(3) = "available" Then RequireExtendedTypes = -1
            DetailCount += 1
        Case "END"
            If Fields(1) <> SchemaVersion OrElse ContextSeen = 0 OrElse Schema20PrimitiveMaskComplete(PrimitiveMask, SchemaVersion = "27", RequireExtendedTypes) = 0 OrElse _
               Counts(2) = 0 OrElse Schema20Flag(Fields(11)) = 0 Then Exit Do
            For I = 2 To 10
                If FblintParseSemanticInteger(Fields(I), FooterValue) = 0 OrElse FooterValue <> Counts(I) Then Valid = 0
            Next I
            If FblintParseSemanticInteger(Fields(12), FooterValue) = 0 OrElse FooterValue <> DetailCount Then Valid = 0
            If Valid = 0 Then Exit Do
            FooterSeen = -1
        Case Else
            ' R and RECOVERY are never authoritative full models.
            ' New records are checked by the schema-27 prepass before this
            ' shared identity kernel is called. They still count in END.
            If SchemaVersion <> "27" OrElse Fields(0) = "R" OrElse _
               Fields(0) = "FBCSEM" Then Exit Do
            DetailCount += 1
        End Select
        If Valid = 0 Then Exit Do
        If CountIndex > 0 Then Counts(CountIndex) += 1
    Loop
    Valid = (FooterSeen <> 0 AndAlso Eof(FileNumber) <> 0)
    Close #FileNumber
    If Valid <> 0 Then
        ReDim CanonicalIds(0 To Counts(4)) As LongInt
        Valid = Schema20MetadataComplete(Identities(), _
            Parameters(), ParameterCount, Counts(), CanonicalIds())
    End If
    If Valid = 0 Then
        Erase LatestTypes
        Erase CanonicalIds
    End If
    Return Valid
End Function

' -------------------------------------------------------------------------
' Stable facts for existing rule consumers
' -------------------------------------------------------------------------

Function Schema20CanonicalReference(ByRef ValueText As String, _
    CanonicalIds() As LongInt) As String

    Dim As LongInt SymbolId

    If FblintParseSemanticInteger(ValueText, SymbolId) = 0 OrElse _
       SymbolId > UBound(CanonicalIds) Then Return ""
    If SymbolId = 0 Then Return "0"
    Return LTrim(Str(CanonicalIds(SymbolId)))
End Function

Function Schema20LexicalOwner(ByRef ValueText As String, _
    LatestTypes() As String, CanonicalIds() As LongInt) As String

    Dim As String CanonicalText = Schema20CanonicalReference(ValueText, CanonicalIds())
    Dim As LongInt OwnerId
    Dim As String OwnerType

    If FblintParseSemanticInteger(CanonicalText, OwnerId) = 0 Then Return ""
    If OwnerId = 0 Then Return "0"
    If OwnerId > UBound(LatestTypes) Then Return ""
    OwnerType = LatestTypes(OwnerId)
    ' Older rule helpers use owner zero for the global namespace, rather than
    ' the compiler's allocated unnamed namespace symbol. Preserve that meaning
    ' without flattening named namespaces, UDT members or procedure locals.
    If FblintTsvField(OwnerType, 3) = "namespace" AndAlso _
       Len(FblintTsvField(OwnerType, 2)) = 0 AndAlso _
       FblintTsvField(OwnerType, 8) = "0" AndAlso _
       FblintTsvField(OwnerType, 9) = "0" Then Return "0"
    Return CanonicalText
End Function

Function Schema20ProjectRecord(ByRef LineText As String, _
    LatestTypes() As String, CanonicalIds() As LongInt) As String

    Dim As String Fields(0 To 18)
    Dim As String TagText = FblintTsvField(LineText, 0)
    Dim As String TypeRecord
    Dim As String Result
    Dim As LongInt SymbolId
    Dim As Integer Count = FblintTsvFieldCount(LineText)
    Dim As Integer I

    Select Case TagText
    Case "S", "B", "P", "V", "N", "E", "I"
        If Count > 19 Then Return ""
    Case Else
        Return LineText
    End Select
    For I = 0 To Count - 1
        ' Keep wire-escaped strings escaped. Decoding and then joining fields
        ' would turn embedded tabs or line breaks into record delimiters.
        Fields(I) = FblintTsvField(LineText, I)
    Next I

    Select Case TagText
    Case "S"
        If FblintParseSemanticInteger(Fields(1), SymbolId) = 0 Then Return ""
        If SymbolId <= UBound(LatestTypes) Then TypeRecord = LatestTypes(SymbolId)
        If Len(TypeRecord) > 0 Then
            ' S is the first encounter; T is the completed snapshot. Retired
            ' placeholders without T retain their S row but no active binding
            ' is allowed to refer to them after canonicalization below.
            Fields(2) = FblintTsvField(TypeRecord, 2)
            Fields(4) = FblintTsvField(TypeRecord, 6)
            Fields(5) = FblintTsvField(TypeRecord, 7)
            Fields(7) = FblintTsvField(TypeRecord, 10)
            Fields(8) = FblintTsvField(TypeRecord, 11)
            Fields(9) = FblintTsvField(TypeRecord, 13)
            Fields(10) = FblintTsvField(TypeRecord, 14)
            Fields(11) = FblintTsvField(TypeRecord, 8)
        End If
        Fields(5) = Schema20CanonicalReference(Fields(5), CanonicalIds())
        Fields(11) = Schema20LexicalOwner(Fields(11), LatestTypes(), CanonicalIds())
    Case "B", "P", "V"
        Fields(1) = Schema20CanonicalReference(Fields(1), CanonicalIds())
        If TagText = "P" Then _
            Fields(5) = Schema20CanonicalReference(Fields(5), CanonicalIds())
    Case "N"
        ' Schema 20 stops reading an operator union payload on node classes
        ' that do not own it. Existing AST helpers use zero for that absence.
        If Fields(5) = "-1" Then Fields(5) = "0"
        If Fields(3) = "root" Then _
            Fields(2) = Schema20CanonicalReference(Fields(2), CanonicalIds())
        Fields(9) = Schema20CanonicalReference(Fields(9), CanonicalIds())
        Fields(10) = Schema20CanonicalReference(Fields(10), CanonicalIds())
    Case "E"
        ' Keep the established CONV sentinel, but present zero for an absent
        ' operator on constants and other non-operator expression classes.
        If Fields(9) = "-1" AndAlso Fields(8) <> "5" AndAlso _
           Fields(11) = "none" Then Fields(9) = "0"
        Fields(13) = Schema20CanonicalReference(Fields(13), CanonicalIds())
        Fields(14) = Schema20CanonicalReference(Fields(14), CanonicalIds())
    Case "I"
        For I = 1 To 3
            Fields(I) = Schema20CanonicalReference(Fields(I), CanonicalIds())
        Next I
    End Select
    Result = Fields(0)
    For I = 1 To Count - 1
        Result += Chr(9) + Fields(I)
    Next I
    Return Result
End Function

#EndIf
' end of fb_linter_semantic_schema20.bi
