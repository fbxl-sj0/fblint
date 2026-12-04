' Project: FBLint security regression fixture
' -----------------------------------------
'
' File: test_sec_shell_path_unsafe.bas
'
' Purpose:
'
'     Verify FBL-SEC-002 reports a literal relative command path.
'
' Responsibilities:
'
'     - cover a direct command literal on Windows and POSIX targets
'     - ensure comments do not make a relative command appear absolute
'     - keep strings and dynamic command expressions out of the result
'
' This file intentionally does NOT contain:
'
'     - a real external command that is executed by this fixture
'     - a claim about PATH contents or shell command resolution

#lang "fb"

Dim As String DynamicCommand = "relative-tool.exe"

Shell("tool.exe") ' EXPECT: FBL-SEC-002 FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006 C:/x
Shell "other-tool.exe" ' EXPECT: FBL-SEC-002 FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006
Shell(DynamicCommand) ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006
Print "Shell(""C:/tools/absolute.exe"")"
' Shell("C:/tools/absolute.exe")
Print "ignored": REM CALL SHELL("relative-tool.exe")

' end of test_sec_shell_path_unsafe.bas
