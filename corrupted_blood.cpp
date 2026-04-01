#include <iostream>
#include <vector>
#include <string>
#include <cmath>
#include <random>
#include <unistd.h>
#include <sys/ioctl.h>

const double GRID_SIZE = 300.0; const int DEATH_TIME = 15;
enum State { HEALTHY, INFECTED, DEAD };
struct Player { double x, y; State state; int timer, old_tx = -1, old_ty = -1; bool at_risk = false; };

void get_term_size(int &cols, int &lines) {
    struct winsize w; ioctl(STDOUT_FILENO, TIOCGWINSZ, &w); cols = w.ws_col; lines = w.ws_row;
}

int main(int argc, char* argv[]) {
    int num_players = 150, interval = 3; double range = 30.0;
    bool condensed = false, trap = false;

    for (int i = 1; i < argc; i++) {
        std::string a = argv[i];
        if (a=="--players" && i+1<argc) num_players = std::stoi(argv[++i]);
        else if (a=="--range" && i+1<argc) range = std::stod(argv[++i]);
        else if (a=="--interval" && i+1<argc) interval = std::stoi(argv[++i]);
        else if (a=="--trap") trap = true;
        else if (a=="--concentration" && i+1<argc) condensed = (std::string(argv[++i]) == "condensed");
    }

    std::mt19937 rng(std::random_device{}());
    std::uniform_real_distribution<double> dist(0, GRID_SIZE), cond_dist(100, 200), step_dist(-3.0, 3.0);
    std::vector<Player> p(num_players);
    for (auto &pl : p) { pl.x = condensed ? cond_dist(rng) : dist(rng); pl.y = condensed ? cond_dist(rng) : dist(rng); pl.state = HEALTHY; }
    p[0].state = INFECTED; p[0].timer = DEATH_TIME;

    int cols = 0, lines = 0, last_cols = 0, last_lines = 0, ticks = 0; double range_sq = range * range;
    std::cout << "\033[?25l\033[2J";
    
    while (true) {
        get_term_size(cols, lines);
        if (cols != last_cols || lines != last_lines) { std::cout << "\033[2J"; last_cols = cols; last_lines = lines; for (auto &pl : p) { pl.old_tx = -1; pl.old_ty = -1; } }

        bool move = (ticks % 5 == 0), spread = (ticks > 0 && ticks % (interval * 5) == 0);

        for (auto &pl : p) {
            if (pl.state != DEAD) {
                if (move) {
                    pl.x += step_dist(rng); pl.y += step_dist(rng);
                    if (trap) { pl.x = std::clamp(pl.x, 0.0, GRID_SIZE - 1.0); pl.y = std::clamp(pl.y, 0.0, GRID_SIZE - 1.0); }
                }
                if (pl.state == INFECTED && --pl.timer <= 0) pl.state = DEAD;
            }
            pl.at_risk = false;
        }

        for (int i = 0; i < num_players; i++) {
            if (p[i].state == HEALTHY) {
                for (int j = 0; j < num_players; j++) {
                    if (p[j].state != HEALTHY && (p[i].x-p[j].x)*(p[i].x-p[j].x) + (p[i].y-p[j].y)*(p[i].y-p[j].y) <= range_sq) {
                        p[i].at_risk = true; if (spread) { p[i].state = INFECTED; p[i].timer = DEATH_TIME; } break;
                    }
                }
            }
        }

        std::string buf; int uip=0, uia=0, uii=0, uid=0, ginf=0, esc=0;

        for (auto &pl : p) {
            if (pl.state == INFECTED) ginf++;
            if (pl.x < 0 || pl.x >= GRID_SIZE || pl.y < 0 || pl.y >= GRID_SIZE) {
                if (pl.state == HEALTHY) esc++;
            } else {
                uip++;
                int tx = (pl.x / GRID_SIZE) * cols, ty = (pl.y / GRID_SIZE) * lines;
                if (tx >= 0 && tx < cols && ty >= 0 && ty < lines) {
                    if (pl.old_tx != -1 && (pl.old_tx != tx || pl.old_ty != ty)) buf += "\033[" + std::to_string(pl.old_ty+1) + ";" + std::to_string(pl.old_tx+1) + "H ";
                    std::string c;
                    if (pl.state == HEALTHY) { uia++; c = pl.at_risk ? "\033[35mO\033[0m" : "\033[32mO\033[0m"; }
                    else if (pl.state == INFECTED) { uii++; c = "\033[33m*\033[0m"; }
                    else { uid++; c = "\033[31mX\033[0m"; }
                    buf += "\033[" + std::to_string(ty+1) + ";" + std::to_string(tx+1) + "H" + c;
                    pl.old_tx = tx; pl.old_ty = ty;
                } else {
                    if (pl.state == HEALTHY) uia++; else if (pl.state == INFECTED) uii++; else uid++;
                    if (pl.old_tx != -1) { buf += "\033[" + std::to_string(pl.old_ty+1) + ";" + std::to_string(pl.old_tx+1) + "H "; pl.old_tx = -1; pl.old_ty = -1; }
                }
            }
        }

        char pll[256], plr[256], vis[128];
        snprintf(pll, sizeof(pll), "\033[47;30m PLAYERS %d \033[0m \033[47;30m RANGE %.0f \033[0m \033[47;30m INTERVAL %d \033[0m \033[47;30m CONCENTRATION %s \033[0m%s", 
            num_players, range, interval, condensed ? "CONDENSED" : "SPREAD", trap ? " \033[47;30m TRAP \033[0m" : "");
        int len = trap ? snprintf(vis, sizeof(vis), " PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d ", uip, uia, uii, uid)
                       : snprintf(vis, sizeof(vis), " PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d  ESCAPED: %d ", uip, uia, uii, uid, esc);
        if (trap) snprintf(plr, sizeof(plr), "\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m", uip, uia, uii, uid);
        else snprintf(plr, sizeof(plr), "\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m\033[44;30m ESCAPED: %d \033[0m", uip, uia, uii, uid, esc);

        buf += "\033[" + std::to_string(lines) + ";1H" + pll + "\033[" + std::to_string(lines) + ";" + std::to_string(cols - len + 1) + "H" + plr;
        std::cout << buf << std::flush;
        if (ginf == 0 && spread) break;
        ticks++; usleep(200000);
    }
    std::cout << "\033[?25h\n"; return 0;
}
