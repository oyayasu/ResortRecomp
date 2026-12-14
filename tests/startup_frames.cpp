// Linux test with the pinned Aurora/SDL headers. Each process simulates one startup.
#include <cassert>
#include <cstdarg>
#include <cstdlib>
#define _putenv_s(k,v) setenv(k,v,1)
#include "aurora_glue.cpp"
FILE* report = stderr;
static int updates, attempts, success, quit, ends, stopped;
extern "C" {
void startup_log(const char* format, ...) {
  va_list args; va_start(args, format); vfprintf(stderr,format,args); va_end(args); fputc(10,stderr);
}
const AuroraEvent* aurora_update(void) {
  static AuroraEvent result[2]{};
  result[0].type = ++updates == quit ? AURORA_EXIT : AURORA_NONE;
  return result;
}
bool aurora_begin_frame(void) { return ++attempts == success; }
SDL_Window* aurora_get_window(void) { return nullptr; }
SDL_WindowFlags SDL_GetWindowFlags(SDL_Window*) { return 0; }
const char* SDL_GetError() { return "simulated"; }
void aurora_end_frame(void) { ++ends; }
void aurora_shutdown(void) { ++stopped; }
}
int main(int argc, char** argv) {
    assert(argc == 3);
    success = atoi(argv[1]);
    quit = atoi(argv[2]);
    auto start = std::chrono::steady_clock::now();
    bool result=begin_frame(true);
    assert(result == (success>0));
    if (success) assert(attempts == success);
    else if (quit) assert(attempts == quit - 1);
    else {
        assert(attempts > 1);
        assert(std::chrono::steady_clock::now() - start >= std::chrono::seconds(30));
    }
    glue_shutdown();
    assert(ends == int(result) && stopped==1);
}
