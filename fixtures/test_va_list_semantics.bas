''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_va_list_semantics.bas
''
'' Purpose:
''
''     Exercise path-sensitive Cva_List lifecycle checks and the first
''     unconditional Cva_Arg check.
''
'' Responsibilities:
''
''     * cover initialization, copying, argument access and release states
''     * cover branches, loops, early exits and proven no-return calls
''     * keep unsupported aggregate and indirect storage conservatively quiet
''
'' This file intentionally does NOT contain:
''
''     * calls into the deliberately invalid vararg procedures
''     * runtime validation of undefined C vararg behavior
''
#Lang "fb"

#Define START_ARGUMENTS(ListValue, LastValue) Cva_Start(ListValue, LastValue)
#Define READ_ARGUMENT(ListValue, DataType) Cva_Arg(ListValue, DataType)
#Define END_ARGUMENTS(ListValue) Cva_End(ListValue)

Private Sub NeverReturns()
    End
End Sub

Private Sub TouchList(ByRef ListValue As Cva_List)
End Sub

Private Sub BalancedLifecycle Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Count > 0 Then
        Dim Value As Integer = Cva_Arg(Arguments, Integer)
    End If
    Cva_End(Arguments)
End Sub

Private Sub BalancedCopy Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim CopyArguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_Copy(CopyArguments, Arguments)
    If Count > 0 Then
        Dim Value As Integer = Cva_Arg(CopyArguments, Integer)
    End If
    Cva_End(CopyArguments)
    Cva_End(Arguments)
End Sub

Private Sub UninitializedArgument Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim Value As Integer

    Value = Cva_Arg(Arguments, Integer) '' EXPECT: FBL-VA-001,FBL-VA-002
End Sub

Private Sub EndBeforeStart Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_End(Arguments) '' EXPECT: FBL-VA-001
End Sub

Private Sub CopyInvalidSource Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim CopyArguments As Cva_List = Any

    Cva_Copy(CopyArguments, Arguments) '' EXPECT: FBL-VA-001
End Sub

Private Sub StartTwice Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_Start(Arguments, Count) '' EXPECT: FBL-VA-001
    Cva_End(Arguments)
End Sub

Private Sub RestartAfterEnd Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_End(Arguments)
    Cva_Start(Arguments, Count)
    Cva_End(Arguments)
End Sub

Private Sub CopyOverwrite Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim CopyArguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_Start(CopyArguments, Count)
    Cva_Copy(CopyArguments, Arguments) '' EXPECT: FBL-VA-001
    Cva_End(CopyArguments)
    Cva_End(Arguments)
End Sub

Private Sub CopyInvalidOverwrites Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim CopyArguments As Cva_List = Any

    Cva_Start(CopyArguments, Count)
    Cva_Copy(CopyArguments, Arguments) '' EXPECT: FBL-VA-001
    Cva_Start(CopyArguments, Count)
    Cva_End(CopyArguments)
End Sub

Private Sub CopyOntoSelf Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_Copy(Arguments, Arguments) '' EXPECT: FBL-VA-001
    Cva_End(Arguments)
End Sub

Private Sub ArgumentAfterEnd Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim Value As Integer

    Cva_Start(Arguments, Count)
    Cva_End(Arguments)
    Value = Cva_Arg(Arguments, Integer) '' EXPECT: FBL-VA-001,FBL-VA-002
End Sub

Private Sub DoubleEnd Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Cva_End(Arguments)
    Cva_End(Arguments) '' EXPECT: FBL-VA-001
End Sub

Private Sub MissingEnd Cdecl(ByVal Count As Integer, ...) '' EXPECT: FBL-VA-001
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
End Sub

Private Sub EarlyExitMissingEnd Cdecl(ByVal Count As Integer, ...) '' EXPECT: FBL-VA-001
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Count > 0 Then Exit Sub
    Cva_End(Arguments)
End Sub

Private Sub EarlyExitBalanced Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Count > 0 Then
        Cva_End(Arguments)
        Exit Sub
    End If
    Cva_End(Arguments)
End Sub

Private Sub TwoMissingEnds Cdecl(ByVal Count As Integer, ...) '' EXPECT: FBL-VA-001
    Dim FirstArguments As Cva_List = Any
    Dim SecondArguments As Cva_List = Any

    Cva_Start(FirstArguments, Count)
    Cva_Start(SecondArguments, Count)
End Sub

Private Sub UnconditionalArgument Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    Dim FirstValue As Integer = Cva_Arg(Arguments, Integer) '' EXPECT: FBL-VA-002
    Dim SecondValue As Integer = Cva_Arg(Arguments, Integer)
    Cva_End(Arguments)
End Sub

Private Sub ArgumentInCondition Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Cva_Arg(Arguments, Integer) > 0 Then '' EXPECT: FBL-VA-002
        Count += 1
    End If
    Cva_End(Arguments)
End Sub

Private Sub GuardedArgument Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Count <= 0 Then
        Cva_End(Arguments)
        Exit Sub
    End If
    Dim Value As Integer = Cva_Arg(Arguments, Integer)
    Cva_End(Arguments)
End Sub

Private Sub JoinedInitialization Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim Value As Integer

    If Count > 0 Then Cva_Start(Arguments, Count)
    Value = Cva_Arg(Arguments, Integer) '' EXPECT: FBL-VA-001
    Cva_End(Arguments) '' EXPECT: FBL-VA-001
End Sub

Private Sub BalancedLoop Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Do While Count > 0
        Cva_Start(Arguments, Count)
        Dim Value As Integer = Cva_Arg(Arguments, Integer)
        Cva_End(Arguments)
        Count -= 1
    Loop
End Sub

Private Sub LoopReinitializes Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Do While Count > 0
        Cva_Start(Arguments, Count) '' EXPECT: FBL-VA-001
        Count -= 1
    Loop
    Cva_End(Arguments) '' EXPECT: FBL-VA-001
End Sub

Private Sub TerminatedList Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    NeverReturns()
End Sub

Private Sub ConditionalTermination Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    If Count > 0 Then NeverReturns()
    Cva_End(Arguments)
End Sub

Private Sub UnreachableArgument Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    NeverReturns()
    Dim Value As Integer = Cva_Arg(Arguments, Integer)
End Sub

Private Sub UnknownConsumer Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    Cva_Start(Arguments, Count)
    TouchList(Arguments)
    Dim Value As Integer = Cva_Arg(Arguments, Integer) '' EXPECT: FBL-VA-002
    Cva_End(Arguments)
End Sub

Private Sub MacroArgument Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any

    START_ARGUMENTS(Arguments, Count)
    Dim Value As Integer = READ_ARGUMENT(Arguments, Integer) '' EXPECT: FBL-VA-002
    END_ARGUMENTS(Arguments)
End Sub

Type ListHolder
    Value As Cva_List
End Type

Private Sub AggregateBoundary Cdecl(ByVal Count As Integer, ...)
    Dim Holder As ListHolder

    Cva_Start(Holder.Value, Count)
    Dim Value As Integer = Cva_Arg(Holder.Value, Integer)
    Cva_End(Holder.Value)
End Sub

Private Sub ArrayBoundary Cdecl(ByVal Count As Integer, ...)
    Dim Arguments(0 To 1) As Cva_List

    Cva_Start(Arguments(0), Count)
    Dim Value As Integer = Cva_Arg(Arguments(0), Integer)
    Cva_End(Arguments(0))
End Sub

Private Sub IndirectBoundary Cdecl(ByVal Count As Integer, ...)
    Dim Arguments As Cva_List = Any
    Dim ListPointer As Cva_List Ptr = @Arguments

    Cva_Start(*ListPointer, Count)
    Dim Value As Integer = Cva_Arg(*ListPointer, Integer)
    Cva_End(*ListPointer)
End Sub

Private Sub ParameterBoundary Cdecl(ByRef Arguments As Cva_List, _
    ByVal Count As Integer, ...)

    Dim Value As Integer = Cva_Arg(Arguments, Integer)
End Sub

'' end of test_va_list_semantics.bas
