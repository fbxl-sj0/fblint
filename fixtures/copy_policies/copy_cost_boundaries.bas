' Project: fb-linter native copy qualification
' File: copy_cost_boundaries.bas
' Purpose: Distinguish nontrivial copies from byte size and default construction.
' Responsibilities: Local, parameter and iteration copies with cheap controls.
' This file intentionally does NOT execute its diagnostic procedures.
#Lang "fb"

Type TinyCost
    Value As Long
    Declare Constructor()
    Declare Constructor(ByRef Other As Const TinyCost)
    Declare Destructor()
End Type

Constructor TinyCost()
    Value = 7
End Constructor

Constructor TinyCost(ByRef Other As Const TinyCost)
    Value = Other.Value
End Constructor

Destructor TinyCost()
End Destructor

Type LargePlain
    Values(0 To 15) As Long
End Type

Type DefaultOnly
    Value As Long
    Declare Constructor()
End Type

Constructor DefaultOnly()
    Value = 9
End Constructor

Private Function ReadTiny(ByVal Item As TinyCost) As Long ' COPY-PARAM: Item
    Return Item.Value
End Function

Private Function ReadPlain(ByVal Item As LargePlain) As Long
    Return Item.Values(0)
End Function

Private Function ReadDefault(ByVal Item As DefaultOnly) As Long
    Return Item.Value
End Function

Private Function ReadString(ByVal Item As String) As Long ' COPY-PARAM: Item
    Return Len(Item)
End Function

Private Function ReadUnicode(ByVal Item As UString) As Long ' COPY-PARAM: Item
    Return Len(Item)
End Function

Private Sub LocalCopies()
    Dim Original As TinyCost
    Dim Copied As TinyCost = Original ' COPY-LOCAL: Copied
    Print Copied.Value
    Dim Immutable As Const TinyCost = Original ' COPY-LOCAL: Immutable
    Print Immutable.Value
    Dim PlainSource As LargePlain
    Dim PlainCopy As LargePlain = PlainSource
    Print PlainCopy.Values(0)
    Dim DefaultSource As DefaultOnly
    Dim DefaultCopy As DefaultOnly = DefaultSource
    Print DefaultCopy.Value
    Dim TextSource As String = "copy"
    Dim TextCopy As String = TextSource ' COPY-LOCAL: TextCopy
    Print TextCopy
    Dim UnicodeSource As UString = "copy"
    Dim UnicodeCopy As UString = UnicodeSource ' COPY-LOCAL: UnicodeCopy
    Print UnicodeCopy
End Sub

Private Sub LoopCopies()
    Dim Items(0 To 1) As TinyCost
    For IndexValue As Long = LBound(Items) To UBound(Items)
        Dim Item As TinyCost = Items(IndexValue) ' COPY-LOOP: Item
        Print Item.Value
    Next IndexValue
    Dim PlainItems(0 To 1) As LargePlain
    For IndexValue As Long = LBound(PlainItems) To UBound(PlainItems)
        Dim Item As LargePlain = PlainItems(IndexValue)
        Print Item.Values(0)
    Next IndexValue
    Dim TextItems(0 To 1) As String
    For IndexValue As Long = LBound(TextItems) To UBound(TextItems)
        Dim Item As String = TextItems(IndexValue) ' COPY-LOOP: Item
        Print Item
    Next IndexValue
    Dim UnicodeItems(0 To 1) As UString
    For IndexValue As Long = LBound(UnicodeItems) To UBound(UnicodeItems)
        Dim Item As UString = UnicodeItems(IndexValue) ' COPY-LOOP: Item
        Print Item
    Next IndexValue
End Sub

Private Function ReadWithLocals(ByVal Item As String) As Long ' COPY-PARAM: Item
    Dim Total As Long
    Total = Len(Item)
    Total += 1
    Return Total
End Function

Private Function MutateParameter(ByVal Item As String) As Long
    Item += "changed"
    Return Len(Item)
End Function

Dim Shared SharedText As String

Private Function MutateCallerStorage(ByVal Item As String) As Long ' COPY-PARAM: Item
    SharedText = "changed"
    Return Len(Item)
End Function

Type ManagedField
    Text As String
End Type

Private Function ReadManagedField(ByVal Item As ManagedField) As Long ' COPY-PARAM: Item
    Return Len(Item.Text)
End Function

Private Sub NestedManagedCopies()
    Dim Original As ManagedField
    Dim Copied As ManagedField = Original ' COPY-LOCAL: Copied
    Print Copied.Text
    Dim PointerSource As TinyCost Ptr
    Dim PointerCopy As TinyCost Ptr = PointerSource
    Print PointerCopy
End Sub

' end of copy_cost_boundaries.bas
