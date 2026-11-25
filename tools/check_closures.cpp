// Load serialized closures through upstream Squirrel, without executing scripts.
#include <cstdio>
#include <cstring>
#include <squirrel.h>

static SQInteger reader(SQUserPointer file, SQUserPointer out, SQInteger size) {
    return (SQInteger)std::fread(out, 1, (size_t)size, (FILE *)file);
}

int main() {
    if (sizeof(SQInteger) != 4 || sizeof(SQFloat) != 4 || sizeof(SQChar) != 1) {
        std::fprintf(stderr, "Need char=1, integer=4, float=4; build with -m32\n");
        return 2;
    }
    HSQUIRRELVM vm = sq_open(1024);
    char path[4096];
    unsigned good = 0, bad = 0;
    while (std::fgets(path, sizeof(path), stdin)) {
        path[std::strcspn(path, "\r\n")] = 0;
        FILE *file = std::fopen(path, "rb");
        if (!file) { std::perror(path); ++bad; continue; }
        SQRESULT result = sq_readclosure(vm, reader, file);
        bool complete = std::fgetc(file) == EOF;
        std::fclose(file);
        if (SQ_SUCCEEDED(result) && complete) {
            ++good;
        } else {
            const SQChar *error = "unconsumed bytes";
            if (SQ_FAILED(result)) {
                sq_getlasterror(vm);
                sq_getstring(vm, -1, &error);
            }
            std::fprintf(stderr, "%s: %s\n", path, error ? error : "load failed");
            ++bad;
        }
        sq_settop(vm, 0);
    }
    sq_close(vm);
    std::printf("%s: %u loaded, %u failed; scripts were not executed\n", SQUIRREL_VERSION, good, bad);
    return bad ? 1 : 0;
}
