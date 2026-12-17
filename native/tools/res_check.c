// Runs the library's address search (resolver.h with a given sigs_gen.h) on a game executable without starting the
// game: the file is laid out in memory as dyld lays it out (segments, rebased chained fixup pointers).
//   clang -O2 -I native -framework CoreFoundation native/tools/res_check.c -o /tmp/res_check
//   /tmp/res_check "…/PathOfExileClient.app/Contents/MacOS/Path of Exile 2"
// resolver.h takes sigs_gen.h from its own folder: to check another header, put it next to a copy of resolver.h and
// give that folder instead of native.
// Prints the search log, then every function as found (unslid, as in a disassembler). Exits with 1 if the core is not
// found.
#include <CoreFoundation/CoreFoundation.h>
#include <mach-o/fixup-chains.h>
#include <mach-o/loader.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

static intptr_t slide;
static const char *tr(const char *s) {  // English, with the identifier keys as lang/en.lproj gives them
    return !strcmp(s, "core_found") || !strcmp(s, "network_found") ? "found" : s;
}
static void say(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt); vprintf(fmt, ap); va_end(ap);
    putchar('\n');
}
#pragma clang diagnostic ignored "-Wunused-function"  // resolver.h helpers that only the library calls
#include "resolver.h"

int main(int argc, char **argv) {
    if (argc != 2) { fprintf(stderr, "usage: %s <game executable>\n", argv[0]); return 2; }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror(argv[1]); return 2; }
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *file = malloc((size_t)size);
    if (!file || fread(file, 1, (size_t)size, f) != (size_t)size) { fprintf(stderr, "cannot read %s\n", argv[1]); return 2; }
    fclose(f);
    const struct mach_header_64 *fh = (const void *)file;
    if (fh->magic != MH_MAGIC_64) { fprintf(stderr, "not a 64-bit Mach-O\n"); return 2; }

    // Segments at their addresses relative to __TEXT, which starts with the Mach-O header.
    uint64_t lo = UINT64_MAX, hi = 0;
    const struct linkedit_data_command *fx = NULL;
    const uint8_t *p = file + sizeof *fh;
    for (uint32_t i = 0; i < fh->ncmds; i++, p += ((const struct load_command *)p)->cmdsize) {
        const struct load_command *lc = (const void *)p;
        if (lc->cmd == LC_DYLD_CHAINED_FIXUPS) fx = (const void *)p;
        if (lc->cmd != LC_SEGMENT_64) continue;
        const struct segment_command_64 *sg = (const void *)p;
        if (!strcmp(sg->segname, "__PAGEZERO")) continue;
        if (sg->vmaddr < lo) lo = sg->vmaddr;
        if (sg->vmaddr + sg->vmsize > hi) hi = sg->vmaddr + sg->vmsize;
    }
    uint8_t *mem = mmap(NULL, hi - lo, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0);
    if (mem == MAP_FAILED) { perror("mmap"); return 2; }
    p = file + sizeof *fh;
    for (uint32_t i = 0; i < fh->ncmds; i++, p += ((const struct load_command *)p)->cmdsize) {
        const struct segment_command_64 *sg = (const void *)p;
        if (sg->cmd != LC_SEGMENT_64 || !strcmp(sg->segname, "__PAGEZERO")) continue;
        memcpy(mem + (sg->vmaddr - lo), file + sg->fileoff, sg->filesize);
    }
    slide = (intptr_t)mem - (intptr_t)lo;
    exe_mh = (const struct mach_header_64 *)mem;

    // Rebases: DYLD_CHAINED_PTR_64 holds the unslid address, DYLD_CHAINED_PTR_64_OFFSET the offset from the header.
    // Binds (external symbols) become 0: the search only compares pointers with game code.
    if (fx) {
        const struct dyld_chained_fixups_header *h = (const void *)(file + fx->dataoff);
        const struct dyld_chained_starts_in_image *im = (const void *)((const uint8_t *)h + h->starts_offset);
        for (uint32_t s = 0; s < im->seg_count; s++) {
            if (!im->seg_info_offset[s]) continue;
            const struct dyld_chained_starts_in_segment *ss = (const void *)((const uint8_t *)im + im->seg_info_offset[s]);
            if (ss->pointer_format != DYLD_CHAINED_PTR_64 && ss->pointer_format != DYLD_CHAINED_PTR_64_OFFSET) {
                fprintf(stderr, "pointer format %u is not supported\n", ss->pointer_format); return 2;
            }
            for (uint16_t pg = 0; pg < ss->page_count; pg++) {
                if (ss->page_start[pg] == DYLD_CHAINED_PTR_START_NONE) continue;
                uint8_t *loc = mem + ss->segment_offset + (uint64_t)pg * ss->page_size + ss->page_start[pg];
                for (;;) {
                    uint64_t raw = *(uint64_t *)loc, next = (raw >> 51) & 0xFFF, v = 0;
                    if (!(raw >> 63)) {
                        uint64_t target = raw & 0xFFFFFFFFFULL, high8 = (raw >> 36) & 0xFF;
                        v = (ss->pointer_format == DYLD_CHAINED_PTR_64_OFFSET ? (uint64_t)mem + target : target + (uint64_t)slide) | high8 << 56;
                    }
                    *(uint64_t *)loc = v;
                    if (!next) break;
                    loc += next * 4;
                }
            }
        }
    }

    bool core = resolve_all();
    for (int s = 0; s < SIG_N; s++)
        if (strncmp(SIGS[s].name, "ANCHOR_", 7)) printf("%s %llx\n", SIGS[s].name, (unsigned long long)RES[s]);
    for (int i = 0; i < (int)(sizeof SITES_GEN / sizeof SITES_GEN[0]); i++)
        printf("%s %llx\n", SITES_GEN[i].name, SITE_AT[i] ? (unsigned long long)(SITE_AT[i] - (uint64_t)slide) : 0ULL);
    return core ? 0 : 1;
}
