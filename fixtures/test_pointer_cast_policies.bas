' Project: fb-linter original pointer-cast tests
' File: test_pointer_cast_policies.bas
' Purpose: Exercise type-erasing bridges and nonliteral integer address casts.
' Responsibilities: Typed operands, original literal distinctions and quiet cases.
' This file intentionally does NOT execute fabricated addresses or dereferences.
#Lang "fb"

Type RecordA
    Item As Long
End Type
Type RecordB
    Item As Long
End Type
Type ErasedPointer As Any Ptr
Type CallbackValue As Function(ByVal InputValue As Long) As Long
Enum AddressCode
    ADDRESS_BASE = 4096
End Enum

Private Function ReturnAddress(ByVal AddressValue As UInteger) As Any Ptr
    Return CPtr(Any Ptr, AddressValue) ' EXPECT-INT:CPtr:1
End Function

Private Function NumericAddress(ByVal AddressValue As UInteger) As UInteger
    Return AddressValue
End Function

Private Sub CheckCasts(ByVal InputPointer As Long Ptr, ByVal Erased As Any Ptr, ByVal AddressValue As UInteger)
    Dim As Long Ptr Bridge = CPtr(Long Ptr, CPtr(Any Ptr, InputPointer)) ' EXPECT-VOID:CPtr:2
    Dim As Double Ptr Changed = CPtr(Double Ptr, CPtr(ErasedPointer, InputPointer)) ' EXPECT-VOID:CPtr:2
    Dim As Const Long Ptr Qualified = CPtr(Const Long Ptr, CPtr(Const Any Ptr, InputPointer)) ' EXPECT-VOID:CPtr:2
    Dim As Integer RestoredAddress = CInt(CPtr(Any Ptr, AddressValue)) ' EXPECT-VOID:CPtr:1 EXPECT-INT:CPtr:1
    Dim As Long Ptr Nonliteral = CPtr(Long Ptr, AddressValue) ' EXPECT-INT:CPtr:1
    Dim As Long Ptr Computed = CPtr(Long Ptr, AddressValue + 8) ' EXPECT-INT:CPtr:1
    Const FixedAddress As UInteger = &H1000
    Dim As Long Ptr Named = CPtr(Long Ptr, FixedAddress) ' EXPECT-INT:CPtr:1
    Dim As Long Ptr Folded = CPtr(Long Ptr, 1024 + 1024) ' EXPECT-INT:CPtr:1
    Dim As Long Ptr SignedAddress = CPtr(Long Ptr, -1) ' EXPECT-INT:CPtr:1
    Dim As Long Ptr Zero = CPtr(Long Ptr, 0)
    Dim As Long Ptr Hardware = CPtr(Long Ptr, &H1000)
    Dim As Long Ptr GroupedHardware = CPtr(Long Ptr, (&H1000))
    Dim As Long Ptr PointerValue = CPtr(Long Ptr, InputPointer)
    Dim As Long Ptr AlreadyErased = CPtr(Long Ptr, CPtr(Any Ptr, Erased))
    Dim As Any Ptr StayErased = CPtr(Any Ptr, CPtr(Any Ptr, InputPointer))
    Dim As Long Ptr Restored = CPtr(Long Ptr, Erased)
    Dim As Any Ptr ErasedOnly = CPtr(Any Ptr, InputPointer)
    Dim As RecordA Ptr FirstRecord
    ' FBC rejects a direct unrelated UDT-pointer cast. Its required bridge is
    ' still an explicit type-erasure event, not a proved redundant conversion.
    Dim As RecordB Ptr OtherRecord = CPtr(RecordB Ptr, CPtr(Any Ptr, FirstRecord)) ' EXPECT-VOID:CPtr:2
    Dim As Long Ptr CastSyntax = Cast(Long Ptr, CPtr(Any Ptr, InputPointer)) ' EXPECT-VOID:CPtr:1
    Dim As Any Ptr Ptr SlotPointer = CPtr(Any Ptr Ptr, CPtr(Any Ptr, InputPointer)) ' EXPECT-VOID:CPtr:2
    Dim As Long Ptr Ptr TypedSlots = CPtr(Long Ptr Ptr, CPtr(Any Ptr Ptr, InputPointer))
    Dim As Long Ptr FromCall = CPtr(Long Ptr, NumericAddress(AddressValue)) ' EXPECT-INT:CPtr:1
    Dim As CallbackValue CallbackAddress = CPtr(CallbackValue, AddressValue) ' EXPECT-INT:CPtr:1
    Dim As AddressCode EnumAddress = ADDRESS_BASE
    Dim As Long Ptr FromEnum = CPtr(Long Ptr, EnumAddress) ' EXPECT-INT:CPtr:1
    Dim As Boolean BooleanAddress = False
    Dim As Long Ptr FromBoolean = CPtr(Long Ptr, CInt(BooleanAddress)) ' EXPECT-INT:CPtr:1
    #Define ADDRESS_CAST(x) CPtr(Long Ptr, x)
    Dim As Long Ptr MacroAddress = ADDRESS_CAST(AddressValue) ' EXPECT-INT:ADDRESS_CAST:1
    Dim As Long Ptr MacroHardware = ADDRESS_CAST(&H1000)
    #Define BRIDGE_CAST(x) CPtr(Long Ptr, CPtr(Any Ptr, x))
    Dim As Long Ptr MacroBridge = BRIDGE_CAST(InputPointer) ' EXPECT-VOID:BRIDGE_CAST:1
End Sub

' end of test_pointer_cast_policies.bas
