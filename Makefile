GOMOD=$(shell test -f "go.work" && echo "readonly" || echo "vendor")
LDFLAGS=-s -w

vuln:
	govulncheck -show verbose ./...

cli:
	go build -mod $(GOMOD) -ldflags="$(LDFLAGS)" -o bin/parse cmd/parse/main.go
	go build -mod $(GOMOD) -ldflags="$(LDFLAGS)" -o bin/matches cmd/matches/main.go
	go build -mod $(GOMOD) -ldflags="$(LDFLAGS)" -o bin/server-wasm cmd/server-wasm/main.go

server:
	@make wasmjs
	go run -mod $(GOMOD) cmd/server-wasm/main.go

wasmjs:
	GOOS=js GOARCH=wasm \
		go build -mod $(GOMOD) -ldflags="$(LDFLAGS)" -tags wasmjs \
		-o wasm/parse-js.wasm \
		cmd/parse-wasm/main.go

wasip1:
	tinygo build -target wasip1 -opt=z -no-debug \
		-o wasm/parse-p1.wasm \
		./cmd/parse-wasi/main.go
	wasm-opt -Oz --enable-bulk-memory --enable-sign-ext \
		--enable-nontrapping-float-to-int --enable-mutable-globals \
		-o wasm/parse-p1.wasm wasm/parse-p1.wasm

wasip2:
	tinygo build -target wasip2 -opt=z -no-debug \
		-o wasm/parse-p2.wasm \
		./cmd/parse-wasi/main.go

sqlite:
	CGO_CFLAGS="-I/opt/homebrew/opt/sqlite/include" \
	CGO_LDFLAGS="-Wl,-undefined,dynamic_lookup" \
	go build -tags sqlite -buildmode=c-shared -o edtf_ext.dylib ./cmd/edtf-sqlite
