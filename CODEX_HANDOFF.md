# Windows startup handoff

## State

Start with AGENTS.md. The owner speaks Brazilian Portuguese. The local base is Hottuck71/ResortRecomp main at fcd9ebe5785f03d67d43aa122d4fd100b236b491 (v1.2.0, 15 commits, 10 tags). Keep the original history, LICENSE, Lane Carle credits, resource metadata and notices. No release. No gameplay, interface, controller or graphics feature changes.

The target is Windows x64, Ryzen 5 5600GT, RX 7600 and 32 GB RAM. The reported symptom is a console with no game window across multiple releases. No user runtime logs were available. In particular, analysis/native/run-window.txt is ignored and absent from the upstream history. All four acceptance checks remain open.

## Findings and changes

- Launcher checks the RZTE01 first-release main.dol SHA-256, toolkit version, build stamp and executable. A plain setup uses DolRecomp, patches chunks, links with the bundled UCRT64 compiler and removes build intermediates. A stale compiled game cannot pick up changed runtime source. Use a fresh test folder and 1.2.0-startup1. Keep release.txt in place for local paths. The launcher initializes a new save there. Never run setup in the user's existing folder.
- The game defaults to headless mode and developer paths without arguments. Play supplies --window 1, --game, --nand, --report analysis/native/run-window.txt, graphics settings and the working directory. launcher.log records process creation, PID and exit while the launcher is open. No room codes or complete command lines are logged. A loader failure can precede runtime entry. In the v1.2.0 binary imports SDL3 requires VCRUNTIME140 and Dawn also requires VCRUNTIME140_1, MSVCP140 and MSVCP140_ATOMIC_WAIT. Verify x64 dependencies on the actual machine.
- startup.log appends immediately flushed UTC, PID and thread records, starting before argument parsing. The fallback is %TEMP%/ResortRecomp-startup.log. Trace the report open, handler, memory, mods, disc files, DOL load, input, graphics, audio, IOS, CPU dispatch, first GX consume and shutdown. Retain the existing crash stack and frame report. Close the report after graphics shutdown so warnings still have a live stream. Added checks for truncated metadata, invalid FST ranges, DOL sections and invalid memory copies. These are structural checks, not full disc authentication.
- Inspected Aurora f77492f, SDL 3.4.20 and the adapter patch. Aurora calls log_system_information even when info output is filtered. system_info.cpp uses synchronous WMI and Next(WBEM_INFINITE) before video startup. It also enumerates DXGI adapters. The pinned static archive isolates this optional logger in system_info.cpp.obj. The glue supplies its own logger to skip both inventory operations. The control probe retains the original via RR_ORIGINAL_SYSTEM_INFO. This is a candidate fix. A difference between probes implicates the inventory path, without isolating WMI from DXGI.
- Aurora initializes SDL video/events and creates a hidden window before Dawn selects a device. The preferred Windows order, when enabled, is D3D12, Vulkan, D3D11. An explicit request can fall back. Adapter and device WaitAny calls have five-second timeouts, which do not bound synchronous driver calls. Inspect actual adapter name, driver, type and backend in the Aurora info callback. Fast and low are preferences only. Explicit fast clears an inherited low preference. No GPU or API was forced as default.
- SDL_ShowWindow failure used to be only a warning. A hidden window can enter SDL_WaitEvent before the first begin_frame. Retry showing once and report failure. Keep pumping events between false frame returns, sleep 10 ms and limit first-frame retries to 30 seconds. Normal pauses have no deadline. This cannot interrupt a call that never returns. Only end an open frame, including during shutdown. The probe supervisor has a separate 60-second deadline.
- The host GX ring and CPU thread start after initial frame acquisition. Aurora has its own GX FIFO worker. The 64 MiB host ring, field fence and 1024-entry return queue can exert backpressure in opposite directions. Added wait markers and an atomic stop flag. No queue drops or forced unlocks. A missing window alone does not demonstrate a GX deadlock.
- Corrected the source build's fixed C:/Tools linker search path, explicit DLL staging and local install protection. Upstream's actual v1.2.0 ZIP already carries SDL3, Dawn and DXC. A source packaging issue alone does not explain this user's symptoms.

## Build and validation

Use a fresh, short Windows checkout without spaces. Follow docs/BUILDING.md and run these commands from its root.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\setup-tools.ps1
powershell -ExecutionPolicy Bypass -File scripts\build-toolkit.ps1 -Version 1.2.0-startup1
powershell -ExecutionPolicy Bypass -File scripts\build-startup-probes.ps1
```

Test in exports/ResortRecomp after the last step. The ZIP emitted earlier by build-toolkit does not include the probes. Follow docs/DIAGNOSTICO.md. A full source build with MSYS2 and Windows PowerShell has not run here.

- On Linux, cross-compiled the Windows x64 launcher, two probes and graphics object with MinGW-w64 GCC 14.2 POSIX, UCRT, pinned ImGui v1.91.9b-docking, Aurora f77492f and SDL 3.4.20 headers. Used the original v1.2.0 toolkit libraries and compiler runtime (ZIP SHA-256 db7cba0e22bf64ecc5515b9feceb3bf1512a9f05821a986c8304397d32d57d02). The local diagnostic ZIP uses those toolkit files, the new launcher, probes, glue, host sources and scripts. No disc, translated code, game executable or saves.
- Verified PE x64 and resolved all named imports from packaged DLLs for the new launcher and probes. Confirmed the original WMI code is linked only in the control probe. All host C sources linked in a separate smoke test with synthetic dispatch and conversion stubs. The smoke executable is excluded. This test cannot run the game.
- Run `bash tests/run-startup.sh ../aurora ../SDL` with those pinned source trees. Five synthetic disc tests and four simulated frame cases cover immediate success, delayed readiness, quit and 30-second expiry. PowerShell 7 on Linux parsed the scripts. Six mock subprocesses exercised the supervisor and a synthetic report ZIP excluded an unrelated file. The Wine server could not start in this environment. No Windows, GPU, sport, menu or reopen result is claimed.

## Continue

Check the actual origin/main and tags before pushing any local changes. Never force-push. Read the latest reports from a separate test install. Correlate PID and time, keeping game and probe entries distinct. Compare control and patched auto/fast first. For a driver failure compare requested and selected backends and adapter names. For a stall before the first Dawn message, narrow the remaining SDL and surface setup calls in the pinned Aurora source. For a stall after CPU dispatch compare the same launcher arguments with --gx-thread 0 in an isolated test folder. This only disables the host ring. Preserve the original installation. Record the exact last successful stage, error and retest of window, menu, one sport, normal exit and repeated reopen on the owner's PC.
