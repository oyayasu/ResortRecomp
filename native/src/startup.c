/* Independent of the buffered gameplay report. Open before parsing arguments or starting workers. */
#include <windows.h>
#include <stdio.h>
#include <stdarg.h>
#include "startup.h"

static FILE* trace;

void startup_open(void) {
    CreateDirectoryW(L"analysis", NULL);
    CreateDirectoryW(L"analysis\\native", NULL);
    trace = fopen("analysis/native/startup.log", "a");
    if (!trace) {
        wchar_t path[MAX_PATH + 40];
        DWORD n = GetTempPathW(MAX_PATH, path);
        if (n && n < MAX_PATH) {
            wcscpy(path + n, L"ResortRecomp-startup.log");
            trace = _wfopen(path, L"a");
        }
    }
    if (!trace) trace = stderr;
    char cwd[4096] = "?", exe[4096] = "?";
    GetCurrentDirectoryA(sizeof cwd, cwd);
    GetModuleFileNameA(NULL, exe, sizeof exe);
    startup_log("entry exe=%s cwd=%s", exe, cwd);
}

void startup_log(const char* format, ...) {
    if (!trace) return;
    SYSTEMTIME t;
    GetSystemTime(&t);
    char message[4096];
    va_list args;
    va_start(args, format);
    vsnprintf(message, sizeof message, format, args);
    va_end(args);
    fprintf(trace, "%04u-%02u-%02uT%02u:%02u:%02u.%03uZ pid=%lu tid=%lu %s\n",
            t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, t.wMilliseconds,
            GetCurrentProcessId(), GetCurrentThreadId(), message);
    fflush(trace);
}
