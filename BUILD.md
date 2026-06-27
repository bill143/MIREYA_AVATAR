# MIREYA_AVATAR — Front-Facing Hero Avatar Build

**Run this on the RTX 5080 desktop, NOT the AMD laptop.**
LAM/TRELLIS/DiffusionLight are CUDA-only. The AMD 840M laptop where this repo
was authored cannot build them.

Project root on the desktop: wherever you clone it (e.g. `C:\dev\01_PRODUCTION\Mireya_AI`).
`run_build.ps1` is self-locating — it uses its own folder as the root and clones
LAM/TRELLIS/DiffusionLight as siblings next to it. Paths below are relative to that root.
Source photo (already committed): `<root>\input\source.jpg`
Output: `<root>\output\`

---

## Locked path (no forks)
- Hero shot, front-facing only. No 360.
- Garment baked from the photo. No Marvelous Designer.
- Face rig-ready (FLAME) so it can smile/talk later.
- Deliverable = a rig-ready FACE layer + a baked BODY layer composited for one
  hero frame. NOT one fully-rigged whole-body mesh. (This is deliberate — it
  avoids the splat-to-mesh merge.)

## Tools (all confirmed released + cloneable)
| Role | Tool | Repo | Note |
|---|---|---|---|
| Head (rig-ready) | LAM | github.com/aigc3d/LAM | Feed-forward FLAME Gaussian head |
| Body + garment | TRELLIS | github.com/microsoft/TRELLIS | Image->3D, baked texture, ~16GB fits 5080 |
| Lighting | DiffusionLight | github.com/DiffusionLight/DiffusionLight | Single-photo -> HDRI probe |
| Render/composite | Blender (Cycles) | blender.org | Free |
| Body (PARKED) | PSHuman | github.com/pengHTYX/PSHuman | Needs 40GB+ VRAM — does NOT fit 16GB 5080 |

## Fidelity tiers (enforce; degrade gracefully)
- **T1 identity-critical (must be near-exact):** face bone structure, eye
  shape/color, nose, jawline, skin tone, front hair color/curl/volume.
  Standard: someone who knows her recognizes her instantly.
- **T2 appearance-important (faithful, minor deviation OK):** open-teeth smile,
  garment colors (heather-blue, black), rough cut (racerback, shorts),
  front body/clothing proportions.
- **T3 plausible-only (synthesize, LABEL as such, never claim accuracy):**
  back of head/body, occluded legs, garment rear, watch dial, strand hair.

---

## Execution order

### STEP 0 — Recon gate (DO NOT SKIP)
1. `nvidia-smi` — must show **RTX 5080**. If absent / shows AMD -> STOP, wrong machine.
2. `nvcc --version` — must be **CUDA 12.8+** (Blackwell sm_120 needs >=12.8; 12.6 fails).
3. `conda create -n mireya python=3.10 -y` (Python 3.14 has no torch wheels).
4. Install **PyTorch cu128** (Blackwell). Before compiling any CUDA extension:
   `set TORCH_CUDA_ARCH_LIST=12.0`  (forces sm_120 build).
   Expect this override — several repos pin older CUDA that lacks Blackwell.
5. Confirm `input\source.jpg` exists.

### STEP 1 — LAM install
- `git clone --recursive git@github.com:aigc3d/LAM.git` into `C:\dev\`
- READ LAM's actual README. Follow its real install + script names. No placeholders.
- If a CUDA extension fails on sm_120: ensure CUDA 12.8+, re-set
  `TORCH_CUDA_ARCH_LIST=12.0`, rebuild from source.

### STEP 2 — Generate head (T1 gate)
- Input: `C:\dev\Mireya_AI\input\source.jpg`
- Run LAM's documented preprocessing (face detect + FLAME track + crop) + inference
  -> FLAME-rigged Gaussian head with front hair volume.
- **GATE: face recognizable?** If no -> STOP, report cause (data limit vs tool limit).

### STEP 3 — Hero render of head
- Render head front-facing, high-res. Keep FLAME rig intact for later smile/talk.

### STEP 4 — Body + garment (TRELLIS)
- `git clone https://github.com/microsoft/TRELLIS` -> install -> run image->3D on
  `source.jpg`. Textured clothed body, garment baked from photo colors+front cut (T2).
- Add a stock white watch (T3 — dial not legible in one photo; label synthetic).
- **Composite LAM head onto TRELLIS body.** Render both to identical camera + light;
  2D neck composite with color/shade match. This is the one hard step — do carefully.
- Note: LAM head=FLAME parametric, TRELLIS body=free mesh. No shared parametric
  head space, so this is a composite, not a single-mesh merge (by design).

### STEP 5 — Scene + light
- `git clone https://github.com/DiffusionLight/DiffusionLight` -> run on `source.jpg`
  -> HDRI light probe.
- Load HDRI as image-based lighting in Blender Cycles. Background = photo patio plate
  (or matte). Render head+body under the measured warm front light.
- Export final hero image to `output\`.

### STEP 6 — Fidelity report
- For any element below its tier standard: name element + tier + cause
  (data limit = not in photo; tool limit = method can't do it).
- Never present a T3 element as reconstructed truth.

---

## Known honest limits (stated up front)
- **Strand hair:** T3, tool limit. No single-image tool here does strands; Gaussian/coarse only.
- **Watch dial, garment rear, back of head/body, occluded legs:** T3, data limit. Not in one front photo. Hero is front-facing so rear is unseen anyway.
- **PSHuman:** parked, VRAM limit (40GB+ vs 16GB on 5080). Only revisit on an A100/6000-class card.
- **Whole-body rig:** not delivered. Rig lives on the head layer; body is a baked hero layer.
