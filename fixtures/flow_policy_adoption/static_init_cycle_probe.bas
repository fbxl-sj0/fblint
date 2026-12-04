'' Project: fb-linter static-initialization-cycle qualification
'' File: static_init_cycle_probe.bas
'' Purpose: Exercise direct, transitive, local-static and function-only cycles.
'' Responsibilities: Provide exact positive and conservative negative controls.
'' This file intentionally does NOT rely on compiler-generated name matching.

Private Type Box
    Value As Long
    Declare Constructor(ByVal InitialValue As Long)
End Type

Private Constructor Box(ByVal InitialValue As Long)
    Value = InitialValue
End Constructor

Extern DirectA As Box
Extern DirectB As Box
Extern LongA As Box
Extern LongB As Box
Extern PairA As Box
Extern PairB As Box
Extern SelfBox As Box
Extern SizeSelf As Box
Extern MacroA As Box
Extern MacroB As Box
Extern AddressStorage As Box
Extern ByRefStorage As Box
Extern StaticA As Box
Extern StaticB As Box
Extern SubA As Box
Extern SubB As Box

Private Type StaticReader
    Unused As Byte
    Declare Static Function ReadA() As Long
    Declare Static Function ReadB() As Long
End Type

Private Function ReadDirectA() As Long
    Return DirectA.Value
End Function

Private Function ReadDirectB() As Long
    Return DirectB.Value
End Function

Private Function ReadLongA() As Long
    Return LongA.Value
End Function

Private Function ReadLongBLeaf() As Long
    Return LongB.Value
End Function

Private Function ReadLongB() As Long
    Return ReadLongBLeaf()
End Function

Static Function StaticReader.ReadA() As Long
    Return StaticA.Value
End Function

Static Function StaticReader.ReadB() As Long
    Return StaticB.Value
End Function

Private Sub ObserveSubB(ByRef ResultValue As Long)
    ResultValue = SubB.Value
End Sub

Private Function InitializeSubA() As Long
    Dim As Long ResultValue
    ObserveSubB(ResultValue)
    Return ResultValue
End Function

Private Function ReadSubA() As Long
    Return SubA.Value
End Function

Dim Shared DirectA As Box = Box(ReadDirectB()) '' SCYCLE: direct
Dim Shared DirectB As Box = Box(ReadDirectA())

Dim Shared LongA As Box = Box(ReadLongB()) '' SCYCLE: transitive
Dim Shared LongB As Box = Box(ReadLongA())

Dim Shared PairA As Box = Box(PairB.Value) '' SCYCLE: direct-variable
Dim Shared PairB As Box = Box(PairA.Value)

Dim Shared SelfBox As Box = Box(SelfBox.Value) '' SCYCLE: self
Dim Shared SizeSelf As Box = Box(SizeOf(SizeSelf))

Dim Shared StaticA As Box = Box(StaticReader.ReadB()) '' SCYCLE: static-member
Dim Shared StaticB As Box = Box(StaticReader.ReadA())

Dim Shared SubA As Box = Box(InitializeSubA()) '' SCYCLE: sub-call
Dim Shared SubB As Box = Box(ReadSubA())

#Macro DeclareCycleBox(SymbolName, InitialValue)
    Dim Shared SymbolName As Box = Box(InitialValue)
#EndMacro

DeclareCycleBox(MacroA, MacroB.Value)
DeclareCycleBox(MacroB, MacroA.Value)

Declare Function RecursiveOnlyA() As Long
Declare Function RecursiveOnlyB() As Long

Function RecursiveOnlyB() As Long
    Return RecursiveOnlyA()
End Function

Function RecursiveOnlyA() As Long
    Return RecursiveOnlyB()
End Function

Dim Shared GoodFunctionRecursion As Box = Box(RecursiveOnlyA())

Dim Shared EarlierStorage As Box = Box(7)

Private Function ReadEarlier() As Long
    Return EarlierStorage.Value
End Function

Dim Shared GoodAcyclic As Box = Box(ReadEarlier())

Private Function AddressOnly() As Long
    Return IIf(@AddressStorage <> 0, 1, 0)
End Function

Private Function ByRefOnly(ByRef StorageValue As Box) As Long
    Return 1
End Function

Dim Shared AddressStorage As Box = Box(AddressOnly())
Dim Shared ByRefStorage As Box = Box(ByRefOnly(ByRefStorage))

Declare Function ExternalRead() As Long
Dim Shared GoodIncompleteCallee As Box = Box(ExternalRead())

Private Function LocalStaticCycle(ByVal Reentered As Integer = 0) As Long
    Static LocalBox As Box = Box(LocalStaticCycle(1)) '' SCYCLE: local-static
    If Reentered Then Return 1
    Return LocalBox.Value
End Function

Private Sub ExerciseLocalStatic()
    Print LocalStaticCycle()
End Sub

'' end of static_init_cycle_probe.bas
