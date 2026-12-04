'' Project: fb-linter global-initialization qualification
'' File: global_init_probe.bas
'' Purpose: Exercise non-local initialization dependencies.
'' Responsibilities: Distinguish external, earlier, later and local storage.
'' This file intentionally does NOT define the imported external storage.

Extern ExternalValue As Long
Extern ExternalOther As Long

Private Type Box
    Value As Long
    Declare Constructor(ByVal InitialValue As Long)
End Type

Private Constructor Box(ByVal InitialValue As Long)
    Value = InitialValue
End Constructor

Private Function ReadExternal() As Long
    Return ExternalValue
End Function

Private Function ReadThroughByRef(ByRef SourceValue As Long) As Long
    Return SourceValue
End Function

Private Type AddressBox
    Value As Any Ptr
    Declare Constructor(ByVal InitialValue As Any Ptr)
End Type

Private Constructor AddressBox(ByVal InitialValue As Any Ptr)
    Value = InitialValue
End Constructor

Extern LaterBox As Box

Dim Shared BadDirect As Box = Box(ExternalValue) '' GINIT: bad-direct
Dim Shared BadNested As Box = Box(ExternalOther + 1) '' GINIT: bad-nested

Dim Shared EarlierBox As Box = Box(7)
Dim Shared GoodEarlier As Box = Box(EarlierBox.Value)

Dim Shared BadLater As Box = Box(LaterBox.Value) '' GINIT: bad-later
Dim Shared LaterBox As Box = Box(9)

Const CompileTimeValue As Long = 11
Dim Shared GoodConstant As Box = Box(CompileTimeValue)
Dim Shared ImmutableValue As Const Long = 12
Dim Shared GoodImmutable As Box = Box(ImmutableValue)

'' Calls do not become dependency summaries merely because their bodies or
'' aliases might read the argument. Only a direct compiler-observed read at
'' this initializer is within the rule's evidence boundary.
Dim Shared GoodOpaqueCall As Box = Box(ReadExternal())
Dim Shared GoodByRefCall As Box = Box(ReadThroughByRef(ExternalValue))
Dim Shared GoodAddress As AddressBox = AddressBox(@ExternalValue)

#Macro DeclareMacroBox(SymbolName, InitialValue)
    Dim Shared SymbolName As Box = Box(InitialValue)
#EndMacro

DeclareMacroBox(GoodMacro, ExternalValue)

Private Sub LocalScope()
    Static LocalStatic As Box = Box(ExternalValue)
    Dim LocalValue As Box = Box(ExternalValue)
End Sub

'' end of global_init_probe.bas
