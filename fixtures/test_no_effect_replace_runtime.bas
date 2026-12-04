' Project: fb-linter no-effect replacement qualification
' File: test_no_effect_replace_runtime.bas
' Purpose: Check value and Err boundaries against the shipped optional runtime.
' Responsibilities: Binary identity, text-case counterexample and valid controls.
' This file intentionally does NOT claim allocation failure or other-target runtime coverage.
#lang "fb"
#Include Once "string.bi"
Dim As String source_text = "FOO foo 123! " + Chr(65, 0, 66), observed, pattern_text = "foo"
Dim As WString * 32 wide_text = "foo"
Dim As UString unicode_text = "foo"
Dim As Integer checks
observed = Replace(source_text, "foo", "foo")
If observed <> source_text OrElse Err <> 0 Then End 1
checks += 1
observed = Replace(source_text, pattern_text, pattern_text)
If observed <> source_text OrElse Err <> 0 Then End 2
checks += 1
observed = Replace(source_text, "123!", "123!", 1, -1, fbTextCompare)
If observed <> source_text OrElse Err <> 0 Then End 3
checks += 1
observed = Replace(source_text, "foo", "changed", 1, 0, fbTextCompare)
If observed <> source_text OrElse Err <> 0 Then End 4
checks += 1
observed = Replace(source_text, "", "changed")
If observed <> source_text OrElse Err <> 0 Then End 5
checks += 1
observed = Replace(source_text, Chr(65, 0, 66), Chr(65, 0, 66))
If observed <> source_text OrElse Err <> 0 Then End 6
checks += 1
observed = Replace(source_text, "foo", "foo", 1, -1, fbTextCompare)
If observed = source_text OrElse Left(observed, 3) <> "foo" Then End 7
checks += 1
observed = Replace(source_text, "foo", "foo", 2)
If observed <> Mid(source_text, 2) Then End 8
checks += 1
observed = Replace(source_text, "foo", "foo", 1, -2)
If observed <> "" OrElse Err = 0 Then End 9
checks += 1
Err = 5
observed = Replace(source_text, "foo", "foo")
If observed <> source_text OrElse Err <> 0 Then End 10
checks += 1
observed = Replace(source_text, !"A\0B", "A")
If observed <> source_text OrElse Err <> 0 Then End 11
checks += 1
observed = Replace(source_text, !"A\0B", Chr(65, 0, 66))
If observed = source_text OrElse Err <> 0 Then End 12
checks += 1
observed = Replace(source_text, pattern_text, wide_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 13
checks += 1
observed = Replace(source_text, pattern_text, unicode_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 14
checks += 1
observed = Replace(source_text, wide_text, pattern_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 15
checks += 1
observed = Replace(source_text, wide_text, wide_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 16
checks += 1
observed = Replace(source_text, wide_text, unicode_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 17
checks += 1
observed = Replace(source_text, unicode_text, pattern_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 18
checks += 1
observed = Replace(source_text, unicode_text, wide_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 19
checks += 1
observed = Replace(source_text, unicode_text, unicode_text, 1, 0)
If observed <> source_text OrElse Err <> 0 Then End 20
checks += 1
observed = Replace(source_text, wide_text, wide_text)
If observed <> source_text OrElse Err <> 0 Then End 21
checks += 1
observed = Replace(source_text, unicode_text, unicode_text)
If observed <> source_text OrElse Err <> 0 Then End 22
checks += 1
source_text = Chr(233)
observed = Replace(source_text, Chr(233), WChr(233))
If observed = source_text OrElse Len(observed) <> 2 OrElse Err <> 0 Then End 23
checks += 1
Print "REPLACE_VALUE_CHECKS="; LTrim(Str(checks))
' end of test_no_effect_replace_runtime.bas
