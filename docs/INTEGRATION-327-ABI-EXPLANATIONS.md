# Ruleset .327: external ABI rule explanations

Ruleset `.327` gives `FBL-ABI-002` and `FBL-ABI-004` specific summaries of
their compiler-recorded `LIBRARY` prototype inputs. It also corrects their
finding messages so they request ABI review without asserting the imported
library contract. Rule eligibility, IDs, profiles and upstream dispositions
are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-ABI-002` | A compiler-selected LIBRARY prototype has a compiler-recorded dynamic String in its result or a formal. Review the imported ABI: C APIs commonly use ZString Ptr, but the actual contract decides whether this declaration is wrong. Alias-only and non-LIBRARY prototypes are outside this check. |
| `FBL-ABI-004` | A compiler-selected LIBRARY prototype has no explicit calling-convention clause in its original header. The analyzer does not infer the imported API convention from its name or platform default; verify the API ABI and declare the matching convention. |

FBL-ABI-002 observes whether a parsed library prototype has a dynamic String
result or formal; it does not read the imported API documentation. The message
now notes the common C `ZString Ptr` boundary while leaving the actual contract
to review. FBL-ABI-004 observes whether the original prototype explicitly
wrote a convention; it does not prove that the platform default is wrong or
infer the required convention from the library name.

VS Code displays these explanations through Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_327` has SHA-256
`e91411c5835b687fb1dea62e657e6bcb8e6e6d905bd5ccc6515d64fb80a4744a` and reports ruleset `2026.12.327` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match the runtime,
generator and rule index. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are also available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.
