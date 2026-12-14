#ifndef RR_STARTUP_H
#define RR_STARTUP_H
#ifdef __cplusplus
extern "C" {
#endif
void startup_open(void);
void startup_log(const char* format, ...) __attribute__((format(gnu_printf, 1, 2)));
#ifdef __cplusplus
}
#endif
#endif
