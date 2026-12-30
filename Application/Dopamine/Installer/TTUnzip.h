//
//  TTUnzip.h
//  TrollTerminus
//
//  Minimal, self contained IPA extractor (stored + deflate, zip + zip64 EOCD).
//

#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Extracts a zip archive (IPA) into destDir. Returns YES on success.
BOOL TTUnzipExtract(NSString *zipPath, NSString *destDir, NSError **errorOut);

#ifdef __cplusplus
}
#endif
