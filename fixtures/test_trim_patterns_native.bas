' Project: fb-linter character-set trimming tests
' File: test_trim_patterns_native.bas
' Purpose: Exercise native constant patterns independently of variable spelling.
' Responsibilities: Mark duplicate sets and keep exact-pattern controls beside them.
' This file intentionally does NOT require execution to prove diagnostic sites.
#lang "fb"

Const PatternText = "abac"
#define StripSet(text) Trim(text, Any "xyx")
Dim As String InputText, OutputText, RuntimePattern
Dim As WString * 64 WideInput, WideOutput
OutputText = Trim(InputText, Any "abba") ' TRIM-PATTERN:Trim:1
OutputText = LTrim(InputText, Any !"a\097") ' TRIM-PATTERN:LTrim:1
OutputText = RTrim(InputText, Any $"\\") ' TRIM-PATTERN:RTrim:1
OutputText = Trim(InputText, Any "a" "a") ' TRIM-PATTERN:Trim:1
OutputText = Trim(InputText, Any "a" + "a") ' TRIM-PATTERN:Trim:1
OutputText = Trim(InputText, Any PatternText) ' TRIM-PATTERN:Trim:1
OutputText = Trim(InputText, Any ("aba")) ' TRIM-PATTERN:Trim:1
OutputText = Trim( _ ' TRIM-PATTERN:Trim:1
    InputText, _
    Any !"\t\t")
OutputText = StripSet(InputText) ' TRIM-PATTERN:StripSet:1
OutputText = Trim(InputText, Any "aba"): OutputText = RTrim(InputText, Any "cdc") ' TRIM-PATTERN:Trim:1 TRIM-PATTERN:RTrim:1
OutputText = Trim(InputText, Any "aa") ' fblint: disable-line FBL-STR-016; TRIM-PATTERN-SUPPRESSED:Trim:1
WideOutput = Trim(WideInput, Any WChr(&h03a9, &h03a9)) ' TRIM-PATTERN:Trim:1
WideOutput = LTrim(WideInput, Any !"\u03A9\u03A9") ' TRIM-PATTERN:LTrim:1
WideOutput = RTrim(WideInput, Any WChr(65, 65)) ' TRIM-PATTERN:RTrim:1

OutputText = Trim(InputText, "abba")
OutputText = LTrim(InputText, "aa")
OutputText = RTrim(InputText, "cc")
OutputText = Trim(InputText, Any "abc")
OutputText = Trim(InputText, Any "")
OutputText = Trim(InputText, Any "a")
OutputText = Trim(InputText, Any RuntimePattern)
OutputText = Trim(InputText)
WideOutput = Trim(WideInput, Any WChr(&h03a9, &h03b2))

' end of test_trim_patterns_native.bas
