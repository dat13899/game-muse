# Sprint 101 — FPS Optimization (v2.4.0)
Đạt yêu cầu 2026-12-15. Bench trước: 486k prims, 236 calls (render phần mềm VM).
- MSAA 4x->2x, shadow map 2048->1024, khoảng bóng 200->160m.
- Tầm nhìn: tán cây 620->400m, chunk nhà 650m.
- Bench lại so prims/calls/ms, test UNIT+E2E.
