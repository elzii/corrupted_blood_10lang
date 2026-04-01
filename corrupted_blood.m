#import <Foundation/Foundation.h>
#import <sys/ioctl.h>
#import <unistd.h>

#define GRID 300.0
#define DEATH_TIME 15
typedef NS_ENUM(NSInteger, State) { Healthy, Infected, Dead };
@interface Player : NSObject @property double x, y; @property State state; @property int timer, old_tx, old_ty; @property BOOL risk; @end
@implementation Player @end

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        int P = 150, I = 3; double R = 30.0; BOOL cond = NO, trap = NO;
        NSArray *args = [[NSProcessInfo processInfo] arguments];
        for (NSUInteger i = 1; i < args.count; i++) {
            NSString *a = args[i];
            if ([a isEqualToString:@"--players"] && i+1 < args.count) P = [args[++i] intValue];
            else if ([a isEqualToString:@"--range"] && i+1 < args.count) R = [args[++i] doubleValue];
            else if ([a isEqualToString:@"--interval"] && i+1 < args.count) I = [args[++i] intValue];
            else if ([a isEqualToString:@"--trap"]) trap = YES;
            else if ([a isEqualToString:@"--concentration"] && i+1 < args.count) cond = [args[++i] isEqualToString:@"condensed"];
        }

        NSMutableArray<Player *> *players = [NSMutableArray arrayWithCapacity:P];
        for (int i = 0; i < P; i++) {
            Player *p = [[Player alloc] init];
            p.x = cond ? 100 + arc4random_uniform(100) : (arc4random() % (int)GRID); p.y = cond ? 100 + arc4random_uniform(100) : (arc4random() % (int)GRID);
            p.state = Healthy; p.old_tx = -1; p.old_ty = -1; [players addObject:p];
        }
        players[0].state = Infected; players[0].timer = DEATH_TIME; double r_sq = R * R;
        int last_c = 0, last_l = 0, ticks = 0; printf("\033[?25l\033[2J");

        while (YES) {
            struct winsize w; ioctl(STDOUT_FILENO, TIOCGWINSZ, &w); int cols = w.ws_col, lines = w.ws_row;
            if (cols != last_c || lines != last_l) { printf("\033[2J"); last_c = cols; last_l = lines; for (Player *p in players) p.old_tx = p.old_ty = -1; }

            BOOL move = (ticks % 5 == 0), spread = (ticks > 0 && ticks % (I * 5) == 0);
            for (Player *p in players) {
                if (p.state != Dead) {
                    if (move) { p.x += (arc4random_uniform(7)) - 3; p.y += (arc4random_uniform(7)) - 3;
                        if (trap) { p.x = MAX(0, MIN(p.x, GRID-1)); p.y = MAX(0, MIN(p.y, GRID-1)); } }
                    if (p.state == Infected && --p.timer <= 0) p.state = Dead;
                }
                p.risk = NO;
            }

            for (int i=0; i<P; i++) {
                if (players[i].state == Healthy) {
                    for (int j=0; j<P; j++) {
                        if (players[j].state != Healthy && (players[i].x-players[j].x)*(players[i].x-players[j].x) + (players[i].y-players[j].y)*(players[i].y-players[j].y) <= r_sq) {
                            players[i].risk = YES; if (spread) { players[i].state = Infected; players[i].timer = DEATH_TIME; } break;
                        }
                    }
                }
            }

            NSMutableString *out = [NSMutableString string]; int uip=0, uia=0, uii=0, uid=0, ginf=0, esc=0;
            for (Player *p in players) {
                if (p.state == Infected) ginf++;
                if (p.x < 0 || p.x >= GRID || p.y < 0 || p.y >= GRID) { if (p.state == Healthy) esc++; } else {
                    uip++; int tx = (int)((p.x / GRID) * cols), ty = (int)((p.y / GRID) * lines);
                    if (tx >= 0 && tx < cols && ty >= 0 && ty < lines) {
                        if (p.old_tx != -1 && (p.old_tx != tx || p.old_ty != ty)) [out appendFormat:@"\033[%d;%dH ", p.old_ty+1, p.old_tx+1];
                        if (p.state == Healthy) { uia++; [out appendFormat:@"\033[%d;%dH%@", ty+1, tx+1, p.risk ? @"\033[35mO\033[0m" : @"\033[32mO\033[0m"]; }
                        else if (p.state == Infected) { uii++; [out appendFormat:@"\033[%d;%dH\033[33m*\033[0m", ty+1, tx+1]; }
                        else { uid++; [out appendFormat:@"\033[%d;%dH\033[31mX\033[0m", ty+1, tx+1]; }
                        p.old_tx = tx; p.old_ty = ty;
                    } else {
                        if (p.state == Healthy) uia++; else if (p.state == Infected) uii++; else uid++;
                        if (p.old_tx != -1) { [out appendFormat:@"\033[%d;%dH ", p.old_ty+1, p.old_tx+1]; p.old_tx = p.old_ty = -1; }
                    }
                }
            }

            NSString *pl = [NSString stringWithFormat:@"\033[47;30m PLAYERS %d \033[0m \033[47;30m RANGE %.0f \033[0m \033[47;30m INTERVAL %d \033[0m \033[47;30m CONCENTRATION %@ \033[0m%@", P, R, I, cond ? @"CONDENSED" : @"SPREAD", trap ? @" \033[47;30m TRAP \033[0m" : @""];
            NSString *vis = trap ? [NSString stringWithFormat:@" PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d ", uip, uia, uii, uid] : [NSString stringWithFormat:@" PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d  ESCAPED: %d ", uip, uia, uii, uid, esc];
            NSString *pr = trap ? [NSString stringWithFormat:@"\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m", uip, uia, uii, uid] : [NSString stringWithFormat:@"\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m\033[44;30m ESCAPED: %d \033[0m", uip, uia, uii, uid, esc];

            [out appendFormat:@"\033[%d;1H%@\033[%d;%dH%@", lines, pl, lines, cols - (int)vis.length + 1, pr];
            printf("%s", [out UTF8String]); fflush(stdout);
            if (ginf == 0 && spread) break; ticks++; usleep(200000);
        }
        printf("\033[?25h\n");
    }
    return 0;
}
