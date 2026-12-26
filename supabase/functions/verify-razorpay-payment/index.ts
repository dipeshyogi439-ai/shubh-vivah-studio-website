import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "https://dipeshyogi439-ai.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...cors, "Content-Type": "application/json" },
});
const toHex = (bytes: Uint8Array) => Array.from(bytes).map((b) => b.toString(16).padStart(2, "0")).join("");
const safeEqual = (a: string, b: string) => {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
};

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
    const secret = Deno.env.get("RAZORPAY_KEY_SECRET");
    if (!url || !anon || !service || !keyId || !secret) return json({ error: "Payment service configuration missing" }, 500);

    const userClient = createClient(url, anon, { global: { headers: { Authorization: authorization } } });
    const { data: { user }, error: authError } = await userClient.auth.getUser();
    if (authError || !user) return json({ error: "Invalid or expired login" }, 401);

    const body = await req.json();
    const orderId = String(body.razorpay_order_id ?? "");
    const paymentId = String(body.razorpay_payment_id ?? "");
    const signature = String(body.razorpay_signature ?? "");
    const localOrderId = String(body.localOrderId ?? "");
    if (!/^order_[A-Za-z0-9]+$/.test(orderId) || !/^pay_[A-Za-z0-9]+$/.test(paymentId) ||
        !/^[a-f0-9]{64}$/i.test(signature) || !/^[0-9a-f-]{36}$/i.test(localOrderId)) {
      return json({ error: "Invalid payment details" }, 400);
    }

    const cryptoKey = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret),
      { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
    const expected = toHex(new Uint8Array(await crypto.subtle.sign("HMAC", cryptoKey,
      new TextEncoder().encode(orderId + "|" + paymentId))));
    if (!safeEqual(expected, signature.toLowerCase())) return json({ error: "Payment signature is invalid" }, 400);

    const admin = createClient(url, service);
    const { data: orderRow, error: rowError } = await admin.from("orders")
      .select("id,customer_id,user_id,amount_paise,currency,razorpay_order_id,payment_status")
      .eq("id", localOrderId).eq("customer_id", user.id).single();
    if (rowError || !orderRow || orderRow.razorpay_order_id !== orderId) {
      return json({ error: "Order does not belong to this account" }, 403);
    }
    if (orderRow.payment_status === "paid") return json({ verified: true, paid: true, message: "Payment already confirmed" });

    const basic = "Basic " + btoa(keyId + ":" + secret);
    const [orderRes, paymentRes] = await Promise.all([
      fetch("https://api.razorpay.com/v1/orders/" + orderId, { headers: { Authorization: basic } }),
      fetch("https://api.razorpay.com/v1/payments/" + paymentId, { headers: { Authorization: basic } }),
    ]);
    if (!orderRes.ok || !paymentRes.ok) return json({ error: "Razorpay status could not be confirmed" }, 502);
    const [rpOrder, payment] = await Promise.all([orderRes.json(), paymentRes.json()]);
    if (rpOrder.id !== orderId || rpOrder.amount !== orderRow.amount_paise ||
        rpOrder.currency !== "INR" || payment.order_id !== orderId ||
        payment.amount !== orderRow.amount_paise || payment.currency !== "INR" ||
        payment.id !== paymentId) {
      return json({ error: "Payment amount or order does not match" }, 400);
    }
    if (payment.status !== "captured") {
      return json({ verified: true, paid: false, payment_status: payment.status, message: "Payment is not captured yet" }, 409);
    }

    const { data: updated, error: updateError } = await admin.from("orders").update({
      payment_status: "paid", status: "confirmed", order_status: "paid",
      razorpay_payment_id: paymentId,
    }).eq("id", localOrderId).eq("customer_id", user.id)
      .eq("razorpay_order_id", orderId).select("id").single();
    if (updateError || !updated) {
      console.error("Order paid update failed", updateError?.message);
      return json({ error: "Payment received but order confirmation is pending. Contact support." }, 500);
    }
    return json({ verified: true, paid: true, message: "Payment verified and order confirmed" });
  } catch (error) {
    console.error("verify-razorpay-payment error", error);
    return json({ error: "Payment verification failed" }, 500);
  }
});