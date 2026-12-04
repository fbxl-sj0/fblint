' Project: fb-linter string-cast output fixtures
' File: test_string_cast_output.bas
' Purpose: Mark actual console statements inside native text conversions.
' Responsibilities: Return contracts, procedure owners and physical macro sites.
' This file intentionally does NOT execute output or infer formatting from names.
#Include Once "test_string_cast_output.bi"

Type TextAlias As String
Type TextValue
    value As Integer
    Declare Operator Cast() As TextAlias
    Declare Operator Cast() As Double
End Type
Operator TextValue.Cast() As TextAlias
    Dim As Long stream = 0
    Const console_stream As Long = 0
    Print "text" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    ? "question" ' EXPECT-CAST:? EXPECT-CONSOLE:?
    Print ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Print 1; 2, 3 ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Print #console_stream, "constant" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Print Using "##"; 1 ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Print Spc(2); Tab(3); "position" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Write "text" ' EXPECT-CAST:Write EXPECT-CONSOLE:Write
    Print "first": Print "second" ' EXPECT-CAST:Print EXPECT-CAST:Print EXPECT-CONSOLE:Print EXPECT-CONSOLE:Print
    If value Then
        Scope
            Print "nested" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
        End Scope
    End If
    Print #1, "file"
    Print #-1, "printer"
    Print #stream, "unknown"
    Write #1, "file"
    Print #1, Using "##"; 1
    /' Print "comment, not output" '/
    #If 0
        Print "inactive"
    #EndIf
    Lookalike.fb_PrintString(0, 0, 1)
    outputHelper()
    #Define DirectConsole Print "macro"
    #Define NestedConsole DirectConsole
    DirectConsole ' EXPECT-CAST:DirectConsole EXPECT-CONSOLE:DirectConsole
    NestedConsole ' EXPECT-CAST:NestedConsole EXPECT-CONSOLE:NestedConsole
    #Macro DoubleConsole()
        Print "one"
        Print "two"
    #EndMacro
    DoubleConsole() ' EXPECT-CAST:DoubleConsole EXPECT-CONSOLE:DoubleConsole
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-007
    Print "intentional cast effect" ' EXPECT-CAST-SUPPRESSED:Print EXPECT-CONSOLE:Print
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-IO-021
    Print "independent all-console suppression" ' EXPECT-CAST:Print EXPECT-CONSOLE-SUPPRESSED:Print
    Return Str(value)
End Operator
Operator TextValue.Cast() As Double
    Print "numeric cast" ' EXPECT-CONSOLE:Print
    Return CDbl(value)
End Operator

Type UnicodeText
    value As Integer
    Declare Const Operator Cast() As UString
End Type
Const Operator UnicodeText.Cast() As UString
    Dim As UString unicode_value = "unicode"
    Print unicode_value ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Write unicode_value ' EXPECT-CAST:Write EXPECT-CONSOLE:Write
    Return unicode_value
End Operator

Type ReferenceText
    value As String
    Declare Operator Cast() ByRef As String
End Type
Operator ReferenceText.Cast() ByRef As String
    Print "reference" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    Return value
End Operator

Type ZeroText
    value As String
    Declare Operator Cast() As ZString Ptr
End Type
Operator ZeroText.Cast() As ZString Ptr
    Print "pointer conversion" ' EXPECT-CONSOLE:Print
    Return StrPtr(value)
End Operator

Type WideText
    value As WString * 16
    Declare Operator Cast() As WString Ptr
End Type
Operator WideText.Cast() As WString Ptr
    Print "wide pointer conversion" ' EXPECT-CONSOLE:Print
    Return @value
End Operator

Type OrdinaryText
    value As Integer
    Declare Function format() As String
    Declare Property toString() As String
End Type
Function OrdinaryText.format() As String
    Print "ordinary format method" ' EXPECT-CONSOLE:Print
    Return "ordinary"
End Function
Property OrdinaryText.toString() As String
    Print "ordinary text property" ' EXPECT-CONSOLE:Print
    Return "ordinary"
End Property

#Macro DefineTextCast(type_name)
    Operator type_name.Cast() As String
        Print "generated body"
        Return "generated"
    End Operator
#EndMacro
Type GeneratedText
    value As Integer
    Declare Operator Cast() As String
End Type
DefineTextCast(GeneratedText) ' EXPECT-CAST:DefineTextCast EXPECT-CONSOLE:DefineTextCast

Print "module output" ' EXPECT-CONSOLE:Print

' end of test_string_cast_output.bas
