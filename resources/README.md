# resources/

Two files in here belong to drifter. The rest came with tilemaker.

    config-drifter.json   ours — the -tc argument to the build
    process-drifter.lua   ours — the -tp argument

    everything else       upstream tilemaker, not read by the drifter build

The build command names both explicitly, so nothing here is picked up by
convention:

    ./bin/sequentially-generate-planet-mbtiles--unix-amd64-v3.1.0 \
      -p ./data/pbf/<extract>.osm.pbf \
      -w ./data \
      -tc ~/.cache/sequentially-generate-planet-mbtiles/tilemaker/resources/config-drifter.json \
      -tp ~/.cache/sequentially-generate-planet-mbtiles/tilemaker/resources/process-drifter.lua

**The upstream files stay where they are on purpose.** This is a fork of an
active project, and the day a tilemaker bug fix is worth pulling, every
upstream file we had moved for tidiness would be a merge conflict. They are
eight small files that do not load, do not build and do not appear in a diff.

`process-openmaptiles.lua` in particular is worth keeping to hand — it is the
canonical implementation of the schema, and it is what to read when adding a
layer and wondering how the thing is normally done.

Lineage, since it is the sort of thing that gets lost: `process-drifter.lua`
was `process-bright.lua`, renamed with mv. `config-drifter.json` was copied
from `config-openmaptiles.json`, which was then removed in 2457aa5 once the
new one was proved by a build.
