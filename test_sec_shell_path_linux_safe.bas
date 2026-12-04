' Project: FBLint security regression fixture
' -----------------------------------------
'
' File: test_sec_shell_path_linux_safe.bas
'
' Purpose:
'
'     Protect the POSIX absolute-path and shell-builtin boundaries of
'     FBL-SEC-002.
'
' Responsibilities:
'
'     - accept a root-relative executable path
'     - ignore a common shell builtin
'
' This file intentionally does NOT contain:
'
'     - relative executable command names
'     - a real external command that is executed by this fixture

#lang "fb"

Shell "/usr/bin/tool --version" ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006
Shell("echo lint fixture") ' FB-LINTER: DISABLE-LINE FBL102 FBL-PAIR-006

' end of test_sec_shell_path_linux_safe.bas
