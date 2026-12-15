/* Sputnik OS: two fixes that make Hyprland usable on virtual graphics cards. Preloaded into Hyprland only (see gfx-env).
 *
 * 1. vmwgfx dma-buf handles. Hyprland checks every client dma-buf with drmPrimeFDToHandle() + drmCloseBufferHandle(). On
 *    vmwgfx a prime fd of a 3D surface resolves to a TTM surface handle, not a GEM handle, so GEM_CLOSE returns EINVAL,
 *    Hyprland refuses the buffer and the client dies. Such handles are released with vmwgfx's own UNREF_SURFACE ioctl.
 *
 * 2. Frame pacing. A display driver without vblank support completes every page flip at once. Hyprland takes "flip done" as
 *    "draw the next frame", so during any animation it draws ~700 frames a second, fills the host's GPU queue, and everything
 *    on screen runs 100-300 ms late. The proper cure is vmwgfx's simulated vblank (initcpio hook sputnik-vblank); this is
 *    the fallback for hosts where that cannot be switched on (VirtualBox, for example). It is active only when the kernel
 *    says that the display has no vblank, and then keeps commits at least one refresh interval apart.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>

/* ---- 1. dma-buf handles ---------------------------------------------------------------------------------------- */
struct vmw_surface_arg { int32_t sid; uint32_t handle_type; };
#define DRM_IOCTL_VMW_UNREF_SURFACE _IOW('d', 0x40 + 10, struct vmw_surface_arg)

int drmCloseBufferHandle(int fd, uint32_t handle)
{
    static int (*real)(int, uint32_t);
    if (!real)
        real = (int (*)(int, uint32_t))dlsym(RTLD_NEXT, "drmCloseBufferHandle");
    int r = real ? real(fd, handle) : -1;
    if (r != 0) {
        struct vmw_surface_arg a = { (int32_t)handle, 0 };
        int rc;
        do rc = ioctl(fd, DRM_IOCTL_VMW_UNREF_SURFACE, &a); while (rc == -1 && errno == EINTR);
        if (rc == 0) return 0;
    }
    return r;
}

/* ---- 2. frame pacing ------------------------------------------------------------------------------------------- */
#define PAGE_FLIP_EVENT 0x01
#define VBLANK_RELATIVE 0x1
union wait_vblank {
    struct { uint32_t type, sequence; unsigned long signal; } request;
    struct { uint32_t type, sequence; long tval_sec, tval_usec; } reply;
};
#define DRM_IOCTL_WAIT_VBLANK_ _IOWR('d', 0x3a, union wait_vblank)
#define FRAME_NS 16400000L      /* a little under 1/60 s, so a 60 Hz animation is never held back twice */

static int no_vblank(int fd)
{
    union wait_vblank v;
    memset(&v, 0, sizeof v);
    v.request.type = VBLANK_RELATIVE;           /* relative 0: "which vblank is it now?", returns at once */
    if (ioctl(fd, DRM_IOCTL_WAIT_VBLANK_, &v) == 0) return 0;
    return errno == EOPNOTSUPP;
}

static int64_t now_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000LL + t.tv_nsec; }

int drmModeAtomicCommit(int fd, void *req, uint32_t flags, void *user)
{
    static int (*real)(int, void *, uint32_t, void *);
    static int pace = -1;
    static int64_t last;
    if (!real)
        real = (int (*)(int, void *, uint32_t, void *))dlsym(RTLD_NEXT, "drmModeAtomicCommit");
    if (!real) return -ENOSYS;
    if (flags & PAGE_FLIP_EVENT) {
        if (pace < 0) {
            const char *f = getenv("SPUTNIK_PACE");
            pace = f ? *f == '1' : no_vblank(fd);
            fprintf(stderr, "sputnik: display %s\n", pace ? "has no vblank; pacing frames to 60 Hz" : "has vblank; no extra pacing");
        }
        if (pace) {
            int64_t wait = last + FRAME_NS - now_ns();
            if (wait > 0 && wait <= FRAME_NS) {
                struct timespec t = { 0, wait };
                while (nanosleep(&t, &t) == -1 && errno == EINTR) {}
            }
            last = now_ns();
        }
    }
    return real(fd, req, flags, user);
}

/* applications started from the session must not inherit the preload */
__attribute__((constructor)) static void scrub(void)
{
    if (program_invocation_short_name && !strcmp(program_invocation_short_name, "Hyprland")) unsetenv("LD_PRELOAD");
}
