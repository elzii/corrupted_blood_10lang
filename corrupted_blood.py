import argparse, os, time, sys, random
GRID_SIZE, DEATH_TIME = 300.0, 15

class Player:
    __slots__ = ['x', 'y', 'state', 'timer', 'old_tx', 'old_ty', 'at_risk']
    def __init__(self, x, y):
        self.x, self.y, self.state, self.timer, self.old_tx, self.old_ty, self.at_risk = x, y, 0, 0, -1, -1, False

def main():
    p = argparse.ArgumentParser()
    p.add_argument('--players', type=int, default=150); p.add_argument('--range', type=float, default=30.0)
    p.add_argument('--interval', type=int, default=3); p.add_argument('--trap', action='store_true')
    p.add_argument('--concentration', choices=['spread', 'condensed'], default='spread')
    args = p.parse_args()

    players = [Player(*(random.uniform(100, 200) if args.concentration == 'condensed' else random.uniform(0, GRID_SIZE) for _ in range(2))) for _ in range(args.players)]
    players[0].state, players[0].timer, range_sq = 1, DEATH_TIME, args.range ** 2
    sys.stdout.write("\033[?25l\033[2J"); last_cols, last_lines, ticks = 0, 0, 0

    try:
        while True:
            try: cols, lines = os.get_terminal_size()
            except: cols, lines = 80, 24
            if cols != last_cols or lines != last_lines:
                sys.stdout.write("\033[2J"); last_cols, last_lines = cols, lines
                for pl in players: pl.old_tx, pl.old_ty = -1, -1

            move, spread = ticks % 5 == 0, ticks > 0 and ticks % (args.interval * 5) == 0
            for pl in players:
                if pl.state != 2:
                    if move:
                        pl.x += random.uniform(-3, 3); pl.y += random.uniform(-3, 3)
                        if args.trap: pl.x, pl.y = max(0, min(pl.x, GRID_SIZE-1)), max(0, min(pl.y, GRID_SIZE-1))
                    if pl.state == 1:
                        pl.timer -= 1; pl.state = 2 if pl.timer <= 0 else 1
                pl.at_risk = False

            for i, p1 in enumerate(players):
                if p1.state == 0:
                    for p2 in players:
                        if p2.state != 0 and (p1.x - p2.x)**2 + (p1.y - p2.y)**2 <= range_sq:
                            p1.at_risk = True; 
                            if spread: p1.state, p1.timer = 1, DEATH_TIME
                            break

            out, uip, uia, uii, uid, ginf, esc = [], 0, 0, 0, 0, 0, 0
            for pl in players:
                if pl.state == 1: ginf += 1
                if pl.x < 0 or pl.x >= GRID_SIZE or pl.y < 0 or pl.y >= GRID_SIZE:
                    if pl.state == 0: esc += 1
                else:
                    uip += 1; tx, ty = int((pl.x / GRID_SIZE) * cols), int((pl.y / GRID_SIZE) * lines)
                    if 0 <= tx < cols and 0 <= ty < lines:
                        if pl.old_tx != -1 and (pl.old_tx != tx or pl.old_ty != ty): out.append(f"\033[{pl.old_ty+1};{pl.old_tx+1}H ")
                        if pl.state == 0: uia += 1; char = "\033[35mO\033[0m" if pl.at_risk else "\033[32mO\033[0m"
                        elif pl.state == 1: uii += 1; char = "\033[33m*\033[0m"
                        else: uid += 1; char = "\033[31mX\033[0m"
                        out.append(f"\033[{ty+1};{tx+1}H{char}"); pl.old_tx, pl.old_ty = tx, ty
                    else:
                        if pl.state == 0: uia += 1
                        elif pl.state == 1: uii += 1
                        else: uid += 1
                        if pl.old_tx != -1: out.append(f"\033[{pl.old_ty+1};{pl.old_tx+1}H "); pl.old_tx, pl.old_ty = -1, -1

            pl_str = f"\033[47;30m PLAYERS {args.players} \033[0m \033[47;30m RANGE {int(args.range)} \033[0m \033[47;30m INTERVAL {args.interval} \033[0m \033[47;30m CONCENTRATION {args.concentration.upper()} \033[0m" + (" \033[47;30m TRAP \033[0m" if args.trap else "")
            vis = f" PLAYERS: {uip}  ALIVE: {uia}  INFECTED: {uii}  DEAD: {uid} " if args.trap else f" PLAYERS: {uip}  ALIVE: {uia}  INFECTED: {uii}  DEAD: {uid}  ESCAPED: {esc} "
            pr_str = f"\033[46;30m PLAYERS: {uip} \033[0m\033[42;30m ALIVE: {uia} \033[0m\033[43;30m INFECTED: {uii} \033[0m\033[41;30m DEAD: {uid} \033[0m" + ("" if args.trap else f"\033[44;30m ESCAPED: {esc} \033[0m")
            
            out.append(f"\033[{lines};1H{pl_str}\033[{lines};{cols-len(vis)+1}H{pr_str}")
            sys.stdout.write("".join(out)); sys.stdout.flush()

            if ginf == 0 and spread: break
            ticks += 1; time.sleep(0.2)
    except KeyboardInterrupt: pass
    finally: sys.stdout.write("\033[?25h\n")
if __name__ == "__main__": main()
