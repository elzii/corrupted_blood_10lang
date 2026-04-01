#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <time.h>
#include <math.h>
#include <unistd.h>
#include <sys/ioctl.h>

#define GRID_SIZE 300.0
#define DEATH_TIME 15 

typedef enum { HEALTHY, INFECTED, DEAD } State;
typedef struct { double x, y; State state; int timer; } Player;

void get_term_size(int *cols, int *lines) {
    struct winsize w; ioctl(STDOUT_FILENO, TIOCGWINSZ, &w);
    *cols = w.ws_col; *lines = w.ws_row;
}

int main(int argc, char *argv[]) {
    int num_players = 150, interval = 3; double range = 30.0;
    bool condensed = false, trap = false;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--players") == 0 && i + 1 < argc) num_players = atoi(argv[++i]);
        else if (strcmp(argv[i], "--range") == 0 && i + 1 < argc) range = atof(argv[++i]);
        else if (strcmp(argv[i], "--interval") == 0 && i + 1 < argc) interval = atoi(argv[++i]);
        else if (strcmp(argv[i], "--trap") == 0) trap = true;
        else if (strcmp(argv[i], "--concentration") == 0 && i + 1 < argc) condensed = (strcmp(argv[++i], "condensed") == 0);
    }

    srand(time(NULL));
    Player *p = malloc(num_players * sizeof(Player));
    for (int i = 0; i < num_players; i++) {
        p[i].x = condensed ? 100.0 + (rand() % 100) : rand() % (int)GRID_SIZE;
        p[i].y = condensed ? 100.0 + (rand() % 100) : rand() % (int)GRID_SIZE;
        p[i].state = HEALTHY; p[i].timer = 0;
    }
    p[0].state = INFECTED; p[0].timer = DEATH_TIME;

    int cols, lines, ticks = 0; double range_sq = range * range; bool running = true;
    printf("\033[?25l"); 

    while (running) {
        get_term_size(&cols, &lines);
        bool move = (ticks % 5 == 0), spread = (ticks > 0 && ticks % (interval * 5) == 0);

        for (int i = 0; i < num_players; i++) {
            if (p[i].state != DEAD) {
                if (move) {
                    p[i].x += (rand() % 7) - 3; p[i].y += (rand() % 7) - 3;
                    if (trap) {
                        if (p[i].x < 0) p[i].x = 0; if (p[i].x >= GRID_SIZE) p[i].x = GRID_SIZE - 1;
                        if (p[i].y < 0) p[i].y = 0; if (p[i].y >= GRID_SIZE) p[i].y = GRID_SIZE - 1;
                    }
                }
                if (p[i].state == INFECTED && --p[i].timer <= 0) p[i].state = DEAD;
            }
        }

        if (spread) {
            for (int i = 0; i < num_players; i++) {
                if (p[i].state == HEALTHY) {
                    for (int j = 0; j < num_players; j++) {
                        if (p[j].state != HEALTHY && (p[i].x-p[j].x)*(p[i].x-p[j].x) + (p[i].y-p[j].y)*(p[i].y-p[j].y) <= range_sq) {
                            p[i].state = INFECTED; p[i].timer = DEATH_TIME; break;
                        }
                    }
                }
            }
        }

        int uip=0, uia=0, uii=0, uid=0, ginf=0, esc=0;
        for (int i = 0; i < num_players; i++) {
            if (p[i].state == INFECTED) ginf++;
            if (p[i].x < 0 || p[i].x >= GRID_SIZE || p[i].y < 0 || p[i].y >= GRID_SIZE) {
                if (p[i].state == HEALTHY) esc++;
            } else {
                uip++;
                if (p[i].state == HEALTHY) uia++; else if (p[i].state == INFECTED) uii++; else uid++;
            }
        }
        if (ginf == 0 && spread) running = false;

        char *buf = malloc(cols * lines + 1), *col = malloc(cols * lines + 1);
        memset(buf, ' ', cols * lines); memset(col, ' ', cols * lines); buf[cols * lines] = '\0';

        for (int i = 0; i < num_players; i++) {
            int tx = (int)((p[i].x / GRID_SIZE) * cols), ty = (int)((p[i].y / GRID_SIZE) * lines);
            if (tx >= 0 && tx < cols && ty >= 0 && ty < lines) {
                int idx = ty * cols + tx;
                if (p[i].state == HEALTHY) {
                    bool risk = false;
                    for (int j = 0; j < num_players; j++) {
                        if (p[j].state != HEALTHY && (p[i].x-p[j].x)*(p[i].x-p[j].x) + (p[i].y-p[j].y)*(p[i].y-p[j].y) <= range_sq) { risk = true; break; }
                    }
                    buf[idx] = 'O'; col[idx] = risk ? 'M' : 'G';
                }
                else if (p[i].state == INFECTED) { buf[idx] = '*'; col[idx] = 'Y'; }
                else if (p[i].state == DEAD) { buf[idx] = 'X'; col[idx] = 'R'; }
            }
        }

        printf("\033[H");
        for(int y=0; y<lines; y++) {
            for(int x=0; x<cols; x++) {
                char c = buf[y*cols+x], cl = col[y*cols+x];
                if (cl == 'G') printf("\033[32m%c\033[0m", c); else if (cl == 'Y') printf("\033[33m%c\033[0m", c);
                else if (cl == 'R') printf("\033[31m%c\033[0m", c); else if (cl == 'M') printf("\033[35m%c\033[0m", c);
                else printf("%c", c);
            }
            if (y < lines - 1) printf("\n");
        }

        char pl[256], pr[256], vis[128];
        snprintf(pl, sizeof(pl), "\033[47;30m PLAYERS %d \033[0m \033[47;30m RANGE %.0f \033[0m \033[47;30m INTERVAL %d \033[0m \033[47;30m CONCENTRATION %s \033[0m%s", 
            num_players, range, interval, condensed ? "CONDENSED" : "SPREAD", trap ? " \033[47;30m TRAP \033[0m" : "");
        int len = trap ? snprintf(vis, sizeof(vis), " PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d ", uip, uia, uii, uid) 
                       : snprintf(vis, sizeof(vis), " PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d  ESCAPED: %d ", uip, uia, uii, uid, esc);
        if (trap) snprintf(pr, sizeof(pr), "\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m", uip, uia, uii, uid);
        else snprintf(pr, sizeof(pr), "\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m\033[44;30m ESCAPED: %d \033[0m", uip, uia, uii, uid, esc);

        printf("\033[%d;1H%s\033[%d;%dH%s", lines, pl, lines, cols - len + 1, pr);
        fflush(stdout); free(buf); free(col);
        ticks++; usleep(200000); 
    }
    printf("\033[?25h\n"); free(p); return 0;
}
