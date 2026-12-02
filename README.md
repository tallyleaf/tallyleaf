# Tallyleaf

Invoicing and billing for small agencies and studios. A studio (an
**account**) writes invoices to its own clients, sends them by email with a
PDF attached, and keeps track of what has been paid.

Tallyleaf charges each account a monthly subscription for its plan, through
Stripe. In the product those charges are **receipts** (Billing → Receipts),
so they are never confused with the invoices an account sends its clients.

Production: https://app.tallyleaf.example

## Plans and seats

| Plan    | Seats     | Price    |
|---------|-----------|----------|
| Starter | 5         | $49/mo   |
| Growth  | 25        | $249/mo  |
| Scale   | Unlimited | $799/mo  |

Every person in an account (a membership) takes a seat. `Plan`
(`app/models/plan.rb`) is the list of plans and their Stripe prices;
`accounts.plan` names the one an account is on, and that sets its seat limit
(`Account#seat_limit`, `#seats_available?`). Adding someone past the limit is
refused with a prompt to upgrade.

## Roles

Each membership has a role:

- **owner**: everything.
- **billing_admin**: billing (plan, receipts, payment method) and the team,
  as an owner can.
- **member**: creates and sends invoices. No billing.

`Membership#billing_access?` is true for owners and billing admins.
`ApplicationController#require_billing_access` guards every billing page and
answers anyone else with a 403.

## Layout

    app/models/                Account, Membership, User, Plan, Invoice, LineItem,
                               Subscription, Payment
    app/controllers/           invoices, team (memberships), sessions
    app/controllers/billing/   plan, receipts, payment method
    app/controllers/webhooks/  Stripe webhooks
    app/services/billing/      SubscriptionSync
    app/pdfs/                  InvoicePdf (Prawn)
    app/mailers/               InvoiceMailer
    scripts/                   one-off data repairs (see scripts/README.md)

## Invoices

An invoice has lines and an optional percentage discount on the whole invoice.
`Invoice#subtotal`, `#discount_total` and `#total` are the figures on the
invoice page, the PDF and the email. With a discount, each line also shows its
amount after it (`LineItem#net_amount`). Amounts are decimals, rounded to the
cent.

Numbers run `INV-0001`, `INV-0002`, ... per account, taken under a lock on
the account row (`Account#next_invoice_number!`).

## Billing and the Stripe sync

Stripe holds each account's subscription and card. We never see or store a
card number: Billing → Payment method shows the brand, last four digits and
expiry, and changes the card on Stripe's billing portal.

What we keep:

- `subscriptions`: the Stripe subscription's id, the plan its price is for,
  and its status.
- `payments`: one per paid Stripe invoice, listed as receipts, including
  whether the card needed authenticating (3-D Secure).
- `accounts.plan`: the plan the account is on, which sets its seat limit.

Changing plan (`Billing::PlansController`) moves the Stripe subscription to
the new price and charges the prorated difference at once. It does not
change `accounts.plan`; that follows from Stripe's webhooks, in
`Billing::SubscriptionSync`:

- `customer.subscription.created` and `.updated` record the subscription's
  plan and status. When the price changed and the payment isn't pending, the
  account moves to the new plan.
- `invoice.paid` records the payment. When the invoice paid for a change of
  plan (`billing_reason` `subscription_update`), the account moves to the plan
  it paid for. An upgrade whose payment needs 3-D Secure takes effect here:
  its subscription event arrives before the cardholder has authenticated
  (2.14.1).

A renewal never changes `accounts.plan`. Support sometimes puts an account on
a plan by hand (a trial, a plan agreed with sales), and a renewal must not
undo it. So `subscriptions.plan` and `accounts.plan` can differ: while a
payment is pending, after a change by hand, and for accounts upgraded through
3-D Secure before 2.14.1, which were left on their old plan and are repaired
one by one (see Data repairs).

Webhooks arrive at `POST /webhooks/stripe`, signed with the endpoint's secret
(`credentials.stripe.webhook_secret`). Stripe can send an event twice or out
of order; handling one twice changes nothing.

## Data repairs

When a bug has left records wrong, the code is fixed first, then the accounts
it affected are repaired with a one-off script in `scripts/`, written for the
support ticket that reported it. [scripts/README.md](scripts/README.md) has
the naming, how to run one, and the rules every script follows (dry run by
default, scoped to named accounts, idempotent, one transaction).

## Development

    bundle install
    bin/rails db:prepare
    bin/rails server
    bin/rails test

To receive webhooks locally:

    stripe listen --forward-to localhost:3000/webhooks/stripe
