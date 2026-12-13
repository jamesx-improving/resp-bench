# Copyright 2024 resp-bench contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# ============================================================================
# resp-bench - Multi-language RESP Protocol Benchmark Suite
# ============================================================================

# Server configuration
SERVER_VERSION?=8.1.1
SERVER_PROJECT?=valkey
SERVER_GH_ORG?=valkey-io

# Build configuration
SHELL=/bin/bash -euo pipefail
WORK_DIR=$(shell pwd)/work

.PHONY: help all clean clobber \
	server-standalone-start server-standalone-stop \
	server-cluster-start server-cluster-stop server-cluster-init \
	server-sentinel-start server-sentinel-stop \
	server-start server-stop \
	java-build java-test java-run java-clean \
	python-build python-test python-run python-clean python-info \
	ruby-build ruby-test ruby-run ruby-clean ruby-info \
	csharp-build csharp-test csharp-run csharp-clean csharp-info \
	php-build php-test php-integration-test php-test-live php-run php-clean php-info \
	node-build node-deps node-test node-unit-test node-integration-test \
	node-run node-clean node-info \
	rust-build rust-test rust-run rust-clean rust-info \
	go-build go-test go-run go-clean go-info \
	config-editor-build config-editor-dev

# ============================================================================
# Help
# ============================================================================

help:
	@echo "resp-bench - Multi-language RESP Protocol Benchmark Suite"
	@echo ""
	@echo "Server Management:"
	@echo "  make server-start           Start all servers (standalone + cluster + sentinel)"
	@echo "  make server-stop            Stop all servers"
	@echo "  make server-standalone-start Start standalone server (port 6379)"
	@echo "  make server-cluster-start   Start cluster (ports 7379-7382)"
	@echo "  make server-sentinel-start  Start sentinel (ports 26379-26382)"
	@echo ""
	@echo "Java Engine:"
	@echo "  make java-build             Build Java benchmark engine"
	@echo "  make java-test              Run Java tests"
	@echo "  make java-run               Run Java benchmark (requires DRIVER and WORKLOAD)"
	@echo "  make java-clean             Clean Java build artifacts"
	@echo ""
	@echo "Python Engine:"
	@echo "  make python-build           Install Python benchmark engine (python -m pip install -e .)"
	@echo "  make python-test            Run Python tests"
	@echo "  make python-run             Run Python benchmark (requires DRIVER and WORKLOAD)"
	@echo "  make python-clean           Clean Python build artifacts"
	@echo ""
	@echo "Ruby Engine:"
	@echo "  make ruby-build             Install Ruby dependencies"
	@echo "  make ruby-test              Run Ruby tests"
	@echo "  make ruby-run               Run Ruby benchmark (requires DRIVER and WORKLOAD)"
	@echo "  make ruby-info              Show supported Ruby drivers and commands"
	@echo ""
	@echo "C# Engine:"
	@echo "  make csharp-build           Build C# benchmark engine"
	@echo "  make csharp-test            Run C# tests"
	@echo "  make csharp-run             Run C# benchmark (requires DRIVER and WORKLOAD)"
	@echo "  make csharp-clean           Clean C# build artifacts"
	@echo "  make csharp-info            Show supported C# drivers and commands"
	@echo ""
	@echo "Node.js Engine:"
	@echo "  make node-build             Install deps and compile the Node.js engine"
	@echo "  make node-test              Run Node.js tests (unit + integration)"
	@echo "  make node-run               Run Node.js benchmark (requires DRIVER and WORKLOAD)"
	@echo "  make node-clean             Clean Node.js build artifacts"
	@echo "  make node-info              Show supported Node.js drivers and commands"
	@echo ""
	@echo "Config Editor:"
	@echo "  make config-editor-build    Build config editor UI"
	@echo "  make config-editor-dev      Run config editor in development mode"
	@echo ""
	@echo "Global:"
	@echo "  make clean                  Clean server work files"
	@echo "  make clobber                Remove all work directories"
	@echo ""
	@echo "Examples:"
	@echo "  make server-standalone-start java-run DRIVER=configs/drivers/example-jedis-standalone.json WORKLOAD=configs/workloads/example-workload.json"

# ============================================================================
# Server Binary Installation
# ============================================================================

$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server:
	@mkdir -p $(WORK_DIR)/$(SERVER_PROJECT)
	curl -sSL https://github.com/$(SERVER_GH_ORG)/$(SERVER_PROJECT)/archive/refs/tags/$(SERVER_VERSION).tar.gz | tar xzf - -C $(WORK_DIR)
	$(MAKE) -C $(WORK_DIR)/$(SERVER_PROJECT)-$(SERVER_VERSION) -j
	$(MAKE) -C $(WORK_DIR)/$(SERVER_PROJECT)-$(SERVER_VERSION) PREFIX=$(WORK_DIR)/$(SERVER_PROJECT) install
	rm -rf $(WORK_DIR)/$(SERVER_PROJECT)-$(SERVER_VERSION)

# ============================================================================
# Standalone Server Configuration
# ============================================================================

.PRECIOUS: $(WORK_DIR)/$(SERVER_PROJECT)-%.conf

# Master node (port 6379)
$(WORK_DIR)/$(SERVER_PROJECT)-6379.conf:
	@mkdir -p $(@D)
	echo port 6379 >> $@
	echo daemonize yes >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo notify-keyspace-events Ex >> $@
	echo pidfile $(WORK_DIR)/$(SERVER_PROJECT)-6379.pid >> $@
	echo logfile $(WORK_DIR)/$(SERVER_PROJECT)-6379.log >> $@
	echo unixsocket $(WORK_DIR)/$(SERVER_PROJECT)-6379.sock >> $@
	echo unixsocketperm 755 >> $@
	echo save \"\" >> $@

# Replica nodes (ports 6380, 6381)
$(WORK_DIR)/$(SERVER_PROJECT)-%.conf:
	@mkdir -p $(@D)
	echo port $* >> $@
	echo daemonize yes >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo notify-keyspace-events Ex >> $@
	echo pidfile $(WORK_DIR)/$(SERVER_PROJECT)-$*.pid >> $@
	echo logfile $(WORK_DIR)/$(SERVER_PROJECT)-$*.log >> $@
	echo unixsocket $(WORK_DIR)/$(SERVER_PROJECT)-$*.sock >> $@
	echo unixsocketperm 755 >> $@
	echo save \"\" >> $@
	echo slaveof 127.0.0.1 6379 >> $@

# Password-protected node (port 6382)
$(WORK_DIR)/$(SERVER_PROJECT)-6382.conf:
	@mkdir -p $(@D)
	echo port 6382 >> $@
	echo daemonize yes >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo notify-keyspace-events Ex >> $@
	echo pidfile $(WORK_DIR)/$(SERVER_PROJECT)-6382.pid >> $@
	echo logfile $(WORK_DIR)/$(SERVER_PROJECT)-6382.log >> $@
	echo unixsocket $(WORK_DIR)/$(SERVER_PROJECT)-6382.sock >> $@
	echo unixsocketperm 755 >> $@
	echo "requirepass foobared" >> $@
	echo "user default on #1b58ee375b42e41f0e48ef2ff27d10a5b1f6924a9acdcdba7cae868e7adce6bf ~* +@all" >> $@
	echo "user spring on #3a6eb0790f39ac87c94f3856b2dd2c5d110e6811602261a9a923d3bb23adc8b7 +@all" >> $@
	echo save \"\" >> $@

$(WORK_DIR)/$(SERVER_PROJECT)-%.pid: $(WORK_DIR)/$(SERVER_PROJECT)-%.conf $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server
	$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server $<

server-standalone-start: $(WORK_DIR)/$(SERVER_PROJECT)-6379.pid $(WORK_DIR)/$(SERVER_PROJECT)-6380.pid $(WORK_DIR)/$(SERVER_PROJECT)-6381.pid $(WORK_DIR)/$(SERVER_PROJECT)-6382.pid

server-standalone-stop: stop-6379 stop-6380 stop-6381 stop-6382

# ============================================================================
# Sentinel Configuration
# ============================================================================

.PRECIOUS: $(WORK_DIR)/sentinel-%.conf

$(WORK_DIR)/sentinel-%.conf:
	@mkdir -p $(@D)
	echo port $* >> $@
	echo daemonize yes >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo pidfile $(WORK_DIR)/sentinel-$*.pid >> $@
	echo logfile $(WORK_DIR)/sentinel-$*.log >> $@
	echo save \"\" >> $@
	echo sentinel monitor mymaster 127.0.0.1 6379 2 >> $@

# Password-protected Sentinel
$(WORK_DIR)/sentinel-26382.conf:
	@mkdir -p $(@D)
	echo port 26382 >> $@
	echo daemonize yes >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo pidfile $(WORK_DIR)/sentinel-26382.pid >> $@
	echo logfile $(WORK_DIR)/sentinel-26382.log >> $@
	echo save \"\" >> $@
	echo "requirepass foobared" >> $@
	echo "user default on #1b58ee375b42e41f0e48ef2ff27d10a5b1f6924a9acdcdba7cae868e7adce6bf ~* +@all" >> $@
	echo "user spring on #3a6eb0790f39ac87c94f3856b2dd2c5d110e6811602261a9a923d3bb23adc8b7 +@all" >> $@
	echo sentinel monitor mymaster 127.0.0.1 6382 2 >> $@
	echo sentinel auth-pass mymaster foobared >> $@

$(WORK_DIR)/sentinel-%.pid: $(WORK_DIR)/sentinel-%.conf $(WORK_DIR)/$(SERVER_PROJECT)-6379.pid $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server
	$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server $< --sentinel

server-sentinel-start: $(WORK_DIR)/sentinel-26379.pid $(WORK_DIR)/sentinel-26380.pid $(WORK_DIR)/sentinel-26381.pid $(WORK_DIR)/sentinel-26382.pid

server-sentinel-stop: stop-26379 stop-26380 stop-26381 stop-26382

# ============================================================================
# Cluster Configuration
# ============================================================================

.PRECIOUS: $(WORK_DIR)/cluster-%.conf

$(WORK_DIR)/cluster-%.conf:
	@mkdir -p $(@D)
	echo port $* >> $@
	echo protected-mode no >> $@
	echo bind 0.0.0.0 >> $@
	echo cluster-enabled yes >> $@
	echo cluster-config-file $(WORK_DIR)/nodes-$*.conf >> $@
	echo cluster-node-timeout 5 >> $@
	echo pidfile $(WORK_DIR)/cluster-$*.pid >> $@
	echo logfile $(WORK_DIR)/cluster-$*.log >> $@
	echo save \"\" >> $@

$(WORK_DIR)/cluster-%.pid: $(WORK_DIR)/cluster-%.conf $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server
	$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-server $< &

server-cluster-start: $(WORK_DIR)/cluster-7379.pid $(WORK_DIR)/cluster-7380.pid $(WORK_DIR)/cluster-7381.pid $(WORK_DIR)/cluster-7382.pid
	sleep 1

$(WORK_DIR)/meet-%:
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p $* cluster meet 127.0.0.1 7379

# Replica node for cluster
$(WORK_DIR)/meet-7382:
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7382 cluster meet 127.0.0.1 7379
	sleep 2
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7382 cluster replicate $$($(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7379 cluster myid)

cluster-meet: $(WORK_DIR)/meet-7380 $(WORK_DIR)/meet-7381 $(WORK_DIR)/meet-7382
	sleep 1

cluster-slots:
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7379 cluster addslots $$(seq 0 5460)
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7380 cluster addslots $$(seq 5461 10922)
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p 7381 cluster addslots $$(seq 10923 16383)

server-cluster-init: server-cluster-start cluster-meet cluster-slots

server-cluster-stop: stop-7379 stop-7380 stop-7381 stop-7382

# ============================================================================
# Server Management - Global
# ============================================================================

stop-%: $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -p $* shutdown

stop-6382: $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -a foobared -p 6382 shutdown

stop-26382: $(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli
	-$(WORK_DIR)/$(SERVER_PROJECT)/bin/$(SERVER_PROJECT)-cli -a foobared -p 26382 shutdown

server-start: server-standalone-start server-sentinel-start server-cluster-init

server-stop: server-standalone-stop server-sentinel-stop server-cluster-stop

clean:
	rm -rf $(WORK_DIR)/*.conf $(WORK_DIR)/*.pid $(WORK_DIR)/*.log dump.rdb

clobber:
	rm -rf $(WORK_DIR)

# ============================================================================
# Java Engine
# ============================================================================

JAVA_JAR=java/target/resp-bench-java-1.0.0-SNAPSHOT.jar
DRIVER?=configs/drivers/example-jedis-standalone.json
WORKLOAD?=configs/workloads/example-workload.json
SERVER?=localhost:6379
METRICS_OUTPUT?=output/metrics.ndjson

java-build:
	cd java && mvn clean package -DskipTests

java-test:
	cd java && mvn test

java-integration-test: server-standalone-start
	sleep 1
	cd java && VALKEY_HOST=localhost VALKEY_PORT=6379 mvn test -DincludeIntegrationTests
	$(MAKE) server-standalone-stop

java-run: java-build
	java -jar $(JAVA_JAR) \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

java-run-cluster: java-build
	java -jar $(JAVA_JAR) \
		--server localhost:7379,localhost:7380,localhost:7381 \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

java-clean:
	cd java && mvn clean

java-info: java-build
	java -jar $(JAVA_JAR) --info

# ============================================================================
# Python Engine
# ============================================================================

# Extra flags for the editable install. Empty by default, which is what a
# virtualenv needs -- pip rejects --user inside one. A provisioned host installs
# against a system interpreter it cannot write to, so infra/provision.sh exports
# PIP_FLAGS=--user into .resp-bench-env for the sweep to pick up.
PIP_FLAGS?=

# `python -m pip`, not bare `pip`: the latter is a separate console script that
# need not exist even where pip is installed (AL2023's python3.11-pip ships only
# pip3.11), and when it does exist it can belong to a different interpreter than
# the `python` that python-run uses. The module form is always the same
# interpreter as `python`.
# --only-binary=valkey-glide: GLIDE must come from a released wheel; never fall
# back to building its sdist from source (fails loudly if no wheel matches).
python-build:
	cd python && python -m pip install $(PIP_FLAGS) --only-binary=valkey-glide -e .

python-test:
	cd python && python -m pytest

python-run: python-build
	python -m resp_bench \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

python-info: python-build
	python -m resp_bench --info

python-clean:
	# Build artifacts only. Deliberately does NOT remove python/.venv: no target
	# creates it, so it is the developer's own interpreter -- deleting it from
	# inside itself breaks python-build/python-run until it is recreated by hand.
	cd python && rm -rf .pytest_cache dist build *.egg-info src/*.egg-info
	find python/src python/tests -name __pycache__ -type d -prune -exec rm -rf {} +

# ============================================================================
# Rust Engine
# ============================================================================
# Builds in release mode by default (the benchmark should not measure a debug
# build). The rust/ crate pins its toolchain via rust-toolchain.toml (GLIDE's
# MSRV), so cargo selects the right compiler automatically.

rust-build:
	cd rust && cargo build --release

rust-test:
	cd rust && cargo test

rust-run: rust-build
	cd rust && ./target/release/resp-bench \
		--server $(SERVER) \
		--driver $(abspath $(DRIVER)) \
		--workload $(abspath $(WORKLOAD)) \
		--metrics $(abspath $(METRICS_OUTPUT)) \
		$(if $(COMMIT_ID),--commit-id $(COMMIT_ID),)

rust-info: rust-build
	cd rust && ./target/release/resp-bench --info

rust-clean:
	cd rust && cargo clean

# ============================================================================
# Ruby Engine
# ============================================================================

ruby-build:
	cd ruby && bundle install

ruby-test:
	cd ruby && bundle exec rake test

ruby-unit-test:
	cd ruby && bundle exec rake unit

ruby-integration-test: server-standalone-start
	sleep 1
	cd ruby && VALKEY_HOST=localhost VALKEY_PORT=6379 bundle exec rake integration
	$(MAKE) server-standalone-stop

ruby-run: ruby-build
	cd ruby && bundle exec ruby bin/resp-bench \
		--server $(SERVER) \
		--driver ../$(DRIVER) \
		--workload ../$(WORKLOAD) \
		--metrics ../$(METRICS_OUTPUT)

ruby-clean:
	cd ruby && rm -rf vendor .bundle Gemfile.lock

ruby-info: ruby-build
	cd ruby && bundle exec ruby bin/resp-bench --info

# ============================================================================
# C# Engine
# ============================================================================

CSHARP_PROJECT=csharp/src/RespBench/RespBench.csproj

csharp-build:
	cd csharp && dotnet build -c Release

csharp-test:
	cd csharp && dotnet test

csharp-integration-test: server-standalone-start
	sleep 1
	cd csharp && VALKEY_HOST=localhost VALKEY_PORT=6379 dotnet test --filter "Category=Integration"
	$(MAKE) server-standalone-stop

csharp-run: csharp-build
	dotnet run --project $(CSHARP_PROJECT) -c Release -- \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

csharp-clean:
	cd csharp && dotnet clean
	rm -rf csharp/src/RespBench/bin csharp/src/RespBench/obj
	rm -rf csharp/test/RespBench.Tests/bin csharp/test/RespBench.Tests/obj

csharp-info: csharp-build
	dotnet run --project $(CSHARP_PROJECT) -c Release -- --info

# ============================================================================
# ============================================================================
# PHP Engine
# ============================================================================

# Prefer composer's autoloader; the CLI falls back to a minimal PSR-4 loader,
# so php-run/php-info work even before `composer install`.
PHP?=php

php-build:
	cd php && if command -v composer >/dev/null 2>&1; then \
		composer install --no-interaction --prefer-dist --optimize-autoloader; \
	else \
		echo "composer not found; using the bundled minimal autoloader (php/vendor/autoload.php)"; \
	fi

php-test:
	cd php && if [ -f vendor/bin/phpunit ]; then \
		vendor/bin/phpunit --testsuite unit; \
	elif [ -f /tmp/phpunit.phar ]; then \
		$(PHP) /tmp/phpunit.phar --testsuite unit; \
	else \
		echo "PHPUnit not installed. Run 'make php-build' (composer) or download phpunit.phar."; \
		exit 1; \
	fi

php-integration-test:
	cd php && if [ -f vendor/bin/phpunit ]; then \
		vendor/bin/phpunit --testsuite integration; \
	elif [ -f /tmp/phpunit.phar ]; then \
		$(PHP) /tmp/phpunit.phar --testsuite integration; \
	else \
		echo "PHPUnit not installed. Run 'make php-build' (composer) or download phpunit.phar."; \
		exit 1; \
	fi

# Live integration tests for the valkey-glide-php driver. Requires the
# valkey_glide extension AND a reachable server (VALKEY_HOST/VALKEY_PORT,
# default localhost:6379). Tests skip cleanly if either is missing.
php-test-live:
	cd php && if [ -f vendor/bin/phpunit ]; then \
		vendor/bin/phpunit --testsuite integration --filter 'LiveClientTest|PhpRedisLiveTest'; \
	elif [ -f /tmp/phpunit.phar ]; then \
		$(PHP) /tmp/phpunit.phar --testsuite integration --filter 'LiveClientTest|PhpRedisLiveTest'; \
	else \
		echo "PHPUnit not installed. Run 'make php-build' (composer) or download phpunit.phar."; \
		exit 1; \
	fi

php-run: php-build
	$(PHP) php/bin/resp-bench \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

php-clean:
	cd php && rm -rf vendor composer.lock .phpunit.cache output

php-info:
	$(PHP) php/bin/resp-bench --info

# ============================================================================
# Node.js Engine
# ============================================================================

# tsc emits into node/dist mirroring the source tree, so src/cli.ts -> dist/src/cli.js
NODE_CLI=node/dist/src/cli.js

# Stamp file so `npm ci` runs only when the manifests actually change. The matrix
# runner invokes `make node-run` once per cell, and `npm ci` deletes and
# reinstalls node_modules every time it runs — on a 75-cell sweep that is ~15
# minutes of pure reinstall plus 75 chances for a network blip mid-sweep. The
# stamp lives inside node_modules, so wiping that directory correctly forces a
# reinstall. `npm run build` stays on every invocation: tsc is incremental and
# no-ops in well under a second.
NODE_DEPS_STAMP=node/node_modules/.resp-bench-deps-stamp

$(NODE_DEPS_STAMP): node/package.json node/package-lock.json
	cd node && npm ci
	@touch $@

node-deps: $(NODE_DEPS_STAMP)

node-build: node-deps
	cd node && npm run build

node-test: node-unit-test node-integration-test

node-unit-test: node-build
	cd node && node --test dist/test/unit/

# The live-server tests skip themselves unless VALKEY_HOST is set, so the server
# has to be up before this runs.
node-integration-test: node-build server-standalone-start
	sleep 1
	cd node && VALKEY_HOST=localhost VALKEY_PORT=6379 node --test dist/test/integration/
	$(MAKE) server-standalone-stop

node-run: node-build
	node $(NODE_CLI) \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

node-info: node-build
	node $(NODE_CLI) --info

node-clean:
	cd node && rm -rf dist node_modules coverage

# ============================================================================
# Go Engine
# ============================================================================

GO_BIN=go/bin/resp-bench

go-build:
	cd go && go build -o bin/resp-bench ./cmd/resp-bench

go-test:
	cd go && go test ./...

go-run: go-build
	./$(GO_BIN) \
		--server $(SERVER) \
		--driver $(DRIVER) \
		--workload $(WORKLOAD) \
		--metrics $(METRICS_OUTPUT)

go-info: go-build
	./$(GO_BIN) --info

go-clean:
	cd go && rm -rf bin

# ============================================================================
# Config Editor
# ============================================================================

config-editor-build:
	cd config-editor && npm install && npm run build

config-editor-dev:
	cd config-editor && npm install && npm run dev

# ============================================================================
# Benchmark Matrix
# ============================================================================

MATRIX?=configs/matrices/driver-comparison-high-tps.json
GRAPHS_DIR?=graphs/interactive/
# Results live in $(OUTPUT_DIR)/<run-id>/; the orchestrator points 'latest' at
# the most recent run. Override RUN_ID to graph a specific run.
RUN_ID?=latest
MATRIX_RESULTS_DIR=$(OUTPUT_DIR)/$(RUN_ID)

benchmark-matrix: java-build
	python scripts/run_benchmark_matrix.py \
		--matrix $(MATRIX) \
		--output-dir $(OUTPUT_DIR) \
		--server-host $(SERVER_HOST)

benchmark-matrix-dry-run:
	python scripts/run_benchmark_matrix.py \
		--matrix $(MATRIX) \
		--output-dir /tmp/resp-bench-dry-run \
		--dry-run

# GRAPH_REFERENCE=<series label> sets the delta-chart baseline (default in the
# script: spring-data-valkey-glide, which is absent from non-Java sweeps; see #26).
benchmark-matrix-graphs:
	@test -n "$(OUTPUT_DIR)" || { echo "ERROR: OUTPUT_DIR is required, e.g. make benchmark-matrix-graphs OUTPUT_DIR=results/my-run" >&2; exit 1; }
	@test -d "$(MATRIX_RESULTS_DIR)" || { echo "ERROR: $(MATRIX_RESULTS_DIR) is not a directory — no run has completed in $(OUTPUT_DIR), or 'latest' is stale. Run 'make benchmark-matrix OUTPUT_DIR=$(OUTPUT_DIR)' or pass RUN_ID=<run-id>." >&2; exit 1; }
	python scripts/generate_interactive_graphs.py \
		$(MATRIX_RESULTS_DIR) \
		--output $(GRAPHS_DIR) \
		$(if $(GRAPH_REFERENCE),--reference $(GRAPH_REFERENCE))

# ============================================================================
# Script Tests (Python)
# ============================================================================

test-scripts:
	cd scripts && python -m pytest tests/ -v -k "not integration"

test-scripts-unit:
	cd scripts && python -m pytest tests/ -v -k "not integration"

test-scripts-e2e: java-build
	cd scripts && python -m pytest tests/test_e2e_pipeline.py -v

test-scripts-all: java-build
	cd scripts && python -m pytest tests/ -v

# ============================================================================
# All Languages
# ============================================================================

build-all: java-build ruby-build csharp-build node-build python-build

test-all: java-test ruby-test csharp-test node-test python-test

clean-all: java-clean ruby-clean csharp-clean node-clean python-clean clean
