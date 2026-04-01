import { parseArgs } from "util";
const GRID_SIZE = 300.0, DEATH_TIME = 15;
const { values } = parseArgs({
  args: Bun.argv, strict: false,
  options: { players: { type: "string", default: "150" }, range: { type: "string", default: "30.0" }, interval: { type: "string", default: "3" }, trap: { type: "boolean", default: false }, concentration: { type: "string", default: "spread" } }
});
const P = parseInt(values.players as string), R = parseFloat(values.range as string), I = parseInt(values.interval as string), R_SQ = R * R;

class Player {
    x: number; y: number; state = 0; timer = 0; old_tx = -1; old_ty = -1; risk = false;
    constructor(x: number, y: number) { this.x = x; this.y = y; }
}
const players: Player[] = Array.from({ length: P }, () => values.concentration === "condensed" ? new Player(100 + Math.random() * 100, 100 + Math.random() * 100) : new Player(Math.random() * GRID_SIZE, Math.random() * GRID_SIZE));
players[0].state = 1; players[0].timer = DEATH_TIME;

let last_cols = 0, last_lines = 0, ticks = 0;
process.stdout.write("\x1b[?25l\x1b[2J"); process.on("SIGINT", () => { process.stdout.write("\x1b[?25h\n"); process.exit(0); });

function loop() {
    const cols = process.stdout.columns || 80, lines = process.stdout.rows || 24;
    if (cols !== last_cols || lines !== last_lines) { process.stdout.write("\x1b[2J"); last_cols = cols; last_lines = lines; for (let p of players) p.old_tx = p.old_tx = -1; }

    const move = ticks % 5 === 0, spread = ticks > 0 && ticks % (I * 5) === 0;
    for (let p of players) {
        if (p.state !== 2) {
            if (move) {
                p.x += (Math.random() * 6) - 3; p.y += (Math.random() * 6) - 3;
                if (values.trap) { p.x = Math.max(0, Math.min(p.x, GRID_SIZE - 1)); p.y = Math.max(0, Math.min(p.y, GRID_SIZE - 1)); }
            }
            if (p.state === 1 && --p.timer <= 0) p.state = 2;
        }
        p.risk = false;
    }

    for (let i = 0; i < P; i++) {
        if (players[i].state === 0) {
            for (let j = 0; j < P; j++) {
                if (players[j].state !== 0 && (players[i].x-players[j].x)**2 + (players[i].y-players[j].y)**2 <= R_SQ) {
                    players[i].risk = true; if (spread) { players[i].state = 1; players[i].timer = DEATH_TIME; } break;
                }
            }
        }
    }

    let out = "", uip=0, uia=0, uii=0, uid=0, ginf=0, esc=0;
    for (let p of players) {
        if (p.state === 1) ginf++;
        if (p.x < 0 || p.x >= GRID_SIZE || p.y < 0 || p.y >= GRID_SIZE) {
            if (p.state === 0) esc++;
        } else {
            uip++; const tx = Math.floor((p.x / GRID_SIZE) * cols), ty = Math.floor((p.y / GRID_SIZE) * lines);
            if (tx >= 0 && tx < cols && ty >= 0 && ty < lines) {
                if (p.old_tx !== -1 && (p.old_tx !== tx || p.old_ty !== ty)) out += `\x1b[${p.old_ty + 1};${p.old_tx + 1}H `;
                let c = "";
                if (p.state === 0) { uia++; c = p.risk ? "\x1b[35mO\x1b[0m" : "\x1b[32mO\x1b[0m"; }
                else if (p.state === 1) { uii++; c = "\x1b[33m*\x1b[0m"; } else { uid++; c = "\x1b[31mX\x1b[0m"; }
                out += `\x1b[${ty + 1};${tx + 1}H${c}`; p.old_tx = tx; p.old_ty = ty;
            } else {
                if (p.state === 0) uia++; else if (p.state === 1) uii++; else uid++;
                if (p.old_tx !== -1) { out += `\x1b[${p.old_ty + 1};${p.old_tx + 1}H `; p.old_tx = p.old_ty = -1; }
            }
        }
    }

    let pl = `\x1b[47;30m PLAYERS ${P} \x1b[0m \x1b[47;30m RANGE ${R} \x1b[0m \x1b[47;30m INTERVAL ${I} \x1b[0m \x1b[47;30m CONCENTRATION ${(values.concentration as string).toUpperCase()} \x1b[0m` + (values.trap ? ` \x1b[47;30m TRAP \x1b[0m` : ``);
    let vis = values.trap ? ` PLAYERS: ${uip}  ALIVE: ${uia}  INFECTED: ${uii}  DEAD: ${uid} ` : ` PLAYERS: ${uip}  ALIVE: ${uia}  INFECTED: ${uii}  DEAD: ${uid}  ESCAPED: ${esc} `;
    let pr = `\x1b[46;30m PLAYERS: ${uip} \x1b[0m\x1b[42;30m ALIVE: ${uia} \x1b[0m\x1b[43;30m INFECTED: ${uii} \x1b[0m\x1b[41;30m DEAD: ${uid} \x1b[0m` + (values.trap ? `` : `\x1b[44;30m ESCAPED: ${esc} \x1b[0m`);
    
    out += `\x1b[${lines};1H${pl}\x1b[${lines};${cols - vis.length + 1}H${pr}`;
    process.stdout.write(out);
    if (ginf === 0 && spread) { process.stdout.write("\x1b[?25h\n"); process.exit(0); }
    ticks++; setTimeout(loop, 200);
}
loop();
