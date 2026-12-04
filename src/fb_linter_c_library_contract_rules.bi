''
'' Project: fb-linter semantic rules
'' ---------------------------------
''
'' File: fb_linter_c_library_contract_rules.bi
''
'' Purpose:
''
''     Check compiler-selected calls against portable C library argument
''     contracts derived from LLVM's StdLibraryFunctions checker.
''
'' Responsibilities:
''
''     * bind bodyless external C procedures by alias and exact ABI shape
''     * retain a bounded table of null, range and buffer preconditions
''     * use converted constants and compiler-owned fixed storage extents
''     * stage findings atomically at verified argument or macro sites
''
'' This file intentionally does NOT contain:
''
''     * C library return-value or errno modelling
''     * FILE stream state, lifetime, taint or raw-memory flow analysis
''     * source-text call parsing or automatic fixes
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_C_LIBRARY_CONTRACT_RULES_BI
#Define FB_LINTER_C_LIBRARY_CONTRACT_RULES_BI

'' -------------------------------------------------------------------------
'' Bounded contract representation
'' -------------------------------------------------------------------------

Const C_LIBRARY_CONTRACT_LIMIT As LongInt = 384
Const C_LIBRARY_FINDING_LIMIT As LongInt = 4096
Const C_LIBRARY_ARGUMENT_LIMIT As Integer = 16
Const C_LIBRARY_ALIAS_BUCKETS As Integer = 257
Const C_LIBRARY_ARRAY_RANK_LIMIT As Integer = 32
Const C_LIBRARY_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT

Const C_LIBRARY_CONTRACT_NOT_NULL As UByte = 1
Const C_LIBRARY_CONTRACT_RANGE As UByte = 2
Const C_LIBRARY_CONTRACT_BUFFER As UByte = 3

Type CLibraryInteger
    Magnitude As ULongInt
    NegativeValue As Integer
End Type

Type CLibraryContract
    AliasText As String
    SignatureText As String
    Description As String
    Kind As UByte
    ArgumentOrdinal As Integer
    SizeOrdinal As Integer
    MultiplierOrdinal As Integer
    AllowNull As Integer
    MinimumValue As CLibraryInteger
    MaximumValue As CLibraryInteger
    HasSpecialValue As Integer
    SpecialValue As CLibraryInteger
    NextContract As LongInt
End Type

Type CLibraryFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Type CLibraryContext
    Calls As SemanticCallIndex
    Contracts(Any) As CLibraryContract
    ContractCount As LongInt
    AliasHeads(0 To C_LIBRARY_ALIAS_BUCKETS - 1) As LongInt
    Blocks(Any) As CompilerControlBlock
    BlockSlots(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    BlockCount As LongInt
End Type

'' -------------------------------------------------------------------------
'' Contract-table construction and validation
'' -------------------------------------------------------------------------

Private Function CLibraryAliasHash(ByRef AliasText As String) As Integer
    Dim As ULongInt HashValue = 2166136261UL
    For Position As Integer = 1 To Len(AliasText)
        HashValue Xor= CULng(Asc(Mid(AliasText, Position, 1)))
        HashValue *= 16777619UL
    Next Position
    Return CInt(HashValue Mod C_LIBRARY_ALIAS_BUCKETS)
End Function

Private Function CLibrarySignatureArgumentCount(ByRef SignatureText As String, _
    ByRef HasVararg As Integer) As Integer
    HasVararg = 0
    If Len(SignatureText) < 2 OrElse Mid(SignatureText, 2, 1) <> "/" Then Return -1
    Dim As String ArgumentsText = Mid(SignatureText, 3)
    For Position As Integer = 1 To Len(ArgumentsText)
        Dim As String KindText = Mid(ArgumentsText, Position, 1)
        If KindText = "*" Then
            If Position <> Len(ArgumentsText) OrElse HasVararg Then Return -1
            HasVararg = -1
        ElseIf InStr("viunsapcCwx", KindText) = 0 Then
            Return -1
        End If
    Next Position
    If InStr("viunsapcCwx", Left(SignatureText, 1)) = 0 Then Return -1
    Return Len(ArgumentsText)
End Function

Private Function CLibraryAppendContract(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef ContractValue As CLibraryContract, _
    ByRef FailureText As String) As Integer
    If ContractCount >= C_LIBRARY_CONTRACT_LIMIT Then
        FailureText = "C library contract limit exceeded"
        Return 0
    End If
    ContractValue.AliasText = LCase(Trim(ContractValue.AliasText))
    Dim As Integer HasVararg
    Dim As Integer ParameterCount = _
        CLibrarySignatureArgumentCount(ContractValue.SignatureText, HasVararg)
    If Len(ContractValue.AliasText) = 0 OrElse ParameterCount < 0 OrElse _
       ContractValue.ArgumentOrdinal < 0 OrElse _
       ContractValue.ArgumentOrdinal >= ParameterCount - IIf(HasVararg, 1, 0) Then
        FailureText = "C library contract definition is invalid"
        Return 0
    End If
    If ContractValue.Kind = C_LIBRARY_CONTRACT_BUFFER Then
        If ContractValue.SizeOrdinal < -1 OrElse _
           ContractValue.SizeOrdinal >= ParameterCount - IIf(HasVararg, 1, 0) OrElse _
           ContractValue.MultiplierOrdinal < -1 OrElse _
           ContractValue.MultiplierOrdinal >= ParameterCount - IIf(HasVararg, 1, 0) OrElse _
           (ContractValue.SizeOrdinal < 0 AndAlso _
            ContractValue.MultiplierOrdinal >= 0) Then
            FailureText = "C library buffer contract definition is invalid"
            Return 0
        End If
    ElseIf ContractValue.SizeOrdinal <> -1 OrElse _
           ContractValue.MultiplierOrdinal <> -1 Then
        FailureText = "C library non-buffer contract has size operands"
        Return 0
    End If
    If ContractValue.Kind <> C_LIBRARY_CONTRACT_NOT_NULL AndAlso _
       ContractValue.Kind <> C_LIBRARY_CONTRACT_RANGE AndAlso _
       ContractValue.Kind <> C_LIBRARY_CONTRACT_BUFFER Then
        FailureText = "C library contract kind is invalid"
        Return 0
    End If
    For Slot As LongInt = 0 To ContractCount - 1
        With Contracts(Slot)
            If .AliasText = ContractValue.AliasText AndAlso _
               .SignatureText <> ContractValue.SignatureText Then
                FailureText = "C library alias has conflicting signatures"
                Return 0
            End If
            If .AliasText = ContractValue.AliasText AndAlso _
               .Kind = ContractValue.Kind AndAlso _
               .ArgumentOrdinal = ContractValue.ArgumentOrdinal AndAlso _
               .SizeOrdinal = ContractValue.SizeOrdinal AndAlso _
               .MultiplierOrdinal = ContractValue.MultiplierOrdinal Then
                FailureText = "C library contract is duplicated"
                Return 0
            End If
        End With
    Next Slot
    Contracts(ContractCount) = ContractValue
    ContractCount += 1
    Return -1
End Function

Private Function CLibraryAddNotNull(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByRef Description As String, ByRef FailureText As String) As Integer
    Dim As CLibraryContract ContractValue
    ContractValue.AliasText = AliasText
    ContractValue.SignatureText = SignatureText
    ContractValue.Description = Description
    ContractValue.Kind = C_LIBRARY_CONTRACT_NOT_NULL
    ContractValue.ArgumentOrdinal = ArgumentOrdinal
    ContractValue.SizeOrdinal = -1
    ContractValue.MultiplierOrdinal = -1
    Return CLibraryAppendContract(Contracts(), ContractCount, ContractValue, _
        FailureText)
End Function

Private Function CLibraryAddRange(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByVal MinimumMagnitude As ULongInt, ByVal MinimumNegative As Integer, _
    ByVal MaximumMagnitude As ULongInt, ByVal MaximumNegative As Integer, _
    ByVal HasSpecialValue As Integer, ByVal SpecialMagnitude As ULongInt, _
    ByVal SpecialNegative As Integer, ByRef Description As String, _
    ByRef FailureText As String) As Integer
    Dim As CLibraryContract ContractValue
    ContractValue.AliasText = AliasText
    ContractValue.SignatureText = SignatureText
    ContractValue.Description = Description
    ContractValue.Kind = C_LIBRARY_CONTRACT_RANGE
    ContractValue.ArgumentOrdinal = ArgumentOrdinal
    ContractValue.SizeOrdinal = -1
    ContractValue.MultiplierOrdinal = -1
    ContractValue.MinimumValue.Magnitude = MinimumMagnitude
    ContractValue.MinimumValue.NegativeValue = MinimumNegative
    ContractValue.MaximumValue.Magnitude = MaximumMagnitude
    ContractValue.MaximumValue.NegativeValue = MaximumNegative
    ContractValue.HasSpecialValue = HasSpecialValue
    ContractValue.SpecialValue.Magnitude = SpecialMagnitude
    ContractValue.SpecialValue.NegativeValue = SpecialNegative
    Return CLibraryAppendContract(Contracts(), ContractCount, ContractValue, _
        FailureText)
End Function

Private Function CLibraryAddBuffer(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByVal SizeOrdinal As Integer, ByVal MultiplierOrdinal As Integer, _
    ByVal ConcreteSize As ULongInt, ByVal AllowNull As Integer, _
    ByRef Description As String, ByRef FailureText As String) As Integer
    Dim As CLibraryContract ContractValue
    ContractValue.AliasText = AliasText
    ContractValue.SignatureText = SignatureText
    ContractValue.Description = Description
    ContractValue.Kind = C_LIBRARY_CONTRACT_BUFFER
    ContractValue.ArgumentOrdinal = ArgumentOrdinal
    ContractValue.SizeOrdinal = SizeOrdinal
    ContractValue.MultiplierOrdinal = MultiplierOrdinal
    ContractValue.AllowNull = AllowNull
    ContractValue.MinimumValue.Magnitude = ConcreteSize
    Return CLibraryAppendContract(Contracts(), ContractCount, ContractValue, _
        FailureText)
End Function

Private Function CLibraryAddDescriptor(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByRef FailureText As String) As Integer
    Return CLibraryAddRange(Contracts(), ContractCount, AliasText, _
        SignatureText, ArgumentOrdinal, 0, 0, &H7FFFFFFFULL, 0, 0, 0, 0, _
        "a nonnegative file descriptor", FailureText)
End Function

Private Function CLibraryAddDirectoryDescriptor( _
    Contracts() As CLibraryContract, ByRef ContractCount As LongInt, _
    ByRef AliasText As String, ByRef SignatureText As String, _
    ByVal ArgumentOrdinal As Integer, ByRef FailureText As String) As Integer
    '' LLVM reads AT_FDCWD from the target preprocessor and falls back to -100.
    '' FreeBASIC's semantic model retains the converted value but not the macro
    '' definition used by an imported header, so accepting -100 is conservative:
    '' it can suppress a warning on an exotic target but cannot create one.
    Return CLibraryAddRange(Contracts(), ContractCount, AliasText, _
        SignatureText, ArgumentOrdinal, 0, 0, &H7FFFFFFFULL, 0, -1, 100, -1, _
        "a nonnegative directory descriptor or AT_FDCWD", FailureText)
End Function

Private Function CLibraryAddNotNullList(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasesText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByRef Description As String, ByRef FailureText As String) As Integer
    Dim As Integer ItemStart = 1
    Do
        Dim As Integer Separator = InStr(ItemStart, AliasesText, "|")
        Dim As String AliasText
        If Separator = 0 Then
            AliasText = Mid(AliasesText, ItemStart)
        Else
            AliasText = Mid(AliasesText, ItemStart, Separator - ItemStart)
        End If
        If Len(AliasText) = 0 OrElse _
           CLibraryAddNotNull(Contracts(), ContractCount, AliasText, _
               SignatureText, ArgumentOrdinal, Description, FailureText) = 0 Then _
            Return 0
        If Separator = 0 Then Exit Do
        ItemStart = Separator + 1
    Loop
    Return -1
End Function

Private Function CLibraryAddDescriptorList(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasesText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByRef FailureText As String) As Integer
    Dim As Integer ItemStart = 1
    Do
        Dim As Integer Separator = InStr(ItemStart, AliasesText, "|")
        Dim As String AliasText
        If Separator = 0 Then
            AliasText = Mid(AliasesText, ItemStart)
        Else
            AliasText = Mid(AliasesText, ItemStart, Separator - ItemStart)
        End If
        If Len(AliasText) = 0 OrElse _
           CLibraryAddDescriptor(Contracts(), ContractCount, AliasText, _
               SignatureText, ArgumentOrdinal, FailureText) = 0 Then Return 0
        If Separator = 0 Then Exit Do
        ItemStart = Separator + 1
    Loop
    Return -1
End Function

Private Function CLibraryAddBufferList(Contracts() As CLibraryContract, _
    ByRef ContractCount As LongInt, ByRef AliasesText As String, _
    ByRef SignatureText As String, ByVal ArgumentOrdinal As Integer, _
    ByVal SizeOrdinal As Integer, ByVal MultiplierOrdinal As Integer, _
    ByVal ConcreteSize As ULongInt, ByVal AllowNull As Integer, _
    ByRef Description As String, ByRef FailureText As String) As Integer
    Dim As Integer ItemStart = 1
    Do
        Dim As Integer Separator = InStr(ItemStart, AliasesText, "|")
        Dim As String AliasText
        If Separator = 0 Then
            AliasText = Mid(AliasesText, ItemStart)
        Else
            AliasText = Mid(AliasesText, ItemStart, Separator - ItemStart)
        End If
        If Len(AliasText) = 0 OrElse _
           CLibraryAddBuffer(Contracts(), ContractCount, AliasText, _
               SignatureText, ArgumentOrdinal, SizeOrdinal, _
               MultiplierOrdinal, ConcreteSize, AllowNull, Description, _
               FailureText) = 0 Then Return 0
        If Separator = 0 Then Exit Do
        ItemStart = Separator + 1
    Loop
    Return -1
End Function

Private Function CLibraryBuildCoreContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    '' ISO C character and environment contracts. The upstream checker only
    '' diagnoses the ctype entries that carry explicit argument constraints.
    If CLibraryAddRange(Context.Contracts(), Context.ContractCount, "isalnum", _
       "i/i", 0, 0, 0, 255, 0, -1, 1, -1, _
       "an unsigned char value or EOF", FailureText) = 0 Then Return 0
    For AliasIndex As Integer = 0 To 2
        Dim As String AliasText = "toascii"
        If AliasIndex = 0 Then AliasText = "toupper"
        If AliasIndex = 1 Then AliasText = "tolower"
        If CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
           AliasText, "i/i", 0, 0, 0, 255, 0, -1, 1, -1, _
           "an unsigned char value or EOF", FailureText) = 0 Then Return 0
    Next AliasIndex
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getenv", "c/c", 0, "a non-null environment-variable name", _
       FailureText) = 0 Then Return 0

    '' Stream ownership, state, EOF and seek-origin checks belong to
    '' FBL-IO-023. These entries retain independent buffer, mode, descriptor
    '' and position-object preconditions without emitting duplicate stream
    '' null findings.
    If CLibraryAddBufferList(Context.Contracts(), Context.ContractCount, _
       "fread|fwrite", "s/pssp", 0, 1, 2, 0, 0, _
       "storage for size times item-count bytes", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fopen", "p/cc", 0, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fopen", "p/cc", 1, "a non-null mode string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fdopen", "p/ic", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fdopen", "p/ic", 1, "a non-null mode string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "freopen", "p/ccp", 1, "a non-null mode string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "popen", "p/cc", 0, "a non-null command string", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "popen", "p/cc", 1, "a non-null mode string", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pclose", "i/p", 0, "a non-null process stream", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fgets", "c/cip", 0, "a non-null destination buffer", _
       FailureText) = 0 OrElse _
       CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
       "fgets", "c/cip", 1, 0, 0, &H7FFFFFFFULL, 0, 0, 0, 0, _
       "a nonnegative buffer size", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "fgets", "c/cip", 0, 1, -1, 0, 0, _
       "storage for the requested character count", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fputs", "i/cp", 0, "a non-null source string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
       "ungetc", "i/ip", 0, 0, 0, 255, 0, -1, 1, -1, _
       "an unsigned char value or EOF", FailureText) = 0 Then Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "fgetpos|fsetpos", "i/pp", 1, "a non-null position object", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "a64l", "n/c", 0, "a non-null base-64 string", FailureText) = 0 OrElse _
       CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
       "l64a", "c/n", 0, 0, 0, &H7FFFFFFFFFFFFFFFULL, 0, 0, 0, 0, _
       "a nonnegative value", FailureText) = 0 Then Return 0

    Return -1
End Function

Private Function CLibraryBuildPathContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    '' Filesystem, descriptor and directory contracts.
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "open", "i/ci*", 0, "a non-null pathname", FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "openat", "i/ici*", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "openat", "i/ici*", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "access", "i/ci", 0, "a non-null pathname", FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "faccessat", "i/icii", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "faccessat", "i/icii", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "dup", "i/i", 0, FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "dup2", "i/ii", 0, FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "dup2", "i/ii", 1, FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fdatasync", "i/i", 0, FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fsync", "i/i", 0, FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fnmatch", "i/cci", 0, "a non-null pattern", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fnmatch", "i/cci", 1, "a non-null input string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "truncate", "i/cn", 0, "a non-null pathname", FailureText) = 0 Then Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "symlink|link", "i/cc", 0, "a non-null source pathname", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "symlink|link", "i/cc", 1, "a non-null destination pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "symlinkat", "i/cic", 0, "a non-null source pathname", _
       FailureText) = 0 OrElse _
       CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "symlinkat", "i/cic", 1, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "symlinkat", "i/cic", 2, "a non-null destination pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "lockf", "i/iin", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "creat", "i/ca", 0, "a non-null pathname", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "dirfd", "i/p", 0, "a non-null directory stream", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "closedir", "i/p", 0, "a non-null directory stream", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "strdup", "c/c", 0, "a non-null source string", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "strndup", "c/cs", 0, "a non-null source string", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "wcsdup", "w/w", 0, "a non-null wide source string", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "mkstemp", "i/c", 0, "a non-null writable template", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "mkdtemp", "c/c", 0, "a non-null writable template", _
       FailureText) = 0 Then Return 0
    If CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "getcwd", "c/cs", 0, 1, -1, 0, -1, _
       "storage for the requested path size", FailureText) = 0 Then Return 0

    Return -1
End Function

Private Function CLibraryBuildMetadataContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "mkdir|chmod", "i/ca", 0, "a non-null pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "mkdirat", "i/ica", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "mkdirat", "i/ica", 1, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "fchmodat", "i/icai", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fchmodat", "i/icai", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "mknod", "i/caa", 0, "a non-null pathname", FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "mknodat", "i/icaa", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "mknodat", "i/icaa", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fchmod", "i/ia", 0, FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "fchownat", "i/icaai", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fchownat", "i/icaai", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "chown|lchown", "i/caa", 0, "a non-null pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fchown", "i/iaa", 0, FailureText) = 0 Then Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "rmdir|chdir|unlink", "i/c", 0, "a non-null pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "linkat", "i/icici", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "linkat", "i/icici", 1, "a non-null source pathname", _
       FailureText) = 0 OrElse _
       CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "linkat", "i/icici", 2, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "linkat", "i/icici", 3, "a non-null destination pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "unlinkat", "i/ici", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "unlinkat", "i/ici", 1, "a non-null pathname", FailureText) = 0 Then _
        Return 0

    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fstat", "i/ip", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fstat", "i/ip", 1, "a non-null status buffer", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "stat|lstat", "i/cp", 0, "a non-null pathname", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "stat|lstat", "i/cp", 1, "a non-null status buffer", _
       FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "fstatat", "i/icpi", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fstatat", "i/icpi", 1, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "fstatat", "i/icpi", 2, "a non-null status buffer", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "opendir", "p/c", 0, "a non-null directory name", FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fdopendir", "p/i", 0, FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "isatty", "i/i", 0, FailureText) = 0 Then Return 0
    If CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
       "close", "i/i", 0, 1, -1, &H7FFFFFFFULL, 0, 0, 0, 0, _
       "a descriptor value of -1 or greater", FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "fpathconf", "n/ii", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pathconf", "n/ci", 0, "a non-null pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "rewinddir", "v/p", 0, "a non-null directory stream", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "seekdir", "v/pn", 0, "a non-null directory stream", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "rand_r", "i/p", 0, "a non-null seed object", FailureText) = 0 Then Return 0

    For AliasIndex As Integer = 0 To 1
        Dim As String AliasText = IIf(AliasIndex = 0, "mmap", "mmap64")
        If CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
           AliasText, "p/psiiin", 1, 1, 0, &HFFFFFFFFFFFFFFFFULL, 0, _
           0, 0, 0, "a nonzero mapping length", FailureText) = 0 OrElse _
           CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
           AliasText, "p/psiiin", 4, 1, -1, &H7FFFFFFFULL, 0, _
           0, 0, 0, "a descriptor value of -1 or greater", _
           FailureText) = 0 Then Return 0
    Next AliasIndex
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pipe", "i/p", 0, "a non-null two-descriptor buffer", _
       FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "lseek", "n/ini", 0, FailureText) = 0 Then Return 0

    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "readlink", "n/ccs", 0, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "readlink", "n/ccs", 1, "a non-null destination buffer", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "readlink", "n/ccs", 1, 2, -1, 0, 0, _
       "storage for the requested byte count", FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "readlinkat", "n/iccs", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "readlinkat", "n/iccs", 1, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "readlinkat", "n/iccs", 2, "a non-null destination buffer", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "readlinkat", "n/iccs", 2, 3, -1, 0, 0, _
       "storage for the requested byte count", FailureText) = 0 Then Return 0
    If CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "renameat", "i/icic", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "renameat", "i/icic", 1, "a non-null source pathname", FailureText) = 0 OrElse _
       CLibraryAddDirectoryDescriptor(Context.Contracts(), Context.ContractCount, _
       "renameat", "i/icic", 2, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "renameat", "i/icic", 3, "a non-null destination pathname", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "realpath", "c/cc", 0, "a non-null input pathname", FailureText) = 0 Then _
        Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "execv|execvp", "i/cC", 0, "a non-null executable name", _
       FailureText) = 0 Then Return 0
    If CLibraryAddRange(Context.Contracts(), Context.ContractCount, _
       "getopt", "i/iCc", 0, 0, 0, &H7FFFFFFFULL, 0, 0, 0, 0, _
       "a nonnegative argument count", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getopt", "i/iCc", 1, "a non-null argument vector", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getopt", "i/iCc", 2, "a non-null option string", FailureText) = 0 Then _
        Return 0

    Return -1
End Function

Private Function CLibraryBuildSocketContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    '' POSIX socket contracts.
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "accept", "i/ipp", 0, FailureText) = 0 Then Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "bind", "i/ipa", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "bind", "i/ipa", 1, "a non-null socket address", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "bind", "i/ipa", 1, 2, -1, 0, 0, _
       "storage for the socket-address length", FailureText) = 0 Then Return 0
    If CLibraryAddDescriptorList(Context.Contracts(), Context.ContractCount, _
       "getpeername|getsockname", "i/ipp", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "getpeername|getsockname", "i/ipp", 1, _
       "a non-null socket-address buffer", FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "getpeername|getsockname", "i/ipp", 2, _
       "a non-null address-length object", FailureText) = 0 Then Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "connect", "i/ipa", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "connect", "i/ipa", 1, "a non-null socket address", FailureText) = 0 Then _
        Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "recvfrom", "n/ipsipp", 0, FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "recvfrom", "n/ipsipp", 1, 2, -1, 0, 0, _
       "storage for the requested transfer length", FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "sendto", "n/ipsipa", 0, FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "sendto", "n/ipsipa", 1, 2, -1, 0, 0, _
       "storage for the requested transfer length", FailureText) = 0 Then Return 0
    If CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "listen", "i/ii", 0, FailureText) = 0 Then Return 0
    If CLibraryAddDescriptorList(Context.Contracts(), Context.ContractCount, _
       "recv|send", "n/ipsi", 0, FailureText) = 0 OrElse _
       CLibraryAddBufferList(Context.Contracts(), Context.ContractCount, _
       "recv|send", "n/ipsi", 1, 2, -1, 0, 0, _
       "storage for the requested transfer length", FailureText) = 0 OrElse _
       CLibraryAddDescriptorList(Context.Contracts(), Context.ContractCount, _
       "recvmsg|sendmsg", "n/ipi", 0, FailureText) = 0 Then Return 0
    If CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "setsockopt", "i/iiipa", 3, 4, -1, 0, 0, _
       "storage for the option length", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getsockopt", "i/iiipp", 3, "a non-null option buffer", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getsockopt", "i/iiipp", 4, "a non-null option-length object", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "socketpair", "i/iiip", 3, "a non-null two-descriptor buffer", _
       FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "shutdown", "i/ii", 0, FailureText) = 0 Then Return 0
    If CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "getnameinfo", "i/pacacai", 0, 1, -1, 0, 0, _
       "storage for the socket-address length", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "getnameinfo", "i/pacacai", 2, 3, -1, 0, 0, _
       "storage for the node-name length", FailureText) = 0 OrElse _
       CLibraryAddBuffer(Context.Contracts(), Context.ContractCount, _
       "getnameinfo", "i/pacacai", 4, 5, -1, 0, 0, _
       "storage for the service-name length", FailureText) = 0 Then Return 0

    Return -1
End Function

Private Function CLibraryBuildTimeContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    '' Time and threading contracts.
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "utime", "i/cp", 0, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddDescriptor(Context.Contracts(), Context.ContractCount, _
       "futimens", "i/ip", 0, FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "utimensat", "i/icpi", 1, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "utimes", "i/cp", 0, "a non-null pathname", FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "nanosleep", "i/pp", 0, "a non-null requested-time object", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "localtime|gmtime", "p/p", 0, "a non-null time object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "localtime_r|gmtime_r", "p/pp", 0, "a non-null time object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "localtime_r|gmtime_r", "p/pp", 1, "a non-null result object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "asctime_r|ctime_r", "c/pc", 0, "a non-null time object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "asctime_r|ctime_r", "c/pc", 1, "a non-null result buffer", _
       FailureText) = 0 OrElse _
       CLibraryAddBufferList(Context.Contracts(), Context.ContractCount, _
       "asctime_r|ctime_r", "c/pc", 1, -1, -1, 26, 0, _
       "storage for at least 26 characters", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "clock_gettime", "i/ap", 1, "a non-null result object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "getitimer", "i/ip", 1, "a non-null result object", FailureText) = 0 Then _
        Return 0

    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "pthread_cond_signal|pthread_cond_broadcast|pthread_attr_destroy|" + _
       "pthread_attr_init|pthread_mutex_destroy|pthread_mutex_lock|" + _
       "pthread_mutex_trylock|pthread_mutex_unlock", "i/p", 0, _
       "a non-null pthread object", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pthread_create", "i/pppp", 0, "a non-null thread result object", _
       FailureText) = 0 OrElse _
       CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pthread_create", "i/pppp", 2, "a non-null start routine", _
       FailureText) = 0 Then Return 0
    If CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "pthread_attr_getstacksize|pthread_attr_getguardsize", "i/pp", 0, _
       "a non-null attribute object", FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "pthread_attr_getstacksize|pthread_attr_getguardsize", "i/pp", 1, _
       "a non-null size result object", FailureText) = 0 OrElse _
       CLibraryAddNotNullList(Context.Contracts(), Context.ContractCount, _
       "pthread_attr_setstacksize|pthread_attr_setguardsize", "i/ps", 0, _
       "a non-null attribute object", FailureText) = 0 Then Return 0
    If CLibraryAddNotNull(Context.Contracts(), Context.ContractCount, _
       "pthread_mutex_init", "i/pp", 0, "a non-null mutex object", _
       FailureText) = 0 Then Return 0

    Return -1
End Function

Private Function CLibraryBuildContracts(ByRef Context As CLibraryContext, _
    ByRef FailureText As String) As Integer
    ReDim Context.Contracts(0 To C_LIBRARY_CONTRACT_LIMIT - 1)
    Context.ContractCount = 0
    If CLibraryBuildCoreContracts(Context, FailureText) = 0 OrElse _
       CLibraryBuildPathContracts(Context, FailureText) = 0 OrElse _
       CLibraryBuildMetadataContracts(Context, FailureText) = 0 OrElse _
       CLibraryBuildSocketContracts(Context, FailureText) = 0 OrElse _
       CLibraryBuildTimeContracts(Context, FailureText) = 0 Then Return 0

    '' Build a bounded hash index only after every table invariant passes.
    For Slot As LongInt = Context.ContractCount - 1 To 0 Step -1
        Dim As Integer Bucket = CLibraryAliasHash(Context.Contracts(Slot).AliasText)
        Context.Contracts(Slot).NextContract = Context.AliasHeads(Bucket)
        Context.AliasHeads(Bucket) = Slot + 1
    Next Slot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Exact bodyless C procedure identity and ABI signatures
'' -------------------------------------------------------------------------

Private Function CLibraryEffectiveType(ByVal SymbolId As LongInt, _
    ByVal IsFormal As Integer, ByRef PrimitiveText As String, _
    ByRef SubtypeId As LongInt, ByRef PointerDepth As LongInt, _
    ByRef StorageBytes As LongInt, ByRef TypeRow As LongInt) As Integer
    Dim As String PassingMode = "byval"
    If IsFormal Then
        Dim As LongInt FormalRow = SymbolId
        If FormalRow = 0 Then Return 0
        PassingMode = Schema27Value(FormalRow, 4)
        If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0
        SymbolId = Schema27Number(FormalRow, 2)
    End If
    TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    If PassingMode = "byref" Then PointerDepth += 1
    Return -1
End Function

Private Function CLibraryTypeMatches(ByVal SymbolOrFormal As LongInt, _
    ByVal IsFormal As Integer, ByRef KindText As String) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CLibraryEffectiveType(SymbolOrFormal, IsFormal, PrimitiveText, _
       SubtypeId, PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(TypeRow).ModuleOrdinal
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
    Select Case KindText
    Case "x"
        Return -1
    Case "p"
        Return (PointerDepth >= 1 AndAlso StorageBytes = PointerBytes)
    Case "c"
        Return (PointerDepth = 1 AndAlso SubtypeId = 0 AndAlso _
            Schema20Choice(PrimitiveText, "|zstring|byte|ubyte|") <> 0)
    Case "C"
        Return (PointerDepth = 2 AndAlso SubtypeId = 0 AndAlso _
            Schema20Choice(PrimitiveText, "|zstring|byte|ubyte|") <> 0)
    Case "w"
        Return (PointerDepth = 1 AndAlso SubtypeId = 0 AndAlso _
            PrimitiveText = "wstring")
    End Select
    If PointerDepth <> 0 OrElse SubtypeId <> 0 OrElse StorageBytes < 1 OrElse _
       StorageBytes > 8 Then Return 0
    Select Case KindText
    Case "i"
        Return (StorageBytes = 4 AndAlso _
            Schema20Choice(PrimitiveText, "|long|integer|") <> 0)
    Case "u"
        Return (StorageBytes = 4 AndAlso _
            Schema20Choice(PrimitiveText, "|ulong|uinteger|") <> 0)
    Case "n"
        Return (Schema20Choice(PrimitiveText, _
            "|byte|short|long|integer|longint|") <> 0)
    Case "a"
        Return (Schema20Choice(PrimitiveText, _
            "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|") <> 0)
    Case "s"
        Return (StorageBytes = PointerBytes AndAlso _
            Schema20Choice(PrimitiveText, _
                "|ubyte|ushort|ulong|uinteger|ulongint|") <> 0)
    End Select
    Return 0
End Function

Private Function CLibrarySignatureMatches(ByVal ProcedureId As LongInt, _
    ByRef SignatureText As String) As Integer
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 Then Return 0
    Dim As String CallingConvention = Schema27Value(ProcedureRow, 3)
    If CallingConvention <> "cdecl" Then
        Dim As LongInt TargetRow = Schema27Find("Q", _
            LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
        If CallingConvention <> "stdcall" OrElse _
           Schema27Value(TargetRow, 2) <> "win64" OrElse _
           Schema27Number(TargetRow, 6) <> 8 Then Return 0
    End If
    Dim As Integer HasVararg
    Dim As Integer ParameterCount = _
        CLibrarySignatureArgumentCount(SignatureText, HasVararg)
    If ParameterCount < 0 OrElse _
       Schema27Number(ProcedureRow, 4) <> ParameterCount Then Return 0
    Dim As String ReturnKind = Left(SignatureText, 1)
    If ReturnKind = "v" Then
        If Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    Else
        If Schema27Value(ProcedureRow, 2) <> "function" OrElse _
           CLibraryTypeMatches(ProcedureId, 0, ReturnKind) = 0 Then Return 0
    End If
    Dim As String ArgumentsText = Mid(SignatureText, 3)
    Dim As Integer FixedCount = ParameterCount - IIf(HasVararg, 1, 0)
    For Ordinal As Integer = 0 To FixedCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", _
            LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
        Dim As String KindText = Mid(ArgumentsText, Ordinal + 1, 1)
        If CLibraryTypeMatches(FormalRow, -1, KindText) = 0 Then Return 0
    Next Ordinal
    If HasVararg Then
        Dim As LongInt VarargOrdinal = ParameterCount - 1
        Dim As LongInt VarargRow = Schema27Find("G", _
            LTrim(Str(ProcedureId)), LTrim(Str(VarargOrdinal)))
        If VarargRow = 0 OrElse Schema27Value(VarargRow, 4) <> "vararg" Then _
            Return 0
    End If
    Return -1
End Function

Private Function CLibraryExternalAlias(ByRef Context As CLibraryContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If Len(AliasText) > 0 OrElse WorkLeft < 0 Then Return AliasText
    If SemanticCallIndexLive(Context.Calls) = 0 OrElse CallSlot < 1 OrElse _
       CallSlot > Context.Calls.NodeCount Then Return ""

    '' The shared query deliberately rejects variadic procedures. open() and
    '' openat() have fixed constrained prefixes followed by an ellipsis, so
    '' validate that narrow ABI form here without admitting arbitrary calls.
    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As String IdentityText = Schema27Value(CallRow, 1)
    Dim As String SymbolText = Schema27Value(CallRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    Dim As LongInt ProcedureRow = Schema27Find("F", SymbolText)
    AliasText = Schema27Value(SymbolRow, 15)
    If AliasText <> "open" AndAlso AliasText <> "openat" Then Return ""
    If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       Schema27Property(IdentityText, "call-kind") <> "direct" OrElse _
       Context.Calls.Nodes(CallSlot).LeftSlot <> 0 OrElse _
       Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Value(ProcedureRow, 3) <> "cdecl" OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    Dim As LongInt ParameterCount = Schema27Number(ProcedureRow, 4)
    If ParameterCount < 1 Then Return ""
    Dim As LongInt VarargRow = Schema27Find("G", SymbolText, _
        LTrim(Str(ParameterCount - 1)))
    If VarargRow = 0 OrElse Schema27Value(VarargRow, 4) <> "vararg" Then Return ""
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C library procedure-body budget exceeded", FailureText) = 0 Then _
            Return ""
        If Schema27Value(BodyRow, 1) = SymbolText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Dim As String LinkageText = Schema27Value(Schema27Find( _
        "K", "symbol", SymbolText, "procedure-linkage"), 4)
    If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
    Return AliasText
End Function

'' -------------------------------------------------------------------------
'' Reachable selected arguments and fixed storage extents
'' -------------------------------------------------------------------------

Private Function CLibraryIndexControlFlow(ByRef Context As CLibraryContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = C_LIBRARY_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    If WorkLeft < 1 Then
        FailureText = "C library control-flow budget exceeded"
        Return 0
    End If
    ReDim Context.BlockSlots(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C library block-index budget exceeded"
            Return 0
        End If
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(Context.BlockSlots) OrElse _
           Context.BlockSlots(NodeId) <> 0 Then
            FailureText = "C library control-block identity is invalid"
            Return 0
        End If
        Context.BlockSlots(NodeId) = Slot
    Next Slot
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "C library reachability is incomplete"
        Return 0
    End If
    Return -1
End Function

Private Function CLibraryCallReachable(ByRef Context As CLibraryContext, _
    ByVal CallNode As LongInt) As Integer
    If CallNode < 1 OrElse CallNode > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootNode = ContractNodes(CallNode).RootId
    If RootNode < 1 OrElse RootNode > UBound(Context.BlockSlots) Then Return 0
    Dim As LongInt BlockSlot = Context.BlockSlots(RootNode)
    If BlockSlot < 1 OrElse BlockSlot > Context.BlockCount OrElse _
       Context.Reachable(BlockSlot) = 0 Then Return 0
    Dim As LongInt PhaseRow = Context.Blocks(BlockSlot).PhaseRow
    Return (PhaseRow > 0 AndAlso PhaseRow <= UBound(Context.UnknownPhases) AndAlso _
        Context.UnknownPhases(PhaseRow) = 0)
End Function

Private Function CLibraryArgument(ByRef Context As CLibraryContext, _
    ByVal CallSlot As LongInt, ByVal Ordinal As Integer, _
    ByRef Fact As SemanticExpressionFact, ByRef NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    NodeId = 0
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Context.Calls, CallSlot, Ordinal, ArgumentSlot, _
       Fact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "C library argument has no selected value"
        Return 0
    End If
    NodeId = Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "C library selected argument is out of range"
        Return 0
    End If
    Return -1
End Function

Private Function CLibraryInputReceipt(ByRef Fact As SemanticExpressionFact, _
    ByVal PropertyText As String, ByRef Result As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Result, WorkLeft) = 0 Then
        FailureText = "C library buffer grouping is unavailable"
        Return 0
    End If
    Dim As Integer Depth
    Do While Depth <= 127
        If SemanticValueSpendWork(WorkLeft, _
           "C library buffer provenance budget exceeded", FailureText) = 0 Then _
            Return 0
        If Schema27Find("K", "expression", LTrim(Str(Result.Identity)), _
           PropertyText) > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If Result.OperatorRow > 0 OrElse _
           SemanticExpressionPredecessor(Result, Previous) = 0 Then Return -1
        If Previous.Identity >= Result.Identity OrElse _
           SemanticExpressionSameType(Result, Previous) = 0 OrElse _
           Previous.ClassId <> Result.ClassId OrElse _
           Previous.SymbolId <> Result.SymbolId Then Return -1
        Result = Previous
        Depth += 1
    Loop
    FailureText = "C library buffer provenance depth exceeded"
    Return 0
End Function

Private Function CLibraryFixedCapacity(ByRef Fact As SemanticExpressionFact, _
    ByRef Capacity As ULongInt, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Capacity = 0: Known = 0
    Dim As SemanticExpressionFact StorageFact
    If CLibraryInputReceipt(Fact, "pointer-address-kind", StorageFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(StorageFact.Identity))
    If StorageFact.PointerDepth > 0 Then
        If Schema27Value(Schema27Find("K", "expression", IdentityText, _
           "pointer-address-kind"), 4) <> "address-of" Then Return -1
        Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, _
            "pointer-address-operand")
        If SemanticExpressionRead(OperandId, StorageFact) = 0 Then
            FailureText = "C library buffer address operand is unavailable"
            Return 0
        End If
    End If
    If CLibraryInputReceipt(StorageFact, "array-subscript-symbol", StorageFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    If StorageFact.PointerDepth <> 0 OrElse StorageFact.SymbolId < 1 OrElse _
       (StorageFact.ClassId <> 17 AndAlso StorageFact.ClassId <> 18 AndAlso _
        StorageFact.ClassId <> 19) Then Return -1
    Dim As String SymbolText = LTrim(Str(StorageFact.SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    If Schema20Choice(Schema27Value(SymbolRow, 3), _
       "|variable|field|") = 0 Then Return -1
    Dim As LongInt ElementBytes = Schema27Number(SymbolRow, 13)
    If ElementBytes < 1 Then Return -1

    Dim As Integer Rank
    Dim As LongInt BoundRows(0 To C_LIBRARY_ARRAY_RANK_LIMIT - 1)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C library buffer-bounds budget exceeded", FailureText) = 0 Then _
            Return 0
        If Schema27Value(RowIndex, 1) = SymbolText Then
            If Schema27Value(RowIndex, 4) <> "fixed" Then Return -1
            Dim As LongInt RowRank = Schema27Number(RowIndex, 2)
            Dim As LongInt Ordinal = Schema27Number(RowIndex, 3)
            If RowRank < 1 OrElse RowRank > C_LIBRARY_ARRAY_RANK_LIMIT OrElse _
               Ordinal < 0 OrElse Ordinal >= RowRank OrElse _
               (Rank > 0 AndAlso Rank <> RowRank) Then
                FailureText = "C library buffer array rank is inconsistent"
                Return 0
            End If
            Rank = CInt(RowRank)
            If BoundRows(Ordinal) > 0 Then
                For FieldNumber As Integer = 2 To 6
                    If Schema27Value(BoundRows(Ordinal), FieldNumber) <> _
                       Schema27Value(RowIndex, FieldNumber) Then
                        FailureText = "C library buffer bounds disagree"
                        Return 0
                    End If
                Next FieldNumber
            End If
            BoundRows(Ordinal) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As ULongInt ElementCount = 1, ElementOffset
    If Rank > 0 Then
        Dim As SemanticExpressionFact SubscriptFact
        If CLibraryInputReceipt(StorageFact, "array-subscript-symbol", _
           SubscriptFact, WorkLeft, FailureText) = 0 Then Return 0
        IdentityText = LTrim(Str(SubscriptFact.Identity))
        If ExpressionReceiptNumber(IdentityText, "array-subscript-symbol") <> _
           StorageFact.SymbolId OrElse _
           ExpressionReceiptNumber(IdentityText, "array-subscript-rank") <> Rank Then _
            Return -1
        For Ordinal As Integer = 0 To Rank - 1
            If SemanticValueSpendWork(WorkLeft, _
               "C library buffer-subscript budget exceeded", _
               FailureText) = 0 Then Return 0
            If BoundRows(Ordinal) = 0 Then
                FailureText = "C library buffer bound is unavailable"
                Return 0
            End If
            Dim As LongInt LowerValue = Schema27Number(BoundRows(Ordinal), 5)
            Dim As LongInt UpperValue = Schema27Number(BoundRows(Ordinal), 6)
            If UpperValue < LowerValue Then Return -1
            Dim As ULongInt Span = CULngInt(UpperValue) - CULngInt(LowerValue)
            If Span >= &H7FFFFFFFFFFFFFFFULL Then Return -1
            Span += 1
            If ElementCount > &HFFFFFFFFFFFFFFFFULL \ Span Then Return -1
            Dim As SemanticExpressionFact IndexFact
            If SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, _
               "array-subscript-selected-index:" + LTrim(Str(Ordinal))), _
               IndexFact) = 0 Then
                FailureText = "C library selected subscript is unavailable"
                Return 0
            End If
            Dim As LongInt IndexValue
            If IndexFact.ClassId <> 16 OrElse _
               Schema20Choice(IndexFact.ValueKind, "|signed|unsigned|") = 0 OrElse _
               FblintParseSemanticSignedInteger(IndexFact.ValueText, _
                   IndexValue) = 0 Then Return -1
            If IndexValue < LowerValue OrElse IndexValue > UpperValue Then Return -1
            ElementCount *= Span
            ElementOffset = ElementOffset * Span + _
                (CULngInt(IndexValue) - CULngInt(LowerValue))
        Next Ordinal
    ElseIf StorageFact.ClassId = 18 Then
        FailureText = "C library indexed storage lacks bounds"
        Return 0
    End If
    Dim As ULongInt RemainingElements = ElementCount - ElementOffset
    If StorageFact.Primitive = "zstring" Then RemainingElements = 1
    If RemainingElements > &HFFFFFFFFFFFFFFFFULL \ CULngInt(ElementBytes) Then _
        Return -1
    Capacity = RemainingElements * CULngInt(ElementBytes)
    Known = -1
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Definite precondition proofs
'' -------------------------------------------------------------------------

Private Function CLibraryIntegerCompare(ByRef LeftValue As CLibraryInteger, _
    ByRef RightValue As CLibraryInteger) As Integer
    Dim As Integer LeftNegative = _
        (LeftValue.NegativeValue AndAlso LeftValue.Magnitude <> 0)
    Dim As Integer RightNegative = _
        (RightValue.NegativeValue AndAlso RightValue.Magnitude <> 0)
    If LeftNegative <> RightNegative Then
        If LeftNegative Then Return -1
        Return 1
    End If
    If LeftValue.Magnitude = RightValue.Magnitude Then Return 0
    If LeftValue.Magnitude < RightValue.Magnitude Then
        If LeftNegative Then Return 1
        Return -1
    End If
    If LeftNegative Then Return -1
    Return 1
End Function

Private Function CLibraryIntegerText(ByRef Value As CLibraryInteger) As String
    Dim As String Result = LTrim(Str(Value.Magnitude))
    If Value.NegativeValue AndAlso Value.Magnitude <> 0 Then Result = "-" + Result
    Return Result
End Function

Private Function CLibrarySelectedInteger(ByVal NodeId As LongInt, _
    ByRef Value As CLibraryInteger, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Known = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "C library numeric argument node is invalid"
        Return 0
    End If
    If MemorySizeInteger(NodeId, Value.Magnitude, Value.NegativeValue) Then _
        Known = -1
    If WorkLeft < 0 Then
        FailureText = "C library numeric-value budget exceeded"
        Return 0
    End If
    Return -1
End Function

Private Function CLibraryRequiredSize(ByRef Context As CLibraryContext, _
    ByVal CallSlot As LongInt, ByRef ContractValue As CLibraryContract, _
    ByRef RequiredBytes As ULongInt, ByRef Known As Integer, _
    ByRef NegativeSize As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    RequiredBytes = ContractValue.MinimumValue.Magnitude
    Known = (ContractValue.SizeOrdinal < 0)
    NegativeSize = 0
    If ContractValue.SizeOrdinal < 0 Then Return -1
    Dim As SemanticExpressionFact SizeFact
    Dim As LongInt SizeNode
    If CLibraryArgument(Context, CallSlot, ContractValue.SizeOrdinal, _
       SizeFact, SizeNode, WorkLeft, FailureText) = 0 Then Return 0
    Dim As CLibraryInteger SizeValue
    If CLibrarySelectedInteger(SizeNode, SizeValue, Known, WorkLeft, _
       FailureText) = 0 OrElse Known = 0 Then Return (Len(FailureText) = 0)
    If SizeValue.NegativeValue AndAlso SizeValue.Magnitude <> 0 Then
        NegativeSize = -1
        Return -1
    End If
    RequiredBytes = SizeValue.Magnitude
    If ContractValue.MultiplierOrdinal < 0 OrElse RequiredBytes = 0 Then Return -1
    Dim As SemanticExpressionFact MultiplierFact
    Dim As LongInt MultiplierNode
    If CLibraryArgument(Context, CallSlot, ContractValue.MultiplierOrdinal, _
       MultiplierFact, MultiplierNode, WorkLeft, FailureText) = 0 Then Return 0
    Dim As CLibraryInteger MultiplierValue
    Dim As Integer MultiplierKnown
    If CLibrarySelectedInteger(MultiplierNode, MultiplierValue, _
       MultiplierKnown, WorkLeft, FailureText) = 0 Then Return 0
    If MultiplierKnown = 0 Then Known = 0: Return -1
    If MultiplierValue.NegativeValue AndAlso _
       MultiplierValue.Magnitude <> 0 Then
        NegativeSize = -1
        Return -1
    End If
    If MultiplierValue.Magnitude = 0 Then RequiredBytes = 0: Return -1
    If RequiredBytes > &HFFFFFFFFFFFFFFFFULL \ MultiplierValue.Magnitude Then
        '' The upstream model multiplies in size_t. Without the exact wrapped
        '' result, neither a huge mathematical size nor zero is a safe claim.
        Known = 0
        Return -1
    End If
    RequiredBytes *= MultiplierValue.Magnitude
    Return -1
End Function

Private Function CLibraryEvaluateContract(ByRef Context As CLibraryContext, _
    ByVal CallSlot As LongInt, ByRef ContractValue As CLibraryContract, _
    ByRef OffendingFact As SemanticExpressionFact, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    MessageText = ""
    Dim As LongInt ArgumentNode
    If CLibraryArgument(Context, CallSlot, ContractValue.ArgumentOrdinal, _
       OffendingFact, ArgumentNode, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String OrdinalText = LTrim(Str(ContractValue.ArgumentOrdinal + 1))
    Select Case ContractValue.Kind
    Case C_LIBRARY_CONTRACT_NOT_NULL
        If PointerFlowZero(ArgumentNode, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "C library null-value budget exceeded"
            Return (Len(FailureText) = 0)
        End If
        MessageText = "argument " + OrdinalText + " to `" + _
            ContractValue.AliasText + "` is null; its C contract requires " + _
            ContractValue.Description + "."

    Case C_LIBRARY_CONTRACT_RANGE
        Dim As CLibraryInteger ArgumentValue
        Dim As Integer Known
        If CLibrarySelectedInteger(ArgumentNode, ArgumentValue, Known, _
           WorkLeft, FailureText) = 0 Then Return 0
        If Known = 0 Then Return -1
        If ContractValue.HasSpecialValue AndAlso _
           CLibraryIntegerCompare(ArgumentValue, _
               ContractValue.SpecialValue) = 0 Then Return -1
        If CLibraryIntegerCompare(ArgumentValue, _
           ContractValue.MinimumValue) >= 0 AndAlso _
           CLibraryIntegerCompare(ArgumentValue, _
           ContractValue.MaximumValue) <= 0 Then Return -1
        MessageText = "compiler-valued argument " + OrdinalText + " to `" + _
            ContractValue.AliasText + "` is " + _
            CLibraryIntegerText(ArgumentValue) + _
            "; its C contract requires " + ContractValue.Description + "."

    Case C_LIBRARY_CONTRACT_BUFFER
        Dim As ULongInt RequiredBytes
        Dim As Integer RequiredKnown, NegativeSize
        If CLibraryRequiredSize(Context, CallSlot, ContractValue, _
           RequiredBytes, RequiredKnown, NegativeSize, WorkLeft, _
           FailureText) = 0 Then Return 0
        If RequiredKnown = 0 Then Return -1
        If NegativeSize Then
            MessageText = "the size supplied with argument " + OrdinalText + _
                " to `" + ContractValue.AliasText + _
                "` is negative; its C contract requires " + _
                ContractValue.Description + "."
            Return -1
        End If
        If RequiredBytes = 0 Then Return -1
        Dim As Integer IsNull = PointerFlowZero(ArgumentNode, WorkLeft)
        If WorkLeft < 0 Then
            FailureText = "C library buffer-null budget exceeded"
            Return 0
        End If
        If IsNull Then
            If ContractValue.AllowNull Then Return -1
            MessageText = "argument " + OrdinalText + " to `" + _
                ContractValue.AliasText + "` is null while its requested size is " + _
                LTrim(Str(RequiredBytes)) + "; its C contract requires " + _
                ContractValue.Description + "."
            Return -1
        End If
        Dim As ULongInt Capacity
        Dim As Integer CapacityKnown
        If CLibraryFixedCapacity(OffendingFact, Capacity, CapacityKnown, _
           WorkLeft, FailureText) = 0 Then Return 0
        If CapacityKnown = 0 OrElse RequiredBytes <= Capacity Then Return -1
        MessageText = "argument " + OrdinalText + " to `" + _
            ContractValue.AliasText + "` has " + LTrim(Str(Capacity)) + _
            " known byte(s), but the compiler-valued size requires " + _
            LTrim(Str(RequiredBytes)) + "; its C contract requires " + _
            ContractValue.Description + "."

    Case Else
        FailureText = "C library contract kind changed after validation"
        Return 0
    End Select
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and reporting
'' -------------------------------------------------------------------------

Private Function CLibraryRememberFinding(Findings() As CLibraryFinding, _
    ByRef FindingCount As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Capacity = 0
    If FindingCount >= C_LIBRARY_FINDING_LIMIT Then
        FailureText = "C library finding limit exceeded"
        Return 0
    End If
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
        FailureText = "C library argument has no verified reporting origin"
        Return 0
    End If
    If FindingCount > UBound(Findings) Then
        Capacity = (UBound(Findings) + 1) * 2
        If Capacity > C_LIBRARY_FINDING_LIMIT Then _
            Capacity = C_LIBRARY_FINDING_LIMIT
        ReDim Preserve Findings(0 To Capacity - 1)
    End If
    With Findings(FindingCount)
        .Path = Origin.Path
        .LineNumber = Origin.LineNumber
        .ColumnNumber = Origin.ColumnNumber
        .MessageText = MessageText
        If Origin.Generated Then _
            .MessageText = "Macro expansion at this invocation: " + .MessageText
    End With
    FindingCount += 1
    Return -1
End Function

Private Function CLibraryCapabilitiesAvailable(ByRef FailureText As String) As Integer
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "array-subscript-inputs") = 0 Then
            FailureText = "C library checks require linkage, original arguments, " + _
                "origins, pointer-address and array-subscript facts"
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Return -1
End Function

Private Function CollectCLibraryContractChecks(ByRef Context As CLibraryContext, _
    Findings() As CLibraryFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CLibraryBuildContracts(Context, FailureText) = 0 OrElse _
       CLibraryIndexControlFlow(Context, WorkLeft, FailureText) = 0 OrElse _
       SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "C library call budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As String AliasText = CLibraryExternalAlias(Context, CallSlot, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Dim As Integer Bucket = CLibraryAliasHash(AliasText)
        Dim As LongInt ContractLink = Context.AliasHeads(Bucket)
        Dim As LongInt FirstContract = -1
        Do While ContractLink > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C library lookup budget exceeded", FailureText) = 0 Then Return 0
            Dim As LongInt ContractSlot = ContractLink - 1
            If Context.Contracts(ContractSlot).AliasText = AliasText Then
                FirstContract = ContractSlot
                Exit Do
            End If
            ContractLink = Context.Contracts(ContractSlot).NextContract
        Loop
        If FirstContract < 0 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        If CLibrarySignatureMatches(ProcedureId, _
           Context.Contracts(FirstContract).SignatureText) = 0 Then Continue For
        If Context.Calls.Nodes(CallSlot).SourceAmbiguous Then
            FailureText = "selected C library call has ambiguous source observations"
            Return 0
        End If
        Dim As LongInt CallNode = Schema27Number(CallRow, 1)
        If CLibraryCallReachable(Context, CallNode) = 0 Then Continue For

        ContractLink = Context.AliasHeads(Bucket)
        Do While ContractLink > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C library constraint budget exceeded", FailureText) = 0 Then _
                Return 0
            Dim As LongInt ContractSlot = ContractLink - 1
            With Context.Contracts(ContractSlot)
                If .AliasText = AliasText Then
                    Dim As SemanticExpressionFact OffendingFact
                    Dim As String MessageText
                    If CLibraryEvaluateContract(Context, CallSlot, _
                       Context.Contracts(ContractSlot), OffendingFact, _
                       MessageText, WorkLeft, FailureText) = 0 Then Return 0
                    If Len(MessageText) Then
                        If CLibraryRememberFinding(Findings(), FindingCount, _
                           OffendingFact, MessageText, WorkLeft, _
                           FailureText) = 0 Then Return 0
                        Exit Do
                    End If
                End If
                ContractLink = .NextContract
            End With
        Loop
    Next CallSlot
    Return -1
End Function

Sub RunCLibraryContractChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-API-027", "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: C library checks require complete " + _
            "compiler call and control-flow facts for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If CLibraryCapabilitiesAvailable(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As CLibraryContext Context
    Dim As CLibraryFinding Findings()
    ReDim Findings(0 To 31)
    Dim As LongInt FindingCount, WorkLeft = C_LIBRARY_WORK_LIMIT
    If CollectCLibraryContractChecks(Context, Findings(), FindingCount, _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    '' Verify every physical source once before a finding can be committed.
    '' This keeps replayed or independently damaged model locations atomic.
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               "FBL-API-027", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: C library finding publication " + _
            "budget exceeded for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                "FBL-API-027", .MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_c_library_contract_rules.bi
