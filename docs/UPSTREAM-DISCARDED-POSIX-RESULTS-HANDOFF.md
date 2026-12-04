# POSIX default discarded returns

Owner:01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\discarded-posix-results-work`.
Parent native C READY:
`F015DEC15592CAFFFAF89BC215E6856BACD1E74378100C8857F94DCA2959D2B3`.

Existing FBL-RET-008 now covers all34 names in the pinned clang-tidy POSIX
default checked-function set: access, bind, connect, difftime, dlsym, fnmatch, getaddrinfo, getopt, htonl, htons, iconv_open, inet_addr, isascii, isatty, mmap, newlocale, openat, pathconf, pthread_equal, pthread_getspecific, pthread_mutex_trylock, readdir, readlink, recvmsg, regexec, scandir, semget, setjmp, shm_open, shmget, sigismember, strcasecmp, strsignal, ttyname.
Together with the parent this supplies contracts for all62 C/POSIX default
names at the supported ABI profiles. C++ defaults and configurable checked
function/return-type lists are not claimed complete, and no whole row is closed.

The matcher uses selected direct external identity, body-free C linkage,
native return/formal types and source-revision evidence. A source body sharing
an external alias prevents assigning the library contract through another FB
declaration. Consumed results, local implementations, incompatible prototypes
and unresolved indirect targets remain excluded. Missing required identity,
fixed-formal or nested callback records refuses without partial findings.

The POSIX helper owns explicit library ABI profiles for time/offset/mode/key
and thread identifiers. Unsupported profiles stay quiet; FreeBSD32 time values
are deliberately unclassified. Versioned time/offset symbols have fixed width
contracts. Win32 Winsock imports require their Stdcall ABI; Win64's compatible
Cdecl/Stdcall forms both qualify. Scandir requires a C int filter of one address
and comparator of two pointer-to-pointer addresses. The output is a triple
address, including a matching FB ByRef pointer-to-pointer slot. Openat supports
its variadic mode marker and a translated fixed fourth mode with matching type.
No argument, callback or API operation is assumed pure, and no call is removed.

Four logical source changes:
- src/fb_linter_discarded_posix_results.bi: POSIX profiles and contracts.
- src/fb_linter_discarded_c_results.bi: common matcher delegation.
- src/fb_linter_discarded_status_rules.bi: Win32 Winsock call identity.
- src/fb_linter.bas: FBL-RET-008 explanation.

Patch: `discarded-posix-results-consumer-adoption.patch`, SHA256
`89A83B08DC7B19CA90BF4C9B78D0C2DAB3C550C5650AA277B2CB7C294D9C7AC9`.
Exact pre/postimages and byte-exact replay are in the adoption receipt.
Compose after the parent; reconcile intervening shared edits rather than
overwrite them. This worker has applied no shared implementation sources.

Consumer: `C:\fblint\build\discarded-posix-results-work\fb_linter.exe`
SHA256 `34BE82DD7996DD98862E7C6FBE194CAF51342715E46B895A5C1870EBF59D57AE`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed runtime-checked build passes with819 graph files,877 actual
includes and zero source drift. Existing compiler facts suffice: no compiler
rebuild, semantic format, registry or default-membership changes.

All51 focused checks pass: direct6, scope5, controls20, workflows11, neighbors4,
native2, project2 and adoption1. All34 exact discarded sites qualify on five
Linux64/Linux32/Darwin64/FreeBSD64 model/transport cases, while their paired
consumed calls stay quiet. Seven explicit ABI variants also qualify. These are
compiler-model checks, not native Linux/Darwin/FreeBSD execution. Scope includes
callbacks, variadic modes, ByRef output slots, macros, headers, unevaluated
SizeOf, interposition and Windows calling conventions. Nineteen atomic refusals
cover required capabilities, selected identities, return/formal/callback records
and stale source. Normal CLI workflows, three source encodings and two actual
roots with jobs1/2 retain exact sites and shared-header deduplication. The28 C
defaults and original status/process/image sites match the sealed parents.

The only executed native program uses safe Windows CRT time and character
queries. Its real output is:

    POSIX_TIME_NATIVE 7
    POSIX_ASCII_NATIVE -1
    POSIX_ASCII_ALIAS_NATIVE -1

Three discarded call sites report; paired consumed results stay quiet. The
parent misses these queries on the same model. No process, IPC, mapping or
thread fixture is executed. The initial optional `_isascii` link failure is
retained in NATIVE-ALIAS-CORRECTION01.json and initial-native-link.txt. The SDK
declares the actual `__isascii` binary spelling, which the final native run proves.

Installed strict source lint: 24 BASIC source/fixture/routing files,
errors0 and warnings4 identical to inherited main-file advisories. Generated C
and objects are removed before sealing, freeing112307804 bytes.
One current consumer and one small native query executable remain. No source
tree or executable archives were created.

The original clang-tidy source remains pinned through the parent. Tests
independently extract its entire POSIX name set. The retained glibc and FreeBSD
ABI headers under upstream have exact URL/content pins in upstream/PIN01.json.
Local CRT typedef/ctype headers are also pinned by the ready receipt.

Dedicated integration owns shared composition, combined acceptance, installation
and official inventory decisions. Shared application0, combined/current-source
acceptance0, installed0 and inventory credit0. Preserve peer reservations and
all sealed parent packets. The full upstream campaign remains active.
