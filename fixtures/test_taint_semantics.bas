''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_taint_semantics.bas
''
'' Purpose:
''
''     Exercise compiler-bound external-input propagation, allocation bounds,
''     divisor guards, assignments, joins, and validated C aliases.
''
'' Responsibilities:
''
''     * provide exact positive sites for FBL-SEC-024 through FBL-SEC-026
''     * retain nearby negative controls for kills, guards, and lookalikes
''     * compile without executing any deliberately unsafe operation
''
'' This file intentionally does NOT contain:
''
''     * runtime calls to these private procedures
''     * claims about sanitizers not modeled by the linter
''     * automatic fixes
''
#Lang "fb"

#Ifdef __FB_64BIT__
#Define FBLINT_TAINT_SAFE_ALLOCATION_LIMIT &h3ffffffffffffffeull
#Define FBLINT_TAINT_UNSAFE_ALLOCATION_LIMIT &h3fffffffffffffffull
#Define FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR 2147483648ull
#Else
#Define FBLINT_TAINT_SAFE_ALLOCATION_LIMIT &h3ffffffeull
#Define FBLINT_TAINT_UNSAFE_ALLOCATION_LIMIT &h3fffffffull
#Define FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR 32768ull
#EndIf

#Ifdef __FB_WIN32__
Type FblintExecStatus As Integer
#Else
Type FblintExecStatus As Long
#EndIf

Extern "C"
    Declare Function c_getenv Alias "getenv" _
        (ByVal variableName As Const ZString Ptr) As ZString Ptr
    Declare Function c_system Alias "system" _
        (ByVal commandText As Const ZString Ptr) As Long
    Declare Function c_printf Cdecl Alias "printf" _
        (ByVal formatText As Const ZString Ptr, ...) As Long
    Declare Function c_dlopen Cdecl Alias "dlopen" _
        (ByVal fileName As Const ZString Ptr, ByVal mode As Long) As Any Ptr
    Declare Function c_malloc Cdecl Alias "malloc" _
        (ByVal byteCount As UInteger) As Any Ptr
    Declare Function c_calloc Cdecl Alias "calloc" _
        (ByVal elementCount As UInteger, ByVal elementBytes As UInteger) As Any Ptr
    Declare Function c_getchar Cdecl Alias "getchar" () As Long
    Declare Function c_fgetc Cdecl Alias "fgetc" _
        (ByVal streamHandle As Any Ptr) As Long
    Declare Function c_fgets Cdecl Alias "fgets" _
        (ByVal buffer As ZString Ptr, ByVal bufferBytes As Long, _
         ByVal streamHandle As Any Ptr) As ZString Ptr
    Declare Function c_getcwd Cdecl Alias "getcwd" _
        (ByVal buffer As ZString Ptr, ByVal bufferBytes As UInteger) As ZString Ptr
    Declare Function c_atoi Cdecl Alias "atoi" _
        (ByVal valueText As Const ZString Ptr) As Long
    Declare Function c_atoll Cdecl Alias "atoll" _
        (ByVal valueText As Const ZString Ptr) As LongInt
    Declare Function c_strtoll Cdecl Alias "strtoll" _
        (ByVal valueText As Const ZString Ptr, _
         ByVal endPointer As Byte Ptr Ptr, ByVal valueBase As Long) As LongInt
    Declare Function c_toupper Cdecl Alias "toupper" _
        (ByVal characterCode As Long) As Long
    Declare Function c_execv Cdecl Alias "execv" _
        (ByVal fileName As Const ZString Ptr, _
         ByVal arguments As ZString Ptr Ptr) As FblintExecStatus
    Declare Function c_execve Cdecl Alias "execve" _
        (ByVal fileName As Const ZString Ptr, _
         ByVal arguments As ZString Ptr Ptr, _
         ByVal environment As ZString Ptr Ptr) As FblintExecStatus
    Declare Function c_execl Cdecl Alias "execl" _
        (ByVal fileName As Const ZString Ptr, _
         ByVal firstArgument As Const ZString Ptr, ...) As FblintExecStatus
    Declare Function c_execle Cdecl Alias "execle" _
        (ByVal fileName As Const ZString Ptr, _
         ByVal firstArgument As Const ZString Ptr, ...) As FblintExecStatus
    Declare Sub c_setproctitle Cdecl Alias "setproctitle" _
        (ByVal formatText As Const ZString Ptr, ...)
    Declare Sub c_setproctitle_fast Cdecl Alias "setproctitle_fast" _
        (ByVal formatText As Const ZString Ptr, ...)
    Declare Function c_system_wrong Cdecl Alias "system" _
        (ByVal commandCode As Long) As Long
End Extern

Declare Sub UnknownRewrite(ByRef value As Integer)

Private Sub UnsafeCommandShell()
    Dim commandText As String = Command()
    Dim processResult As Integer

    processResult = Shell(commandText) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeEnvironmentShell()
    Dim environmentText As String = Environ("FBLINT_TAINT_TEST")
    Dim commandText As String = "echo " & environmentText
    Dim processResult As Integer

    processResult = Shell(commandText) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeLineInputShell()
    Dim commandText As String
    Dim processResult As Integer

    Line Input commandText
    processResult = Shell(commandText) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeExternalEnvironment()
    Dim environmentPointer As ZString Ptr
    Dim processResult As Long

    environmentPointer = c_getenv(@"FBLINT_TAINT_TEST")
    processResult = c_system(environmentPointer) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeExternalFormat()
    Dim environmentPointer As ZString Ptr
    Dim processResult As Long

    environmentPointer = c_getenv(@"FBLINT_TAINT_TEST")
    processResult = c_printf(environmentPointer) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeExternalLoader()
    Dim environmentPointer As ZString Ptr
    Dim libraryHandle As Any Ptr

    environmentPointer = c_getenv(@"FBLINT_TAINT_TEST")
    libraryHandle = c_dlopen(environmentPointer, 0) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeExternalInputFunctions()
    Dim pathBuffer As ZString * 260
    Dim lineBuffer As ZString * 64
    Dim processResult As Long

    processResult = c_system(c_getcwd(@pathBuffer, SizeOf(pathBuffer))) '' EXPECT: FBL-SEC-024
    processResult = c_system(c_fgets(@lineBuffer, SizeOf(lineBuffer), 0)) '' EXPECT: FBL-SEC-024
    processResult = Shell(Chr(c_fgetc(0))) '' EXPECT: FBL-SEC-024
    processResult = Shell(Chr(c_toupper(c_getchar()))) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeExternalNumericParsers()
    Dim environmentPointer As ZString Ptr
    Dim allocation As Any Ptr
    Dim resultValue As LongInt

    environmentPointer = c_getenv(@"FBLINT_TAINT_TEST")
    allocation = Allocate(c_atoi(environmentPointer)) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ c_atoll(environmentPointer) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ c_strtoll(environmentPointer, 0, 10) '' EXPECT: FBL-SEC-026
End Sub

Private Sub UnsafeExternalExecSinks()
    Dim environmentPointer As ZString Ptr
    Dim environmentVector As ZString Ptr Ptr
    Dim processResult As FblintExecStatus

    environmentPointer = c_getenv(@"FBLINT_TAINT_TEST")
    environmentVector = CPtr(ZString Ptr Ptr, environmentPointer)
    processResult = c_execv(environmentPointer, 0) '' EXPECT: FBL-SEC-024
    processResult = c_execve(@"reviewed", 0, environmentVector) '' EXPECT: FBL-SEC-024
    processResult = c_execl(@"reviewed", @"reviewed", environmentPointer, 0) '' EXPECT: FBL-SEC-024
    processResult = c_execle(@"reviewed", @"reviewed", @"fixed", 0, environmentPointer) '' EXPECT: FBL-SEC-024
    c_setproctitle environmentPointer '' EXPECT: FBL-SEC-024
    c_setproctitle_fast environmentPointer '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeCommandJoin(ByVal chooseInput As Integer)
    Dim commandText As String = "echo safe"
    Dim processResult As Integer

    If chooseInput Then
        commandText = Command()
    Else
        commandText = "echo still safe"
    End If

    processResult = Shell(commandText) '' EXPECT: FBL-SEC-024
End Sub

Private Function UnsafeDirectCommandShell() As Integer
    Return Shell(Command()) '' EXPECT: FBL-SEC-024
End Function

Private Sub UnsafeLoopShell()
    Dim commandText As String = "echo safe"
    Dim iteration As Integer
    Dim processResult As Integer

    For iteration = 0 To 2
        If iteration = 1 Then commandText = Command()
    Next iteration
    processResult = Shell(commandText) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeStringTransforms()
    Dim processResult As Integer

    processResult = Shell(Trim(Command())) '' EXPECT: FBL-SEC-024
    processResult = Shell(Trim(Command(), Any " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(Trim(Command(), " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(LTrim(Command())) '' EXPECT: FBL-SEC-024
    processResult = Shell(LTrim(Command(), Any " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(LTrim(Command(), " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(RTrim(Command())) '' EXPECT: FBL-SEC-024
    processResult = Shell(RTrim(Command(), Any " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(RTrim(Command(), " ")) '' EXPECT: FBL-SEC-024
    processResult = Shell(LCase(Command())) '' EXPECT: FBL-SEC-024
    processResult = Shell(UCase(Command())) '' EXPECT: FBL-SEC-024
    processResult = Shell(Left(Command(), 4)) '' EXPECT: FBL-SEC-024
    processResult = Shell(Right(Command(), 4)) '' EXPECT: FBL-SEC-024
    processResult = Shell(Mid(Command(), 2, 4)) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeWideStringTransforms()
    Dim processResult As Integer
    Dim transformed As String

    transformed = Trim(WStr(Command()))
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = LTrim(WStr(Command()))
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = RTrim(WStr(Command()))
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = LCase(WStr(Command()))
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = UCase(WStr(Command()))
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = Left(WStr(Command()), 4)
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = Right(WStr(Command()), 4)
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
    transformed = Mid(WStr(Command()), 2, 4)
    processResult = Shell(transformed) '' EXPECT: FBL-SEC-024
End Sub

Private Sub UnsafeNumericTransforms()
    Dim allocation As Any Ptr
    Dim resultValue As LongInt

    allocation = Allocate(ValInt(Command())) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ ValInt(Command()) '' EXPECT: FBL-SEC-026
    allocation = Allocate(ValLng(Command())) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ ValLng(Command()) '' EXPECT: FBL-SEC-026
    allocation = Allocate(ValULng(Command())) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ ValULng(Command()) '' EXPECT: FBL-SEC-026
    allocation = Allocate(ValInt(WStr(Command()))) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ ValInt(WStr(Command())) '' EXPECT: FBL-SEC-026

    '' These results remain unsafe as divisors because each helper can return
    '' zero. The allocation boundary for ValUInt is target-specific and is
    '' verified separately by the regression driver.
    resultValue = 100 \ ValUInt(Command()) '' EXPECT: FBL-SEC-026
    allocation = Allocate(Asc(Command()))
    If allocation <> 0 Then Deallocate(allocation): allocation = 0
    resultValue = 100 \ Asc(Command()) '' EXPECT: FBL-SEC-026

    resultValue = 100 \ CLngInt(Val(Command())) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ CLngInt(CVD(Command())) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ CLngInt(CVS(Command())) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ CVI(Command()) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ CVL(Command()) '' EXPECT: FBL-SEC-026
    resultValue = 100 \ CVLongInt(Command()) '' EXPECT: FBL-SEC-026
    resultValue = 100 Mod ValLng(Command()) '' EXPECT: FBL-SEC-026
    resultValue = 100 Mod ValULng(Command()) '' EXPECT: FBL-SEC-026
End Sub

Private Sub UnsafeCharacterTransforms()
    Dim characterCode As Integer
    Dim processResult As Integer

    Input characterCode
    processResult = Shell(Chr(characterCode)) '' EXPECT: FBL-SEC-024
    processResult = Shell(Chr(65, characterCode, 66)) '' EXPECT: FBL-SEC-024
    processResult = Shell(Chr(65, 66, characterCode)) '' EXPECT: FBL-SEC-024
    processResult = Shell(WChr(characterCode)) '' EXPECT: FBL-SEC-024

    '' Numeric renderers have constrained alphabets and cannot recreate shell,
    '' loader or printf metacharacters. Literal Chr inputs are equally bounded.
    processResult = Shell(Str(characterCode))
    processResult = Shell(Hex(characterCode))
    processResult = Shell(Oct(characterCode))
    processResult = Shell(Bin(characterCode))
    processResult = Shell(Chr(65, 66, 67))
End Sub

Private Sub SafeCommandOverwrite()
    Dim commandText As String = Command()
    Dim processResult As Integer

    commandText = "echo reviewed"
    processResult = Shell(commandText)
End Sub

Private Sub SafeLiteralShell()
    Dim processResult As Integer
    Dim transformed As String
    processResult = Shell("echo reviewed")
    processResult = Shell(Mid(UCase(Trim(" echo reviewed ")), 2, 13))
    transformed = Trim(WStr(" echo reviewed "))
    processResult = Shell(transformed)
End Sub

Private Sub UnsafeAllocate()
    Dim elementCount As Integer
    Dim allocation As Any Ptr

    Input elementCount
    allocation = Allocate(elementCount) '' EXPECT: FBL-SEC-025

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeCopiedCallocate()
    Dim elementCount As Integer
    Dim copiedCount As Integer
    Dim allocation As Any Ptr

    Input elementCount
    copiedCount = elementCount
    allocation = Callocate(copiedCount, SizeOf(Integer)) '' EXPECT: FBL-SEC-025

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeReallocate()
    Dim byteCount As Integer
    Dim allocation As Any Ptr = Allocate(16)

    Input byteCount
    allocation = Reallocate(allocation, byteCount) '' EXPECT: FBL-SEC-025

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeOneSidedBound()
    Dim byteCount As Integer
    Dim allocation As Any Ptr

    Input byteCount
    If byteCount <= 1024 Then
        allocation = Allocate(byteCount) '' EXPECT: FBL-SEC-025
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub SafeBoundedAllocate()
    Dim byteCount As Integer
    Dim allocation As Any Ptr

    Input byteCount
    If byteCount >= 0 AndAlso byteCount <= 1024 Then
        allocation = Allocate(byteCount)
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub SafeRejectedRangeAllocate()
    Dim byteCount As Integer
    Dim allocation As Any Ptr

    Input byteCount
    If byteCount < 0 OrElse byteCount > 1024 Then Exit Sub
    allocation = Allocate(byteCount)

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub SafeOverwrittenAllocate()
    Dim byteCount As Integer
    Dim allocation As Any Ptr

    Input byteCount
    byteCount = 64
    allocation = Allocate(byteCount)

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub SafeSmallCallocateProduct()
    Dim firstCount As LongInt
    Dim secondCount As LongInt
    Dim allocation As Any Ptr

    Input firstCount
    Input secondCount
    If firstCount >= 0 AndAlso firstCount <= 1024 Then
        If secondCount >= 0 AndAlso secondCount <= 1024 Then
            allocation = Callocate(firstCount, secondCount)
        End If
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeCallocateProduct()
    Dim firstCount As LongInt
    Dim secondCount As LongInt
    Dim allocation As Any Ptr

    Input firstCount
    Input secondCount
    If firstCount >= 0 AndAlso _
       firstCount <= FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR Then
        If secondCount >= 0 AndAlso _
           secondCount <= FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR Then
            allocation = Callocate(firstCount, secondCount) '' EXPECT: FBL-SEC-025
        End If
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub SafeAllocationBoundary()
    Dim byteCount As ULongInt
    Dim allocation As Any Ptr

    Input byteCount
    If byteCount = FBLINT_TAINT_SAFE_ALLOCATION_LIMIT Then
        allocation = Allocate(byteCount)
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeAllocationBoundary()
    Dim byteCount As ULongInt
    Dim allocation As Any Ptr

    Input byteCount
    If byteCount = FBLINT_TAINT_UNSAFE_ALLOCATION_LIMIT Then
        allocation = Allocate(byteCount) '' EXPECT: FBL-SEC-025
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeExternalMalloc()
    Dim byteCount As LongInt
    Dim allocation As Any Ptr

    Input byteCount
    allocation = c_malloc(byteCount) '' EXPECT: FBL-SEC-025

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeExternalCallocProduct()
    Dim firstCount As LongInt
    Dim secondCount As LongInt
    Dim allocation As Any Ptr

    Input firstCount
    Input secondCount
    If firstCount >= 0 AndAlso _
       firstCount <= FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR Then
        If secondCount >= 0 AndAlso _
           secondCount <= FBLINT_TAINT_UNSAFE_PRODUCT_FACTOR Then
            allocation = c_calloc(firstCount, secondCount) '' EXPECT: FBL-SEC-025
        End If
    End If

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnsafeIntegerDivide()
    Dim divisor As Integer
    Dim quotient As Integer

    Input divisor
    quotient = 4096 \ divisor '' EXPECT: FBL-SEC-026
End Sub

Private Sub UnsafeModulo()
    Dim divisor As Integer
    Dim remainder As Integer

    Input divisor
    remainder = 4096 Mod divisor '' EXPECT: FBL-SEC-026
End Sub

Private Sub UnsafeCopiedDivisor()
    Dim divisor As Integer
    Dim copiedDivisor As Integer
    Dim quotient As Integer

    Input divisor
    copiedDivisor = divisor
    quotient = 4096 \ copiedDivisor '' EXPECT: FBL-SEC-026
End Sub

Private Sub UnsafeAfterGuardMerge()
    Dim divisor As Integer
    Dim quotient As Integer

    Input divisor
    If divisor <> 0 Then
        quotient = 4096 \ divisor
    End If
    quotient = 2048 \ divisor '' EXPECT: FBL-SEC-026
End Sub

Private Sub SafeGuardedDivisor()
    Dim divisor As Integer
    Dim quotient As Integer

    Input divisor
    If divisor <> 0 Then
        quotient = 4096 \ divisor
    End If
End Sub

Private Sub SafeOverwrittenDivisor()
    Dim divisor As Integer
    Dim quotient As Integer

    Input divisor
    divisor = 2
    quotient = 4096 \ divisor
End Sub

Private Sub UnknownByRefBoundary()
    Dim byteCount As Integer
    Dim allocation As Any Ptr

    Input byteCount
    UnknownRewrite byteCount
    allocation = Allocate(byteCount)

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub UnknownAddressAlias()
    Dim byteCount As Integer
    Dim byteCountAlias As Integer Ptr
    Dim allocation As Any Ptr

    Input byteCount
    byteCountAlias = @byteCount
    allocation = Allocate(byteCount)

    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Function c_system_lookalike(ByVal commandText As ZString Ptr) As Integer
    Return 0
End Function

Private Sub SafeBodyLookalike()
    Dim commandText As String = Command()
    Dim processResult As Integer

    processResult = c_system_lookalike(StrPtr(commandText))
End Sub

Private Sub SafeExternalAliasShape()
    Dim commandCode As Long
    Dim processResult As Long

    Input commandCode
    processResult = c_system_wrong(commandCode)
End Sub

'' A group and its parsed binary input share a native divisor node. The
'' source relationship must select the binary input without rejecting groups
'' or losing their exact divisor sites and nonzero guards.
Private Sub UnsafeGroupedDivisors()
    Dim As Integer divisor, quotient
    Input divisor
    quotient = (4096 \ divisor) '' EXPECT: FBL-SEC-026
    quotient = (((4096 \ divisor))) '' EXPECT: FBL-SEC-026
    quotient = (4096 Mod divisor) '' EXPECT: FBL-SEC-026
End Sub

Private Sub SafeGroupedDivisors()
    Dim As Integer divisor, quotient
    Input divisor
    If divisor <> 0 Then
        quotient = (4096 \ divisor)
        quotient = (((4096 \ divisor)))
        quotient = (4096 Mod divisor)
    End If
End Sub

'' end of test_taint_semantics.bas
