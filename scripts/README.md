# One-off data repairs

When a bug has left records wrong, we fix the code first, then repair the
accounts it affected with a script here. Each script is written for one
support ticket, run once against production, and kept as the record of what
was changed and why.

## Naming

    YYYYMMDD_ticket_<number>_<slug>.rb

The date it was written, the support ticket it answers, and in a few words
what it does. For example:

    20261104_ticket_187_renumber_duplicate_invoices.rb

## Running

    bin/rails runner scripts/<file>.rb             # dry run: prints the changes, saves nothing
    APPLY=1 bin/rails runner scripts/<file>.rb     # saves them

Dry-run first and read the output before applying.

## Rules

Every script:

1. **Is a dry run by default.** It saves only when `APPLY=1` is set. A dry run
   makes the same changes inside the transaction and rolls them back, so what
   it prints is exactly what an applied run would do.
2. **Is scoped to the accounts it repairs, by id,** in an `ACCOUNT_IDS`
   constant at the top: the accounts the ticket names. Never "every account
   that looks wrong". An account not named is not touched, and an id that
   doesn't exist stops the script (`Account.find`).
3. **Prints every change,** one line per record: the account, the record, the
   field, its value before and after. It also says when an account needs
   nothing.
4. **Is idempotent.** It checks the current value before writing and skips
   what is already right, so a second run changes nothing.
5. **Wraps its writes in one transaction,** so a failure part way leaves
   nothing half done.
6. **Changes our database only.** No Stripe calls and no email. If Stripe is
   wrong too, that is fixed by hand in the Stripe dashboard and noted on the
   ticket.

Write through the models (`update!`) so validations run, and start the file
with a comment: the ticket, what went wrong, and the release that fixed the
code.

## Template

```ruby
# Ticket <number>: <what went wrong, and the release that fixed the code>.
#
#   bin/rails runner scripts/<this file>             # dry run
#   APPLY=1 bin/rails runner scripts/<this file>     # save

ACCOUNT_IDS = [].freeze
APPLY = ENV["APPLY"] == "1"

puts APPLY ? "Applying." : "Dry run: nothing will be saved. Set APPLY=1 to save."

ActiveRecord::Base.transaction do
  Account.find(ACCOUNT_IDS).each do |account|
    # If the record is already right:
    #   puts "account #{account.id}: nothing to change"
    #   next
    #
    # Otherwise:
    #   puts "account #{account.id} <record> <field>: #{before.inspect} -> #{after.inspect}"
    #   record.update!(<field>: after)
  end

  raise ActiveRecord::Rollback unless APPLY
end
```
