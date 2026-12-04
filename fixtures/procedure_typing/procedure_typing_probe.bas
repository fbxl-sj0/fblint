' Project: fb-linter result type regression fixtures
' File: procedure_typing_probe.bas
' Purpose: Exercise original function-header typing under a legacy dialect.
' Responsibilities: Accepted omitted/explicit results, source forms and merging.
' This file intentionally does NOT rely on execution or link external declarations.
#Lang "fblite"
DefDbl A-Z
#Include Once "procedure_typing_probe.bi"

Function HeaderImplicit(ByVal value As Long) ' RESULT:Function
    Return value
End Function
Private Function PrivateImplicit(ByVal value As Long) ' RESULT:Private
    Return value
End Function
Public Function ContinuedImplicit( _ ' RESULT:Public
    ByVal value As Long)
    Return value
End Function
Function ExplicitSuffix&(ByVal value As Long)
    Return value
End Function
Declare Function ExplicitPrototype(ByVal value As Long) As Double
Function ExplicitPrototype(ByVal value As Long) ' RESULT:Function
    Return value
End Function
Declare Function ImplicitPrototype(ByVal value As Long) ' RESULT:Declare
Function ImplicitPrototype(ByVal value As Long) As Double
    Return value
End Function
#Define FunctionHeader(proc_name) Function proc_name(ByVal value As Long)
FunctionHeader(ExpandedImplicit) ' RESULT:FunctionHeader
    Return value
End Function
#Macro PairHeaders()
    Declare Function ExpandedPrototype(ByVal value As Long)
    Declare Function ExpandedExplicit(ByVal value As Long) As Double
#EndMacro
PairHeaders() ' RESULT:PairHeaders
Namespace ResultScope
    Function ScopedImplicit(ByVal value As Long) ' RESULT:Function
        Return value
    End Function
End Namespace
#If 0
Function InactiveImplicit(ByVal value As Long)
    Return value
End Function
#EndIf
' end of procedure_typing_probe.bas
