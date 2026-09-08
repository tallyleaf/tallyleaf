# Tallyleaf

Invoicing and billing for small agencies and studios. A studio (an
**account**) writes invoices to its own clients, sends them by email with a
PDF attached, and keeps track of what has been paid.

Production: https://app.tallyleaf.example

## Plans and seats

| Plan    | Seats     | Price    |
|---------|-----------|----------|
| Starter | 5         | $49/mo   |
| Growth  | 25        | $249/mo  |
| Scale   | Unlimited | $799/mo  |

Every person in an account (a membership) takes a seat. `Plan`
(`app/models/plan.rb`) is the list of plans; `accounts.plan` names the one an
account is on, and that sets its seat limit. Adding someone past the limit is
refused with a prompt to upgrade.

## Roles

Each membership has a role:

- **owner**: everything.
- **billing_admin**: everything an owner can do with billing and the team.
- **member**: creates and sends invoices.

`Membership#billing_access?` is true for owners and billing admins.

## Layout

    app/models/        Account, Membership, User, Plan, Invoice, LineItem
    app/controllers/   invoices, team (memberships), sessions
    app/pdfs/          InvoicePdf (Prawn)
    app/mailers/       InvoiceMailer

## Invoices

An invoice has lines and an optional percentage discount on the whole invoice.
`Invoice#subtotal`, `#discount_total` and `#total` are the figures on the
invoice page, the PDF and the email. Amounts are decimals, rounded to the cent.

Numbers run `INV-0001`, `INV-0002`, ... per account.

## Development

    bundle install
    bin/rails db:prepare
    bin/rails server
    bin/rails test
