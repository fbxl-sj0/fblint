' Project: fb-linter semantic compiler integration
' File: fb_linter_semantic_temp.bi
' Purpose: Reserve independent output names for each compiler invocation.
' Responsibilities: Reserve a private directory and remove its owned outputs.
' This file intentionally does NOT launch compilers or read semantic records.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_TEMP_BI
#Define FB_LINTER_SEMANTIC_TEMP_BI
#Include Once "fb_linter_semantic_io.bi"

#Ifdef __FB_DOS__
Const SEMANTIC_MODEL_EXT As String = ".sem"
Const SEMANTIC_EXPRESSION_EXT As String = ".exp"
Const SEMANTIC_DIAGNOSTIC_EXT As String = ".dia"
Const SEMANTIC_LINK_EXT As String = ".lnk"
#Else
Const SEMANTIC_MODEL_EXT As String = ".fbcsem"
Const SEMANTIC_EXPRESSION_EXT As String = ".fbcexpr"
Const SEMANTIC_DIAGNOSTIC_EXT As String = ".fbcdia"
Const SEMANTIC_LINK_EXT As String = ".fbclnk"
#EndIf

' Reservation calls belong to the main thread, including worker scheduling.
Dim Shared As Long SemanticTempSequence

Function FblintCreateSemanticPaths(ByRef BasePath As String, _
    ByRef ModelPath As String, ByRef OutputPath As String) As Integer
    BasePath = ""
    ModelPath = ""
    OutputPath = ""
#Ifdef __FB_WIN32__
    Dim As ZString * 32768 TempBuffer
    Dim As Integer PathLength = GetTempPathA(Sizeof(TempBuffer), @TempBuffer)
    If PathLength = 0 OrElse PathLength >= Sizeof(TempBuffer) Then Return 0
    Dim As String TempDirectory = TempBuffer
#Else
    Dim As String TempDirectory = Environ("TMPDIR")
    If Len(TempDirectory) = 0 Then TempDirectory = Environ("TEMP")
    If Len(TempDirectory) = 0 Then TempDirectory = Environ("TMP")
#Ifdef __FB_DOS__
    If Len(TempDirectory) = 0 Then TempDirectory = CurDir
#Else
    If Len(TempDirectory) = 0 Then TempDirectory = "/tmp"
#EndIf
#EndIf
    If Right(TempDirectory, 1) <> "/" AndAlso Right(TempDirectory, 1) <> "\" Then TempDirectory += "/"
    For Attempt As Integer = 1 To 64
        If SemanticTempSequence = &h7fffffff Then Return 0
        SemanticTempSequence += 1
#Ifdef __FB_DOS__
        If SemanticTempSequence > &hffff Then Return 0
        Dim As String DirectoryPath = TempDirectory + Hex(FblintNativeProcessId() And &hffff, 4) + _
            Hex(SemanticTempSequence, 4) + ".d"
#Else
        Dim As String DirectoryPath = TempDirectory + "fbl-" + Hex(FblintNativeProcessId()) + _
            "-" + Hex(SemanticTempSequence) + ".d"
#EndIf
        ' MKDIR reserves the whole namespace atomically. Keep that directory
        ' until final cleanup; moving a temporary reservation file would free
        ' its name while the matching output directory was still in use.
        If MkDir(DirectoryPath) <> 0 Then Continue For
        BasePath = DirectoryPath + "/module"
        Dim As String Reservation
        If FblintCacheWriteBytes(BasePath, Reservation, -1) = 0 Then
            RmDir DirectoryPath
            BasePath = ""
            Return 0
        End If
        ModelPath = BasePath + SEMANTIC_MODEL_EXT
        OutputPath = BasePath + ".o"
        Return -1
    Next
    Return 0
End Function

Sub FblintDeleteSemanticTemps(ByRef BasePath As String, _
    ByRef ModelPath As String, ByRef ExpressionModelPath As String, _
    ByRef OutputPath As String)
    ' Every argument belongs to this invocation's reserved directory. Remove
    ' the reservation last, then release the directory's namespace with RMDIR.
    If Len(ModelPath) Then Kill ModelPath
    If Len(ExpressionModelPath) Then Kill ExpressionModelPath
    If Len(OutputPath) Then
        Kill OutputPath
        Kill OutputPath + ".exe"
    End If
    If Len(BasePath) Then
        Dim As String Extensions(0 To 8) = {".asm", ".c", ".ll", SEMANTIC_DIAGNOSTIC_EXT, _
            SEMANTIC_LINK_EXT, ".log", ".rsp", ".exe", ""}
        For Index As Integer = 0 To UBound(Extensions)
            Kill BasePath + Extensions(Index)
        Next
        If Right(BasePath, 7) = "/module" Then
            Dim As String DirectoryPath = Left(BasePath, Len(BasePath) - 7)
            If Right(DirectoryPath, 2) = ".d" Then RmDir DirectoryPath
        End If
    End If
End Sub

#EndIf
' end of fb_linter_semantic_temp.bi
