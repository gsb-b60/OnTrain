// Mirrors the Google OAuth profile picture into the public "avatars" bucket
// and stores the Supabase-hosted URL in profiles.avatar_url.
//
// Hotlinking lh3.googleusercontent.com is fragile: Google answers 429 when
// the request carries a localhost Referer/Origin (Flutter web), and the URL is
// not guaranteed to stay valid. Serving the picture from Supabase Storage
// works on every platform and keeps a user-uploaded avatar untouched.
//
// The caller must send the signed-in user's JWT. Writes are scoped to
// avatars/<auth.uid()>/google_<hash>.<ext> and only replace an empty avatar,
// the current provider picture, or an earlier synced copy.

import { createClient } from "npm:@supabase/supabase-js@2";

const AVATAR_BUCKET = "avatars";
const MAX_AVATAR_BYTES = 5 * 1024 * 1024;
const ALLOWED_TYPES = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/gif",
]);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function cleanString(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function extensionFor(contentType: string): string {
  switch (contentType) {
    case "image/png":
      return "png";
    case "image/webp":
      return "webp";
    case "image/gif":
      return "gif";
    default:
      return "jpg";
  }
}

function isGoogleAvatarUrl(url: URL): boolean {
  if (url.protocol !== "https:") return false;
  const host = url.hostname.toLowerCase();
  return (
    host === "googleusercontent.com" || host.endsWith(".googleusercontent.com")
  );
}

async function shortHash(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value),
  );
  return Array.from(new Uint8Array(digest))
    .slice(0, 8)
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  try {
    const authorization = req.headers.get("Authorization");
    const token = authorization?.replace(/^Bearer\s+/i, "").trim();
    if (!token) return json({ error: "Missing authorization" }, 401);

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const publicKey = Deno.env.get("SUPABASE_ANON_KEY") ??
      Deno.env.get("SUPABASE_PUBLISHABLE_KEY") ??
      Deno.env.get("SB_PUBLISHABLE_KEY");
    if (!supabaseUrl || !publicKey) {
      console.error("Missing SUPABASE_URL or public API key");
      return json({ error: "Server is not configured" }, 500);
    }

    // Act as the signed-in user so profile updates and the avatar upload stay
    // constrained by the existing RLS policies.
    const userClient = createClient(supabaseUrl, publicKey, {
      global: { headers: { Authorization: "Bearer " + token } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: userData, error: userError } = await userClient.auth.getUser(
      token,
    );
    if (userError || !userData.user) {
      return json({ error: "Unauthorized" }, 401);
    }
    const user = userData.user;

    const { data: profile, error: profileError } = await userClient
      .from("profiles")
      .select("avatar_url")
      .eq("id", user.id)
      .maybeSingle();
    if (profileError) {
      console.error("Failed to read profile", profileError);
      return json({ error: "Failed to read profile" }, 500);
    }

    const current = cleanString(profile?.avatar_url);
    const meta = (user.user_metadata ?? {}) as Record<string, unknown>;
    const providerUrl = cleanString(meta.avatar_url) ??
      cleanString(meta.picture);

    if (!providerUrl) {
      return json({ avatar_url: current, skipped: "no-provider-avatar" });
    }

    let parsed: URL;
    try {
      parsed = new URL(providerUrl);
    } catch {
      return json({ avatar_url: current, skipped: "invalid-provider-url" });
    }
    if (!isGoogleAvatarUrl(parsed)) {
      return json({ avatar_url: current, skipped: "not-google-avatar" });
    }

    const userFolderPrefix = supabaseUrl +
      "/storage/v1/object/public/" +
      AVATAR_BUCKET +
      "/" +
      user.id +
      "/";
    const hostedObject = current && current.startsWith(userFolderPrefix)
      ? current.slice(userFolderPrefix.length)
      : null;
    const isOwnSyncedCopy = hostedObject?.startsWith("google_") ?? false;

    // A picture the user uploaded through Edit Profile always wins.
    if (current && !isOwnSyncedCopy && current !== providerUrl) {
      return json({ avatar_url: current, skipped: "custom-avatar" });
    }

    const hash = await shortHash(providerUrl);
    if (
      isOwnSyncedCopy &&
      hostedObject!.startsWith("google_" + hash + ".")
    ) {
      return json({ avatar_url: current, skipped: "already-synced" });
    }

    const upstream = await fetch(parsed.toString(), {
      headers: { Accept: "image/*" },
    });
    if (!upstream.ok) {
      return json({
        avatar_url: current,
        skipped: "provider-unreachable",
        provider_status: upstream.status,
      });
    }

    const contentType = (upstream.headers.get("content-type") ?? "")
      .split(";")[0]
      .trim()
      .toLowerCase();
    if (!ALLOWED_TYPES.has(contentType)) {
      return json({
        avatar_url: current,
        skipped: "unsupported-provider-type",
      });
    }

    const image = await upstream.arrayBuffer();
    if (image.byteLength === 0 || image.byteLength > MAX_AVATAR_BYTES) {
      return json({ avatar_url: current, skipped: "provider-image-too-large" });
    }

    const path = user.id +
      "/google_" +
      hash +
      "." +
      extensionFor(contentType);
    if (hostedObject === path) {
      return json({ avatar_url: current, skipped: "already-synced" });
    }

    const { error: uploadError } = await userClient.storage
      .from(AVATAR_BUCKET)
      .upload(path, image, {
        contentType,
        cacheControl: "3600",
        upsert: true,
      });
    if (uploadError) {
      console.error("Failed to store avatar", uploadError);
      return json({ error: "Failed to store avatar" }, 500);
    }

    const { data: publicUrlData } = userClient.storage
      .from(AVATAR_BUCKET)
      .getPublicUrl(path);
    const publicUrl = publicUrlData.publicUrl;

    const { error: updateError } = await userClient
      .from("profiles")
      .update({ avatar_url: publicUrl })
      .eq("id", user.id);
    if (updateError) {
      console.error("Failed to update profile avatar", updateError);
      return json({ error: "Failed to update profile" }, 500);
    }

    if (hostedObject && isOwnSyncedCopy && hostedObject !== path) {
      const { error: removeError } = await userClient.storage
        .from(AVATAR_BUCKET)
        .remove([user.id + "/" + hostedObject]);
      if (removeError) {
        console.error("Failed to remove stale synced avatar", removeError);
      }
    }

    return json({ avatar_url: publicUrl, updated: true });
  } catch (error) {
    console.error("Unexpected sync-google-avatar error", error);
    return json({ error: "Unexpected error" }, 500);
  }
});
