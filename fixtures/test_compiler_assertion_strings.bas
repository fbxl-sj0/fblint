' Project: fb-linter assertion regression tests
' File: test_compiler_assertion_strings.bas
' Purpose: Distinguish literal strings from numeric assertion conditions.
' Responsibilities: Empty, escaped, raw and parenthesized literals.
' This file intentionally does NOT enable or execute these invalid conditions.
#lang "fb"

Assert("") ' ASSERTION:FBL-TEST-008:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
Assert("message") ' ASSERTION:FBL-TEST-008:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
Assert(!"escaped\tmessage") ' ASSERTION:FBL-TEST-008:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
Assert($"raw\message") ' ASSERTION:FBL-TEST-008:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
Assert((("a" "b"))) ' ASSERTION:FBL-TEST-008:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
AssertWarn("warning") ' ASSERTION:FBL-TEST-008:AssertWarn:1 ASSERTION:FBL-SEC-023:AssertWarn:1
Assert("text" = "text") ' ASSERTION:FBL-SEC-023:Assert:1
Print "Assert(""message"")"
' Assert("message")

' end of test_compiler_assertion_strings.bas
