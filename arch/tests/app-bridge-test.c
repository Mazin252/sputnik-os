/* app-bridge-test: libapp-bridge.so must pass every Wayland request on unchanged, byte for byte, and must report an
 * xdg_toplevel.set_minimized to Hyprland's socket. No compositor needed: the "server" end is a socketpair.
 * Build and run (in the Arch build environment): tests/app-bridge-test.sh
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#include <wayland-client.h>
#include "xdg-shell-client-protocol.h"

static void global(void *data, struct wl_registry *r, uint32_t name, const char *iface, uint32_t v)
{ (void)data; (void)r; (void)name; (void)v; printf("global %s\n", iface); }
static void global_remove(void *data, struct wl_registry *r, uint32_t name) { (void)data; (void)r; (void)name; }
static const struct wl_registry_listener rl = { global, global_remove };

/* one wl_registry.global event, as a compositor would send it */
static size_t put_global(char *b, uint32_t name, const char *iface, uint32_t ver)
{
    uint32_t len = (uint32_t)strlen(iface) + 1, padded = (len + 3) & ~3u, size = 8 + 4 + 4 + padded + 4;
    uint32_t w[2] = { 2 /* registry id */, (size << 16) | 0 };
    memcpy(b, w, 8); memcpy(b + 8, &name, 4); memcpy(b + 12, &len, 4); memset(b + 16, 0, padded);
    memcpy(b + 16, iface, len); memcpy(b + 16 + padded, &ver, 4);
    return size;
}

int main(int argc, char **argv)
{
    if (argc < 2) return 2;
    int sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv)) return 2;
    struct wl_display *d = wl_display_connect_to_fd(sv[0]);
    if (!d) return 2;
    struct wl_registry *reg = wl_display_get_registry(d);                                        /* n   */
    wl_registry_add_listener(reg, &rl, NULL);
    struct wl_compositor *c = wl_registry_bind(reg, 7, &wl_compositor_interface, 4);             /* usun */
    struct wl_surface *s = wl_compositor_create_surface(c);                                      /* n   */
    wl_surface_attach(s, NULL, 3, -4);                                                           /* ?oii */
    wl_surface_damage_buffer(s, 1, 2, 300, 400);                                                 /* iiii */
    wl_surface_set_buffer_scale(s, 2);                                                           /* i   */
    struct xdg_wm_base *wm = wl_registry_bind(reg, 8, &xdg_wm_base_interface, 5);
    struct xdg_surface *xs = xdg_wm_base_get_xdg_surface(wm, s);                                 /* no  */
    struct xdg_toplevel *t = xdg_surface_get_toplevel(xs);
    xdg_toplevel_set_title(t, "Sputnik test — ✓");                                              /* s   */
    xdg_toplevel_set_app_id(t, "foot");
    xdg_toplevel_set_min_size(t, 320, 200);
    xdg_toplevel_set_minimized(t);                                                               /* ()  */
    xdg_toplevel_set_maximized(t);
    wl_surface_commit(s);
    xdg_toplevel_destroy(t);                                                                     /* destructor flag */
    wl_display_sync(d);
    wl_display_flush(d);
    char buf[4096];
    ssize_t n = recv(sv[1], buf, sizeof buf, MSG_DONTWAIT);
    FILE *f = fopen(argv[1], "wb");
    if (!f || n <= 0) return 3;
    fwrite(buf, 1, (size_t)n, f);
    fclose(f);
    printf("%zd bytes of requests\n", n);
    char ev[256]; size_t m = put_global(ev, 1, "wl_compositor", 6);
    m += put_global(ev + m, 2, "org_kde_kwin_server_decoration_manager", 1);
    m += put_global(ev + m, 3, "xdg_wm_base", 7);
    if (write(sv[1], ev, m) != (ssize_t)m) return 4;
    if (wl_display_dispatch(d) < 0) return 5;
    fflush(stdout);
    return 0;
}
