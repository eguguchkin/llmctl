# shellcheck shell=bash
# ── gufo: the weights — the pin tables + delivery (a port of the legacy models.sh,
#    the names normalized toLCTL_, TPL_DIR→$ADAPTER_DIR/tpl; 1:1 bodies) ──────────────
# A set entry's format: filename|size_bytes|sha256|url|role, role ∈ main|draft|mtp|mmproj.
# The pins — FULL 64-hex sha256 from the IX/FX windows' dl scripts (a sha-verify
# PASS): 27B — jpetrina pure-IQ4_XS + a z-lab DFlash2 draft (pinned to a
# commit); flash — the unsloth UD-Q4_K_XL 4 shards + the incoai DFlash2
# draft (#1550).
# The unsloth UD-IQ4_XS (93.6 GB) is NOT related to the profiles — it does
# not load (F3), not pinned.
# The checksum control: the flash main roles = 111 334 654 778 B = 111.3 GB ✓ SPEC §5;
# the full flash set (shards+mmproj+draft) = 112 604 322 426 B.
# mmproj (the mmproj role, window A/2026-11-25): the unsloth BF16 vision
# sidecar (gufo --mmproj, a ~0.9 GiB VRAM resident); it was previously
# excluded by the «SPEC §5 ban» — deliberately lifted when the vision was
# enabled (the pins from live machines).
#
# qwen4-35b — unsloth UD-Q4_K_XL (two shards) + the BF16 mmproj + the
# gufo-org DFlash2 drafter (the RadixArk base, Q4_K_M 240e6 B, rev
# 66d7eb473e4a26ce6331e7cf78a2551b439e341a). The MTP head stays built into
# the weights (blk.40) as the no-file fallback (--speculative mtp). The set
# id is 'qwen4_35b' (a bash-variable suffix; the profile id keeps the
# hyphen).
set_qwen4_35b="Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf|24719106144|c70ce391c1a6bb464837e52c5c5648292cb48b7ab38fb01b2238ed0676b97cb8|https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/85a51187d937/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf|main
Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf|11520258240|419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4|https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/85a51187d937/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf|main
mmproj-BF16.gguf|902822144|db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e|https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/85a51187d937/mmproj-BF16.gguf|mmproj
Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf|240356608|a03cca1d7211e663fd032689fe8c128c7d7e8cb47f19632747875fa75cee0cac|https://huggingface.co/gufo-org/Qwen4-35B-A3B-DFlash2-GGUF/resolve/66d7eb473e4a26ce6331e7cf78a2551b439e341a/Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf|draft"

# inkling2-mini — the Unsloth UD-Q4_K_XL trunk (the native NVFP4 experts
# kept; the UD-IQ4_XS variant is refused upstream: decode +15%, pp2048
# −30%) + the BF16 mmproj + the gufo-org DFlash2 drafter (in the engine
# since 0.39, #1527; the DSpark drafter was removed in 0.40). The KV is
# 32 KiB/token (8 full-attention layers) — it GROWS WITH FILL, unlike the
# qwen4-35b hybrid.
set_inkling2_mini="Inkling-2-Mini-UD-Q4_K_XL.gguf|17629760736|e64276656f072e9b2197a61723667cbdb71da66a716ffd966e572c21088f3cd3|https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/8078d149286eec7193795413b9e0643da6d11fa1/Inkling-2-Mini-UD-Q4_K_XL.gguf|main
mmproj-BF16.gguf|641805760|2c165c78790e78a3f45a2d1e9e931083e52ee69d45ff2a0dc9c281fdf1a666e7|https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/8078d149286eec7193795413b9e0643da6d11fa1/mmproj-BF16.gguf|mmproj
Inkling-2-Mini-DFlash2-Q4_K_M.gguf|300207584|cdc7f89ee6e257a3639ec2a2eec202931ad83ef5c757d7885f6f32b4173ed421|https://huggingface.co/gufo-org/Inkling-2-Mini-DFlash2-GGUF/resolve/96e03104870e60b3ac1220ed24150bba9c4eb5a6/Inkling-2-Mini-DFlash2-Q4_K_M.gguf|draft"

# glimmer — Unsloth's UD-Q4_K_XL GGUF of Muse Glimmer 1.5 30B (one of the
# two Unsloth builds the muse_glimmer extension measured and checked) + its
# DFlash2 drafter + the BF16 mmproj (the vision encoder). The model is
# served through the muse_glimmer source extension (profiles/glimmer.env
# P_EXTENSION — the module is delivered by extensions.sh). The sha256 pins
# are the LFS oids of the repository revision.
set_glimmer="Muse-Glimmer-1.5-30B-UD-Q4_K_XL.gguf|15686273120|638bff03d01a73b9a6efb869f8044e629f42664e947d1fc41956cdc192d584fa|https://huggingface.co/unsloth/Muse-Glimmer-1.5-30B-GGUF/resolve/3fd47b689ebdc2e160b537717cae869a85e1811a/Muse-Glimmer-1.5-30B-UD-Q4_K_XL.gguf|main
dflash-Muse-Glimmer-1.5-30B-Q4_K_M.gguf|1883987232|06617fd223cfaaa9ced6eb06d926a63e28b91f3ddfe9601de39933203f0e4be9|https://huggingface.co/unsloth/Muse-Glimmer-1.5-30B-GGUF/resolve/3fd47b689ebdc2e160b537717cae869a85e1811a/dflash-Muse-Glimmer-1.5-30B-Q4_K_M.gguf|draft
mmproj-Muse-Glimmer-1.5-30B-BF16.gguf|3852786720|96ae317bb6741636efe642451abe709c223b6d435977b0ba3134e0483ad2f057|https://huggingface.co/unsloth/Muse-Glimmer-1.5-30B-GGUF/resolve/3fd47b689ebdc2e160b537717cae869a85e1811a/mmproj-Muse-Glimmer-1.5-30B-BF16.gguf|mmproj"

# glimmer_int4 — the same model from Meta's own INT4 packed safetensors
# (the native QAT weights, read as released; the muse_glimmer extension
# measured the prefill ~1.5× of the GGUF build). The releases are
# DIRECTORIES (the text model + vision encoder + tokenizer + chat
# template in one, the DFlash2 drafter in the other): a dir set — field 1
# is a path relative to the set dir, the role is dir for every line,
# --model points at the INT4 dir and --mmproj does not exist. Delivery
# note: Meta region-blocks huggingface from our machines (403 «not
# available in your region», 2026-12-27) — the pins carry the ModelScope
# mirror URLs, pinned per file to the immutable upload commit; the mirror
# verified byte-identical to the HF revisions a40eef96/1966a87a (6/6 LFS
# sha256 MATCH, tokenizer.json included); the sha honesty stays with the
# pull (a SHA-MISMATCH removes the file).
set_glimmer_int4="INT4/config.json|5428|b528fab55c1add21d3620bd6cb65b5e84d132db9930d1be86ad51563885f2711|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/config.json|dir
INT4/chat_template.jinja|17034|ea996e9c9830d740c1527fbd51a3dd88ef2633bbfce9a6e969b2d617af5f5be3|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/chat_template.jinja|dir
INT4/generation_config.json|178|2d4f50d0d337945659503d0f6398e624cb38b7d43f9efb61272dac9851c6cff9|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/generation_config.json|dir
INT4/model.safetensors.index.json|270425|c1dc3841b27efd919ea124e048b4222a1091caa250a2caf1ade50bc515a804c0|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/model.safetensors.index.json|dir
INT4/packed_quant_config.json|4524|063f279b034c50326929bfde66c07a1ca3303e14388c5ba735f97a87d63bf791|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/packed_quant_config.json|dir
INT4/processor_config.json|1119|784f0c92dc2a04ba1656d5b7f76be180d3d53a28eb20be83d1b11f8bee6849f8|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/processor_config.json|dir
INT4/qat_quantization_spec.json|4856|2b69af0930bc4a62cf8756f9c9e586fe32a20131d05e2e65ce07030e583fd87a|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/qat_quantization_spec.json|dir
INT4/tokenizer.json|28129897|c9dbee66967b58f31a7c27f723c3760da3526ccd0427578e8905b0abb0031c4d|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/tokenizer.json|dir
INT4/tokenizer_config.json|79967|69a5398d64dd4b539c8dda2cd66a36397950241d6846acd3e24c75ef3586137f|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/tokenizer_config.json|dir
INT4/model-00001-of-00004.safetensors|5365367904|86f1da0b23f94cb766313474d805bf10638b0e6fe5506bc3a3562404023b84c5|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/model-00001-of-00004.safetensors|dir
INT4/model-00002-of-00004.safetensors|5325425088|2c2ada974242d0d6b67197770fcbe385422a58d6cd1aaa1277f98f2827b3d926|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/model-00002-of-00004.safetensors|dir
INT4/model-00003-of-00004.safetensors|3674087016|f2e095e0014e501e72918e99f9c3dbd87198326778285f4b4df0ee9c051a0b03|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/model-00003-of-00004.safetensors|dir
INT4/model-00004-of-00004.safetensors|1655356584|6508c18bc571cbda27c20d9108741641b9ac0cf4bc180efc1cf032512650acd5|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4/resolve/c1cafa02a1dc1b3451f2c611da95f3116d87510d/model-00004-of-00004.safetensors|dir
assistant/config.json|1356|f513e471699003d152b5bebebe8c79eae13847deb014818500339fa0d6b6cf34|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4-assistant/resolve/eea981c23a033d918d943ae4d6776bdb0cc6b8a6/config.json|dir
assistant/model.safetensors.index.json|10047|7878963f57d684a9d35d4f8685e4af302aa9bdbf9f814bc0b403348ee5af37a4|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4-assistant/resolve/eea981c23a033d918d943ae4d6776bdb0cc6b8a6/model.safetensors.index.json|dir
assistant/packed_quant_config.json|1503|825d068c2cc2506fb5ad0335a963bf6013ee655392c0dea5016e8aa65359714d|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4-assistant/resolve/eea981c23a033d918d943ae4d6776bdb0cc6b8a6/packed_quant_config.json|dir
assistant/model.safetensors|1750416504|65247c973f2469b9766c89d3792a57f58977aef0231b0509dab86810ba5d962e|https://modelscope.cn/models/meta-models/Muse-Glimmer-1.5-30B-INT4-assistant/resolve/eea981c23a033d918d943ae4d6776bdb0cc6b8a6/model.safetensors|dir"

# @typedef weight_set: '27b' | 'flash' | 'qwen4_35b' | 'inkling2_mini' | 'glimmer'

set_27b="qwen3.8-27b-IQ4_XS-pure.gguf|14534384640|ea5a3c45d407f9b9e5d2c0d647f0ea600f486f6b86b92b56d0823ba073dae675|https://huggingface.co/jpetrina/Qwen3.8-27B-IQ4_XS-pure-GGUF/resolve/main/qwen3.8-27b-IQ4_XS-pure.gguf|main
Qwen3.8-27B-DFlash2-Q4_K_M.gguf|1143006816|1a25c56858e1ebe93f2718ac1d49d1151f9323325c1bbfd6209370f4db131ebd|https://huggingface.co/z-lab/Qwen3.8-27B-DFlash2-GGUF/resolve/2d9571f8ce46e151f61c6499c99dee6079e1d610/Qwen3.8-27B-DFlash2-Q4_K_M.gguf|draft
mmproj-BF16.gguf|931146432|83ee4f4f205fa514161778c41df1ea14144faa0f713510893b63c2395f5c2d53|https://huggingface.co/unsloth/Qwen3.8-27B-GGUF/resolve/main/mmproj-BF16.gguf|mmproj"
set_flash="Qwen3.8-Flash-Next-UD-Q4_K_XL-00001-of-00004.gguf|10946618|acc44040f74d0e55fb89c3967056cce5dbda1bcc52e909c3ba6fc72b5e9c0858|https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF/resolve/main/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00001-of-00004.gguf|main
Qwen3.8-Flash-Next-UD-Q4_K_XL-00002-of-00004.gguf|49720539552|45792ae869072d8229384c51c7c73dd959e191505252b41dd71852d9746f5ce4|https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF/resolve/main/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00002-of-00004.gguf|main
Qwen3.8-Flash-Next-UD-Q4_K_XL-00003-of-00004.gguf|32803030176|8c76e79d444b16a663d9c8db54e585ed3b1da13eebd2619c37b0c355da803c82|https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF/resolve/main/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00003-of-00004.gguf|main
Qwen3.8-Flash-Next-UD-Q4_K_XL-00004-of-00004.gguf|28800138432|5de8b5dbf89409acc39468decafd4a4a95b13c29d88a14b0356107897829ec36|https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF/resolve/main/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00004-of-00004.gguf|main
Qwen3.8-Flash-Next-DFlash2-Q4_K_M.gguf|362124704|2f174e593998c77df0eb7ca13961915a26f25f7944d784a1838e1856e857ff0d|https://huggingface.co/incoai/Qwen3.8-Flash-Next-DFlash2-GGUF/resolve/4f5a39be8f0a9e9a573ac9824251830a8f4096d9/Qwen3.8-Flash-Next-DFlash2-Q4_K_M.gguf|draft
mmproj-flash-next-BF16.gguf|907542944|2e788f8c511d8093c7b43cb87b2fd7e14228340318057f8fb20c86df2efe2355|https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF/resolve/main/mmproj-BF16.gguf|mmproj"

# Purpose: a set's entries line by line from the header table (the '|'
#   separator: filename|size|sha256|url|role) — the only reader of the
#   table. A 1:1 weights_for port.
#
# @param 1: weight_set      # the set dir
# @stdout string[]          # the set's entries, one per file
# @returns integer          # 0 — the entries printed; 1 — an unknown set
weights_for() {
  local name="set_$1" v
  v="${!name:-}"
  [ -n "$v" ] || return 1
  printf '%s\n' "$v"
}

# Purpose: the set's file name with the given role (the @DRAFT@/@MTP@
#   substitution in serve_extra; main — for --model). A 1:1
#   set_file_role port.
#
# @param 1: weight_set      # the set dir
# @param 2: main|draft|mtp  # the role from the table
# @stdout string            # the file name (only on rc 0)
# @returns integer          # 0 — found; 1 — not found / an unknown set
set_file_role() {
  local set="$1" role="$2" f size sha url r
  while IFS='|' read -r f size sha url r; do
    if [ "$r" = "$role" ]; then printf '%s\n' "$f"; return 0; fi
  done < <(weights_for "$set") || return 1
  return 1
}

# Purpose: the free space in GiB (one decimal) on the dir's FS; creates the
#   dir when missing (mkdir -p). A 1:1 free_disk_gib port.
#
# @param 1: string          # the dir (its FS is probed)
# @stdout string           # GiB with one decimal or «?»
# @returns integer         # always 0 (a «?» print on a stat failure)
free_disk_gib() {
  local dir="$1" out
  mkdir -p "$dir"
  out=$(stat -f -c '%a %S' "$dir" 2>/dev/null) || { echo "?"; return 0; }
  awk -v line="$out" 'BEGIN{n=split(line,a," "); printf "%.1f", (n==2 ? a[1]*a[2] : 0)/1073741824}'
}

# Purpose: the download work unit — fetch one file with a pre-flight
 #   "need X GiB (left), free Y Gi" BEFORE the traffic, with curl
#   resuming (-C - .part resume) and a sha256 verification after.
#   MIRROR-FIRST (4.1-F1): a non-empty LCTL_MIRROR_BASE (the fallback
#   GFCTL_MIRROR_BASE fallback — kept for back-compat) → the first attempt fetches
#   "$MIRROR/<basename>"; a mirror failure (rc≠0 or http ≥400) → a WARN and
#   the pin URL in the same attempt. A 1:1 body port.
#
# @param 1: string   # the url (https://… from the table or file:// for tests)
# @param 2: string   # dest — the full path of the final file
# @param 3: integer  # size — the size pin in bytes
# @param 4: /^[0-9a-f]{64}$/ # sha — the sha256 pin
# @returns integer   # 0 — the file in place and sha OK; 1 — a failure
#   (space/network/sha)
download_file() {
  local url="$1" dest="$2" size="$3" sha="$4"
  local part="$dest.part" attempt remaining psz need_gib have_gib ok got
  local mirror="${LCTL_MIRROR_BASE:-${GFCTL_MIRROR_BASE:-}}" try_url mrc http_code pre_size
  mkdir -p "${dest%/*}" 2>/dev/null || true   # field 1 may carry a path (dir sets) — the parent for .part/dest
  if [ -f "$dest" ] && [ "$(stat -L -c %s "$dest")" = "$size" ]; then
    echo "SKIP: $(basename "$dest") (the size matched — the honest sha status comes from: lctl doctor)"
    return 0
  fi
  remaining="$size"
  ok=""
  if [ -f "$part" ]; then
    psz=$(stat -c %s "$part" 2>/dev/null || echo 0)
    if [ "$psz" -gt 0 ] && [ "$psz" -le "$size" ]; then remaining=$((size - psz)); fi
    # part>pin (review 1.1): the local .part is already of the FULL
    # pin size (an interruption between the download end and the mv) — the
    # network is not touched: the mv + the sha arbitration in the common
    # tail; a corrupt «full» .part will catch a SHA-MISMATCH and be
    # removed.
    if [ "$psz" = "$size" ]; then
      log "the local $(basename "$part") is already the full size ($size B) — no network needed"
      ok=1
    fi
    if [ "$psz" -gt "$size" ]; then
      warn "$(basename "$part") is BIGGER than the pin size ($psz B > $size B) — the resume will not complete correctly (the server may ignore the range): the SHA arbitration will drop the .part and the model re-downloads; the practical outcome is the same — remove the .part by hand (rm \"$part\") and retry"
    fi
  fi
  need_gib=$(awk -v b="$remaining" 'BEGIN{printf "%.1f", b/1073741824}')
  have_gib=$(free_disk_gib "$(dirname "$dest")")
  echo "need ${need_gib} GiB (left), free ${have_gib} GiB"
  if awk -v a="$need_gib" -v b="$have_gib" 'BEGIN{exit !(a>b)}'; then
    warn "low disk: need ${need_gib} GiB, free ${have_gib} GiB — refusing BEFORE the traffic"
    return 1
  fi
  if [ -z "$ok" ]; then
    for attempt in 1 2 3; do
      if [ -n "$mirror" ] && [ "$attempt" = 1 ]; then
        try_url="$mirror/$(basename "$dest")"
        log "downloading (attempt 1/3, mirror): $(basename "$dest") ← $try_url"
        pre_size=$(stat -c %s "$part" 2>/dev/null || echo 0)
        mrc=0; http_code=$(curl -sSL -C - --connect-timeout 10 -o "$part" -w '%{http_code}' "$try_url") || mrc=$?
        if [ "$mrc" = 0 ]; then
          case "$http_code" in
            2*|000) log "the mirror answered with a good file (http ${http_code:-?})"; ok=1; break ;;
            *)      mrc=1 ;;   # rc 0 but http ≥400 (or empty) — the fallback
          esac
        fi
        # a corrupt/partial mirror tail must not break the pin URL's resume
        if [ "$pre_size" -gt 0 ]; then truncate -s "$pre_size" "$part" 2>/dev/null || true; else rm -f "$part"; fi
        warn "the mirror did not answer with a good file (rc=$mrc, http=${http_code:-?}) — falling back to the pin URL"
      fi
      log "downloading (attempt $attempt/3): $(basename "$dest") ← $url"
      if curl -sSL -C - --retry 4 --retry-delay 5 --connect-timeout 20 -o "$part" "$url"; then ok=1; break; fi
      [ "$attempt" -lt 3 ] && sleep 15
    done
  fi
  if [ -z "$ok" ]; then
    warn "the download failed after 3 attempts — $part kept for the resume"
    return 1
  fi
  mv -f "$part" "$dest"
  got=$(sha256sum "$dest" 2>/dev/null | awk '{print $1}' || true)
  if [ "$got" = "$sha" ]; then
    echo "PASS: $(basename "$dest") (sha OK)"
    return 0
  fi
  rm -f "$dest" "$part"
  warn "SHA-MISMATCH: $(basename "$dest") removed (the source changed or the file is broken) — re-download: lctl pull $ENGINE <profile>"
  return 1
}

# Purpose: the engine_pull_model hook (contract §2.3) — fetch one file by
#   its pin: resolve the filename across BOTH sets' tables (the core
#   iterates the registry's field 2 and field 3), deliver via download_file
#   into $MODELS_DIR (the active profile's set mount dir; cmd_pull sets it
#   with an env prefix). Idempotent: a pin-sized file in place → SKIP
#   without the network.
#
# Side effects: files in $MODELS_DIR (.part/dest), the network when
#   downloading; log/echo lines to stdout, warns to stderr.
#
# Limitations/assumptions: $MODELS_DIR already points at the target set dir
#   (the core's set_models_dir / cmd_pull's env prefix); a file not from
#   the pin tables → die (exit 1) — the registry contract broken at the
#   caller.
#
# @param 1: string    # a file name from the set's table (registry field 1/3)
# @returns integer   # 0 — the file in place (or fetched with sha OK); else
#   download_file's rc (space/network/sha); an unknown name — die
engine_pull_model() {
  local f="$1" prof="$2" set_name pf size sha url role
  set_name=$(engine_model_set "$prof") || die "engine_pull_model: no weight set for profile '$prof'"
  while IFS='|' read -r pf size sha url role; do
    if [ "$pf" = "$f" ]; then
      log "pulling model $f (set $set_name)"
      download_file "$url" "$MODELS_DIR/$f" "$size" "$sha"
      return
    fi
  done < <(weights_for "$set_name")
  die "engine_pull_model: file '$f' not found in the $set_name set"
}

 # Purpose: an honest set inventory — line by line "file | size-pin B |
#   status" (present, size OK, sha OK / sha ✗ / SIZE ≠ / MISSING) + the
#   unfinished .part lines. The sha is recomputed ALWAYS on a matched size
#   (stateless honesty, ~10 s for 27b, ~40 s for flash on NVMe). A 1:1
#   inventory port.
#
# @param 1: weight_set      # the set dir
# @stdout string[]          # the inventory lines
# @returns integer          # always 0 (a report, not a check)
inventory() {
  local set="$1" dir f size sha got actual status part psz
  dir="$MODELS_BASE/$set"
  while IFS='|' read -r f size sha _url _role; do
    [ -n "$f" ] || continue
    if [ -f "$dir/$f" ]; then
      actual=$(stat -L -c %s "$dir/$f" 2>/dev/null || echo 0)
      if [ "$actual" = "$size" ]; then
        got=$(sha256sum "$dir/$f" 2>/dev/null | awk '{print $1}' || true)
        if [ "$got" = "$sha" ]; then
          status="present, size OK, sha OK"
        else
          status="present, size OK, sha ✗ (re-download: lctl pull $ENGINE <profile>)"
        fi
      else
        status="present, SIZE ≠ (actual ${actual} B)"
      fi
    else
      status="MISSING"
    fi
    printf '%s | %s B | %s\n' "$f" "$size" "$status"
  done < <(weights_for "$set")
  for part in "$dir"/*.part; do
    [ -e "$part" ] || continue
    psz=$(stat -c %s "$part" 2>/dev/null || echo 0)
    awk -v p="$(basename "$part")" -v b="$psz" 'BEGIN{printf "%s | — | an unfinished .part: %.1f GiB\n", p, b/1073741824}'
  done
  return 0
}

 # Purpose: the set's pin sizes sum in bytes (for doctor's "need X GiB").
#   A 1:1 set_total_bytes port.
#
# @param 1: weight_set      # the set dir
# @stdout integer           # the total size in bytes
# @returns integer          # 0; 1 — an unknown set
set_total_bytes() {
  weights_for "$1" | awk -F'|' '{s+=$2} END{printf "%.0f\n", s+0}'
}

# Purpose: a pre-check of the set's GGUF tensor types — for each downloaded
#   file from the set's table it calls py/gguf_type_check.py (a
#   streaming header parser, no GPU); the SET's verdict = red when ≥1 file
#   is red OR has a format error. A 1:1 check_types port
#   (TPL_DIR→the adapter).
#
# @param 1: weight_set      # the set dir
# @stdout string[]          # the files' verdicts + the set's final line
# @returns integer          # 0 — green; 1 — red / a format error /
#   nothing to check (die — exit 1)
check_types() {
  local set="$1" dir f rc_file out any=0 red=0 err=0
  dir="$MODELS_BASE/$set"
  while IFS='|' read -r f _size _sha _url role; do
    [ -n "$f" ] || continue
    [ "$role" = "mmproj" ] && continue   # the BF16 sidecar: check_types judges the TRUNK (FFN), the tower would be a false red
    case "$f" in *.gguf) ;; *) continue ;; esac   # dir sets (safetensors) carry no gguf trunk — the honesty is the pull sha
    [ -f "$dir/$f" ] || continue
    any=1
    rc_file=0
    out=$(python3 "$ADAPTER_DIR/py/gguf_type_check.py" "$dir/$f") || rc_file=$?
    printf '%s\n' "$out"
    if [ "$rc_file" = 1 ]; then
      red=1
    elif [ "$rc_file" != 0 ]; then
      err=1
    fi
  done < <(weights_for "$set")
  if [ "$any" = 0 ]; then
    local missing=0 f2
    while IFS='|' read -r f2 _s _sh _u _r; do
      [ -n "$f2" ] || continue
      [ -f "$dir/$f2" ] || missing=1
    done < <(weights_for "$set")
    if [ "$missing" = 0 ] && [ -n "$(weights_for "$set")" ]; then
      echo "green — set $set is a dir set (no gguf trunk to type-check; the honesty is the pull sha)"
      return 0
    fi
    die "nothing to check — the weights of set $set are not downloaded ($dir)"
  fi
  if [ "$red" = 1 ] || [ "$err" = 1 ]; then
    echo "RED — will not load (low-bit FFN IQ/BF16/MXFP4/unknown; SPEC §5)"
    return 1
  fi
  echo "green — set $set is loadable"
  return 0
}
