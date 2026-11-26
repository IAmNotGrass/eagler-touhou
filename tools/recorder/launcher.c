/* th175rec.exe: start game.exe suspended, hold it at its entry point after the
 * Windows loader has finished, inject th175rec.dll, then let the game run.
 *
 * The entry point is parked with a two-byte `jmp $` and restored before the
 * game executes any of its own code, so the watchdog child sees pristine code. */
#include "util.h"

static HANDLE logfile = INVALID_HANDLE_VALUE;

static void say(const char *f, unsigned a, unsigned b) {
    char line[512];
    unsigned n = fmt(line, sizeof line, f, a, b);
    DWORD w;
    WriteFile(GetStdHandle(STD_ERROR_HANDLE), line, n, &w, NULL);
    if (logfile != INVALID_HANDLE_VALUE) WriteFile(logfile, line, n, &w, NULL);
}

static void open_log(void) {
    WCHAR dir[600], path[700];
    DWORD n = GetEnvironmentVariableW(L"TH175REC_DIR", dir, 600);
    if (!n || n >= 600) return;
    unsigned k = 0;
    for (unsigned i = 0; i < n; ++i) path[k++] = dir[i];
    const WCHAR *leaf = L"\\launcher.log";
    while (*leaf) path[k++] = *leaf++;
    path[k] = 0;
    logfile = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
}

void __stdcall start(void) {
    open_log();
    WCHAR dll[600];
    DWORD n = GetModuleFileNameW(NULL, dll, 560);
    if (!n) { say("th175rec: no module path\n", 0, 0); ExitProcess(10); }
    while (n && dll[n - 1] != '\\' && dll[n - 1] != '/') --n;
    const WCHAR *leaf = L"th175rec.dll";
    while (*leaf) dll[n++] = *leaf++;
    dll[n] = 0;

    WCHAR cmd[] = L"\"game.exe\"";
    STARTUPINFOW si; memset(&si, 0, sizeof si); si.cb = sizeof si;
    PROCESS_INFORMATION pi;
    if (!CreateProcessW(L"game.exe", cmd, NULL, NULL, 0, CREATE_SUSPENDED, NULL, NULL, &si, &pi)) {
        say("th175rec: CreateProcess failed %u\n", 0, 0); ExitProcess(11);
    }
    say("th175rec: game pid %u tid %u\n", pi.dwProcessId, pi.dwThreadId);

    /* Read the PE header of the image at its preferred base. */
    const unsigned base = 0x400000;
    unsigned char hdr[0x400]; SIZE_T got = 0;
    if (!ReadProcessMemory(pi.hProcess, (void *)base, hdr, sizeof hdr, &got) || hdr[0] != 'M' || hdr[1] != 'Z') {
        say("th175rec: image not at 0x400000 (read %u)\n", (unsigned)got, 0);
        TerminateProcess(pi.hProcess, 1); ExitProcess(12);
    }
    unsigned pe = *(unsigned *)(hdr + 0x3c);
    unsigned ep = base + *(unsigned *)(hdr + pe + 24 + 16);
    unsigned char orig[2], spin[2] = { 0xEB, 0xFE };
    DWORD oldprot;
    if (!ReadProcessMemory(pi.hProcess, (void *)ep, orig, 2, &got) ||
        !VirtualProtectEx(pi.hProcess, (void *)ep, 2, PAGE_EXECUTE_READWRITE, &oldprot) ||
        !WriteProcessMemory(pi.hProcess, (void *)ep, spin, 2, &got)) {
        say("th175rec: cannot park entry %x\n", ep, 0);
        TerminateProcess(pi.hProcess, 1); ExitProcess(13);
    }
    FlushInstructionCache(pi.hProcess, (void *)ep, 2);
    ResumeThread(pi.hThread);

    int parked = 0;
    for (int i = 0; i < 6000 && !parked; ++i) {
        Sleep(5);
        SuspendThread(pi.hThread);
        CONTEXT ctx; memset(&ctx, 0, sizeof ctx); ctx.ContextFlags = CONTEXT_CONTROL;
        if (GetThreadContext(pi.hThread, &ctx) && ctx.Eip == ep) parked = 1;
        else ResumeThread(pi.hThread);
    }
    if (!parked) { say("th175rec: entry %x never reached\n", ep, 0); TerminateProcess(pi.hProcess, 1); ExitProcess(14); }
    say("th175rec: parked at entry %x\n", ep, 0);

    SIZE_T bytes = (wstr_len(dll) + 1) * 2;
    void *remote = VirtualAllocEx(pi.hProcess, NULL, bytes, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!remote || !WriteProcessMemory(pi.hProcess, remote, dll, bytes, &got)) {
        say("th175rec: remote alloc failed\n", 0, 0); TerminateProcess(pi.hProcess, 1); ExitProcess(15);
    }
    LPTHREAD_START_ROUTINE ll = (LPTHREAD_START_ROUTINE)GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "LoadLibraryW");
    HANDLE th = CreateRemoteThread(pi.hProcess, NULL, 0, ll, remote, 0, NULL);
    if (!th || WaitForSingleObject(th, 60000) != 0) {
        say("th175rec: injection thread failed\n", 0, 0); TerminateProcess(pi.hProcess, 1); ExitProcess(16);
    }
    DWORD loaded = 0; GetExitCodeThread(th, &loaded); CloseHandle(th);
    if (!loaded) { say("th175rec: LoadLibraryW returned 0\n", 0, 0); TerminateProcess(pi.hProcess, 1); ExitProcess(17); }
    say("th175rec: recorder loaded at %x\n", loaded, 0);

    if (!WriteProcessMemory(pi.hProcess, (void *)ep, orig, 2, &got)) {
        say("th175rec: cannot restore entry\n", 0, 0); TerminateProcess(pi.hProcess, 1); ExitProcess(18);
    }
    VirtualProtectEx(pi.hProcess, (void *)ep, 2, oldprot, &oldprot);
    FlushInstructionCache(pi.hProcess, (void *)ep, 2);
    ResumeThread(pi.hThread);

    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0; GetExitCodeProcess(pi.hProcess, &code);
    say("th175rec: game exited %x\n", code, 0);
    ExitProcess(code);
}
