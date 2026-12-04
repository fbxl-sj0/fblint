<!--
Project: fb-linter
File: SOURCE-FILE-NAME-POLICY.md
Purpose: Describe optional ASCII portability advice for selected input names.
Responsibilities: Actual basenames, suppression, Unicode paths and runtime limits.
This file intentionally does NOT define a mandatory filename style or rename files.
-->

# Source filename portability

`FBL-FILE-NAME-001` adapts Pylint W2402 to actual selected FreeBASIC source
inputs. Select it explicitly:

```powershell
.\fb_linter_easy_candidate.exe --no-semantic --select FBL-FILE-NAME-001 src
```

The basename of each scanned `.bas` or `.bi` input is checked for non-ASCII
characters. Parent directories, source contents and logical `#Line` filenames
are not module names. A header only included by another input is not
automatically a selected input; scan the header or its directory to review
its filename. Findings use physical line 1, column 1 and support normal line
suppression. Configuration selection, ignore settings and warning gates use
the normal product contracts. Existing profiles do not enable the convention
implicitly. `--fix` does not rename files or alter includes.
Separators follow the host filesystem, not the requested compilation target:
backslash is an ordinary basename character on POSIX hosts. Windows ANSI
double-byte trail characters are not mistaken for separators. Native classifier
controls exercise Shift-JIS explicitly without changing the system code page.

No compiler model is needed: the actual selected input path is the evidence.
The check works independently of semantic compilation and target selection.
Directory traversal preserves Unicode names, including CJK and non-BMP names.
The current Windows runtime's direct command-line paths still use the active
ANSI code page. Names outside that code page can be lost before input loading;
both the installed linter and candidate return an explicit read failure in
that case. Scanning their ASCII parent directory exercises the existing
Unicode traversal path successfully. This policy does not silently replace
the runtime's argument, path or output-encoding contracts. Windows CSV paths
currently retain ANSI bytes for direct argv inputs and UTF-8 for normalized
directory traversal; the regression reader accounts for that distinction.

The upstream checker reviews a Python module's final name component, not
directory names. FreeBASIC uses selected source basenames, not Python package
metadata. The primary reference is Pylint commit
[`86808dc60f5a2e4aeb44bc215af99be0de0d9a3e`](https://github.com/pylint-dev/pylint/blob/86808dc60f5a2e4aeb44bc215af99be0de0d9a3e/pylint/checkers/non_ascii_names.py).
`test_source_file_names.ps1` proves selected roots/headers, includes, Unicode
directory traversal, ignored parent names, physical locations, non-writing
fixes, suppression consumption and ordered one/four-worker output.

<!-- end of SOURCE-FILE-NAME-POLICY.md -->
