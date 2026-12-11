/* A virtual gamepad on Linux (uinput) for testing DirectInput recording under
 * Proton (notes/25). It is a generic HID-style pad (not an Xbox VID/PID), so Wine
 * exposes it through DirectInput rather than XInput.
 *
 *   cc -O2 -o work/vpad tools/vpad.c
 *   work/vpad SCRIPT [joystick]
 *
 * With "joystick" the device has joystick buttons (BTN_TRIGGER...) instead of
 * gamepad ones, so SDL does not map it as a gamepad and Wine shows it through
 * DirectInput only (a gamepad also appears as an XInput controller).
 *
 * SCRIPT lines: "<milliseconds after start> <code> <value>", where code is a button
 * (A B X Y TL TR SELECT START, value 1 down / 0 up) or an axis (LX LY RX RY, value
 * -32768..32767; HAT0X HAT0Y -1..1). Lines must be in time order; '#' starts a
 * comment. The device exists from start until the script ends plus 2 seconds. */
#include <fcntl.h>
#include <linux/uinput.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

static int joystick;
static const struct { const char *name; int type, code; } joy_codes[] = {
    {"A", EV_KEY, BTN_TRIGGER}, {"B", EV_KEY, BTN_THUMB}, {"X", EV_KEY, BTN_THUMB2}, {"Y", EV_KEY, BTN_TOP},
    {"TL", EV_KEY, BTN_TOP2}, {"TR", EV_KEY, BTN_PINKIE}, {"SELECT", EV_KEY, BTN_BASE}, {"START", EV_KEY, BTN_BASE2},
};
static const struct { const char *name; int type, code; } codes[] = {
    {"A", EV_KEY, BTN_SOUTH}, {"B", EV_KEY, BTN_EAST}, {"X", EV_KEY, BTN_WEST}, {"Y", EV_KEY, BTN_NORTH},
    {"TL", EV_KEY, BTN_TL}, {"TR", EV_KEY, BTN_TR}, {"SELECT", EV_KEY, BTN_SELECT}, {"START", EV_KEY, BTN_START},
    {"LX", EV_ABS, ABS_X}, {"LY", EV_ABS, ABS_Y}, {"RX", EV_ABS, ABS_RX}, {"RY", EV_ABS, ABS_RY},
    {"HAT0X", EV_ABS, ABS_HAT0X}, {"HAT0Y", EV_ABS, ABS_HAT0Y},
};

static void emit(int fd, int type, int code, int value) {
    struct input_event e;
    memset(&e, 0, sizeof e);
    e.type = type; e.code = code; e.value = value;
    if (write(fd, &e, sizeof e) != sizeof e) perror("write");
}
static double now_ms(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}

int main(int argc, char **argv) {
    if (argc < 2 || argc > 3) { fprintf(stderr, "usage: %s SCRIPT [joystick]\n", argv[0]); return 2; }
    joystick = argc == 3 && !strcmp(argv[2], "joystick");
    FILE *script = fopen(argv[1], "r");
    if (!script) { perror(argv[1]); return 1; }
    int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
    if (fd < 0) { perror("/dev/uinput"); return 1; }
    ioctl(fd, UI_SET_EVBIT, EV_KEY);
    ioctl(fd, UI_SET_EVBIT, EV_ABS);
    ioctl(fd, UI_SET_EVBIT, EV_SYN);
    int keys[] = {BTN_SOUTH, BTN_EAST, BTN_WEST, BTN_NORTH, BTN_TL, BTN_TR, BTN_SELECT, BTN_START};
    for (unsigned i = 0; i < sizeof keys / sizeof *keys; ++i) ioctl(fd, UI_SET_KEYBIT, joystick ? joy_codes[i].code : keys[i]);
    int axes[] = {ABS_X, ABS_Y, ABS_RX, ABS_RY, ABS_HAT0X, ABS_HAT0Y};
    for (unsigned i = 0; i < sizeof axes / sizeof *axes; ++i) {
        struct uinput_abs_setup a;
        memset(&a, 0, sizeof a);
        a.code = axes[i];
        a.absinfo.minimum = axes[i] >= ABS_HAT0X ? -1 : -32768;
        a.absinfo.maximum = axes[i] >= ABS_HAT0X ? 1 : 32767;
        ioctl(fd, UI_SET_EVBIT, EV_ABS);
        ioctl(fd, UI_ABS_SETUP, &a);
        ioctl(fd, UI_SET_ABSBIT, axes[i]);
    }
    struct uinput_setup s;
    memset(&s, 0, sizeof s);
    s.id.bustype = BUS_USB; s.id.vendor = 0x1209; s.id.product = 0x0175; s.id.version = 1;   /* pid.codes test range */
    if (joystick) s.id.product = 0x0176;
    snprintf(s.name, sizeof s.name, joystick ? "th175 virtual joystick" : "th175 virtual pad");
    if (ioctl(fd, UI_DEV_SETUP, &s) < 0 || ioctl(fd, UI_DEV_CREATE) < 0) { perror("UI_DEV_CREATE"); return 1; }
    printf("vpad: created\n"); fflush(stdout);
    double start = now_ms(), last = 0;
    char line[256];
    while (fgets(line, sizeof line, script)) {
        char name[32];
        double at; int value;
        if (line[0] == '#' || sscanf(line, "%lf %31s %d", &at, name, &value) != 3) continue;
        int type = -1, code = 0;
        if (joystick) for (unsigned i = 0; i < sizeof joy_codes / sizeof *joy_codes; ++i)
            if (!strcmp(joy_codes[i].name, name)) { type = joy_codes[i].type; code = joy_codes[i].code; break; }
        if (type < 0) for (unsigned i = 0; i < sizeof codes / sizeof *codes; ++i)
            if (!strcmp(codes[i].name, name)) { type = codes[i].type; code = codes[i].code; break; }
        if (type < 0) { fprintf(stderr, "vpad: unknown code %s\n", name); continue; }
        double wait = start + at - now_ms();
        if (wait > 0) usleep((useconds_t)(wait * 1000));
        emit(fd, type, code, value);
        emit(fd, EV_SYN, SYN_REPORT, 0);
        last = at;
    }
    (void)last;
    sleep(2);
    ioctl(fd, UI_DEV_DESTROY);
    close(fd);
    printf("vpad: done\n");
    return 0;
}
