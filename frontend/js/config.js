// Deploy-time configuration — loads before js/api.js.
// Empty BW_API_BASE = the backend serves this page itself (same origin: Docker,
// local backend). A split deploy (static frontend on Render Static Site or
// Vercel, API on Render) overwrites this file at build time — see
// scripts/build-static.js. Never put secrets here: this file is public.
window.BW_API_BASE = window.BW_API_BASE || '';
