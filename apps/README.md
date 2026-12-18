<!-- @summary Client applications root; the Flutter Android app arrives in P01 and the landing site in P19. -->
# apps
Client applications live here. `apps/mobile` (Flutter Android, from P01) is the first client; `apps/landing` (static site, from P19) comes later.
Each application folder keeps its own manifest, source, tests and build files.
Do not put shared Rust crates or server code here; they live in `core/` and `server/`.
