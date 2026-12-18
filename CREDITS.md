# Credits

The ornament images in `fleuron/ornaments/` are made from the sources below: rendered to PNG, trimmed, scaled and turned into shades of gray. The ornament id prefix tells the source.

| Ids | Source | License |
|---|---|---|
| `vo_*`, `vd_*`, `vv_*` | [WelshPixie/vintageart](https://github.com/WelshPixie/vintageart): `ornaments`, `dividers` and `valhalla` folders | CC0 1.0 |
| `fs_*` | [FreeSVG](https://freesvg.org): [black floral flourish](https://freesvg.org/black-floral-flourish-ornament), [color Florentine ornament](https://freesvg.org/color-florentine-ornament), [decorative flourish](https://freesvg.org/decorative-flourish-ornament), [monotype ornaments](https://freesvg.org/monotype_ornaments), [ornamental decoration](https://freesvg.org/ornamental-decoration-clip-art), [ornaments 1](https://freesvg.org/ornaments-1), [page ornament floral decoration](https://freesvg.org/page-ornament-floral-decoration), [vintage floral ornamental design 12](https://freesvg.org/vintage-floral-ornamental-design-12), [acorn and oak leaves divider](https://freesvg.org/acorn-and-oak-leaves-divider), [leaf themed decorative divider](https://freesvg.org/vector-clip-art-of-leaf-themed-decorative-divider), [floral branch decorative divider](https://freesvg.org/floral-branch-decorative-divider), [black floral swirl divider](https://freesvg.org/black-floral-swirl-divider) | CC0 1.0 |
| `wc_*` | Wikimedia Commons, Aldus leaf: [Aldus leaf sw](https://commons.wikimedia.org/wiki/File:Aldus_leaf_sw.svg), [Aldus leaf unicode2766](https://commons.wikimedia.org/wiki/File:Aldus_leaf_unicode2766.svg), [Aldus leaf unicode2767](https://commons.wikimedia.org/wiki/File:Aldus_leaf_unicode2767.svg), [Aldus leaf](https://commons.wikimedia.org/wiki/File:Aldus_leaf.svg), [Feuille aldine du XVIe siècle](https://commons.wikimedia.org/wiki/File:Feuille_aldine_du_XVIe_si%C3%A8cle.svg), [Floral heart](https://commons.wikimedia.org/wiki/File:Floral_heart.svg) | Public domain |
| `fl_*` | Drawn for Fleuron | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): reuse them freely, but credit "Fleuron by Nicat Tagizada" with a link to [this repository](https://github.com/NijatTagizada/fleuron.koplugin) |

The CC0 and public-domain sources need no attribution; the list is kept as a thank you and as a record of where each ornament comes from.

The unit tests follow the layout of [Bookends](https://github.com/AndyHazz/bookends.koplugin): one plain Lua script per module, no test framework, KOReader modules replaced by small stubs.

The updater follows the approach of the [Bookshelf](https://github.com/AndyHazz/bookshelf.koplugin) updater: release notes from GitHub Releases first, then the release ZIP is downloaded and installed.
