package main

import (
	"bytes"
	"flag"
	"fmt"
	"math/rand"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"time"
)

const GridSize = 300.0
const DeathTime = 15

type State int
const ( Healthy State = iota; Infected; Dead )

type Player struct { x, y float64; state State; timer int }

func getTermSize() (int, int) {
	cmd := exec.Command("stty", "size")
	cmd.Stdin = os.Stdin
	out, err := cmd.Output()
	if err != nil { return 80, 24 }
	parts := strings.Split(strings.TrimSpace(string(out)), " ")
	lines, _ := strconv.Atoi(parts[0])
	cols, _ := strconv.Atoi(parts[1])
	return cols, lines
}

func main() {
	playersPtr := flag.Int("players", 150, "")
	rangePtr := flag.Float64("range", 30.0, "")
	concPtr := flag.String("concentration", "spread", "")
	intervalPtr := flag.Int("interval", 3, "")
	trapPtr := flag.Bool("trap", false, "")
	flag.Parse()

	rand.Seed(time.Now().UnixNano())
	players := make([]*Player, *playersPtr)

	for i := range players {
		players[i] = &Player{state: Healthy, timer: 0}
		if *concPtr == "condensed" {
			players[i].x = 100.0 + rand.Float64()*100.0; players[i].y = 100.0 + rand.Float64()*100.0
		} else {
			players[i].x = rand.Float64() * GridSize; players[i].y = rand.Float64() * GridSize
		}
	}
	players[0].state = Infected; players[0].timer = DeathTime
	rangeSq := (*rangePtr) * (*rangePtr)

	fmt.Print("\033[?25l")
	defer fmt.Print("\033[?25h\n")

	ticks := 0
	for {
		cols, lines := getTermSize()
		moveTurn, spreadTurn := (ticks%5) == 0, ticks > 0 && (ticks%(*intervalPtr*5)) == 0

		for _, p := range players {
			if p.state != Dead {
				if moveTurn {
					p.x += (rand.Float64() * 6) - 3; p.y += (rand.Float64() * 6) - 3
					if *trapPtr {
						if p.x < 0 { p.x = 0 }; if p.x >= GridSize { p.x = GridSize - 1 }
						if p.y < 0 { p.y = 0 }; if p.y >= GridSize { p.y = GridSize - 1 }
					}
				}
				if p.state == Infected { p.timer--; if p.timer <= 0 { p.state = Dead } }
			}
		}

		if spreadTurn {
			for _, target := range players {
				if target.state == Healthy {
					for _, source := range players {
						if source.state != Healthy {
							dx, dy := target.x-source.x, target.y-source.y
							if (dx*dx)+(dy*dy) <= rangeSq { target.state = Infected; target.timer = DeathTime; break }
						}
					}
				}
			}
		}

		uip, uia, uii, uid, ginf, esc := 0, 0, 0, 0, 0, 0
		for _, p := range players {
			if p.state == Infected { ginf++ }
			if p.x < 0 || p.x >= GridSize || p.y < 0 || p.y >= GridSize {
				if p.state == Healthy { esc++ }
			} else {
				uip++
				switch p.state { case Healthy: uia++; case Infected: uii++; case Dead: uid++ }
			}
		}
		if ginf == 0 && spreadTurn { break }

		grid, colors := make([][]rune, lines), make([][]rune, lines)
		for i := range grid {
			grid[i] = bytes.Runes(bytes.Repeat([]byte(" "), cols))
			colors[i] = bytes.Runes(bytes.Repeat([]byte(" "), cols))
		}

		for _, p := range players {
			tx, ty := int((p.x/GridSize)*float64(cols)), int((p.y/GridSize)*float64(lines))
			if tx >= 0 && tx < cols && ty >= 0 && ty < lines {
				if p.state == Healthy {
					atRisk := false
					for _, source := range players {
						if source.state != Healthy && (p.x-source.x)*(p.x-source.x)+(p.y-source.y)*(p.y-source.y) <= rangeSq { atRisk = true; break }
					}
					grid[ty][tx] = 'O'; if atRisk { colors[ty][tx] = 'M' } else { colors[ty][tx] = 'G' }
				} else if p.state == Infected { grid[ty][tx] = '*'; colors[ty][tx] = 'Y' } else if p.state == Dead { grid[ty][tx] = 'X'; colors[ty][tx] = 'R' }
			}
		}

		var buf bytes.Buffer
		buf.WriteString("\033[H")
		for y := 0; y < lines; y++ {
			for x := 0; x < cols; x++ {
				c, col := grid[y][x], colors[y][x]
				switch col {
				case 'G': buf.WriteString("\033[32m" + string(c) + "\033[0m")
				case 'Y': buf.WriteString("\033[33m" + string(c) + "\033[0m")
				case 'R': buf.WriteString("\033[31m" + string(c) + "\033[0m")
				case 'M': buf.WriteString("\033[35m" + string(c) + "\033[0m")
				default: buf.WriteRune(c)
				}
			}
			if y < lines-1 { buf.WriteString("\n") }
		}

		concStr := strings.ToUpper(*concPtr)
		trapStr := ""
		if *trapPtr { trapStr = " \033[47;30m TRAP \033[0m" }
		pillL := fmt.Sprintf("\033[47;30m PLAYERS %d \033[0m \033[47;30m RANGE %.0f \033[0m \033[47;30m INTERVAL %d \033[0m \033[47;30m CONCENTRATION %s \033[0m%s", *playersPtr, *rangePtr, *intervalPtr, concStr, trapStr)
		
		vis := fmt.Sprintf(" PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d ", uip, uia, uii, uid)
		pillR := fmt.Sprintf("\033[46;30m PLAYERS: %d \033[0m\033[42;30m ALIVE: %d \033[0m\033[43;30m INFECTED: %d \033[0m\033[41;30m DEAD: %d \033[0m", uip, uia, uii, uid)
		if !*trapPtr {
			vis = fmt.Sprintf(" PLAYERS: %d  ALIVE: %d  INFECTED: %d  DEAD: %d  ESCAPED: %d ", uip, uia, uii, uid, esc)
			pillR += fmt.Sprintf("\033[44;30m ESCAPED: %d \033[0m", esc)
		}

		buf.WriteString(fmt.Sprintf("\033[%d;1H%s\033[%d;%dH%s", lines, pillL, lines, cols-len(vis)+1, pillR))
		fmt.Print(buf.String())
		ticks++; time.Sleep(200 * time.Millisecond)
	}
}