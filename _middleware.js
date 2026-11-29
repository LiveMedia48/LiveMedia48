function base64url(bytes) {
  return btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
async function verifySession(token, secret) {
  if (!token || !secret) return false;
  const parts = token.split(".");
  if (parts.length !== 2) return false;
  const [payload, signature] = parts;
  const key = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"]
  );
  const expected = base64url(await crypto.subtle.sign(
    "HMAC", key, new TextEncoder().encode(payload)
  ));
  if (signature !== expected) return false;
  try {
    const normalized = payload.replace(/-/g, "+").replace(/_/g, "/");
    const data = JSON.parse(atob(normalized));
    return typeof data.email === "string" && data.expires > Math.floor(Date.now() / 1000);
  } catch { return false; }
}
export async function onRequest({ request, env, next }) {
  const url = new URL(request.url);
  const path = url.pathname;
  if (
    path === "/login.html" || path === "/admin.html" ||
    path.startsWith("/api/visitor-auth/") ||
    path.startsWith("/api/auth/") ||
    path.startsWith("/api/admin/") ||
    path === "/favicon.ico"
  ) return next();

  const cookies = request.headers.get("Cookie") || "";
  const token = cookies.match(/(?:^|;\s*)visitor_session=([^;]+)/)?.[1];
  if (await verifySession(token, env.SESSION_SECRET)) return next();

  return Response.redirect(new URL("/login.html", url), 302);
}