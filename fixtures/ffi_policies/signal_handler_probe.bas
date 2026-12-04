' Project: fb-linter signal-handler qualification
' File: signal_handler_probe.bas
' Purpose: Exercise compiler-backed asynchronous signal-handler review.
' Responsibilities: Register exact callbacks and expose safe, unsafe and unknown calls.
' This file intentionally does NOT deliver an operating-system signal.

Type SignalHandler As Sub Cdecl(ByVal SignalNumber As Long)

Declare Function Signal Cdecl Alias "signal" ( _
    ByVal SignalNumber As Long, _
    ByVal Handler As SignalHandler _
) As SignalHandler

Declare Function PosixWrite Cdecl Alias "write" ( _
    ByVal Descriptor As Long, _
    ByVal Buffer As Const Any Ptr, _
    ByVal ByteCount As UInteger _
) As Integer

Declare Function Puts Cdecl Alias "puts" (ByVal Text As Const ZString Ptr) As Long
Declare Sub CAbort Cdecl Alias "abort" ()
Declare Sub ExternalHandler Cdecl(ByVal SignalNumber As Long)

Declare Function OtherRegistrar Cdecl Alias "other_registrar" ( _
    ByVal SignalNumber As Long, _
    ByVal Handler As SignalHandler _
) As SignalHandler

Private Sub SafeMinimalLeaf()
    CAbort
End Sub

Private Sub SafePosixLeaf()
    Dim As ZString * 2 ByteText = "x"
    PosixWrite 2, @ByteText, 1
End Sub

Private Sub UnsafeLeaf()
    Puts "unsafe leaf"
End Sub

Declare Sub CycleA()
Declare Sub CycleB()

Sub CycleB()
    Puts "unsafe cycle"
    CycleA
End Sub

Sub CycleA()
    CycleB
End Sub

Private Sub DirectUnsafeHandler Cdecl(ByVal SignalNumber As Long)
    Puts "unsafe direct"
End Sub

Private Sub TransitiveUnsafeHandler Cdecl(ByVal SignalNumber As Long)
    UnsafeLeaf
End Sub

Private Sub CyclicUnsafeHandler Cdecl(ByVal SignalNumber As Long)
    CycleA
End Sub

Private Sub MinimalSafeHandler Cdecl(ByVal SignalNumber As Long)
    SafeMinimalLeaf
End Sub

Private Sub PosixSafeHandler Cdecl(ByVal SignalNumber As Long)
    SafePosixLeaf
End Sub

Private Sub UnregisteredUnsafeHandler Cdecl(ByVal SignalNumber As Long)
    Puts "not registered"
End Sub

Dim Shared As SignalHandler HandlerVariable = @UnregisteredUnsafeHandler

Signal 2, @DirectUnsafeHandler
Signal 3, @TransitiveUnsafeHandler
Signal 4, @CyclicUnsafeHandler
Signal 5, @MinimalSafeHandler
Signal 6, @PosixSafeHandler
Signal 7, @ExternalHandler

' These controls are not exact direct signal-handler registrations.
OtherRegistrar 8, @UnregisteredUnsafeHandler
Signal 9, HandlerVariable
Signal 10, CPtr(SignalHandler, 0)

' end of signal_handler_probe.bas
