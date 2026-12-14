name: halogen
services:
  halogen:
    image: __IMAGE__
    logging:
      driver: journald   # pinned (EXP-018/F48): deterministic journal logs + indexed --since on any host (not the podman build's default)
    # halogen-flash-server: a closed engine, the entrypoint without an
    # argument = `all` (the engine 8730 loopback + api 0.0.0.0:__PORT__ in one
    # container). The config — ONLY the HALOGEN_* env (no CLI); we override
    # only the differences from the shipped defaults (a copy of a default is
    # a copy that goes stale).
    devices:
      - /dev/kfd
      - /dev/dri
    group_add:
      - keep-groups
    ipc: host                      # load-bearing: without a shared namespace the GPU runtime dies at start
    ulimits:
      memlock:
        soft: -1
        hard: -1
    userns_mode: keep-id:uid=1000,gid=1000   # the gufo rootless pattern: /cache is written as the keep-id user
    ports:
      - "__BIND__:__PORT__:__PORT__"   # the inner API port = the outer one (the Round 6 gotcha)
    environment:
      HALOGEN_API_PORT: "__PORT__"    # the front port = the outer one (the image default 8731; Round 6: only it is published)
      HALOGEN_CHECKPOINT: "__CHECKPOINT__"
      # empty = text-only (the smoke gate by the same table — the w43 parity);
      # "1" = a vision sidecar beside the checkpoint (the vision live)
      HALOGEN_VISION_TOWER: "__VISION_TOWER__"
      HALOGEN_KV_SLOTS: "__KV_SLOTS__"
      HALOGEN_CTX: "__CTX__"                    # the image default — 262144; rendered explicitly: a profile ≠ the default must raise its own ctx
      HALOGEN_KV_POOL_POSITIONS: "__KV_POOL__"  # 2×CTX — matches the engine auto-choice; otherwise KV_POOL_FIT would shrink it to the floor (F41)
      HALOGEN_KV_POOL_FIT: "__KV_POOL_FIT__"    # 1 = auto (the image default); qwen3.8-27b: 0 — the allocator refuses instead of shrinking the pool
      HALOGEN_MAX_TOK: "__MAX_TOK__"            # the image default 32768; qwen3.8-27b: 16384 — the scratch -4.5 GiB, the evictions go away (F45)
      HALOGEN_ADMIT_CHUNK: "__ADMIT_CHUNK__"    # always 0 (= the engine's own chunk = MAX_TOK): an explicit value breaks the disk cache write-behind (F47)
      HALOGEN_CACHE_DIR: /cache       # the prompt-cache disk tier (~27 KiB/tok, the 64G LRU default)
      HALOGEN_CACHE_PRUNE_OLD: "1"    # the startup sweep of the other builds' subtrees (the default keeps them "for a warm rollback")
      HALOGEN_MODEL_ID: "__MODEL_ID__"  # the llmctl canon: /v1/models, /health and the answer echoes
    volumes:
      - "__MODELS_DIR__:/models:ro"   # only the own set: a foreign model → 404
      - "__CACHE_DIR__:/cache"        # rw: the engine appends the KV rows per request
    stop_grace_period: 60s            # SIGTERM: the engine flushes the last cache replica to disk
