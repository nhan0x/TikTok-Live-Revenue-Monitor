# Phase 1 — API Feasibility Report

**Project:** TikTok LIVE Revenue Monitor (Seller-VN)
**Date verified:** 2026-11-19
**Source:** TikTok Shop Partner Center API Reference (`partner.tiktokshop.com/docv2`), read from the rendered pages on that date.
**Status:** This report covers documentation only. Nothing has been tested against a real API response yet.

---

## 1. Headline findings

1. **Two of the three endpoint paths in the brief are wrong. They do not exist at version `202609`.**
   | Brief said | Documented path |
   |---|---|
   | `/analytics/202609/shop_lives/overview_performance` | `/analytics/202508/shop_lives/overview_performance` |
   | `/analytics/202609/shop_lives/performance` | `/analytics/202509/shop_lives/performance` |
   | `/analytics/202512/shop/{live_id}/products_performance` | ✅ same |

   I found no `202609` version of either endpoint in the Analytics section.

2. **The three Shop Analytics endpoints are not real-time.** The overview and session-list endpoints take whole days (`start_date_ge`/`end_date_lt` in `YYYY-MM-DD`) and return `latest_available_date`, the latest day whose data is ready. The minute-level endpoint says it returns data only **after the session is finished**. The products endpoint does not document freshness.
   ➜ Building a "GMV growth every 5 minutes during a LIVE" report on these endpoints alone is **probably not possible**. This must be confirmed with a real call during a LIVE (see §6).

3. **A real-time option exists, but it uses a different authorization model.** `Get Live Room Core Stats` (`/analytics/202502/live_rooms/{live_room_id}/core_stats`) returns `current_visitor_count` and cumulative GMV, so it is clearly designed for a session in progress. However, it is a **Creator API**:
   - scope `creator.data.live.read.public`
   - a **creator** access token (`user_type = 1`), not a seller token
   - no `shop_cipher`

   The TikTok account that hosts the LIVE (for example, the Forest Hair official account) would have to authorize the app as a creator. App eligibility for creator scopes in Vietnam is **unverified**.

4. **Stock is not available from any LIVE endpoint.** Available stock would need a separate Product API call, which needs its own scope.

---

## 2. Endpoint details (as documented)

All endpoints below share these properties:
- Host: `https://open-api.tiktokglobalshop.com`
- Method: `GET`
- Query parameters: `app_key`, `sign`, and `timestamp` (UTC seconds) are always required.
- Headers: `content-type: application/json` and `x-tts-access-token`.

### API 01 — Get Shop LIVE Performance Overview
- **Path:** `/analytics/202508/shop_lives/overview_performance`
- **Scope:** `data.shop_analytics.public.read`
- **Token:** seller (`user_type = 0`)
- **Query parameters:**

  | Parameter | Required | Values / notes |
  |---|---|---|
  | `shop_cipher` | Yes | |
  | `start_date_ge` | Yes | `YYYY-MM-DD`, shop timezone |
  | `end_date_lt` | Yes | `YYYY-MM-DD`, exclusive |
  | `with_comparison` | No | `true` or `false` |
  | `granularity` | No | `ALL` or `1D` |
  | `currency` | No | `USD` or `LOCAL`; default `LOCAL` |
  | `account_type` | No | `ALL`, `OFFICIAL_ACCOUNTS`, `MARKETING_ACCOUNTS`, or `AFFILIATE_ACCOUNTS`; default `ALL` |

- **Response fields:** `data.performance.intervals[]` contains:
  - `start_date`, `end_date`
  - `gmv{amount,currency}`
  - `sku_orders`, `customers`, `units_sold`
  - `click_to_order_rate`, `click_through_rate`

  The response also includes `comparison_intervals[]` and `latest_available_date`.
- **Not returned:** viewers, impressions, and GMV over time within a day.
- **Documented error:** `36009003` (internal error, retry).

### API 02 — Get Shop LIVE Performance List
- **Path:** `/analytics/202509/shop_lives/performance`
- **Scope:** `data.shop_analytics.public.read`
- **Token:** seller
- **Query parameters:**

  | Parameter | Required | Values / notes |
  |---|---|---|
  | `shop_cipher` | Yes | |
  | `start_date_ge` | Yes | `YYYY-MM-DD` |
  | `end_date_lt` | Yes | `YYYY-MM-DD` |
  | `page_size` | No | Maximum 100, default 10 |
  | `page_token` | No | |
  | `sort_field` | No | `gmv`, `products_added`, `different_products_sold`, `sku_orders`, `items_sold`, `customers`, or `24h_live_gmv` |
  | `sort_order` | No | `ASC` or `DESC` |
  | `currency` | No | |
  | **`account_type`** | No | `ALL` (default), `OFFICIAL_ACCOUNTS`, `MARKETING_ACCOUNTS`, or `AFFILIATE_ACCOUNTS` |

- **Response fields:** `data.live_stream_sessions[]` contains the following:

  | Group | Fields |
  |---|---|
  | Session | `id` (LIVE ID), `title`, `username`, `start_time`, `end_time` (Unix seconds, returned as strings) |
  | `sales_performance` | `gmv`, `products_added`, `different_products_sold`, `created_sku_orders`, `sku_orders`, `items_sold`, `customers`, `avg_price`, `click_to_order_rate`, `24h_live_gmv` |
  | `interaction_performance` (official and marketing accounts only; omitted for affiliates) | `acu`, `pcu`, `viewers`, `views`, `avg_viewing_duration`, `comments`, `shares`, `likes`, `new_followers`, `product_impressions`, `product_clicks`, `click_through_rate` |

  The response also includes `latest_available_date`, `next_page_token`, and `total_count`.
- **Not returned:** LIVE impressions (room impressions), duration as a field (it can be derived from `end_time - start_time`), and status.

### API 03 — Get Shop LIVE Products Performance List
- **Path:** `/analytics/202512/shop/{live_id}/products_performance`
- **Scope:** `data.shop_analytics.public.read`
- **Token:** seller
- **Coverage:** official and marketing accounts only
- **Query parameters:**

  | Parameter | Required | Values / notes |
  |---|---|---|
  | `shop_cipher` | Yes | |
  | `sort_field` | No | `gmv`, `items_sold`, `customers`, `created_sku_orders`, `sku_orders`, `main_orders`, `product_impressions`, or `product_clicks` |
  | `sort_order` | No | |
  | `currency` | No | |

  There is no pagination parameter.
- **Response fields:** `data.products[]` contains the following:

  | Group | Fields |
  |---|---|
  | Product | `id`, `name` |
  | `sales` | `direct_gmv`, `items_sold`, `customers`, `created_sku_orders`, `sku_orders`, `main_orders`, `avg_price`, `payment_rate` |
  | `traffic` | `product_impressions`, `ctr`, `add_to_cart_count`, `click_to_order_rate{sku_order_ctor,main_order_ctor}`, `gpm.watch_gpm`, `produt_clicks` |

  ⚠️ `produt_clicks` is spelled this way in the official docs. Do not "fix" the spelling until a real response confirms the actual key.
- **Not returned:** stock.

### Extra endpoint 1 — Get Shop LIVE Minute Performance
- **Path:** `/analytics/202510/shop_lives/{live_id}/performance_per_minutes`
- **Scope:** `data.shop_analytics.public.read`
- **Token:** seller
- **Availability:** after the session ends only; official and marketing accounts only
- **Response fields:**
  - `overall`: `live_title`, `start_time`, `end_time`, `duration`, `gmv`, `items_sold`, `unique_viewers`, **`impressions`** (LIVE impressions)
  - `intervals[]` (per minute, up to 100 per page): sales, traffic (`viewers`, `views`, `impressions`, `product_impressions`, `ctr`, `enter_room_rate`), interactions, and conversion
- **Use:** the post-LIVE "GMV over time" chart, plus impressions and duration.

### Extra endpoint 2 — Get Live Room Core Stats (real-time candidate)
- **Path:** `/analytics/202502/live_rooms/{live_room_id}/core_stats`
- **Scope:** `creator.data.live.read.public`
- **Token:** **creator** (`user_type = 1`)
- **Response fields:** `stats` contains:
  - Sales: `sales` (units), `local_gmv`, `created_order_count`, `paid_order_count`, `buyer_count`, `local_unit_price`
  - Audience: `current_visitor_count`, `peak_concurrent_user_count`, `watch_pv`, `avg_watching_duration`
  - Products: `product_view_count` (product impressions), `product_reach_count` (product clicks), `click_through_rate`, `click_order_rate`
  - Interactions: accumulated comments, shares, and new followers
- **Documented errors:**
  - `66009302`: invalid room ID
  - `66009315`: no permission
- **Open questions:**
  - How to obtain `live_room_id`, and whether it equals the shop `live_id`
  - Whether Vietnam creators are eligible
- Related creator endpoints exist and are not yet reviewed: Live Room Product Stats, GMV and Order Trends, Traffic Performance.

---

## 3. Metric availability matrix

| UI metric (screenshots) | Source | Status |
|---|---|---|
| LIVE name / ID / start time | API 02 | ✅ Documented |
| Duration | API 02 (derived) or minute endpoint `duration` | ✅ |
| Recorded GMV (per session) | API 02 `gmv`, minute `overall.gmv` | ✅ Daily or post-LIVE |
| GMV during LIVE (live updates) | Core Stats `local_gmv` | ⚠️ Creator token needed |
| Items sold | API 02 `items_sold`, Core Stats `sales` | ✅ |
| Viewers | API 02 `viewers` (official/marketing only), minute `unique_viewers` | ✅ |
| Views | API 02 `views`, Core Stats `watch_pv` | ✅ |
| LIVE impressions | Minute endpoint `impressions` (post-LIVE only) | ⚠️ Not in API 02 |
| GMV over time | Minute endpoint intervals | ⚠️ Post-LIVE only |
| Product name / ID / GMV | API 03 (`direct_gmv`) | ✅ |
| Product impressions / CTR / add-to-cart | API 03 | ✅ |
| Items sold per product | API 03 | ✅ |
| **Available stock** | None of these endpoints | ❌ Unsupported here; needs a Product API |
| Direct vs. indirect vs. attributed GMV | API 03 gives **direct** only; API 02 gives `gmv` plus `24h_live_gmv` | ⚠️ No "indirect" or "attributed" field documented |

### GMV definitions as documented (do not sum these)
| Field | Documented definition |
|---|---|
| `gmv` (API 02) | "Overall GMV for the live" |
| `24h_live_gmv` | Paid within 24 hours of viewing, **including returns/refunds** |
| `direct_gmv` (API 03) | Paid directly from the LIVE, **including returns/refunds** |
| Minute `gmv` | Placed directly from the LIVE, including returns/refunds |

These are **gross** figures. They include refunded orders, so they are not net revenue. Treat every one of them as "Recorded GMV".

---

## 4. Authorization prerequisites

1. A **TikTok Shop Partner Center** developer account and an app. The app category must match a "Seller" registration region and target market of **Vietnam**. The docs' "View app categories" selector decides which APIs a category can call. This is not verified for VN.
2. The app must request scope **`data.shop_analytics.public.read`**. Scopes go through TikTok review, and creating an app does **not** grant access automatically.
3. Seller OAuth flow (standard TikTok Shop v2):
   1. The seller opens the app's authorization link.
   2. TikTok redirects to your Redirect URL with `code`.
   3. Your backend calls Get Access Token with `app_key`, `app_secret`, `auth_code`, and `grant_type=authorized_code`.
   4. You store `access_token`, `refresh_token`, and their expiry times.
   5. Before expiry, you refresh with `grant_type=refresh_token`.

   The exact token-endpoint fields and lifetimes are referenced from the Authorization guide. I will re-verify them in Phase 3 before coding.
4. Call **Get Authorization Shop** to obtain `shop_cipher`.
5. **Request signing:** sign every call with HMAC-SHA256 using `app_secret` over path and sorted parameters. The algorithm is in "How to call TikTok Shop APIs". It will be implemented in the Node.js backend in Phase 3 and verified with the API Testing Tool.
6. For real-time data only: a creator-type authorization with scope `creator.data.live.read.public`. Eligibility is unknown.

---

## 5. Architecture recommendation

```
TikTok Open API ──► backend (Node/TS: OAuth callback, token refresh, signing, normalize)
                        │  exposes internal endpoints e.g. GET /internal/lives, /internal/live/:id/products
                        ▼
                    n8n (schedule, orchestration, alerts) ──► PostgreSQL ──► Telegram
```

- **The backend is required.** n8n cannot keep `app_secret` signing and token refresh clean, so a small Node/TS service does that work.
  - It handles OAuth, token storage (encrypted in Postgres), HMAC signing, retry and backoff, and response normalization.
  - n8n calls the backend over the internal Docker network. It never touches secrets.
- **Two operating modes:**
  1. **Mode A (guaranteed by docs):** daily and post-LIVE reporting. It polls API 02 for sessions; once a session has an `end_time`, it pulls API 03 and the minute endpoint and sends a full Telegram summary. A 5-minute schedule still works to detect newly finished sessions and data refreshes.
  2. **Mode B (if verified):** in-LIVE reports every 5 minutes. This depends on either (a) API 02/03 actually returning same-day partial data, or (b) creator authorization for Core Stats.
- **Schema change:** the schema needs `gmv_24h`, `currency`, `account_type`, `username`, `sku_orders`, `customers`, `latest_available_date`, and a `gmv_type` discriminator. `stock` stays nullable, marked unsupported.

---

## 6. Implementation plan

| Step | Phase | Action | Gate |
|---|---|---|---|
| 1 | You | Create or confirm a Partner Center app (Seller, VN). Request `data.shop_analytics.public.read`. Set the Redirect URL. | Scope approved |
| 2 | 2 | Docker Compose: Postgres, n8n, backend, Caddy (HTTPS); `.env.example`; backups | Health checks pass |
| 3 | 3 | Backend: OAuth callback, token exchange and refresh, Get Authorization Shop, signer | Real token stored |
| 4 | 3 | **Feasibility test:** call API 02 and API 03 **during a live session** every 5 minutes. Record whether today's session appears and whether its GMV moves. | Decides Mode A or Mode B |
| 5 | 3 | If Mode B is needed: check creator authorization eligibility for Core Stats | Decision |
| 6 | 4 | Migrations, idempotent upserts (unique on `shop_id, live_id, snapshot_at`), raw JSON retention | Snapshots verified |
| 7 | 5 | n8n workflows 02–06 as importable JSON | Telegram test messages |
| 8 | 6–7 | Failure tests and documentation | Test report |

---

## 7. Summary

**Technically possible (documented):**
- Session list with GMV, items sold, viewers, views, and product impressions/clicks
- Per-product direct GMV, impressions, CTR, add-to-cart, and items sold
- Post-LIVE minute-level timeline with LIVE impressions and duration
- Daily overview
- Seller OAuth with automatic refresh

**Requires TikTok approval:**
- Partner Center app registration for Vietnam
- The `data.shop_analytics.public.read` scope
- For real-time data: the `creator.data.live.read.public` scope and creator authorization
- For stock: a Product API scope

**Uncertain:**
- Whether API 02 and API 03 return data **during** a LIVE or only after `latest_available_date` advances (likely T+1 or post-LIVE)
- Vietnam eligibility of each API category
- Rate limits (not documented on these pages)
- Whether `live_room_id` equals `live_id`
- Token lifetimes
- `produt_clicks` spelling in real responses
- No "indirect" or "attributed" GMV field exists in these endpoints

**What you must do next:**
1. Log in to TikTok Shop Partner Center. Confirm or create an app with the **Seller** category for **Vietnam**, then tell me the app category name. Do **not** share the secret.
2. In the app's API scope settings, check whether **TikTok Shop Analytics** is listed and approved, and whether **Live Data (creator)** is offered.
3. Choose a domain or subdomain for HTTPS. This will host the OAuth Redirect URL, for example `https://monitor.yourdomain.com/oauth/callback`.
4. Confirm the Forest Hair LIVEs are hosted from the shop's **official** or **marketing** account. Affiliate-hosted LIVEs get no viewer or product data.
5. Approve starting Phase 2 (infrastructure).
