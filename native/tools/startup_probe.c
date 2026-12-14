/* Exercise the same window, graphics configuration and frame path without disc, saves or game code. */
#include <stdio.h>
#include "aurora_glue.h"
#include "startup.h"

FILE* report;

int aurora_main(int argc, char** argv) {
    startup_open();
    report = stderr;
    startup_log("graphics probe enter (no game)");
    if (!glue_init(argc, argv, 640, 528, 0)) {
        startup_log("graphics probe initialization failed or cancelled");
        return 1;
    }
    int frames = 0;
    while (frames < 120 && glue_next_frame(1)) ++frames;
    startup_log("graphics probe frames=%d shutdown enter", frames);
    glue_shutdown();
    startup_log("graphics probe shutdown returned");
    return frames == 120 ? 0 : 2;
}
