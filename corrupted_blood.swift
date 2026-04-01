import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

let GRID_SIZE: Double = 300.0, DEATH_TIME = 15; enum State { case healthy, infected, dead }
class Player { var x, y: Double; var state = State.healthy; var timer = 0, old_tx = -1, old_ty = -1; var at_risk = false
    init(x: Double, y: Double) { self.x = x; self.y = y } }

func getTermSize() -> (Int, Int) { var w = winsize(); if ioctl(STDOUT_FILENO, UInt(TIOCGWINSZ), &w) == 0 { return (Int(w.ws_col), Int(w.ws_row)) }; return (80, 24) }

var P = 150, I = 3; var R: Double = 30.0; var trap = false, cond = false; let args = CommandLine.arguments; var idx = 1
while idx < args.count {
    switch args[idx] {
    case "--players": idx+=1; P = Int(args[idx]) ?? 150; case "--range": idx+=1; R = Double(args[idx]) ?? 30.0
    case "--interval": idx+=1; I = Int(args[idx]) ?? 3; case "--trap": trap = true
    case "--concentration": idx+=1; cond = (args[idx] == "condensed")
    default: break
    }; idx += 1
}

var players = [Player]()
for _ in 0..<P { players.append(Player(x: cond ? Double.random(in: 100...200) : Double.random(in: 0..<GRID_SIZE), y: cond ? Double.random(in: 100...200) : Double.random(in: 0..<GRID_SIZE))) }
players[0].state = .infected; players[0].timer = DEATH_TIME; let range_sq = R * R

print("\u{1B}[?25l\u{1B}[2J", terminator: ""); var last_cols = 0, last_lines = 0, ticks = 0
while true {
    let (cols, lines) = getTermSize(); if cols != last_cols || lines != last_lines { print("\u{1B}[2J", terminator: ""); last_cols = cols; last_lines = lines; players.forEach { $0.old_tx = -1; $0.old_ty = -1 } }
    let move = (ticks % 5 == 0), spread = (ticks > 0 && ticks % (I * 5) == 0)

    for p in players {
        if p.state != .dead {
            if move { p.x += Double.random(in: -3...3); p.y += Double.random(in: -3...3); if trap { p.x = min(max(p.x, 0), GRID_SIZE-1); p.y = min(max(p.y, 0), GRID_SIZE-1) } }
            if p.state == .infected { p.timer -= 1; if p.timer <= 0 { p.state = .dead } }
        }
        p.at_risk = false
    }

    for i in 0..<P {
        if players[i].state == .healthy {
            for j in 0..<P where players[j].state != .healthy && (players[i].x-players[j].x)*(players[i].x-players[j].x) + (players[i].y-players[j].y)*(players[i].y-players[j].y) <= range_sq {
                players[i].at_risk = true; if spread { players[i].state = .infected; players[i].timer = DEATH_TIME }; break
            }
        }
    }

    var out = "", uip = 0, uia = 0, uii = 0, uid = 0, ginf = 0, esc = 0
    for p in players {
        if p.state == .infected { ginf += 1 }
        if p.x < 0 || p.x >= GRID_SIZE || p.y < 0 || p.y >= GRID_SIZE { if p.state == .healthy { esc += 1 } } else {
            uip += 1; let tx = Int((p.x / GRID_SIZE) * Double(cols)), ty = Int((p.y / GRID_SIZE) * Double(lines))
            if tx >= 0 && tx < cols && ty >= 0 && ty < lines {
                if p.old_tx != -1 && (p.old_tx != tx || p.old_ty != ty) { out += "\u{1B}[\(p.old_ty+1);\(p.old_tx+1)H " }
                if p.state == .healthy { uia+=1; out += "\u{1B}[\(ty+1);\(tx+1)H" + (p.at_risk ? "\u{1B}[35mO\u{1B}[0m" : "\u{1B}[32mO\u{1B}[0m") }
                else if p.state == .infected { uii+=1; out += "\u{1B}[\(ty+1);\(tx+1)H\u{1B}[33m*\u{1B}[0m" }
                else { uid+=1; out += "\u{1B}[\(ty+1);\(tx+1)H\u{1B}[31mX\u{1B}[0m" }
                p.old_tx = tx; p.old_ty = ty
            } else {
                if p.state == .healthy { uia+=1 } else if p.state == .infected { uii+=1 } else { uid+=1 }
                if p.old_tx != -1 { out += "\u{1B}[\(p.old_ty+1);\(p.old_tx+1)H "; p.old_tx = -1; p.old_ty = -1 }
            }
        }
    }

    let pl = "\u{1B}[47;30m PLAYERS \(P) \u{1B}[0m \u{1B}[47;30m RANGE \(Int(R)) \u{1B}[0m \u{1B}[47;30m INTERVAL \(I) \u{1B}[0m \u{1B}[47;30m CONCENTRATION \(cond ? "CONDENSED" : "SPREAD") \u{1B}[0m\(trap ? " \u{1B}[47;30m TRAP \u{1B}[0m" : "")"
    let vis = trap ? " PLAYERS: \(uip)  ALIVE: \(uia)  INFECTED: \(uii)  DEAD: \(uid) " : " PLAYERS: \(uip)  ALIVE: \(uia)  INFECTED: \(uii)  DEAD: \(uid)  ESCAPED: \(esc) "
    let pr = "\u{1B}[46;30m PLAYERS: \(uip) \u{1B}[0m\u{1B}[42;30m ALIVE: \(uia) \u{1B}[0m\u{1B}[43;30m INFECTED: \(uii) \u{1B}[0m\u{1B}[41;30m DEAD: \(uid) \u{1B}[0m\(trap ? "" : "\u{1B}[44;30m ESCAPED: \(esc) \u{1B}[0m")"
    
    print("\(out)\u{1B}[\(lines);1H\(pl)\u{1B}[\(lines);\(cols-vis.count+1)H\(pr)", terminator: ""); fflush(stdout)
    if ginf == 0 && spread { break }; ticks += 1; Thread.sleep(forTimeInterval: 0.2)
}
print("\u{1B}[?25h\n")
