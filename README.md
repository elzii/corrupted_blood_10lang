# 🦠 Corrupted Blood TUI Simulation(s)

Coding exercise to implement the *"Corrupted Blood"* debuff from 
World of Warcraft as a TUI simulation for 10 different languages, 
as well as exploring some single-file bytecompilations for 
BunJS & Python via Nuitka.


## 🚀 Getting Started 

**Note:** `make nuitka` is only tested on macOS so far, but should work for all platforms.



### Makefile
```mk
.PHONY: all c golang bash cpp rust python bun swift objc perl nuitka clean tidy

all: c golang bash cpp rust python bun swift objc perl tidy

# === Compiled Systems ===

c:
	@echo "==> [C99] Compiling..."
	gcc -std=c99 -O3 -o corrupted_blood_c corrupted_blood.c -lm
	@echo "    Run: ./corrupted_blood_c\n"

cpp:
	@echo "==> [C++] Compiling..."
	g++ -std=c++17 -O3 -o corrupted_blood_cpp corrupted_blood.cpp
	@echo "    Run: ./corrupted_blood_cpp\n"

rust:
	@echo "==> [Rust] Compiling..."
	rustc -C opt-level=3 corrupted_blood.rs -o corrupted_blood_rust
	@echo "    Run: ./corrupted_blood_rust\n"

swift:
	@echo "==> [Swift] Compiling..."
	swiftc -O corrupted_blood.swift -o corrupted_blood_swift
	@echo "    Run: ./corrupted_blood_swift\n"

objc:
	@echo "==> [Objective-C] Compiling..."
	clang -O3 -framework Foundation -fobjc-arc corrupted_blood.m -o corrupted_blood_objc
	@echo "    Run: ./corrupted_blood_objc\n"

golang:
	@echo "==> [Golang] Compiling..."
	env GO111MODULE=on go mod init corrupted_blood_go 2>/dev/null || true
	env GO111MODULE=on go mod tidy
	env GO111MODULE=on CGO_ENABLED=0 go build -ldflags="-s -w" -o corrupted_blood_go .
	@echo "    Run: ./corrupted_blood_go\n"

# === Interpreted / JIT Systems ===

bun:
	@echo "==> [Bun] Compiling to standalone executable..."
	bun build --compile corrupted_blood.ts --outfile corrupted_blood_bun
	@echo "    Run: ./corrupted_blood_bun\n"

python:
	@echo "==> [Python] Preparing..."
	chmod +x corrupted_blood.py
	@echo "    Run: python3 corrupted_blood.py corrupted_blood_py\n"

perl:
	@echo "==> [Perl] Preparing..."
	chmod +x corrupted_blood.pl
	@echo "    Run: ./corrupted_blood.pl\n"

bash:
	@echo "==> [Bash] Preparing..."
	chmod +x corrupted_blood.sh
	@echo "    Run: ./corrupted_blood.sh\n"

# === Bytecompiling / Other Systems === 
nuitka:
	@echo "==> [Python/Nuitka] Translating to C and compiling with Clang..."
	@echo "    (This will take a minute. It is building a completely standalone payload.)"
	/opt/homebrew/bin/nuitka \
		--standalone \
		--onefile \
		--lto=auto \
		--output-filename=corrupted_blood_nuitka \
		corrupted_blood.py
	@echo "==> Cleaning up Nuitka build and distribution artifacts..."
	rm -rf corrupted_blood.build corrupted_blood.dist corrupted_blood.onefile-build
	@echo "==> Done. Run with: ./corrupted_blood_nuitka\n"

# === Cleanup ===
clean:
	@echo "==> Cleaning up build artifacts..."
	rm -fv corrupted_blood_c corrupted_blood_cpp corrupted_blood_rust corrupted_blood_swift corrupted_blood_objc corrupted_blood_go corrupted_blood_bun corrupted_blood_nuitka
	rm -rfv corrupted_blood.build corrupted_blood.dist corrupted_blood.onefile-build
	rm -fv go.mod go.sum
	rm -rfv *.bun-build
	@echo "==> Clean complete."

# == Tidy ===
tidy:
	@echo "Removing artifacts..."
	rm -rfv ./*.bun-build
```



### Output
```sh
❯ make

==> [C99] Compiling...
gcc -std=c99 -O3 -o corrupted_blood_c corrupted_blood.c -lm
    Run: ./corrupted_blood_c

==> [Golang] Compiling...
env GO111MODULE=on go mod init corrupted_blood_go 2>/dev/null || true
env GO111MODULE=on go mod tidy
env GO111MODULE=on CGO_ENABLED=0 go build -ldflags="-s -w" -o corrupted_blood_go .
    Run: ./corrupted_blood_go

==> [Bash] Preparing...
chmod +x corrupted_blood.sh
    Run: ./corrupted_blood.sh

==> [C++] Compiling...
g++ -std=c++17 -O3 -o corrupted_blood_cpp corrupted_blood.cpp
    Run: ./corrupted_blood_cpp

==> [Rust] Compiling...
rustc -C opt-level=3 corrupted_blood.rs -o corrupted_blood_rust
    Run: ./corrupted_blood_rust

==> [Python] Preparing...
chmod +x corrupted_blood.py
    Run: python3 corrupted_blood.py corrupted_blood_py

==> [Bun] Compiling to standalone executable...
bun build --compile corrupted_blood.ts --outfile corrupted_blood_bun
  [25ms]  bundle  1 modules
 [150ms] compile  corrupted_blood_bun
    Run: ./corrupted_blood_bun

==> [Swift] Compiling...
swiftc -O corrupted_blood.swift -o corrupted_blood_swift
    Run: ./corrupted_blood_swift

==> [Objective-C] Compiling...
clang -O3 -framework Foundation -fobjc-arc corrupted_blood.m -o corrupted_blood_objc
    Run: ./corrupted_blood_objc

==> [Perl] Preparing...
chmod +x corrupted_blood.pl
    Run: ./corrupted_blood.pl

Removing artifacts...
rm -rfv *.bun-build
```


Stdout of a clean make run. The executables are included in the repo, but are compiled *only* for **MacOS26**.
