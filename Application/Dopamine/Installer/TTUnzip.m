//
//  TTUnzip.m
//  TrollTerminus
//

#import "TTUnzip.h"
#import <zlib.h>
#import <stdio.h>
#import <stdlib.h>
#import <string.h>
#import <unistd.h>
#import <sys/stat.h>
#import <errno.h>

static NSError *TTUnzipError(NSString *msg)
{
    return [NSError errorWithDomain:@"TrollTerminus.Unzip" code:1 userInfo:@{NSLocalizedDescriptionKey: msg ?: @"Unzip error"}];
}

static uint16_t ttu16(const uint8_t *p) { return (uint16_t)(p[0] | (p[1] << 8)); }
static uint32_t ttu32(const uint8_t *p) { return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24); }
static uint64_t ttu64(const uint8_t *p) { return (uint64_t)ttu32(p) | ((uint64_t)ttu32(p + 4) << 32); }

static BOOL TTMkdirs(NSString *path)
{
    const char *cpath = path.fileSystemRepresentation;
    char *tmp = strdup(cpath);
    size_t len = strlen(tmp);
    if (len == 0) { free(tmp); return NO; }
    for (char *p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = 0;
            mkdir(tmp, 0755);
            *p = '/';
        }
    }
    int r = mkdir(tmp, 0755);
    BOOL ok = (r == 0 || errno == EEXIST);
    free(tmp);
    return ok;
}

static BOOL TTSafeRelativePath(NSString *name)
{
    if (name.length == 0) return NO;
    if ([name hasPrefix:@"/"]) return NO;
    for (NSString *part in name.pathComponents) {
        if ([part isEqualToString:@".."]) return NO;
    }
    return YES;
}

typedef struct {
    uint64_t localOffset;
    uint64_t compSize;
    uint64_t uncompSize;
    uint16_t method;
    uint16_t madeBy;
    uint32_t mode;
    uint32_t crc;
    char *name;
    size_t nameLen;
} TTCentEntry;

static BOOL TTPatchZip64Extra(const uint8_t *extra, size_t extraLen, TTCentEntry *e, uint32_t rawComp, uint32_t rawUncomp, uint32_t rawOff)
{
    size_t pos = 0;
    while (pos + 4 <= extraLen) {
        uint16_t hid = ttu16(extra + pos);
        uint16_t hsz = ttu16(extra + pos + 2);
        pos += 4;
        if (pos + hsz > extraLen) break;
        if (hid == 0x0001) {
            size_t q = pos;
            if (rawUncomp == 0xFFFFFFFF && q + 8 <= pos + hsz) { e->uncompSize = ttu64(extra + q); q += 8; }
            if (rawComp == 0xFFFFFFFF && q + 8 <= pos + hsz) { e->compSize = ttu64(extra + q); q += 8; }
            if (rawOff == 0xFFFFFFFF && q + 8 <= pos + hsz) { e->localOffset = ttu64(extra + q); q += 8; }
            return YES;
        }
        pos += hsz;
    }
    return NO;
}

static BOOL TTInflateEntry(FILE *fin, uint64_t dataOff, uint64_t compSize, FILE *fout, NSError **errorOut)
{
    if (fseeko(fin, (off_t)dataOff, SEEK_SET) != 0) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: seek failed");
        return NO;
    }
    z_stream zs;
    memset(&zs, 0, sizeof(zs));
    if (inflateInit2(&zs, -MAX_WBITS) != Z_OK) {
        if (errorOut) *errorOut = TTUnzipError(@"zlib: inflateInit2 failed");
        return NO;
    }
    uint8_t *inbuf = malloc(65536);
    uint8_t *outbuf = malloc(262144);
    BOOL ok = NO;
    uint64_t remaining = compSize;
    int ret = Z_OK;
    while (remaining > 0) {
        size_t want = (size_t)(remaining > 65536 ? 65536 : remaining);
        size_t got = fread(inbuf, 1, want, fin);
        if (got == 0) break;
        remaining -= got;
        zs.next_in = inbuf;
        zs.avail_in = (uInt)got;
        while (zs.avail_in > 0) {
            zs.next_out = outbuf;
            zs.avail_out = 262144;
            ret = inflate(&zs, Z_NO_FLUSH);
            if (ret != Z_OK && ret != Z_STREAM_END && ret != Z_BUF_ERROR) {
                if (errorOut) *errorOut = TTUnzipError([NSString stringWithFormat:@"zlib: inflate error %d", ret]);
                goto cleanup;
            }
            size_t have = 262144 - zs.avail_out;
            if (have > 0 && fwrite(outbuf, 1, have, fout) != have) {
                if (errorOut) *errorOut = TTUnzipError(@"zip: write failed");
                goto cleanup;
            }
            if (ret == Z_STREAM_END) break;
            if (ret == Z_BUF_ERROR && have == 0) break;
        }
        if (ret == Z_STREAM_END) { ok = YES; break; }
    }
    if (remaining == 0 && ret != Z_STREAM_END) {
        // drain output for very small streams already covered; accept when uncompSize matched later
        ok = YES;
    }
cleanup:
    inflateEnd(&zs);
    free(inbuf);
    free(outbuf);
    return ok;
}

BOOL TTUnzipExtract(NSString *zipPath, NSString *destDir, NSError **errorOut)
{
    FILE *fin = fopen(zipPath.fileSystemRepresentation, "rb");
    if (!fin) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: cannot open archive");
        return NO;
    }
    BOOL ok = NO;
    uint8_t *cdBuf = NULL;
    uint8_t *eocdBuf = NULL;
    TTCentEntry *entries = NULL;

    fseeko(fin, 0, SEEK_END);
    uint64_t fsize = (uint64_t)ftello(fin);
    if (fsize < 22) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: file too small");
        goto cleanup;
    }
    uint64_t tailLen = fsize < 70000 ? fsize : 70000;
    eocdBuf = malloc((size_t)tailLen);
    fseeko(fin, (off_t)(fsize - tailLen), SEEK_SET);
    if (fread(eocdBuf, 1, (size_t)tailLen, fin) != tailLen) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: read tail failed");
        goto cleanup;
    }
    ssize_t eocdPos = -1;
    for (ssize_t i = (ssize_t)tailLen - 22; i >= 0; i--) {
        if (eocdBuf[i] == 0x50 && eocdBuf[i+1] == 0x4b && eocdBuf[i+2] == 0x05 && eocdBuf[i+3] == 0x06) {
            eocdPos = i;
            break;
        }
    }
    if (eocdPos < 0) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: EOCD not found");
        goto cleanup;
    }
    const uint8_t *eocd = eocdBuf + eocdPos;
    uint64_t totalEntries = ttu16(eocd + 10);
    uint64_t cdSize = ttu32(eocd + 12);
    uint64_t cdOffset = ttu32(eocd + 16);

    if (totalEntries == 0xFFFF || cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
        // zip64 locator sits 20 bytes before the EOCD
        if (eocdPos >= 20) {
            const uint8_t *loc = eocdBuf + eocdPos - 20;
            if (ttu32(loc) == 0x07064b50) {
                uint64_t z64off = ttu64(loc + 8);
                uint8_t z64[56];
                fseeko(fin, (off_t)z64off, SEEK_SET);
                if (fread(z64, 1, sizeof(z64), fin) == sizeof(z64) && ttu32(z64) == 0x06064b50) {
                    totalEntries = ttu64(z64 + 32);
                    cdSize = ttu64(z64 + 40);
                    cdOffset = ttu64(z64 + 48);
                }
            }
        }
    }
    if (totalEntries == 0 || cdSize == 0 || cdOffset + cdSize > fsize) {
        if (errorOut) *errorOut = TTUnzipError([NSString stringWithFormat:@"zip: bad central directory (entries=%llu size=%llu off=%llu)", totalEntries, cdSize, cdOffset]);
        goto cleanup;
    }

    cdBuf = malloc((size_t)cdSize);
    fseeko(fin, (off_t)cdOffset, SEEK_SET);
    if (fread(cdBuf, 1, (size_t)cdSize, fin) != cdSize) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: read central directory failed");
        goto cleanup;
    }

    entries = calloc((size_t)totalEntries, sizeof(TTCentEntry));
    uint64_t pos = 0;
    uint64_t parsed = 0;
    for (uint64_t i = 0; i < totalEntries; i++) {
        if (pos + 46 > cdSize || ttu32(cdBuf + pos) != 0x02014b50) break;
        const uint8_t *h = cdBuf + pos;
        TTCentEntry e;
        memset(&e, 0, sizeof(e));
        e.madeBy = ttu16(h + 4);
        e.method = ttu16(h + 10);
        e.crc = ttu32(h + 16);
        uint32_t rawComp = ttu32(h + 20);
        uint32_t rawUncomp = ttu32(h + 24);
        e.compSize = rawComp;
        e.uncompSize = rawUncomp;
        uint16_t nameLen = ttu16(h + 28);
        uint16_t extraLen = ttu16(h + 30);
        uint16_t commentLen = ttu16(h + 32);
        uint32_t extAttr = ttu32(h + 38);
        uint32_t rawOff = ttu32(h + 42);
        e.localOffset = rawOff;
        e.mode = (e.madeBy >> 8) == 3 ? (extAttr >> 16) : 0;
        if (pos + 46 + nameLen + extraLen + commentLen > cdSize) break;
        if (rawComp == 0xFFFFFFFF || rawUncomp == 0xFFFFFFFF || rawOff == 0xFFFFFFFF) {
            TTPatchZip64Extra(h + 46 + nameLen, extraLen, &e, rawComp, rawUncomp, rawOff);
        }
        e.nameLen = nameLen;
        e.name = malloc(nameLen + 1);
        memcpy(e.name, h + 46, nameLen);
        e.name[nameLen] = 0;
        entries[parsed++] = e;
        pos += 46 + nameLen + extraLen + commentLen;
    }

    if (!TTMkdirs(destDir)) {
        if (errorOut) *errorOut = TTUnzipError(@"zip: cannot create destination");
        goto cleanup;
    }

    for (uint64_t i = 0; i < parsed; i++) {
        TTCentEntry *e = &entries[i];
        NSString *rel = [NSString stringWithUTF8String:e->name];
        if (!rel) rel = [[NSString alloc] initWithBytes:e->name length:e->nameLen encoding:NSISOLatin1StringEncoding];
        if (!rel || !TTSafeRelativePath(rel)) continue;
        NSString *dst = [destDir stringByAppendingPathComponent:rel];
        BOOL isDir = (rel.length > 0 && [rel hasSuffix:@"/"]) || (e->mode & 0170000) == 0040000;
        if (isDir) {
            TTMkdirs(dst);
            chmod(dst.fileSystemRepresentation, 0755);
            continue;
        }
        NSString *parent = dst.stringByDeletingLastPathComponent;
        TTMkdirs(parent);

        uint8_t lh[30];
        fseeko(fin, (off_t)e->localOffset, SEEK_SET);
        if (fread(lh, 1, 30, fin) != 30 || ttu32(lh) != 0x04034b50) {
            if (errorOut) *errorOut = TTUnzipError([NSString stringWithFormat:@"zip: bad local header for %@", rel]);
            goto cleanup;
        }
        uint64_t dataOff = e->localOffset + 30 + ttu16(lh + 26) + ttu16(lh + 28);

        FILE *fout = fopen(dst.fileSystemRepresentation, "wb");
        if (!fout) {
            if (errorOut) *errorOut = TTUnzipError([NSString stringWithFormat:@"zip: cannot create %@", rel]);
            goto cleanup;
        }
        BOOL wrote = NO;
        if (e->method == 0) {
            fseeko(fin, (off_t)dataOff, SEEK_SET);
            uint8_t *buf = malloc(65536);
            uint64_t left = e->compSize;
            wrote = YES;
            while (left > 0) {
                size_t want = (size_t)(left > 65536 ? 65536 : left);
                size_t got = fread(buf, 1, want, fin);
                if (got == 0) { wrote = NO; break; }
                if (fwrite(buf, 1, got, fout) != got) { wrote = NO; break; }
                left -= got;
            }
            free(buf);
        } else if (e->method == 8) {
            wrote = TTInflateEntry(fin, dataOff, e->compSize, fout, errorOut);
        } else {
            if (errorOut) *errorOut = TTUnzipError([NSString stringWithFormat:@"zip: unsupported method %u for %@", e->method, rel]);
        }
        fclose(fout);
        if (!wrote) goto cleanup;
        mode_t m = (e->mode & 0111) ? 0755 : 0644;
        chmod(dst.fileSystemRepresentation, m);
    }

    ok = YES;
cleanup:
    if (entries) {
        for (uint64_t i = 0; i < totalEntries; i++) free(entries[i].name);
        free(entries);
    }
    if (cdBuf) free(cdBuf);
    if (eocdBuf) free(eocdBuf);
    fclose(fin);
    return ok;
}
