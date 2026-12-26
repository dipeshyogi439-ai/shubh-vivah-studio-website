import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "https://dipeshyogi439-ai.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const prices: Record<string, number> = { Essential: 29900, Premium: 49900, Luxury: 89900 };
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...cors, "Content-Type": "application/json" },
});

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  try {
    const authorization = req.headers.get("Authorization") ?? "";
    if (!authorization.startsWith("Bearer ")) return json({ error: "Login required" }, 401);
    const url = Deno.env.get("SUPABASE_URL");
    const anon = Deno.env.get("SUPABASE_ANON_KEY") ?? Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const keyId = Deno.env.get("RAZORPAY_KEY_ID");
    const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET");
    if (!url || !anon || !service || !keyId || !keySecret) return json({ error: "Payment service configuration missing" }, 500);

    const userClient = createClient(url, anon, { global: { headers: { Authorization: authorization } } });
    const { data: { user }, error: authError } = await userClient.auth.getUser();
    if (authError || !user) return json({ error: "Invalid or expired login" }, 401);

    const body = await req.json();
    const packageName = String(body.packageName ?? "");
    const amount = prices[packageName];
    if (!amount) return json({ error: "Invalid package" }, 400);
    const designName = String(body.designName ?? "");
    if (designName && !["Royal Red", "Royal Emerald", "Ivory Couture", "Card 01", "Card 02", "Card 03"].includes(designName)) {
      return json({ error: "Invalid invitation design" }, 400);
    }

    const rpResponse = await fetch("https://api.razorpay.com/v1/orders", {
      method: "POST",
      headers: {
        Authorization: "Basic " + btoa(keyId + ":" + keySecret),
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        amount, currency: "INR",
        receipt: "svs_" + crypto.randomUUID().replaceAll("-", "").slice(0, 24),
        notes: { user_id: user.id, package_name: packageName, design_name: designName },
      }),
    });
    const rpOrder = await rpResponse.json();
    if (!rpResponse.ok || !rpOrder.id) {
      console.error("Razorpay order creation failed", rpOrder?.error?.code ?? rpResponse.status);
      return json({ error: "Razorpay order could not be created" }, 502);
    }

    const admin = createClient(url, service);
    const { data: saved, error: saveError } = await admin.from("orders").insert({
      customer_id: user.id, user_id: user.id,
      package_name: packageName, design_name: designName || null,
      amount_paise: amount, currency: "INR",
      status: "pending", order_status: "pending", payment_status: "unpaid",
      razorpay_order_id: rpOrder.id,
    }).select("id").single();
    if (saveError || !saved) {
      console.error("Local order save failed", saveError?.message);
      return json({ error: "Payment order could not be linked to your account. Please retry." }, 500);
    }
    return json({ keyId, razorpayOrderId: rpOrder.id, amount, currency: "INR", localOrderId: saved.id });
  } catch (error) {
    console.error("create-razorpay-order error", error);
    return json({ error: "Unable to start checkout" }, 500);
  }
});