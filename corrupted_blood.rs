use std::env; use std::io::{self, Write}; use std::process::Command; use std::thread; use std::time::Duration;

const GRID_SIZE: f64 = 300.0; const DEATH_TIME: i32 = 15;
#[derive(Clone, PartialEq)] enum State { Healthy, Infected, Dead }
struct Player { x: f64, y: f64, state: State, timer: i32, old_tx: i32, old_ty: i32, at_risk: bool }
struct Lcg { state: u64 }
impl Lcg {
    fn new() -> Self { Lcg { state: std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_micros() as u64 ^ 0x5555555555555555 } }
    fn next_f(&mut self) -> f64 { self.state = self.state.wrapping_mul(6364136223846793005).wrapping_add(1); (self.state >> 11) as f64 / (1u64 << 53) as f64 }
}

fn get_term_size() -> (i32, i32) {
    if let Ok(o) = Command::new("sh").arg("-c").arg("stty size < /dev/tty").output() {
        let s = String::from_utf8_lossy(&o.stdout);
        let p: Vec<&str> = s.trim().split_whitespace().collect();
        if p.len() == 2 { if let (Ok(r), Ok(c)) = (p[0].parse::<i32>(), p[1].parse::<i32>()) { return (c, r); } }
    }
    (80, 24)
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let (mut num_players, mut range, mut interval, mut condensed, mut trap) = (150, 30.0, 3, false, false);
    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--players" => { i+=1; if i<args.len() { num_players = args[i].parse().unwrap_or(150); } },
            "--range" => { i+=1; if i<args.len() { range = args[i].parse().unwrap_or(30.0); } },
            "--interval" => { i+=1; if i<args.len() { interval = args[i].parse().unwrap_or(3); } },
            "--trap" => trap = true, 
            "--concentration" => { i+=1; if i<args.len() { condensed = args[i] == "condensed"; } },
            _ => {}
        }
        i += 1;
    }

    let mut rng = Lcg::new(); let mut players = Vec::with_capacity(num_players);
    for _ in 0..num_players {
        let (x, y) = if condensed { (100.0 + rng.next_f() * 100.0, 100.0 + rng.next_f() * 100.0) } else { (rng.next_f() * GRID_SIZE, rng.next_f() * GRID_SIZE) };
        players.push(Player { x, y, state: State::Healthy, timer: 0, old_tx: -1, old_ty: -1, at_risk: false });
    }
    players[0].state = State::Infected; players[0].timer = DEATH_TIME;
    let (mut last_cols, mut last_lines, mut ticks, mut cols, mut lines) = (0, 0, 0, 80, 24);
    print!("\x1B[?25l\x1B[2J");

    loop {
        if ticks % 5 == 0 {
            let (c, l) = get_term_size();
            if c != last_cols || l != last_lines { print!("\x1B[2J"); last_cols = c; last_lines = l; cols = c; lines = l; for p in &mut players { p.old_tx = -1; p.old_ty = -1; } }
        }

        let move_turn = ticks % 5 == 0; let spread_turn = ticks > 0 && ticks % (interval * 5) == 0;
        for p in &mut players {
            if p.state != State::Dead {
                if move_turn {
                    p.x += (rng.next_f() * 6.0) - 3.0; p.y += (rng.next_f() * 6.0) - 3.0;
                    if trap { p.x = p.x.clamp(0.0, GRID_SIZE-1.0); p.y = p.y.clamp(0.0, GRID_SIZE-1.0); }
                }
                if p.state == State::Infected { p.timer -= 1; if p.timer <= 0 { p.state = State::Dead; } }
            }
            p.at_risk = false;
        }

        let range_sq = range * range;
        for i in 0..num_players {
            if players[i].state == State::Healthy {
                for j in 0..num_players {
                    if players[j].state != State::Healthy && (players[i].x-players[j].x).powi(2) + (players[i].y-players[j].y).powi(2) <= range_sq {
                        players[i].at_risk = true; if spread_turn { players[i].state = State::Infected; players[i].timer = DEATH_TIME; } break;
                    }
                }
            }
        }

        let mut out = String::new(); let (mut uip, mut uia, mut uii, mut uix, mut ginf, mut esc) = (0,0,0,0,0,0);
        for p in &mut players {
            if p.state == State::Infected { ginf += 1; }
            if p.x < 0.0 || p.x >= GRID_SIZE || p.y < 0.0 || p.y >= GRID_SIZE {
                if p.state == State::Healthy { esc += 1; }
            } else {
                uip += 1; let tx = ((p.x / GRID_SIZE) * cols as f64) as i32; let ty = ((p.y / GRID_SIZE) * lines as f64) as i32;
                if tx >= 0 && tx < cols && ty >= 0 && ty < lines {
                    if p.old_tx != -1 && (p.old_tx != tx || p.old_ty != ty) { out.push_str(&format!("\x1B[{};{}H ", p.old_ty+1, p.old_tx+1)); }
                    match p.state {
                        State::Healthy => { uia+=1; out.push_str(&format!("\x1B[{};{}H{}", ty+1, tx+1, if p.at_risk {"\x1B[35mO\x1B[0m"} else {"\x1B[32mO\x1B[0m"})); }
                        State::Infected => { uii+=1; out.push_str(&format!("\x1B[{};{}H\x1B[33m*\x1B[0m", ty+1, tx+1)); }
                        State::Dead => { uix+=1; out.push_str(&format!("\x1B[{};{}H\x1B[31mX\x1B[0m", ty+1, tx+1)); }
                    }
                    p.old_tx = tx; p.old_ty = ty;
                } else {
                    match p.state { State::Healthy => uia+=1, State::Infected => uii+=1, State::Dead => uix+=1 }
                    if p.old_tx != -1 { out.push_str(&format!("\x1B[{};{}H ", p.old_ty+1, p.old_tx+1)); p.old_tx = -1; p.old_ty = -1; }
                }
            }
        }

        let conc_s = if condensed { "CONDENSED" } else { "SPREAD" };
        let trap_s = if trap { " \x1B[47;30m TRAP \x1B[0m" } else { "" };
        let pl = format!("\x1B[47;30m PLAYERS {} \x1B[0m \x1B[47;30m RANGE {} \x1B[0m \x1B[47;30m INTERVAL {} \x1B[0m \x1B[47;30m CONCENTRATION {} \x1B[0m{}", num_players, range, interval, conc_s, trap_s);
        
        let vis = if trap { format!(" PLAYERS: {}  ALIVE: {}  INFECTED: {}  DEAD: {} ", uip, uia, uii, uix) } else { format!(" PLAYERS: {}  ALIVE: {}  INFECTED: {}  DEAD: {}  ESCAPED: {} ", uip, uia, uii, uix, esc) };
        let mut pr = format!("\x1B[46;30m PLAYERS: {} \x1B[0m\x1B[42;30m ALIVE: {} \x1B[0m\x1B[43;30m INFECTED: {} \x1B[0m\x1B[41;30m DEAD: {} \x1B[0m", uip, uia, uii, uix);
        if !trap { pr.push_str(&format!("\x1B[44;30m ESCAPED: {} \x1B[0m", esc)); }

        out.push_str(&format!("\x1B[{};1H{}\x1B[{};{}H{}", lines, pl, lines, cols - vis.chars().count() as i32 + 1, pr));
        print!("{}", out); io::stdout().flush().unwrap();
        
        if ginf == 0 && spread_turn { break; }
        ticks += 1; thread::sleep(Duration::from_millis(200));
    }
    print!("\x1B[?25h\n");
}
