# Iosevka SS07 Nerd Font

[Iosevka](https://github.com/be5invis/Iosevka) with the SS07 stylistic set ("Monaco style"), patched with the
[Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) symbols (Powerline, Font Awesome, Material Design, Devicons,
Codicons and the rest). Nerd Fonts only ships the default Iosevka styles, so this repo builds the SS07 ones.

Fonts are attached to the [releases](../../releases). Each zip holds 27 TTFs (9 weights, upright, italic and oblique).

![Specimen of every family with a Powerline prompt](docs/specimen.png)

## Families

| Family | Use | Variants |
|---|---|---|
| IosevkaSS07 | code editors, with ligatures | NF, NFM, NFP |
| IosevkaTermSS07 | terminals (narrow arrows and symbols) | NF, NFM, NFP |
| IosevkaFixedSS07 | strict monospace, no ligatures | NF, NFM, NFP |
| IosevkaSS07Slab | code editors, slab serif | NF, NFM, NFP |
| IosevkaTermSS07Slab | terminals, slab serif | NF, NFM, NFP |
| IosevkaSS07Aile | quasi-proportional sans for UI text and prose | NF |
| IosevkaSS07Etoile | quasi-proportional slab for UI text and prose | NF |

Variants, as named by Nerd Fonts:

- **NF** (`… Nerd Font`): icons may be wider than one cell. Good in editors and GUIs.
- **NFM** (`… Nerd Font Mono`): every icon is exactly one cell wide. Use this in terminals.
- **NFP** (`… Nerd Font Propo`): icons keep their natural width, for proportional contexts.

For a terminal with a Powerline prompt (Powerlevel10k, Starship, tmux status lines) pick
**IosevkaTermSS07 Nerd Font Mono**.

The first three families come straight from the upstream Iosevka release. Upstream does not publish SS07 for Slab,
Term Slab, Aile or Etoile, so those four are built from source with
[`private-build-plans.toml`](private-build-plans.toml). Each one inherits `ss07` unchanged and only sets spacing and
serifs, which keeps the SS07 letterforms. The official Aile and Etoile override some of those letters (`a` among them).

## Powerline separators without gaps

The patch uses the same flags and config as the official Nerd Fonts Iosevka build
(`font-patcher -c --makegroups 4`, plus `-s` for Mono and `--variable` for Propo, Extended widths removed).
The separators U+E0B0 to U+E0B6 therefore come out identical to the official IosevkaTerm Nerd Font: they cover
the whole line from descent to ascent, overlap it by 7 units at the top and bottom, and overlap the neighbouring
cell by 30 units. `scripts/check_powerline.py` prints those numbers for any font so you can compare.

If you still see seams, the terminal is adding space around the glyphs. Set line spacing to exactly 1.0. In iTerm2,
"Use built-in Powerline glyphs" draws the separators itself and also fixes it.

## Build

Needs podman (or docker aliased to podman). Everything runs in containers.

```sh
PN=16 scripts/build.sh 34.9.2     # PN = parallel fontforge jobs
```

1. Downloads the upstream `PkgTTF-Iosevka{,Term,Fixed}SS07` zips.
2. Builds the four custom families from Iosevka source in `node:22` (`scripts/build-custom.sh`).
3. Patches everything in `nerdfonts/patcher:4.27.3` (Nerd Fonts v3.5.1) with networking off.
4. Writes zips and `SHA256SUMS` to `dist/`.

`python scripts/validate.py build/out` (needs `fonttools`) loads every font in full and checks that each Powerline
separator spans the whole line and that Mono icons are one cell wide. The official IosevkaTerm Nerd Font passes the
same check.

To build a new Iosevka release, change the version argument. Already patched sets are skipped; `FORCE=1`
rebuilds everything.

## License

The fonts are under the SIL Open Font License 1.1 (Iosevka by Renzhi Li, see `LICENSE.md` in every zip).
Nerd Fonts glyphs carry their own upstream licenses, listed in the
[Nerd Fonts license notes](https://github.com/ryanoasis/nerd-fonts/blob/master/license-audit.md).
The build scripts in this repo are MIT.
