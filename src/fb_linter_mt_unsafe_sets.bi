' Project: fb-linter native thread-safety policies
' File: fb_linter_mt_unsafe_sets.bi
' Purpose: Preserve the exact pinned clang-tidy POSIX and glibc function sets.
' Responsibilities: Case-sensitive C aliases and unambiguous membership delimiters.
' This file intentionally does NOT infer API names or thread execution.
#Ifndef FB_LINTER_MT_UNSAFE_SETS_BI
#Define FB_LINTER_MT_UNSAFE_SETS_BI

Const MT_UNSAFE_POSIX As String = _
    "|asctime|basename|catgets|crypt|ctime|dbm_clearerr|dbm_close|dbm_delete|dbm_error|dbm_fetch|" + _
    "dbm_firstkey|dbm_nextkey|dbm_open|dbm_store|dirname|dlerror|drand48|encrypt|endgrent|endpwent|" + _
    "endutxent|ftw|getc_unlocked|getchar_unlocked|getdate|getenv|getgrent|getgrgid|getgrnam|gethostent|" + _
    "getlogin|getnetbyaddr|getnetbyname|getnetent|getopt|getprotobyname|getprotobynumber|getprotoent|" + _
    "getpwent|getpwnam|getpwuid|getservbyname|getservbyport|getservent|getutxent|getutxid|getutxline|" + _
    "gmtime|hcreate|hdestroy|hsearch|inet_ntoa|l64a|lgamma|lgammaf|lgammal|localeconv|localtime|lrand48|" + _
    "mrand48|nftw|nl_langinfo|ptsname|putc_unlocked|putchar_unlocked|putenv|pututxline|rand|readdir|" + _
    "setenv|setgrent|setkey|setpwent|setutxent|strerror|strsignal|strtok|system|ttyname|unsetenv|" + _
    "wcstombs|wctomb|"

Const MT_UNSAFE_GLIBC As String = _
    "|argp_error|argp_help|argp_parse|argp_state_help|argp_usage|asctime|clearenv|crypt|ctime|cuserid|" + _
    "drand48|ecvt|encrypt|endfsent|endgrent|endhostent|endnetent|endnetgrent|endprotoent|endpwent|" + _
    "endservent|endutent|endutxent|erand48|error_at_line|exit|fcloseall|fcvt|fgetgrent|fgetpwent|gammal|" + _
    "getchar_unlocked|getdate|getfsent|getfsfile|getfsspec|getgrent|getgrent_r|getgrgid|getgrnam|" + _
    "gethostbyaddr|gethostbyname|gethostbyname2|gethostent|getlogin|getmntent|getnetbyaddr|getnetbyname|" + _
    "getnetent|getnetgrent|getnetgrent_r|getopt|getopt_long|getopt_long_only|getpass|getprotobyname|" + _
    "getprotobynumber|getprotoent|getpwent|getpwent_r|getpwnam|getpwuid|getservbyname|getservbyport|" + _
    "getservent|getutent|getutent_r|getutid|getutid_r|getutline|getutline_r|getutxent|getutxid|" + _
    "getutxline|getwchar_unlocked|glob|glob64|gmtime|hcreate|hdestroy|hsearch|innetgr|jrand48|l64a|" + _
    "lcong48|lgammafNx|localeconv|localtime|login|login_tty|logout|logwtmp|lrand48|mallinfo|mallopt|" + _
    "mblen|mbrlen|mbrtowc|mbsnrtowcs|mbsrtowcs|mbtowc|mcheck|mprobe|mrand48|mtrace|muntrace|nrand48|" + _
    "__ppc_get_timebase_freq|ptsname|putchar_unlocked|putenv|pututline|pututxline|putwchar_unlocked|" + _
    "qecvt|qfcvt|register_printf_function|seed48|setenv|setfsent|setgrent|sethostent|sethostid|setkey|" + _
    "setlocale|setlogmask|setnetent|setnetgrent|setprotoent|setpwent|setservent|setutent|setutxent|" + _
    "siginterrupt|sigpause|sigprocmask|sigsuspend|sleep|srand48|strsignal|strtok|tcflow|tcsendbreak|" + _
    "tmpnam|ttyname|unsetenv|updwtmp|utmpname|utmpxname|valloc|vlimit|wcrtomb|wcsnrtombs|wcsrtombs|" + _
    "wctomb|wordexp|"

#EndIf
' end of fb_linter_mt_unsafe_sets.bi
