```
    ________  ______ _____  ______  __  __  ___    _____  _____
   /___  __/ / ____// ___/ / ____/ / / / / /   |  / __  \/ ___ \
      / /   / /    / /__  / /__   / /_/ / / /| | / /_/  / /  / /
     / /   / /    /  __/  \___ \ / __  / / ___ |/  _, _/ /  / /
 ___/ /__ / /___ / /__   ____/ // / / / / /  | |  / / | /__/ /
/_______/ \_____/______//_____//_/ /_/ /_/   |_/_/  |_\_____/
```

[TIC-80 demo] released @ [Inércia 2026]
First place on the democompo!

Runtime 4:00

### Credits
* Covenant....code/gfx
* Jeenio.....music (during the party while organizing)

### Uses
* [ticbuild] by tenfour
* [Hershey Vector Font] by Paul Bourke 

### Techniques
Source available at [Iceshard Repo]

* Screen 1: Particle system, scrolling tunnel effect, per-scanline palette
* Screen 2: Scroller with polygon-based font, refraction effect (ttri with vbank texture), software raymarcher
* Screen 3: Tunnel effect with vbank transparency, software rendered model with simple lighting
* Screen 4: Software rendered landscape, aurora effect is "shader-like", raymarcher with refraction
* Screen 5: Raymarched scene (SDF baked on startup) with post-processed, depth-aware objects placed after (orb and particle system), polygonal-based scroller
* Screen 6: ttri model with refraction, grow-like tendrils effect with full screen fader
* Screen 7: ttri model, hexagon-based raymarcher, normal raymarcher, morph sdf, color remap-driven refraction effect
* Screen 8: Tunnel (SDF baked on startup) with polygonal-based scroller
* Screen 9: Generated ice texture mapped onto a shifting quad, polygonal-based text

Raymarcher is software-based, fully written in Lua. It operates on a configurable, lower-resolution sampling grid, reconstructing the full-resolution image through edge-aware interpolation of geometric and lighting information, preserving silhouettes and material boundaries while retaining pixel-level shading detail. Performance was achieved through a combination of spatial and temporal optimizations: pre-baking complex static SDFs into quantized voxel grids, caching geometric information, optimizing normal estimation, reducing redundant calculations, and distributing rendering across interleaved bands over  consecutive frames. 

Super-duper special thanks to Jeenio for the impossible challenge he accepted!

[TIC-80 demo]:https://tic80.com/
[Inércia 2026]:https://demozoo.org/parties/5659/
[ticbuild]:https://github.com/thenfour/ticbuild/
[Hershey Vector Font]:https://paulbourke.org/dataformats/hershey
[Iceshard Repo]:https://github.com/DiogoDeAndrade/iceshard