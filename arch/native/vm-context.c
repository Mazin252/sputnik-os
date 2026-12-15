// libvm-context.so: preloaded into the Sputnik shell and apps when the graphics card is VMware's (orbit-shell, sputnik-app).
// Mesa's VMware driver (svga, seen in 26.3.1) never releases the last picture a graphics context has drawn into when that context
// is destroyed. Qt destroys a context each time a window is hidden, so every panel that was opened left its window buffers behind:
// 1.7 GB after an hour of use (tests/leak.sh). Cure: let the context draw into a 1x1 picture last; only that is then kept.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <string.h>
#include <EGL/egl.h>
#include <GLES2/gl2.h>

typedef EGLBoolean (*destroy_fn)(EGLDisplay, EGLContext);
static void *gl(const char *n) { return (void *)eglGetProcAddress(n); }

static void let_go(EGLDisplay d, EGLContext c)
{
    const char *ext = eglQueryString(d, EGL_EXTENSIONS);
    if (!ext || !strstr(ext, "EGL_KHR_surfaceless_context")) return;
    EGLContext was = eglGetCurrentContext(); EGLSurface draw = eglGetCurrentSurface(EGL_DRAW), read = eglGetCurrentSurface(EGL_READ); EGLDisplay wd = eglGetCurrentDisplay();
    EGLenum api = eglQueryAPI(); EGLint type = 0;
    if (!eglQueryContext(d, c, EGL_CONTEXT_CLIENT_TYPE, &type)) return;
    eglBindAPI((EGLenum)type);
    if (eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, c)) {
        PFNGLGENFRAMEBUFFERSPROC gen_fb = gl("glGenFramebuffers"); PFNGLBINDFRAMEBUFFERPROC bind_fb = gl("glBindFramebuffer");
        PFNGLFRAMEBUFFERTEXTURE2DPROC attach = gl("glFramebufferTexture2D"); PFNGLGENTEXTURESPROC gen_tx = gl("glGenTextures");
        PFNGLBINDTEXTUREPROC bind_tx = gl("glBindTexture"); PFNGLTEXIMAGE2DPROC image = gl("glTexImage2D");
        PFNGLDISABLEPROC off = gl("glDisable"); PFNGLCLEARPROC clear = gl("glClear"); PFNGLFINISHPROC finish = gl("glFinish");
        if (gen_fb && bind_fb && attach && gen_tx && bind_tx && image && off && clear && finish) {
            GLuint fb = 0, tx = 0;
            gen_tx(1, &tx); bind_tx(GL_TEXTURE_2D, tx); image(GL_TEXTURE_2D, 0, GL_RGBA, 1, 1, 0, GL_RGBA, GL_UNSIGNED_BYTE, 0);
            gen_fb(1, &fb); bind_fb(GL_FRAMEBUFFER, fb); attach(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, tx, 0);
            off(GL_SCISSOR_TEST); clear(GL_COLOR_BUFFER_BIT); finish();
        }
        eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
    }
    // the context being destroyed stays released; any other one becomes current again
    if (was != EGL_NO_CONTEXT && was != c) eglMakeCurrent(wd, draw, read, was);
    eglBindAPI(api);
}

__attribute__((visibility("default"))) EGLBoolean eglDestroyContext(EGLDisplay d, EGLContext c)
{
    static destroy_fn real;
    if (!real) real = (destroy_fn)dlsym(RTLD_NEXT, "eglDestroyContext");
    if (!real) return EGL_FALSE;
    if (c != EGL_NO_CONTEXT) let_go(d, c);
    return real(d, c);
}
