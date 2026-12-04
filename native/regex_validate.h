/*
    Project: fb-linter regex validation
    File: regex_validate.h
    Purpose: Keep native regex ABI details behind one bounded compiler interface.
    Responsibilities: Fixed-width results and the selected API/code-unit contract.
    This file intentionally does NOT resolve FreeBASIC calls or read source files.
*/
#ifndef FBLINT_REGEX_VALIDATE_H
#define FBLINT_REGEX_VALIDATE_H

#include <stddef.h>
#include <stdint.h>

/* These IDs match the reviewed RawRegexApi table. No regex dialect is guessed. */
enum fbl_regex_api {
    FBL_REGEX_POSIX_TRE = 1, FBL_REGEX_TRE = 2, FBL_REGEX_TRE_WIDE = 3,
    FBL_REGEX_PCRE2_POSIX = 4,
    FBL_REGEX_PCRE8 = 5, FBL_REGEX_PCRE16 = 6, FBL_REGEX_PCRE32 = 7,
    FBL_REGEX_PCRE8_COMPILE2 = 8, FBL_REGEX_PCRE16_COMPILE2 = 9,
    FBL_REGEX_PCRE32_COMPILE2 = 10,
    FBL_REGEX_PCRE2_8 = 11, FBL_REGEX_PCRE2_16 = 12, FBL_REGEX_PCRE2_32 = 13
};
enum fbl_regex_status {
    FBL_REGEX_VALID = 0, FBL_REGEX_INVALID = 1,
    FBL_REGEX_UNSUPPORTED = -1, FBL_REGEX_RESOURCE_FAILURE = -2
};

/* Independent of size_t and wchar_t: offsets count the selected API's units.
   A missing engine error offset uses UINT64_MAX. The message is terminated. */
struct fbl_regex_result {
    int32_t status;
    int32_t engine_code;
    uint64_t offset;
    char message[256];
};
_Static_assert(offsetof(struct fbl_regex_result, message) == 16, "regex result ABI");
_Static_assert(sizeof(struct fbl_regex_result) == 272, "regex result extent");

int32_t fblint_regex_validate(int32_t api, int32_t unit_bytes,
    const void *pattern, uint64_t units, uint32_t flags,
    struct fbl_regex_result *result);
int32_t fblint_regex_posix_validate(const char *pattern, uint32_t flags,
    struct fbl_regex_result *result);

#endif
/* end of regex_validate.h */
