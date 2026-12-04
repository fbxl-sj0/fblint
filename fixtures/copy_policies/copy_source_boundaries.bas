' Project: fb-linter native copy scope audit
' File: copy_source_boundaries.bas
' Purpose: Retain relevant native cases before awarding full upstream coverage.
' Responsibilities: Reference-returning initialization, array formals and macro formals.
' This file intentionally does NOT execute subjects or classify native syntax inapplicable.
#Lang "fb"

Dim Shared SharedText As String

Private Function ReferenceSource() ByRef As Const String
    Return SharedText
End Function

Private Sub ReferenceInitializer()
    Dim Copied As String = ReferenceSource() ' COPY-LOCAL: Copied
    Print Copied
End Sub

Private Sub FormalArray(Items() As String)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue) ' COPY-LOOP: Item
        Print Item
    Next IndexValue
End Sub

#Macro DEFINE_READER()
    Private Function MacroReader(ByVal Text As String) As Long
        Return Len(Text)
    End Function
#EndMacro

DEFINE_READER() ' COPY-PARAM: Text

Private Function MutableReference() ByRef As String
    Return SharedText
End Function

Private Function ValueSource() As String
    Return SharedText
End Function

Private Sub OtherReturnKinds()
    Dim MutableCopy As String = MutableReference()
    Print MutableCopy
    Dim ValueCopy As String = ValueSource()
    Print ValueCopy
    Dim ChangedCopy As String = ReferenceSource()
    ChangedCopy += "changed"
    Print ChangedCopy
End Sub

Type StringHolder
    Text As String
    Declare Const Function View() ByRef As Const String
    Declare Const Function SelectText(ByVal IndexValue As Long) ByRef As Const String
End Type

Const Function StringHolder.View() ByRef As Const String
    Return Text
End Function

Const Function StringHolder.SelectText(ByVal IndexValue As Long) ByRef As Const String
    Return Text
End Function

Private Sub MemberReference()
    Dim Original As StringHolder
    Dim Copied As String = Original.View() ' COPY-LOCAL: Copied
    Print Copied
    Dim Selected As String = Original.SelectText(0) ' COPY-LOCAL: Selected
    Print Selected
End Sub

Private Sub FormalMemberReference(ByRef Original As Const StringHolder)
    Dim Copied As String = Original.View() ' COPY-LOCAL: Copied
    Print Copied
End Sub

Private Sub ChangedReceiver()
    Dim Original As StringHolder
    Dim Copied As String = Original.View()
    Original.Text = "changed"
    Print Copied
End Sub

Dim Shared SharedHolder As StringHolder

Private Function ObjectReference() ByRef As Const StringHolder
    Return SharedHolder
End Function

Private Sub ObjectReferenceCopy()
    Dim Copied As StringHolder = ObjectReference() ' COPY-LOCAL: Copied
    Print Copied.Text
End Sub

Private Sub UnicodeFormalArray(Items() As UString)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As UString = Items(IndexValue) ' COPY-LOOP: Item
        Print Item
    Next IndexValue
End Sub

Private Sub ObjectFormalArray(Items() As StringHolder)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As StringHolder = Items(IndexValue) ' COPY-LOOP: Item
        Print Item.Text
    Next IndexValue
End Sub

Private Sub ChangedFormalArray(Items() As String)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue)
        ReDim Preserve Items(0 To 3)
        Print Item
    Next IndexValue
End Sub

Private Sub ErasedFormalArray(Items() As String)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue)
        Erase Items
        Print Item
    Next IndexValue
End Sub

#Macro DEFINE_NAMED_READER(ProcedureName)
    Private Function ProcedureName(ByVal Text As String) As Long
        Return Len(Text)
    End Function
#EndMacro

DEFINE_NAMED_READER(FirstReader) ' COPY-PARAM: Text
DEFINE_NAMED_READER(SecondReader) ' COPY-PARAM: Text

#Define STRING_ARGUMENT ByVal Text As String
Private Function PartialHeader(STRING_ARGUMENT) As Long ' COPY-PARAM: Text
    Return Len(Text)
End Function

Declare Function DeclaredReader(ByVal OldName As String) As Long
DEFINE_NAMED_READER(DeclaredReader) ' COPY-PARAM: Text

#Macro DEFINE_MUTATOR(ProcedureName)
    Private Function ProcedureName(ByVal Text As String) As Long
        Text += "changed"
        Return Len(Text)
    End Function
#EndMacro

DEFINE_MUTATOR(MacroMutation)

#Macro WRAP_READER(ProcedureName)
    DEFINE_NAMED_READER(ProcedureName)
#EndMacro

WRAP_READER(NestedReader) ' COPY-PARAM: Text

#Macro DEFINE_PAIR_READER(ProcedureName)
    Private Function ProcedureName(ByVal FirstText As String, ByVal SecondText As UString) As Long
        Return Len(FirstText) + Len(SecondText)
    End Function
#EndMacro

DEFINE_PAIR_READER(PairReader) ' COPY-PARAM: FirstText, SecondText

Private Sub RankedFormalArray(Items(Any) As String)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue) ' COPY-LOOP: Item
        Print Item
    Next IndexValue
End Sub

Private Sub MultiDimensionalArray(Items(Any, Any) As String)
    For IndexValue As Long = LBound(Items, 1) To UBound(Items, 1)
        Dim Item As String = Items(IndexValue, 0)
        Print Item
    Next IndexValue
End Sub

#Define APPEND_TEXT(Value) Value += "changed"
#Define WRITE_FIELD(Value) Value.Text = "changed"
#Define ESCAPE_TEXT(Value) MutateText(Value)

Private Sub MutateText(ByRef Text As String)
    Text += "changed"
End Sub

Private Function PhysicalMacroMutation(ByVal Text As String) As Long
    APPEND_TEXT(Text)
    Return Len(Text)
End Function

Private Function PhysicalMacroEscape(ByVal Text As String) As Long
    ESCAPE_TEXT(Text)
    Return Len(Text)
End Function

Private Function PhysicalMacroFieldMutation(ByVal Value As StringHolder) As Long
    WRITE_FIELD(Value)
    Return Len(Value.Text)
End Function

Private Sub LocalMacroMutation()
    Dim Copied As String = ReferenceSource()
    APPEND_TEXT(Copied)
    Print Copied
End Sub

Private Sub ReceiverMacroMutation()
    Dim Original As StringHolder
    Dim Copied As String = Original.View()
    WRITE_FIELD(Original)
    Print Copied
End Sub

Private Sub LoopMacroMutation(Items() As String)
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As String = Items(IndexValue)
        APPEND_TEXT(Item)
        Print Item
    Next IndexValue
End Sub

' end of copy_source_boundaries.bas
