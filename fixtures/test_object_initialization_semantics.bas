''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_object_initialization_semantics.bas
''
'' Purpose:
''
''     Exercise path-sensitive constructor initialization of = Any fields.
''
'' Responsibilities:
''
''     * distinguish default initialization from explicit = Any storage
''     * cover early exits, branches, loops, labels and receiver ownership
''     * preserve conservative behavior for aliases and opaque receiver calls
''
'' This file intentionally does NOT contain:
''
''     * executable uses of the deliberately incomplete objects
''     * nested aggregate or inherited-field diagnostics
''
#Lang "fb"

#Define WRITE_OBJECT_FIELD(FieldName, FieldValue) FieldName = FieldValue

Private Sub InitializeInteger(ByRef Value As Integer)
    Value = 41
End Sub

Private Sub TouchCounter(ByRef Value As Integer)
    Value += 1
End Sub

Private Sub InspectObject(ByVal Value As Any Ptr)
End Sub

Private Sub NeverReturns()
    End
End Sub

Type PartialPaths
    Started As Integer = Any
    ConditionalValue As Integer = Any
    NeverWritten As Integer Ptr = Any
    Declare Constructor(ByVal Selector As Integer)
End Type

Constructor PartialPaths(ByVal Selector As Integer) ' EXPECT: FBL-INIT-002=CONDITIONALVALUE,NEVERWRITTEN
    Started = 1
    If Selector < 0 Then Exit Constructor
    If Selector > 0 Then ConditionalValue = 2
End Constructor

Type CompletePaths
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    PointerValue As Integer Ptr = Any
    Declare Constructor(ByVal Selector As Integer)
End Type

Constructor CompletePaths(ByVal Selector As Integer)
    FirstValue = 1
    If Selector > 0 Then
        SecondValue = 2
    Else
        SecondValue = 3
    End If
    PointerValue = 0
End Constructor

Type IntentionallyUntouched
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor()
End Type

Constructor IntentionallyUntouched()
End Constructor

Type OrdinaryWitness
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
End Type

Constructor OrdinaryWitness() ' EXPECT: FBL-INIT-002=MISSINGVALUE
End Constructor

Type ConditionalWitness
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal ChooseFirst As Integer)
End Type

Constructor ConditionalWitness(ByVal ChooseFirst As Integer) ' EXPECT: FBL-INIT-002=SECONDVALUE
    If ChooseFirst Then FirstValue = 1
End Constructor

Type ExclusiveBranches
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal ChooseFirst As Integer)
End Type

Constructor ExclusiveBranches(ByVal ChooseFirst As Integer) ' EXPECT: FBL-INIT-002=FIRSTVALUE,SECONDVALUE
    If ChooseFirst Then
        FirstValue = 1
    Else
        SecondValue = 2
    End If
End Constructor

Type LoopMaySkip
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal Count As Integer)
End Type

Constructor LoopMaySkip(ByVal Count As Integer) ' EXPECT: FBL-INIT-002=SECONDVALUE
    FirstValue = 1
    While Count > 0
        SecondValue = 2
        Count -= 1
    Wend
End Constructor

Type LoopExecutes
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor()
End Type

Constructor LoopExecutes()
    Do
        FirstValue = 1
        Exit Do
    Loop
    SecondValue = 2
End Constructor

Type EarlyEmptyPath
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal LeaveEarly As Integer)
End Type

Constructor EarlyEmptyPath(ByVal LeaveEarly As Integer) ' EXPECT: FBL-INIT-002=SECONDVALUE
    If LeaveEarly Then Exit Constructor
    FirstValue = 1
End Constructor

Type FoldedFalseWrite
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
End Type

Constructor FoldedFalseWrite() ' EXPECT: FBL-INIT-002=MISSINGVALUE
    If 0 Then MissingValue = 1
End Constructor

Type FoldedTrueWrite
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor()
End Type

Constructor FoldedTrueWrite()
    If -1 Then FirstValue = 1
    SecondValue = 2
End Constructor

Type OtherInstanceWrite
    ReadyValue As Integer
    CurrentValue As Integer = Any
    OtherValue As Integer = Any
    Declare Constructor(ByRef Other As OtherInstanceWrite)
End Type

Constructor OtherInstanceWrite(ByRef Other As OtherInstanceWrite) ' EXPECT: FBL-INIT-002=OTHERVALUE
    CurrentValue = 1
    Other.OtherValue = 2
End Constructor

Type ExplicitThisWrite
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor()
End Type

Constructor ExplicitThisWrite()
    This.FirstValue = 1
    This.SecondValue = 2
End Constructor

Type UnrelatedCall
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor(ByVal Counter As Integer)
End Type

Constructor UnrelatedCall(ByVal Counter As Integer) ' EXPECT: FBL-INIT-002=MISSINGVALUE
    TouchCounter Counter
End Constructor

Type ByRefFieldInitialization
    ReadyValue As Integer
    MaybeInitialized As Integer = Any
    Declare Constructor()
End Type

Constructor ByRefFieldInitialization()
    InitializeInteger MaybeInitialized
End Constructor

Type WholeReceiverEscape
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
End Type

Constructor WholeReceiverEscape()
    InspectObject @This
End Constructor

Type MethodReceiverEscape
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
    Declare Sub Observe()
End Type

Sub MethodReceiverEscape.Observe()
End Sub

Constructor MethodReceiverEscape()
    This.Observe()
End Constructor

Type LabelPaths
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor(ByVal SkipWrite As Integer)
End Type

Constructor LabelPaths(ByVal SkipWrite As Integer) ' EXPECT: FBL-INIT-002=MISSINGVALUE
    If SkipWrite Then Goto Finished
    MissingValue = 1
Finished:
End Constructor

Type SelectPaths
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal Selector As Integer)
End Type

Constructor SelectPaths(ByVal Selector As Integer) ' EXPECT: FBL-INIT-002=FIRSTVALUE,SECONDVALUE
    Select Case Selector
    Case 1
        FirstValue = 1
    Case Else
        SecondValue = 2
    End Select
End Constructor

Type NoReturnPath
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor(ByVal StopNow As Integer)
End Type

Constructor NoReturnPath(ByVal StopNow As Integer)
    If StopNow Then NeverReturns()
    FirstValue = 1
    SecondValue = 2
End Constructor

Type MacroWrites
    FirstValue As Integer = Any
    SecondValue As Integer = Any
    Declare Constructor()
End Type

Constructor MacroWrites()
    WRITE_OBJECT_FIELD(FirstValue, 1)
    WRITE_OBJECT_FIELD(SecondValue, 2)
End Constructor

Type OverloadedPaths
    ReadyValue As Integer
    MissingValue As Integer = Any
    Declare Constructor()
    Declare Constructor(ByVal InitialValue As Integer)
End Type

Constructor OverloadedPaths() ' EXPECT: FBL-INIT-002=MISSINGVALUE
End Constructor

Constructor OverloadedPaths(ByVal InitialValue As Integer)
    MissingValue = InitialValue
End Constructor

Type NestedValue
    NumberValue As Integer
End Type

Type UnsupportedNestedAny
    ReadyValue As Integer
    Nested As NestedValue = Any
    Declare Constructor()
End Type

Constructor UnsupportedNestedAny()
End Constructor

'' end of test_object_initialization_semantics.bas
