// pick-file image|folder|any : the file chooser of the desktop portal; prints the chosen path, nothing when it is cancelled.
// The answer of the portal goes only to the connection that asked, so that connection has to stay open until then.
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <systemd/sd-bus.h>
#include <unistd.h>

static int hex(char c) { return c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : c >= 'A' && c <= 'F' ? c - 'A' + 10 : -1; }
static void print_path(const char *uri) {
    if (strncmp(uri, "file://", 7)) return;
    for (const char *p = uri + 7; *p; p++) {
        if (*p == '%' && hex(p[1]) >= 0 && hex(p[2]) >= 0) { putchar(hex(p[1]) * 16 + hex(p[2])); p += 2; } else putchar(*p);
    }
    putchar('\n');
}
static int answered(sd_bus_message *m, void *data, sd_bus_error *e) {
    (void)e; unsigned code = 2; const char *key, *uri, *sig; char type; int *end = data; *end = 1;
    if (sd_bus_message_read(m, "u", &code) < 0 || code) return 0;
    if (sd_bus_message_enter_container(m, 'a', "{sv}") < 0) return 0;
    while (sd_bus_message_enter_container(m, 'e', "sv") > 0) {
        if (sd_bus_message_read(m, "s", &key) < 0) return 0;
        if (!strcmp(key, "uris") && sd_bus_message_peek_type(m, &type, &sig) > 0 && !strcmp(sig, "as")) {
            sd_bus_message_enter_container(m, 'v', "as"); sd_bus_message_enter_container(m, 'a', "s");
            if (sd_bus_message_read(m, "s", &uri) > 0) print_path(uri);
            return 0;
        }
        sd_bus_message_skip(m, "v"); sd_bus_message_exit_container(m);
    }
    return 0;
}
int main(int argc, char **argv) {
    const char *kind = argc > 1 ? argv[1] : "any", *name = NULL; char path[256], token[40], who[64]; int end = 0, r;
    sd_bus *bus = NULL; sd_bus_message *m = NULL, *reply = NULL; sd_bus_error e = SD_BUS_ERROR_NULL;
    prctl(PR_SET_PDEATHSIG, SIGTERM);       // the window that asked is gone: nobody waits for the answer
    if (sd_bus_open_user(&bus) < 0 || sd_bus_get_unique_name(bus, &name) < 0) return 1;
    snprintf(who, sizeof who, "%s", name + 1); for (char *p = who; *p; p++) if (*p == '.') *p = '_';
    snprintf(token, sizeof token, "sputnik%d", (int)getpid());
    snprintf(path, sizeof path, "/org/freedesktop/portal/desktop/request/%s/%s", who, token);
    if (sd_bus_match_signal(bus, NULL, "org.freedesktop.portal.Desktop", path, "org.freedesktop.portal.Request", "Response", answered, &end) < 0) return 1;
    if (sd_bus_message_new_method_call(bus, &m, "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser", "OpenFile") < 0) return 1;
    sd_bus_message_append(m, "ss", "", "Choose");
    sd_bus_message_open_container(m, 'a', "{sv}");
    sd_bus_message_append(m, "{sv}", "handle_token", "s", token);
    if (!strcmp(kind, "folder")) sd_bus_message_append(m, "{sv}", "directory", "b", 1);
    if (!strcmp(kind, "image")) sd_bus_message_append(m, "{sv}", "filters", "a(sa(us))", 1, "Pictures", 1, 1u, "image/*");
    sd_bus_message_close_container(m);
    r = sd_bus_call(bus, m, 0, &e, &reply);
    if (r < 0) { fprintf(stderr, "%s\n", e.message ? e.message : strerror(-r)); return 1; }
    while (!end) { if ((r = sd_bus_process(bus, NULL)) < 0) return 1; if (!r && sd_bus_wait(bus, (uint64_t)-1) < 0) return 1; }
    fflush(stdout); return 0;
}
