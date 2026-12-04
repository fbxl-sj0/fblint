' Project: debugger policy qualification
' Purpose: Parse native APIs without executing any of them.
' File: debugger_probe.bas
' Responsibilities: Exercise compiler-selected Windows debugger calls.
' This file intentionally does NOT link or execute the imported APIs.
extern "windows"
declare sub ChosenBreak alias "DebugBreak" ()
declare function ChosenProcess alias "DebugBreakProcess" (byval value as any ptr) as long
end extern
sub ExerciseDirect()
 ChosenBreak()
 ChosenProcess(0)
 ChosenBreak(): ChosenBreak()
end sub
' end of debugger_probe.bas
