# 🦠 Corrupted Blood TUI Simulation(s)

Coding exercise to implement the *"Corrupted Blood"* debuff from 
World of Warcraft as a TUI simulation for 10 different languages, 
as well as exploring some single-file bytecompilations for 
BunJS & Python via Nuitka.


## 🚀 Getting Started 

**Note:** `make nuitka` is only tested on macOS so far, but should work for all platforms.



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
