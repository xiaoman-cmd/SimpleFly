#import "SFPinyinDictionary.h"
#include "pinyin.h"

#include <sqlite3.h>

static sqlite3 *SFPinyinDB(void)
{
    static sqlite3 *db;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:
            @"Library/Application Support/SimpleFly/msime-pinyin.db"];
        if (sqlite3_open_v2(path.fileSystemRepresentation, &db,
                            SQLITE_OPEN_READONLY, NULL) != SQLITE_OK) {
            if (db) sqlite3_close(db);
            db = NULL;
        }
    });
    return db;
}

static NSArray<NSString *> *SFSyllables(NSString *pinyin)
{
    NSString *input = [pinyin lowercaseString];
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (NSString *group in [input componentsSeparatedByString:@"'"]) {
        if (group.length == 0) return @[];
        for (NSUInteger i = 0; i < group.length; i++) {
            unichar c = [group characterAtIndex:i];
            if (c < 'a' || c > 'z') return @[];
        }

        NSUInteger pos = 0;
        while (pos < group.length) {
            BOOL found = NO;
            NSUInteger max = MIN((NSUInteger)6, group.length - pos);
            for (NSUInteger len = max; len > 0; len--) {
                NSString *part = [group substringWithRange:NSMakeRange(pos, len)];
                if (sf_pinyin_is_syllable(part.UTF8String)) {
                    [parts addObject:part];
                    pos += len;
                    found = YES;
                    break;
                }
            }
            if (!found) return @[];
        }
    }
    return parts;
}

NSArray<NSString *> *SFPinyinDictionaryLookup(NSString *pinyin, NSUInteger limit)
{
    sqlite3 *db = SFPinyinDB();
    NSArray<NSString *> *parts = SFSyllables(pinyin);
    if (!db || parts.count == 0 || parts.count > 8 || limit == 0) return @[];

    NSString *key = [parts componentsJoinedByString:@"'"];
    NSString *table = [NSString stringWithFormat:@"tbl_%lu_%@",
                       (unsigned long)parts.count,
                       [[parts.firstObject substringToIndex:1] lowercaseString]];
    NSString *sql = [NSString stringWithFormat:
        @"SELECT value FROM \"%@\" WHERE key=?1 ORDER BY weight DESC LIMIT ?2", table];
    sqlite3_stmt *stmt = NULL;
    if (sqlite3_prepare_v2(db, sql.UTF8String, -1, &stmt, NULL) != SQLITE_OK) return @[];
    sqlite3_bind_text(stmt, 1, key.UTF8String, -1, SQLITE_TRANSIENT);
    sqlite3_bind_int64(stmt, 2, (sqlite3_int64)MIN(limit, (NSUInteger)256));

    NSMutableArray<NSString *> *results = [NSMutableArray array];
    while (sqlite3_step(stmt) == SQLITE_ROW) {
        const unsigned char *value = sqlite3_column_text(stmt, 0);
        if (value) [results addObject:[NSString stringWithUTF8String:(const char *)value]];
    }
    sqlite3_finalize(stmt);
    return results;
}
