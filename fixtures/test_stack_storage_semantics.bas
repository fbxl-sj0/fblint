' Project: fb-linter regression tests
' File: test_stack_storage_semantics.bas
' Purpose: Verify resolved automatic storage and capped procedure totals.
' Responsibilities: Bounds, aliases, macro ownership, scope and storage classes.
' This file intentionally does NOT execute procedures with large stack objects.
#lang "fb"

Const LowerEdge As LongInt = -2048
Const UpperEdge As LongInt = 2048
Type ElementAlias As Double
Type StackBlock
    bytes(0 To 63999) As UByte
End Type
Dim automaticModuleArray(0 To 20000) As UByte ' EXPECT: FBL524
Dim Shared sharedModuleArray(0 To 32768) As UByte
Static staticModuleArray(0 To 32768) As UByte

#Macro DeclareLocalBuffer(NameArg)
    Dim NameArg(0 To 32768) As UByte
#EndMacro

Sub ResolvedBounds()
    Dim calculated(LowerEdge To UpperEdge) As ElementAlias ' EXPECT: FBL524
    Dim multidimensional(0 To 64, 0 To 256) As UByte ' EXPECT: FBL524
    Dim exactArray(0 To 63, 0 To 255) As UByte
    Dim inferred(...) As String * 8193 => {"a", "b"} ' EXPECT: FBL524
    DeclareLocalBuffer(expandedBuffer) ' EXPECT: FBL524
    Dim firstArray(0 To 16384) As UByte, secondArray(0 To 16384) As UByte ' EXPECT: FBL524,FBL524
    Static staticLocalArray(0 To 32768) As UByte
End Sub

Sub AggregateFrame()
    Dim As StackBlock b1, b2, b3, b4, b5, b6, b7, b8
    Dim lastBlock As StackBlock ' EXPECT: FBL525
End Sub

Sub ExactFrame()
    Dim firstHalf As String * 256000
    Dim secondHalf As String * 256000
End Sub

Sub OversizedValue()
    Dim largeValue As String * 512001 ' EXPECT: FBL525
End Sub

Sub OversizedArray()
    Dim largeArray(-512000 To 0) As UByte ' EXPECT: FBL524,FBL525
End Sub

Sub CommaFrame()
    Dim As StackBlock b1, b2, b3, b4, b5, b6, b7, b8, b9 ' EXPECT: FBL525
End Sub

Sub RoutineStaticStorage() Static
    Dim routineStaticArray(0 To 600000) As UByte
    Dim routineStaticValue As String * 600000
End Sub

Sub ParametersOnly(ByVal passed As StackBlock, ByRef externalValue As StackBlock, borrowed() As UByte)
End Sub

Sub NestedStorage()
    Scope
        Dim localValue As String * 256000
    End Scope
    Scope
        Dim localValue As String * 256001 ' EXPECT: FBL525
    End Scope
End Sub

Namespace FirstScope
    Sub SameName()
        Dim localValue As String * 256000
    End Sub
End Namespace
Namespace SecondScope
    Sub SameName()
        Dim localValue As String * 256000
    End Sub
End Namespace

Sub DynamicStorage()
    Dim allocatedOnHeap(Any) As UByte
    ReDim allocatedOnHeap(0 To 600000)
End Sub
Sub RestoredStorage()
    Dim allocatedOnStack(0 To 32768) As UByte ' EXPECT: FBL524
End Sub

#If 0
Sub InactiveStorage()
    Dim ignoredArray(0 To 600000) As UByte
End Sub
#EndIf
' end of test_stack_storage_semantics.bas
