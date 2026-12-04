' Project: fb-linter
' -----------------
'
' File: fb_linter_semantic_identity_cache.bi
'
' Purpose:
'
'     Validate schema-27 symbol identity from the frozen in-memory token cache.
'
' Responsibilities:
'
'     - reuse indexed semantic rows instead of reopening the model export
'     - preserve the schema-20 identity and metadata validation contract
'     - retain exact encoded type rows for existing semantic rule consumers
'     - preserve serial publication of the validated identity arrays
'
' Execution boundary:
'
'     The loading thread freezes the token boundary cache before this module is
'     called. Identity and graph validation remain serial. Controlled timings
'     showed that two simultaneous readers slowed both passes through memory
'     and string-runtime contention. Parallel work is therefore confined to
'     the smaller source-cache passes after semantic validation completes.
'
' This file intentionally does NOT contain:
'
'     - semantic-model loading or cache allocation
'     - graph validation
'     - source scanning or finding publication
'     - worker scheduling or finding publication
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_SEMANTIC_IDENTITY_CACHE_BI
#Define FB_LINTER_SEMANTIC_IDENTITY_CACHE_BI

' -------------------------------------------------------------------------
' Identity validation over frozen records
' -------------------------------------------------------------------------

Function FblintValidateSchema27CachedIdentity(LatestTypes() As String, _
    CanonicalIds() As LongInt) As Integer

    Dim As Integer I
    Dim As Integer FirstLine = -1
    Dim As Integer FooterSeen
    Dim As Integer ContextSeen
    Dim As Integer Valid
    Dim As Long RowsConsumed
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
    Dim As Integer RequireExtendedTypes, StablePrimitiveAbi
    Dim As String LineText
    Dim As String ModulePath
    Dim As String DependencyPaths()
    Dim As String Fields(0 To 18)
    Dim As Schema20Identity Identities()
    Dim As Schema20Parameter Parameters()

    Erase LatestTypes
    Erase CanonicalIds
    If Schema27FieldCacheFrozen = 0 OrElse _
       Schema27FieldCacheFrozenOwner <> Schema27IndexNonce OrElse _
       Schema27IndexLoaded = 0 OrElse Schema27RowCount < 1 Then Return 0

    ' Identity storage grows from a small floor. Massive source models can have
    ' many records without having a similarly large symbol domain.
    ReDim Identities(0 To 63, 0 To 2) As Schema20Identity
    ReDim LatestTypes(0 To 63) As String

    For RowIndex As Long = 1 To Schema27RowCount
        If FooterSeen <> 0 OrElse _
           Schema27Fields(RowIndex, Fields()) = 0 Then
            Valid = 0
            Exit For
        End If

        If FirstLine <> 0 Then
            FirstLine = 0
            If Fields(0) <> "FBCSEM" OrElse Fields(1) <> "27" OrElse _
               Len(Fields(2)) = 0 Then Exit For
            RowsConsumed = RowIndex
            Continue For
        End If

        Valid = -1
        CountIndex = 0
        Select Case Fields(0)
        Case "M"
            If Len(ModulePath) > 0 AndAlso _
               (ContextSeen = 0 OrElse _
                Schema20PrimitiveMaskComplete(PrimitiveMask, -1, RequireExtendedTypes) = 0) Then Exit For
            If Len(Fields(1)) = 0 Then Exit For
            ModulePath = Fields(1)
            ContextSeen = 0
            PrimitiveMask = 0
            RequireExtendedTypes = 0
            StablePrimitiveAbi = 0
            CountIndex = 2

        Case "Q"
            If Len(ModulePath) = 0 OrElse ContextSeen <> 0 OrElse _
               Fields(1) <> ModulePath Then Exit For
            For I = 1 To 5
                If Len(Fields(I)) = 0 Then Valid = 0
            Next I
            If Schema20Choice(Fields(6), "|4|8|") = 0 OrElse _
               Schema20Choice(Fields(7), "|little|big|") = 0 OrElse _
               FblintParseSemanticInteger(Fields(6), PointerBytes) = 0 OrElse _
               FblintParseSemanticInteger(Fields(8), WcharBytes) = 0 OrElse _
               WcharBytes = 0 OrElse _
               FblintParseSemanticInteger(Fields(9), DefaultIntegerType) = 0 _
                Then Valid = 0
            ContextSeen = -1
            DetailCount += 1

        Case "Y"
            If ContextSeen = 0 Then Exit For
            Valid = Schema20PrimitiveRecord( _
                Fields(), PointerBytes, PrimitiveMask, -1, (RequireExtendedTypes AndAlso Not StablePrimitiveAbi))
            DetailCount += 1

        Case "S", "P", "V", "N", "E", "B", "I"
            Valid = Schema20PrimaryRecord(Fields(), Identities(), -1)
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
            If Len(Fields(1)) = 0 OrElse Counts(10) >= 5000 Then Exit For
            For I = 0 To Counts(10) - 1
                If DependencyPaths(I) = Fields(1) Then Valid = 0
            Next I
            If Valid = 0 Then Exit For
            ReDim Preserve DependencyPaths(0 To Counts(10)) As String
            DependencyPaths(Counts(10)) = Fields(1)
            CountIndex = 10

        Case "T"
            ' Schema20TypeRecord deliberately retains the exact encoded row.
            ' Other identities consume decoded fields only. Reconstructing
            ' every binary record as TSV duplicates decoding and allocation.
            LineText = Schema27LineText(RowIndex)
            Valid = Schema20TypeRecord( _
                Fields(), LineText, Identities(), LatestTypes())
            DetailCount += 1

        Case "F"
            Valid = Schema20SignatureRecord(Fields(), Identities())
            DetailCount += 1

        Case "G"
            Valid = Schema20ParameterRecord(Fields(), Identities(), _
                Parameters(), ParameterCount, ParameterCapacity)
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
            Valid = Schema20RelationshipRecord(Fields(), Identities(), -1)
            DetailCount += 1

        Case "K", "J", "O", "Z"
            If Fields(0) = "K" AndAlso Fields(1) = "module" Then
                ' Module properties are schema-27 extension records. The row
                ' belongs to its active module rather than a symbol identity;
                ' their payload remains opaque to the legacy identity reader.
                Dim As LongInt PropertyModule
                Valid = (Len(Fields(3)) > 0 AndAlso _
                    FblintParseSemanticInteger(Fields(2), PropertyModule) AndAlso _
                    PropertyModule = Schema27Rows(RowIndex).ModuleOrdinal)
            ElseIf Fields(0) = "K" AndAlso Fields(1) = "diagnostic" Then
                ' Reported context belongs to a compiler diagnostic identity,
                ' which is indexed by schema 27 rather than the symbol table.
                Dim As LongInt DiagnosticRow = Schema27Find("DI", Fields(2))
                Valid = (Len(Fields(3)) > 0 AndAlso DiagnosticRow > 0)
                If Valid Then Valid = (Schema27Rows(DiagnosticRow).ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal)
            Else
                Valid = Schema20OtherDetail(Fields(), Identities(), -1)
            End If
            DetailCount += 1

        Case "CAP"
            If Fields(2) = "extended-integer-type-abi" AndAlso Fields(3) = "available" Then RequireExtendedTypes = -1
            If Fields(2) = "stable-primitive-type-abi-v1" AndAlso Fields(3) = "available" Then StablePrimitiveAbi = -1
            DetailCount += 1

        Case "END"
            If Fields(1) <> "27" OrElse ContextSeen = 0 OrElse _
               Schema20PrimitiveMaskComplete(PrimitiveMask, -1, RequireExtendedTypes) = 0 OrElse _
               Counts(2) = 0 OrElse Schema20Flag(Fields(11)) = 0 Then Exit For
            For I = 2 To 10
                If FblintParseSemanticInteger(Fields(I), FooterValue) = 0 _
                   OrElse FooterValue <> Counts(I) Then Valid = 0
            Next I
            If FblintParseSemanticInteger(Fields(12), FooterValue) = 0 _
               OrElse FooterValue <> DetailCount Then Valid = 0
            If Valid = 0 Then Exit For
            FooterSeen = -1

        Case Else
            ' Schema27Add and the source validator have already checked the
            ' shape of extension records. They still contribute to END detail.
            If Fields(0) = "R" OrElse Fields(0) = "FBCSEM" Then Exit For
            DetailCount += 1
        End Select

        If Valid = 0 Then Exit For
        If CountIndex > 0 Then Counts(CountIndex) += 1
        RowsConsumed = RowIndex
    Next RowIndex

    Valid = (FooterSeen <> 0 AndAlso RowsConsumed = Schema27RowCount)
    If Valid = 0 AndAlso RowsConsumed < Schema27RowCount Then
        Dim As LongInt FailedRow = RowsConsumed + 1
        TraceLog "schema 27 identity rejected row " + LTrim(Str(FailedRow)) + ": " + Left(Schema27LineText(FailedRow), 512)
    End If
    If Valid <> 0 Then
        ReDim CanonicalIds(0 To Counts(4)) As LongInt
        Valid = Schema20MetadataComplete(Identities(), Parameters(), _
            ParameterCount, Counts(), CanonicalIds())
    End If
    If Valid = 0 Then
        Erase LatestTypes
        Erase CanonicalIds
    End If
    Return Valid
End Function

#EndIf
' end of fb_linter_semantic_identity_cache.bi
