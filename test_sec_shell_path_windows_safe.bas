' Project: FBLint security regression fixture
' -----------------------------------------
'
' File: test_sec_shell_path_windows_safe.bas
'
' Purpose:
'
'     Protect the Windows absolute-path and shell-builtin boundaries of
'     FBL-SEC-002.
'
' Responsibilities:
'
'     - accept drive-rooted forward-slash and raw backslash paths
'     - ignore a Windows command-interpreter builtin
'
' This file intentionally does NOT contain:
'
'     - relative executable command names
'     - a real external command that is executed by this fixture

#lang "fb"

Shell("C:/Tools/tool.exe --version") ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006
Shell $"D:\Tools\tool.exe --version" ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006
Shell("echo lint fixture") ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006

' end of test_sec_shell_path_windows_safe.bas
