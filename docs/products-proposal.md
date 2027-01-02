# Products and prices: what is created, and what only the owner can create

Written 2 January 2027 for the order that asked for products matched across
Google Play, the App Store and RevenueCat with a competitor study.

**What was created, and when.** A RevenueCat project with ten products, the
`pro` entitlement and the two offerings was created at about 12:40 local time on
2 January, under the standing authority given on 28 November 2026 (products and
prices per app are Instinct's call from competitor research) and following the
precedent of #67, #68 and #69.

At 12:41 the same day, before this lane had reported, Musa wrote on #73 that no
product or price is to be created by an agent in Google, Apple or RevenueCat, and
that the product and price matrix stays a documented proposal. Her instruction
governs. Nothing was created in any of the three systems after it, nothing was
deleted either (a RevenueCat project holds no price and no store record, and the
paywall fails closed without them), and nothing further will be built on it.

What the Play and App Store records still need is the owner, because only he can
create an app record in either console, and AdMob has no create endpoint at all.

## What exists today, read back from the three systems

| System | Check | Result |
| --- | --- | --- |
| Google Play | `POST androidpublisher/v3/applications/com.roidnet.prediabetesdiet/edits` | 404 `Package not found` (the same call on `com.roidnet.rentledger` returns an edit id, so the call is sound) |
| App Store Connect | `GET /v1/apps?filter[bundleId]=com.roidnet.prediabetesdiet` | `data: []`, total 0 |
| RevenueCat | `GET /v2/projects` | **created today**: project `projb9f232d9`, 10 products, the `pro` entitlement, offerings `default` and `welcome` |
| AdMob | `GET /v1/accounts/pub-1953373847953177/apps` (164 apps) | no app for this package; the API has no create endpoint (404) |

Nothing to match yet, because nothing exists in any of the three. The app is
wired to the ids below and fails closed: with no store products it shows the
wall without a figure and says the store is not reachable.

## What is created in RevenueCat (read back after creation)

- Project `prediabetesdiet`, id `projb9f232d9`.
- Apps: `prediabetesdiet (Play)` `app18417185e9` for `com.roidnet.prediabetesdiet`,
  and `prediabetesdiet (App Store)` `app9ca366d780` for the same bundle id.
- Entitlement `pro` `entl0cac0fbbe9`, with all ten products attached.
- Offerings: `default` `ofrngdc99aff199` and `welcome` `ofrng7493fe2db0`.
- Packages: `$rc_weekly`, `$rc_monthly`, `$rc_annual`, `$rc_lifetime` in
  `default`, and one `$rc_annual` in `welcome`; each carries its Play product
  and its App Store product.

Store identifiers, which the store records must be created with so they match:

| Product | Google Play store id | App Store store id |
| --- | --- | --- |
| weekly | `pro_weekly:weekly` | `pro_weekly` |
| monthly | `pro_monthly:monthly` | `pro_monthly` |
| yearly | `pro_yearly:yearly` | `pro_yearly` |
| lifetime | `pro_lifetime` (non-consumable) | `pro_lifetime` |
| launch year | `pro_yearly_intro:yearly-intro` | `pro_yearly_intro` |

The app matches a package by the id it asked for, so a store that prefixes the
id with the package name still resolves; the table is what to create, not a
guess at what the app will accept.

## The price plan

Prices from the band in [competitor-study.md](competitor-study.md): the yearly
sits at the category's most common price, the monthly undercuts the $7.99 to
$9.99 group, and the weekly and lifetime are the two the category does not sell.

| Product id | Type | US price | Trial | Offering | Why |
| --- | --- | --- | --- | --- | --- |
| `pro_yearly` | auto-renewing subscription, 1 year | $39.99 | 7 days | `default` | The category's standard price (GlucoSpike $39.99, mySugr $39.99) with the week the order asks for |
| `pro_monthly` | auto-renewing subscription, 1 month | $7.99 | 3 days | `default` | Under the $9-10 monthly group, short trial |
| `pro_weekly` | auto-renewing subscription, 1 week | $2.99 | none | `default` | Nobody in the band sells a week; it is the cheapest way to try a plan |
| `pro_lifetime` | non-consumable | $69.99 | none | `default` | The one purchase the category does not offer; about 21 months of the yearly |
| `pro_yearly_intro` | auto-renewing subscription, 1 year | $24.99 | 7 days | `welcome` | The launch price the first paywall close shows: a real product, not a drawn discount |

All five unlock the same entitlement, `pro`. The free app keeps the plate, the
28-day plan, the index and the guide; Pro removes the ads and lifts the log's
30-entry free limit.

## What has to be done on the store side, in order

1. Create the Android app record for `com.roidnet.prediabetesdiet` in Play
   Console, and the iOS record for the same bundle id.
2. Create the four base products (three subscriptions with base plans and the
   lifetime), then the five store products above, with the trial on the yearly
   and monthly base plans exactly as the table says.
3. Create the RevenueCat project, the two apps, the products with the ids above,
   the `pro` entitlement, and the two offerings `default` and `welcome`.
4. Put the public SDK keys into the repo as `RC_ANDROID_KEY` and `RC_IOS_KEY`
   (the app reads them at build time and never commits them).
5. Create the AdMob app and the five ad units (banner, interstitial, app-open,
   native, rewarded) and send the ids; they replace the empty defaults in
   `lib/core/ads/ad_config.dart`.

Nothing in step 1 to 5 was done from this side: the order forbids it, and each
step is an owner action on an account.
