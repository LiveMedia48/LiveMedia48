function base64url(bytes) {
  return btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
export async function onRequestGet({ request, env }) {
  const url = new URL(request.url);
  const code = url.searchParams.get("code");
  const state = url.searchParams.get("state");
  const cookies = request.headers.get("Cookie") || "";
  const savedState = cookies.match(/(?:^|;\s*)visitor_oauth_state=([^;]+)/)?.[1];
  const headers = new Headers({
    "Cache-Control": "no-store",
    "Set-Cookie": "visitor_oauth_state=; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=0"
  });
  if (!code || !state || !savedState || state !== savedState) {
    return new Response("Google sign-in state check failed. Please try again.", { status: 400, headers });
  }
  if (!env.GOOGLE_CLIENT_ID || !env.GOOGLE_CLIENT_SECRET || !env.SESSION_SECRET) {
    return new Response("Google sign-in is not configured on the server.", { status: 500, headers });
  }
  const redirectUri = `${url.origin}/api/visitor-auth/callback`;
  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      code, client_id: env.GOOGLE_CLIENT_ID, client_secret: env.GOOGLE_CLIENT_SECRET,
      redirect_uri: redirectUri, grant_type: "authorization_code"
    })
  });
  const tokens = await tokenResponse.json();
  if (!tokenResponse.ok || !tokens.id_token) {
    return new Response("Google authentication failed.", { status: 401, headers });
  }
  const verifyResponse = await fetch(
    `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(tokens.id_token)}`
  );
  const user = await verifyResponse.json();
  const now = Math.floor(Date.now() / 1000);
  if (!verifyResponse.ok || user.aud !== env.GOOGLE_CLIENT_ID ||
      !["accounts.google.com", "https://accounts.google.com"].includes(user.iss) ||
      Number(user.exp) <= now || user.email_verified !== "true" || !user.email) {
    return new Response("Google account verification failed.", { status: 401, headers });
  }
  const payload = base64url(new TextEncoder().encode(JSON.stringify({
    email: user.email.toLowerCase(), expires: now + 2592000
  })));
  const key = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(env.SESSION_SECRET),
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"]
  );
  const signature = base64url(await crypto.subtle.sign(
    "HMAC", key, new TextEncoder().encode(payload)
  ));
  headers.append("Set-Cookie",
    `visitor_session=${payload}.${signature}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000`);
  headers.set("Location", "/");
  return new Response(null, { status: 302, headers });
}