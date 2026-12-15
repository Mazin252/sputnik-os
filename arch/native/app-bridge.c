/* Sputnik OS: preloaded into the programs of the desktop session (LD_PRELOAD, set in sputnik.lua). Two things Hyprland
 * 0.57 does not do by itself:
 *
 * 1. Minimise buttons. Hyprland reads an app's xdg_toplevel.set_minimized request and then drops it (CWindow::onUpdateState
 *    looks only at fullscreen and maximised), so the minimise button of GTK apps, Firefox, Qt apps and foot did nothing.
 *    Here the request is also handed to Sputnik.minimize() through Hyprland's socket, for this process's own window.
 *
 * 2. Title bars. Hyprland offers to draw window title bars (the KDE server-decoration protocol) and then draws none. GTK 3
 *    believes it, so every GTK 3 window without a header bar of its own (the terminal, for example) had no title bar: no
 *    buttons, nothing to drag. Programs are shown a registry without that offer; GTK 3 then draws its own title bar inside
 *    the window. (foot draws its title bar outside the window, where Hyprland 0.57 neither places nor clicks it right, so
 *    the terminal is xfce4-terminal.)
 *
 * The library does not link libwayland-client. In a program without Wayland nothing here is ever called. Cost per
 * Wayland request: one walk over its signature (a few characters).
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <unistd.h>

/* The parts of libwayland's public ABI used here (wayland-util.h). A proxy starts with its wl_object, whose first member
 * is the interface pointer: this layout has been fixed since Wayland 1.0. */
struct wl_proxy;
struct wl_object;
struct wl_array;
struct wl_interface;
struct wl_message { const char *name; const char *signature; const struct wl_interface **types; };
struct wl_interface { const char *name; int version; int method_count; const struct wl_message *methods;
                      int event_count; const struct wl_message *events; };
union wl_argument { int32_t i; uint32_t u; int32_t f; const char *s; struct wl_object *o; uint32_t n;
                    struct wl_array *a; int32_t h; };
#define MAX_ARGS 20   /* WL_CLOSURE_MAX_ARGS */

static const struct wl_interface *iface_of(struct wl_proxy *p) { return p ? *(const struct wl_interface **)p : NULL; }

/* The same conversion libwayland does inside wl_proxy_marshal_flags (wl_argument_from_va_list). */
static void args_from_va(const char *sig, union wl_argument *a, va_list ap)
{
    int i = 0;
    for (; sig && *sig && i < MAX_ARGS; sig++) {
        switch (*sig) {
        case 'i': a[i++].i = va_arg(ap, int32_t); break;
        case 'u': a[i++].u = va_arg(ap, uint32_t); break;
        case 'f': a[i++].f = va_arg(ap, int32_t); break;
        case 's': a[i++].s = va_arg(ap, const char *); break;
        case 'o': a[i++].o = va_arg(ap, struct wl_object *); break;
        case 'n': a[i++].o = va_arg(ap, struct wl_object *); break;
        case 'a': a[i++].a = va_arg(ap, struct wl_array *); break;
        case 'h': a[i++].h = va_arg(ap, int32_t); break;
        default: break;   /* '?' (nullable) and the version digits */
        }
    }
}

/* ---- 1. minimise ------------------------------------------------------------------------------------------------ */
static void ask_sputnik_to_minimise(void)
{
    const char *run = getenv("XDG_RUNTIME_DIR"), *sig = getenv("HYPRLAND_INSTANCE_SIGNATURE");
    if (!run || !sig) return;
    struct sockaddr_un sa = { .sun_family = AF_UNIX };
    if (snprintf(sa.sun_path, sizeof sa.sun_path, "%s/hypr/%s/.socket.sock", run, sig) >= (int)sizeof sa.sun_path) return;
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (fd < 0) return;
    struct timeval tv = { .tv_sec = 0, .tv_usec = 300000 };   /* never hang the app if the compositor is busy */
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
    char cmd[96];
    int n = snprintf(cmd, sizeof cmd, "eval if Sputnik then Sputnik.app_minimize(%ld) end", (long)getpid());
    if (connect(fd, (struct sockaddr *)&sa, sizeof sa) == 0 && send(fd, cmd, (size_t)n, MSG_NOSIGNAL) == n) {
        char reply[64];
        while (recv(fd, reply, sizeof reply, 0) > 0) {}   /* wait until Hyprland has run it, then let it close */
    }
    close(fd);
}

static void watch_request(struct wl_proxy *p, uint32_t opcode)
{
    const struct wl_interface *i = iface_of(p);
    if (i && opcode < (uint32_t)i->method_count && strcmp(i->name, "xdg_toplevel") == 0
        && strcmp(i->methods[opcode].name, "set_minimized") == 0)
        ask_sputnik_to_minimise();
}

struct wl_proxy *wl_proxy_marshal_flags(struct wl_proxy *p, uint32_t opcode, const struct wl_interface *iface,
                                        uint32_t version, uint32_t flags, ...)
{
    static struct wl_proxy *(*real)(struct wl_proxy *, uint32_t, const struct wl_interface *, uint32_t, uint32_t,
                                    union wl_argument *);
    if (!real) real = dlsym(RTLD_NEXT, "wl_proxy_marshal_array_flags");
    union wl_argument a[MAX_ARGS] = { 0 };
    const struct wl_interface *pi = iface_of(p);
    va_list ap;
    va_start(ap, flags);
    if (pi && opcode < (uint32_t)pi->method_count) args_from_va(pi->methods[opcode].signature, a, ap);
    va_end(ap);
    watch_request(p, opcode);
    return real ? real(p, opcode, iface, version, flags, a) : NULL;
}

void wl_proxy_marshal(struct wl_proxy *p, uint32_t opcode, ...)   /* older programs */
{
    static void (*real)(struct wl_proxy *, uint32_t, union wl_argument *);
    if (!real) real = dlsym(RTLD_NEXT, "wl_proxy_marshal_array");
    union wl_argument a[MAX_ARGS] = { 0 };
    const struct wl_interface *pi = iface_of(p);
    va_list ap;
    va_start(ap, opcode);
    if (pi && opcode < (uint32_t)pi->method_count) args_from_va(pi->methods[opcode].signature, a, ap);
    va_end(ap);
    watch_request(p, opcode);
    if (real) real(p, opcode, a);
}

/* ---- 2. title bars ---------------------------------------------------------------------------------------------- */
struct registry_listener {
    void (*global)(void *, struct wl_proxy *, uint32_t, const char *, uint32_t);
    void (*global_remove)(void *, struct wl_proxy *, uint32_t);
};
static struct { struct wl_proxy *reg; const struct registry_listener *orig; } regs[8];

static const struct registry_listener *orig_of(struct wl_proxy *r)
{
    for (int i = 0; i < 8; i++) if (regs[i].reg == r) return regs[i].orig;
    return NULL;
}
static void on_global(void *d, struct wl_proxy *r, uint32_t name, const char *iface, uint32_t ver)
{
    const struct registry_listener *o = orig_of(r);
    if (o && o->global && strcmp(iface, "org_kde_kwin_server_decoration_manager") != 0) o->global(d, r, name, iface, ver);
}
static void on_global_remove(void *d, struct wl_proxy *r, uint32_t name)
{
    const struct registry_listener *o = orig_of(r);
    if (o && o->global_remove) o->global_remove(d, r, name);
}
static const struct registry_listener filtered = { on_global, on_global_remove };

int wl_proxy_add_listener(struct wl_proxy *p, void (**impl)(void), void *data)
{
    static int (*real)(struct wl_proxy *, void (**)(void), void *);
    static int off = -1;
    if (!real) real = dlsym(RTLD_NEXT, "wl_proxy_add_listener");
    if (!real) return -1;
    if (off < 0) { const char *e = getenv("SPUTNIK_SERVER_TITLEBARS"); off = e && strcmp(e, "1") == 0; }
    const struct wl_interface *i = iface_of(p);
    if (!off && impl && i && strcmp(i->name, "wl_registry") == 0) {
        for (int k = 0; k < 8; k++)
            if (!regs[k].reg || regs[k].reg == p) {
                regs[k].reg = p; regs[k].orig = (const struct registry_listener *)impl;
                return real(p, (void (**)(void))&filtered, data);
            }
    }
    return real(p, impl, data);
}
