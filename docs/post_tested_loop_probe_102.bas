' Project: fb-linter native loop audit
' File: post_tested_loop_probe_102.bas
' Purpose: Observe bottom-tested loop ownership before writing a policy.
' Responsibilities: Accepted controls, constants, nesting and macro openings.
' This file intentionally does NOT execute loops or implement a source classifier.

Dim Counter As Integer

Do While Counter < 3
    Counter += 1
Loop
Do Until Counter >= 3
    Counter += 1
Loop

Do ' EXPECT-POST@1
    Counter += 1
Loop While Counter < 3
Do ' EXPECT-POST@1
    Counter += 1
Loop Until Counter >= 3

Do ' EXPECT-POST@1
Loop While 0
Do ' EXPECT-POST@1
Loop Until -1
Do ' EXPECT-POST@1
    Exit Do
Loop While -1

Do
    Exit Do
Loop
While Counter < 3
    Counter += 1
Wend
For Counter = 0 To 3
Next Counter

Do ' EXPECT-POST@1
    Do While Counter < 3
        Counter += 1
    Loop
Loop Until Counter >= 3
Do While Counter < 3
    Do ' EXPECT-POST@5
        Counter += 1
    Loop Until Counter >= 3
Loop

Do : Counter += 1 : Loop While Counter < 3 ' EXPECT-POST@1
Do _
    While Counter < 3
    Counter += 1
Loop
Do ' EXPECT-POST@1
    Counter += 1
Loop _
    Until Counter >= 3

#define BeginLoop Do
#define CloseLoop Loop While Counter < 3
BeginLoop ' EXPECT-POST@1
    Counter += 1
CloseLoop
Do ' EXPECT-POST@1
    Counter += 1
CloseLoop

#if 0
Do
Loop While Counter < 3
#endif
' Do : Loop While Counter < 3 is only comment text.

Function ContinuePolling(ByVal CountValue As Integer) As Integer
    ContinuePolling = CountValue < 3
End Function
Do ' EXPECT-POST@1
    Counter += 1
Loop While ContinuePolling(Counter)
Do While ContinuePolling(Counter)
    Counter += 1
Loop

' end of post_tested_loop_probe_102.bas
