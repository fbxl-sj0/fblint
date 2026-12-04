' Project: fb-linter no-effect replacement qualification
' File: test_no_effect_replace.bas
' Purpose: Separate bound Replace calls from independent control/value claims.
' Responsibilities: Equal text, real descriptor aliases, defaults and negatives.
' This file intentionally does NOT implement a linter or remove call effects.
#lang "fb"
#Include Once "string.bi"
Type TextPair
    first As String
    second As String
End Type
Dim As String input_text, result_text, pattern_text, other_text
Dim As Integer start_index, match_count, item_index
Dim As Long comparison_mode
Dim As String items(0 To 1)
Dim As TextPair pair_text
Dim As String Ptr pattern_pointer = @pattern_text
Dim As WString * 32 wide_text
Dim As UString unicode_text
Const same_text = "same"
#Define IdentityReplace(value) Replace(value, "same", "same")

' Defaults, selected constants and identical live descriptor storage.
result_text = Replace(input_text, "same", "same") ' NOOP: Replace
result_text = Replace(input_text, same_text, "sa" + "me") ' NOOP: Replace
result_text = Replace(input_text, pattern_text, pattern_text) ' NOOP: Replace
result_text = Replace(input_text, pair_text.first, pair_text.first) ' NOOP: Replace
result_text = Replace(input_text, items(item_index), items(item_index)) ' NOOP: Replace
result_text = Replace(input_text, *pattern_pointer, *pattern_pointer) ' NOOP: Replace
result_text = IdentityReplace(input_text) ' NOOP: IdentityReplace
Replace(input_text, "same", "same") ' NOOP: Replace

' Each control is an independent precondition. Start changes the suffix.
result_text = Replace(input_text, "same", "same", 2)
result_text = Replace(input_text, "same", "same", 0)
result_text = Replace(input_text, "same", "same", start_index)
result_text = Replace(input_text, "same", "same", 1, match_count)
result_text = Replace(input_text, "same", "same", 1, -2, fbBinaryCompare)
result_text = Replace(input_text, "same", "same", 1, -1, 2)
result_text = Replace(input_text, "same", "same", 1, -1, comparison_mode)
result_text = Replace(input_text, "same", "same", 1, 2) ' NOOP: Replace
result_text = Replace(input_text, "same", "same", 1, (match_count And 127)) ' NOOP: Replace

' Text comparison can change letter case even with equal search/replacement.
result_text = Replace(input_text, "same", "same", 1, -1, fbTextCompare)
result_text = Replace(input_text, pattern_text, pattern_text, 1, -1, fbTextCompare)
result_text = Replace(input_text, "123!", "123!", 1, -1, fbTextCompare) ' NOOP: Replace
result_text = Replace(input_text, "same", "other", 1, 0, fbTextCompare) ' NOOP: Replace
result_text = Replace(input_text, "", other_text, 1, -1, fbTextCompare) ' NOOP: Replace
result_text = Replace(input_text, "same", "other")
result_text = Replace(input_text, pattern_text, other_text)
result_text = Replace(input_text, pair_text.first, pair_text.second)
result_text = Replace(input_text, items(0), items(1))
result_text = Replace(input_text, !"A\0B", "A") ' NOOP: Replace
result_text = Replace(input_text, Chr(65, 0, 66), Chr(65, 0, 66)) ' NOOP: Replace
result_text = Replace(input_text, !"A\0B", Chr(65, 0, 66))
result_text = Replace(input_text, !"A\0B", Chr(65, 0, 67))

' Matching source spellings of calls do not prove equal values or storage.
Function ReadPattern() As String
    Static As Integer position
    position += 1
    Return Str(position)
End Function
result_text = Replace(input_text, ReadPattern(), ReadPattern())

' Names do not identify the API. This body has deliberately unrelated behavior.
Namespace OtherLibrary
    Function Replace(ByRef value As String, ByRef find_text As String, ByRef replacement As String) As String
        Return value + find_text + replacement
    End Function
End Namespace
result_text = OtherLibrary.Replace(input_text, "same", "same")

' Every byte-source overload must honor count zero, independent of patterns.
result_text = Replace(input_text, pattern_text, wide_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, pattern_text, unicode_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, wide_text, pattern_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, wide_text, wide_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, wide_text, unicode_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, unicode_text, pattern_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, unicode_text, wide_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, unicode_text, unicode_text, 1, 0) ' NOOP: Replace
result_text = Replace(input_text, wide_text, wide_text) ' NOOP: Replace
result_text = Replace(input_text, unicode_text, unicode_text) ' NOOP: Replace
result_text = Replace(input_text, wide_text, wide_text, 1, -1, fbTextCompare)
result_text = Replace(input_text, unicode_text, unicode_text, 1, -1, fbTextCompare)
result_text = Replace(input_text, Chr(233), WChr(233))
result_text = Replace(input_text, WChr(233), Chr(233))

' end of test_no_effect_replace.bas
