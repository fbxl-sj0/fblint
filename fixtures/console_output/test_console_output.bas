' Project: fb-linter console-output fixtures
' File: test_console_output.bas
' Purpose: Supply independently marked native console-output review sites.
' Responsibilities: Default, explicit, formatted, nested and macro output.
' This file intentionally does NOT execute output or open files and devices.
#Include Once "test_console_output.bi"
Dim As Integer streamNumber = 0
Const consoleStream As Long = 0
Print "default" ' EXPECT-CONSOLE:Print
? "question" ' EXPECT-CONSOLE:?
Print ' EXPECT-CONSOLE:Print
Print 1; 2, 3 ' EXPECT-CONSOLE:Print
Print #0, "console" ' EXPECT-CONSOLE:Print
Print #consoleStream, "folded constant" ' EXPECT-CONSOLE:Print
Print #1, "file"
Print #-1, "printer"
Print #streamNumber, "unknown despite the local initializer"
Print Using "##"; 1 ' EXPECT-CONSOLE:Print
Print #0, Using "##"; 1 ' EXPECT-CONSOLE:Print
Print #1, Using "##"; 1
Print Spc(2); Tab(3); "position" ' EXPECT-CONSOLE:Print
Write "default" ' EXPECT-CONSOLE:Write
Write #0, "console" ' EXPECT-CONSOLE:Write
Write #1, "file"
Print ""; ' EXPECT-CONSOLE:Print
If 0 Then Print "accepted but not executed" ' EXPECT-CONSOLE:Print
Print "first": Print "second" ' EXPECT-CONSOLE:Print EXPECT-CONSOLE:Print
/' Print #0, "not code" '/
Rem Print #0, "not code"
#If 0
Print "inactive"
#EndIf
Lookalike.PrintText()
Lookalike.fb_PrintString(0, 0, 1)
#Define DirectConsole Print "macro"
#Define NestedConsole DirectConsole
DirectConsole ' EXPECT-CONSOLE:DirectConsole
NestedConsole ' EXPECT-CONSOLE:NestedConsole
#Macro DoubleConsole()
    Print "one"
    Print "two"
#EndMacro
DoubleConsole() ' EXPECT-CONSOLE:DoubleConsole
Sub ordinaryProcedure()
    Print "body" ' EXPECT-CONSOLE:Print
End Sub
' FB-LINTER: DISABLE-NEXT-LINE FBL-IO-021
Print "intentional" ' EXPECT-CONSOLE-SUPPRESSED:Print
' end of test_console_output.bas
