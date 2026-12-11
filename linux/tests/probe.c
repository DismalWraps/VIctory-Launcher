/* A stand-in for a fork's victory.exe, to test victory-proton under a real Wine: it prints what
 * it was given (its arguments and VICTORY_* variables), checks that the folders it was given as
 * Windows paths are there and can be written to (a file probe.txt in the data folder), says a
 * few frame rates as the runtimes do, and ends with the code VICTORY_PROBE_EXIT asks for
 * (default 7). With VICTORY_PROBE_SECONDS it runs that long first (to test ending a session).
 * Build: x86_64-w64-mingw32-gcc -O2 -o probe.exe probe.c
 * (It names VICTORY_OUTPUT and VICTORY_PANEL, so the window offers those rows for it.) */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char *names[] = { "VICTORY_OUTPUT", "VICTORY_PANEL", "VICTORY_WINDOW_MAX", "VICTORY_DATA_DIR", "VICTORY_CACHE_DIR", "VICTORY_CONTROLS_FILE" };

int main(int argc, char **argv) {
    int i;
    for (i = 0; i < argc; i++) printf("probe: arg %d = %s\n", i, argv[i]);
    for (i = 0; i < (int)(sizeof names / sizeof names[0]); i++) {
        const char *v = getenv(names[i]);
        if (v) printf("probe: %s = %s\n", names[i], v);
    }
    const char *dirs[] = { "VICTORY_DATA_DIR", "VICTORY_CACHE_DIR" };
    for (i = 0; i < 2; i++) {
        const char *d = getenv(dirs[i]);
        if (!d) continue;
        DWORD a = GetFileAttributesA(d);
        printf("probe: %s is %s\n", dirs[i], a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY) ? "a folder that is there" : "NOT there");
    }
    const char *data = getenv("VICTORY_DATA_DIR");
    if (data) {
        char file[MAX_PATH];
        snprintf(file, sizeof file, "%s\\probe.txt", data);
        FILE *f = fopen(file, "w");
        if (f) { fputs("written by probe.exe under Wine\n", f); fclose(f); printf("probe: wrote %s\n", file); }
        else printf("probe: could NOT write %s\n", file);
    }
    if (argc > 2) {
        DWORD a = GetFileAttributesA(argv[2]);
        printf("probe: the title %s is %s\n", argv[2], a != INVALID_FILE_ATTRIBUTES ? "there" : "NOT there");
    }
    /* (The runtimes write their lines to stderr: so the frame rates go there, and one line to each.) */
    printf("probe: a line on stdout\n"); fflush(stdout);
    fprintf(stderr, "probe: a line on stderr\n");
    for (i = 0; i < 3; i++) { fprintf(stderr, "2026-12-01T12:00:0%dZ INFO frame: %d.5 fps, 40.0 ms/frame\n", i, 24 + i); fflush(stderr); }
    const char *s = getenv("VICTORY_PROBE_SECONDS");
    if (s) Sleep((DWORD)atoi(s) * 1000);
    const char *e = getenv("VICTORY_PROBE_EXIT");
    return e ? atoi(e) : 7;
}
