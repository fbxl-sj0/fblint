' Project: fb-linter variadic policy fixtures
' File: test_variadic_policy.bas
' Purpose: Distinguish actual definitions from foreign and typed interfaces.
' Responsibilities: Independent body/header, macro and linkage counterexamples.
' This file intentionally does NOT access or forward unchecked vararg storage.
#Lang "fb"
#Include Once "variadic_policy.bi"

Function BasicVariadic CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
Function AliasedBasic CDecl Alias "external_looking_name"(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
Declare Function PrototypeOnly CDecl(ByVal fixedValue As Long, ...) As Long
Declare Function LaterBody CDecl(ByVal fixedValue As Long, ...) As Long
Function LaterBody CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
Sub BasicSub CDecl(ByVal fixedValue As Long, ...) ' EXPECT-VARIADIC:Sub
End Sub
Function FixedTyped CDecl(ByVal fixedValue As Long) As Long
    Return fixedValue
End Function
Function ExplicitArray(values() As Long) As Long
    Return 0
End Function

Extern "C"
    Declare Function BoundC(ByVal fixedValue As Long, ...) As Long
End Extern
Function BoundC CDecl(ByVal fixedValue As Long, ...) As Long
    Return fixedValue
End Function
Extern "Windows"
    Declare Function BoundWindows CDecl(ByVal fixedValue As Long, ...) As Long
End Extern
Function BoundWindows CDecl(ByVal fixedValue As Long, ...) As Long
    Return fixedValue
End Function
Extern "Windows-ms"
    Declare Function BoundWindowsMs CDecl(ByVal fixedValue As Long, ...) As Long
End Extern
Function BoundWindowsMs CDecl(ByVal fixedValue As Long, ...) As Long
    Return fixedValue
End Function
Extern "rtlib"
    Declare Function BoundRuntime CDecl(ByVal fixedValue As Long, ...) As Long
End Extern
Function BoundRuntime CDecl(ByVal fixedValue As Long, ...) As Long
    Return fixedValue
End Function
Extern "C++"
    Declare Function BoundCpp(ByVal fixedValue As Long, ...) As Long
End Extern
Function BoundCpp CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function

Namespace OuterScope
    Function NestedVariadic CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
        Return fixedValue
    End Function
End Namespace
Type VariadicOwner
    storedValue As Long
    Declare Static Function Collect CDecl(ByVal fixedValue As Long, ...) As Long
End Type
Function VariadicOwner.Collect CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
Type UntypedCallback As Function CDecl(ByVal fixedValue As Long, ...) As Long

Function OverloadedTyped CDecl Overload(ByVal fixedValue As Long) As Long
    Return fixedValue
End Function
Function OverloadedTyped CDecl Overload(ByVal fixedValue As Double) As Long
    Return CLng(fixedValue)
End Function

#Macro DefineBody(procName)
    Function procName CDecl(ByVal fixedValue As Long, ...) As Long
        Return fixedValue
    End Function
#EndMacro
DefineBody(MacroDefined) ' EXPECT-VARIADIC:DefineBody
#If 0
    Function SkippedBody CDecl(ByVal fixedValue As Long, ...) As Long
        Return fixedValue
    End Function
#EndIf
' Function CommentOnly CDecl(ByVal fixedValue As Long, ...) As Long
Dim As String textValue = "Function TextOnly CDecl(ByVal value As Long, ...) As Long"
' fblint: disable-next-line FBL-API-023 -- reviewed interface with existing users
Function RootSuppressed CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC-SUPPRESSED:Function
    Return fixedValue
End Function
Dim As String unicodePrefix = "漢😀": Function UnicodeVariadic CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function
#Line 800 "logical-variadic.bas"
Function RemappedVariadic CDecl(ByVal fixedValue As Long, ...) As Long ' EXPECT-VARIADIC:Function
    Return fixedValue
End Function

' end of test_variadic_policy.bas
