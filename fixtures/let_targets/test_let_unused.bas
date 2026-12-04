' Project: fb-linter LET use regressions
' File: test_let_unused.bas
' Purpose: Check unused scalar destinations and observable-use counterexamples.
' Responsibilities: Typed locals, alias/macro/assembly uses and runtime output.
' This file intentionally does NOT rely on conventional discard variable names.

#Lang "fb"

Type LetPair
    FirstValue As Integer
    SecondValue As Integer
End Type

Type LetStrings
    FirstValue As String
    SecondValue As String
End Type

Type LetPointers
    FirstValue As Integer Ptr
    SecondValue As Integer Ptr
End Type

Private Sub CheckUnreadTargets()
    Dim As LetPair SourceValue = (31, 37)
    Dim As Integer Unread, Used, ReadBefore, Referent, MacroDestination
    Dim As Long AsmDestination
    Dim ByRef AliasDestination As Integer = Referent

    Let(Unread, Used) = SourceValue ' EXPECT-UNUSED: 1
    Let(Unread, Used) = SourceValue
    Print Used
    Print ReadBefore
    Let(ReadBefore, Used) = SourceValue
    Let(AliasDestination, Used) = SourceValue
    Print Referent
    Let(MacroDestination, Used) = SourceValue
    #Define UseMacroDestination Print MacroDestination
    UseMacroDestination
    #Undef UseMacroDestination
    Let(AsmDestination, Used) = SourceValue
    Asm
        mov eax, AsmDestination
    End Asm

    Dim As LetStrings StringSource
    StringSource.FirstValue = "left"
    StringSource.SecondValue = "right"
    Dim As String UnreadString, UsedString
    Let(UnreadString, UsedString) = StringSource ' Opaque runtime calls: no unused claim.
    Print UsedString

    Dim As LetPointers PointerSource = (0, 0)
    Dim As Integer Ptr UnreadPointer, UsedPointer
    Let(UnreadPointer, UsedPointer) = PointerSource ' EXPECT-UNUSED: 1
    Print (UsedPointer = 0)
End Sub

CheckUnreadTargets

' end of test_let_unused.bas
