' Project: fb-linter native signal-call qualification
' File: signal_edges.bas
' Purpose: Retain macro calls, shared handler graphs and unresolved targets.
' Responsibilities: Exact registrations and independent physical finding sites.
' This file intentionally does NOT deliver signals or execute foreign APIs.

Type SignalCallback As Sub Cdecl(ByVal SignalNumber As Long)
Declare Function Install Cdecl Alias "signal" (ByVal SignalNumber As Long, ByVal Callback As SignalCallback) As SignalCallback
Declare Function UnsafeText Cdecl Alias "puts" (ByVal Text As Const ZString Ptr) As Long
Declare Sub DeclaredOnly Cdecl(ByVal SignalNumber As Long)
Declare Sub SafeAbort Cdecl Alias "abort" ()

#Define EmitUnsafe() UnsafeText("macro handler body")
#Define RegisterMacro(NumberValue, CallbackValue) Install(NumberValue, CallbackValue)

Private Sub SharedLeaf()
    UnsafeText("shared leaf") ' expect: UnsafeText
End Sub

Private Sub MacroLeaf()
    EmitUnsafe() ' expect: EmitUnsafe
End Sub

Declare Sub CycleLeft()
Declare Sub CycleRight()

Sub CycleLeft()
    CycleRight()
    SharedLeaf()
End Sub

Sub CycleRight()
    CycleLeft()
    MacroLeaf()
End Sub

Private Sub FirstHandler Cdecl(ByVal SignalNumber As Long)
    SharedLeaf()
    SharedLeaf()
    MacroLeaf()
    CycleLeft()
End Sub

Private Sub SecondHandler Cdecl(ByVal SignalNumber As Long)
    SharedLeaf()
    CycleRight()
End Sub

Private Sub MacroRegistered Cdecl(ByVal SignalNumber As Long)
    EmitUnsafe() ' expect: EmitUnsafe
End Sub

Private Sub IndirectHandler Cdecl(ByVal SignalNumber As Long)
    Dim As Sub() Callback = @SharedLeaf
    Callback() ' expect: Callback
End Sub

Type VirtualHandlerObject Extends Object
    Declare Virtual Sub Invoke()
End Type

Sub VirtualHandlerObject.Invoke()
End Sub

Private Sub VirtualHandler Cdecl(ByVal SignalNumber As Long)
    Dim As VirtualHandlerObject Instance
    Instance.Invoke() ' expect: Invoke
End Sub

Private Sub SafeHandler Cdecl(ByVal SignalNumber As Long)
    SafeAbort()
End Sub

Private Sub UnregisteredHandler Cdecl(ByVal SignalNumber As Long)
    UnsafeText("unregistered control")
End Sub

Private Sub RuntimeHandler Cdecl(ByVal SignalNumber As Long)
    Dim As String TextValue = "runtime initialization" ' expect: Dim
    Print TextValue ' expect: Print
End Sub ' expect: End

Install 1, @FirstHandler
Install 2, @SecondHandler
Install 3, @FirstHandler
RegisterMacro(4, @MacroRegistered)
Install 5, @IndirectHandler
Install 6, @VirtualHandler
Install 7, @SafeHandler
RegisterMacro(8, @DeclaredOnly) ' expect: RegisterMacro

Dim As SignalCallback VariableCallback = @UnregisteredHandler
Install 9, VariableCallback
Install 10, CPtr(SignalCallback, 0)
Install 11, @RuntimeHandler

' end of signal_edges.bas
