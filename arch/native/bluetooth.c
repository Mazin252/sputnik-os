// sputnik-bluetooth wait: returns once the Bluetooth service is running (common/Net.qml).
// sputnik-bluetooth pair|connect /org/bluez/hciX/dev_..: pairs and connects one Bluetooth device, then exits.
// BlueZ asks a "pairing agent" for codes and permissions. Without one, keyboards, phones and cars cannot be paired. This is that
// agent: it lives only as long as one attempt and talks to the dialog over plain lines (common/BtJoin.qml).
//   out: pairing | connecting | confirm CODE | show CODE | pin | passkey | allow | connected | paired REASON | error REASON
//   in:  yes | no | text TYPED | cancel           (end of input counts as cancel)
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <systemd/sd-bus.h>
#include <unistd.h>

#define BLUEZ "org.bluez"
#define DEV "org.bluez.Device1"
#define AGENT "/org/sputnik/agent"
static sd_bus *bus;
static const char *dev;
static sd_bus_message *ask;         // the question BlueZ is waiting for
static char kind;                   // c confirm, p pin, k passkey
static int over, rc = 1, pairing;

static void say(const char *a, const char *b) { printf("%s%s%s\n", a, b ? " " : "", b ? b : ""); fflush(stdout); }
static int reject(sd_bus_message *m) { return sd_bus_reply_method_errorf(m, "org.bluez.Error.Rejected", "Rejected"); }
static void drop(void) { ask = sd_bus_message_unref(ask); kind = 0; }
static int ours(sd_bus_message *m) { const char *p = NULL; return sd_bus_message_read(m, "o", &p) >= 0 && p && !strcmp(p, dev); }
static void question(sd_bus_message *m, char k) { if (ask) { reject(ask); drop(); } ask = sd_bus_message_ref(m); kind = k; }

static int on_confirm(sd_bus_message *m, void *u, sd_bus_error *e)
{
    (void)u; (void)e; uint32_t c; char s[16];
    if (!ours(m) || sd_bus_message_read(m, "u", &c) < 0) return reject(m);
    question(m, 'c'); snprintf(s, sizeof s, "%06u", c); say("confirm", s); return 1;
}
static int on_allow(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; if (!ours(m)) return reject(m); question(m, 'c'); say("allow", NULL); return 1; }
static int on_pin(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; if (!ours(m)) return reject(m); question(m, 'p'); say("pin", NULL); return 1; }
static int on_passkey(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; if (!ours(m)) return reject(m); question(m, 'k'); say("passkey", NULL); return 1; }
static int on_show_key(sd_bus_message *m, void *u, sd_bus_error *e)
{
    (void)u; (void)e; uint32_t c; uint16_t n; char s[16];
    if (!ours(m) || sd_bus_message_read(m, "uq", &c, &n) < 0) return reject(m);
    if (n == 0) { snprintf(s, sizeof s, "%06u", c); say("show", s); }       // sent again for every key pressed on the device
    return sd_bus_reply_method_return(m, NULL);
}
static int on_show_pin(sd_bus_message *m, void *u, sd_bus_error *e)
{
    (void)u; (void)e; const char *p;
    if (!ours(m) || sd_bus_message_read(m, "s", &p) < 0) return reject(m);
    say("show", p); return sd_bus_reply_method_return(m, NULL);
}
// the device we are pairing may use its own services (sound, keys); nobody else may
static int on_service(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; return ours(m) ? sd_bus_reply_method_return(m, NULL) : reject(m); }
static int on_cancel(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; drop(); return sd_bus_reply_method_return(m, NULL); }
static int on_release(sd_bus_message *m, void *u, sd_bus_error *e) { (void)u; (void)e; return sd_bus_reply_method_return(m, NULL); }

static const sd_bus_vtable agent[] = {
    SD_BUS_VTABLE_START(0),
    SD_BUS_METHOD("Release", NULL, NULL, on_release, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("RequestPinCode", "o", "s", on_pin, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("DisplayPinCode", "os", NULL, on_show_pin, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("RequestPasskey", "o", "u", on_passkey, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("DisplayPasskey", "ouq", NULL, on_show_key, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("RequestConfirmation", "ou", NULL, on_confirm, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("RequestAuthorization", "o", NULL, on_allow, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("AuthorizeService", "os", NULL, on_service, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_METHOD("Cancel", NULL, NULL, on_cancel, SD_BUS_VTABLE_UNPRIVILEGED),
    SD_BUS_VTABLE_END
};

static void reason(const char *what, const sd_bus_error *e)
{
    char b[300]; const char *n = e->name ? e->name : "unknown", *d = strrchr(n, '.');
    snprintf(b, sizeof b, "%s %s", d ? d + 1 : n, e->message ? e->message : "");
    for (char *p = b; *p; p++) if (*p == '\n') *p = ' ';
    say(what, b);
}
static int call(const char *member, sd_bus_message_handler_t cb, uint64_t seconds)
{
    sd_bus_message *m = NULL; int r = sd_bus_message_new_method_call(bus, &m, BLUEZ, dev, DEV, member);
    if (r >= 0) r = sd_bus_call_async(bus, NULL, m, cb, NULL, seconds * 1000000);
    sd_bus_message_unref(m); return r;
}
static int connected(sd_bus_message *m, void *u, sd_bus_error *x)
{
    (void)u; (void)x; const sd_bus_error *e = sd_bus_message_get_error(m); over = 1;
    if (!e || sd_bus_error_has_name(e, "org.bluez.Error.AlreadyConnected")) { say("connected", NULL); rc = 0; }
    else if (pairing) { reason("paired", e); rc = 0; }         // a phone, for example: paired, but with nothing to connect to
    else reason("error", e);
    return 1;
}
static void go_connect(void)
{
    // trusted = may come back by itself later; without it headphones never reconnect
    sd_bus_set_property(bus, BLUEZ, dev, DEV, "Trusted", NULL, "b", 1);
    say("connecting", NULL);
    if (call("Connect", connected, 45) < 0) { say("error", "Failed"); over = 1; }
}
static int paired(sd_bus_message *m, void *u, sd_bus_error *x)
{
    (void)u; (void)x; const sd_bus_error *e = sd_bus_message_get_error(m); drop();
    if (e && !sd_bus_error_has_name(e, "org.bluez.Error.AlreadyExists")) { reason("error", e); over = 1; return 1; }
    go_connect(); return 1;
}
static void give_up(void)
{
    if (ask) { reject(ask); drop(); }
    sd_bus_call_method(bus, BLUEZ, dev, DEV, "CancelPairing", NULL, NULL, NULL);
    sd_bus_call_method_async(bus, NULL, BLUEZ, dev, DEV, "Disconnect", NULL, NULL, NULL);
    sd_bus_flush(bus); say("error", "Canceled"); over = 1;
}
static void line(char *l)
{
    if (!strcmp(l, "cancel")) { give_up(); return; }
    if (!ask) return;
    if (kind == 'c' && !strcmp(l, "yes")) sd_bus_reply_method_return(ask, NULL);
    else if (kind == 'p' && !strncmp(l, "text ", 5)) sd_bus_reply_method_return(ask, "s", l + 5);
    else if (kind == 'k' && !strncmp(l, "text ", 5)) sd_bus_reply_method_return(ask, "u", (uint32_t)strtoul(l + 5, NULL, 10));
    else reject(ask);
    drop();
}

static int on_owner(sd_bus_message *m, void *u, sd_bus_error *e)
{
    (void)u; (void)e; const char *name, *was, *now;
    if (sd_bus_message_read(m, "sss", &name, &was, &now) >= 0 && *now) over = 1;
    return 0;
}
static int wait_for_service(void)
{
    int has = 0; sd_bus_message *r = NULL;
    if (sd_bus_open_system(&bus) < 0) return 1;
    if (sd_bus_add_match(bus, NULL, "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='" BLUEZ "'", on_owner, NULL) < 0) return 1;
    if (sd_bus_call_method(bus, "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameHasOwner", NULL, &r, "s", BLUEZ) >= 0) sd_bus_message_read(r, "b", &has);
    while (!has && !over) { int k = sd_bus_process(bus, NULL); if (k < 0) return 1; if (k == 0 && sd_bus_wait(bus, UINT64_MAX) < 0 && errno != EINTR) return 1; }
    return 0;
}

int main(int c, char **v)
{
    if (c == 2 && !strcmp(v[1], "wait")) return wait_for_service();
    if (c != 3 || (strcmp(v[1], "pair") && strcmp(v[1], "connect")) || !sd_bus_object_path_is_valid(v[2]) || strncmp(v[2], "/org/bluez/", 11)) { fputs("usage: sputnik-bluetooth pair|connect DEVICE-PATH\n", stderr); return 2; }
    dev = v[2]; pairing = !strcmp(v[1], "pair");
    sd_bus_error e = SD_BUS_ERROR_NULL;
    if (sd_bus_open_system(&bus) < 0) { say("error", "NotReady"); return 1; }
    if (sd_bus_add_object_vtable(bus, NULL, AGENT, "org.bluez.Agent1", agent, NULL) < 0
        || sd_bus_call_method(bus, BLUEZ, "/org/bluez", "org.bluez.AgentManager1", "RegisterAgent", &e, NULL, "os", AGENT, "KeyboardDisplay") < 0) { reason("error", &e); return 1; }
    sd_bus_call_method(bus, BLUEZ, "/org/bluez", "org.bluez.AgentManager1", "RequestDefaultAgent", NULL, NULL, "o", AGENT);
    if (pairing) { say("pairing", NULL); if (call("Pair", paired, 90) < 0) { say("error", "Failed"); return 1; } }
    else go_connect();
    char buf[256]; size_t n = 0;
    while (!over) {
        int r = sd_bus_process(bus, NULL);
        if (r < 0) { say("error", "NotReady"); break; }
        if (r > 0) continue;
        uint64_t until = UINT64_MAX; sd_bus_get_timeout(bus, &until);
        struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); uint64_t now = t.tv_sec * 1000000ull + t.tv_nsec / 1000;
        struct pollfd f[2] = { { sd_bus_get_fd(bus), (short)sd_bus_get_events(bus), 0 }, { 0, POLLIN, 0 } };
        if (poll(f, 2, until == UINT64_MAX ? -1 : until > now ? (int)((until - now) / 1000) + 1 : 0) < 0 && errno != EINTR) break;
        if (f[1].revents) {
            ssize_t k = read(0, buf + n, sizeof buf - 1 - n);
            if (k <= 0) { give_up(); break; }
            n += (size_t)k; buf[n] = 0;
            for (char *q; !over && (q = strchr(buf, '\n')); ) { *q = 0; line(buf); n -= (size_t)(q + 1 - buf); memmove(buf, q + 1, n + 1); }
            if (n == sizeof buf - 1) n = 0;
        }
    }
    sd_bus_call_method(bus, BLUEZ, "/org/bluez", "org.bluez.AgentManager1", "UnregisterAgent", NULL, NULL, "o", AGENT);
    sd_bus_flush_close_unref(bus); return rc;
}
