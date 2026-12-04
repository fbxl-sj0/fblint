' Project: fb-linter native thread regression fixtures
' File: test_native_thread_safe.bas
' Purpose: Refuse same-name routines, indirect calls and wrong native prototypes.
' Responsibilities: Body identity, hidden receivers and external ABI controls.
' This file intentionally does NOT invoke real pthread library functions.
#Lang "fb"
Const SIGTERM = 15
Function pthread_kill(ByVal Token As UInteger, ByVal SignalValue As Long) As Long
    Return SignalValue
End Function
Function pthread_setcanceltype(ByVal KindValue As Long, ByVal OldKind As Long Ptr) As Long
    Return KindValue
End Function
Declare Function WrongSignal Alias "pthread_kill" (ByVal Token As Double, ByVal SignalValue As Long) As Long
Declare Function WrongResult Alias "pthread_setcanceltype" (ByVal KindValue As Long, ByVal OldKind As Long Ptr) As Double
Declare Function WrongPointer Alias "pthread_setcanceltype" (ByVal KindValue As Long, ByVal OldKind As Long Ptr Ptr) As Long
Declare Function WrongByref Alias "pthread_setcanceltype" (ByRef KindValue As Long, ByVal OldKind As Long Ptr) As Long
Type LocalApi
    LocalState As Long
    Declare Function LocalSignal Alias "pthread_kill" (ByVal Token As UInteger, ByVal SignalValue As Long) As Long
    Declare Function LocalCancellation Alias "pthread_setcanceltype" (ByVal KindValue As Long, ByVal OldKind As Long Ptr) As Long
End Type
Dim As LocalApi ApiObject
Dim As Long StatusCode, Value = 1
StatusCode = pthread_kill(0, SIGTERM)
StatusCode = pthread_setcanceltype(1, 0)
StatusCode = WrongSignal(0, 15)
StatusCode = CLng(WrongResult(1, 0))
StatusCode = WrongPointer(1, 0)
StatusCode = WrongByref(Value, 0)
StatusCode = ApiObject.LocalSignal(0, SIGTERM)
StatusCode = ApiObject.LocalCancellation(1, 0)
Dim As Function Cdecl(ByVal As UInteger, ByVal As Long) As Long IndirectSignal = @pthread_kill
StatusCode = IndirectSignal(0, 15)
' end of test_native_thread_safe.bas
