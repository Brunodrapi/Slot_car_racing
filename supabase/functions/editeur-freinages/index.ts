// Le rôle vient des app_metadata gérées côté serveur. Les user_metadata sont modifiables par le joueur.
const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Cache-Control': 'private, no-store',
};

Deno.serve(async req => {
  const refus = (status: number) => new Response(null, { status, headers });
  if (req.method === 'OPTIONS') return refus(204);
  if (req.method !== 'GET') return refus(405);
  const authorization = req.headers.get('Authorization');
  if (!authorization || !/^Bearer \S+$/.test(authorization)) return refus(401);
  try {
    const auth = await fetch(Deno.env.get('SUPABASE_URL') + '/auth/v1/user', {
      headers: { authorization, apikey: Deno.env.get('SUPABASE_ANON_KEY')! },
    });
    if (!auth.ok) return refus(auth.status >= 500 ? 503 : 401);
    const user = await auth.json();
    if (user.app_metadata?.role !== 'admin') return refus(403);
    const source = await Deno.readTextFile(new URL('./atelier.js', import.meta.url));
    return new Response(source, { headers: { ...headers, 'Content-Type': 'text/javascript; charset=utf-8' } });
  } catch { return refus(503); }
});
