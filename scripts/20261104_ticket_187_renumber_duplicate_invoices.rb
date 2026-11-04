# Ticket 187: Copperline Creative (account 27704) saved two invoices at the
# same moment, twice, and each pair shared a number (INV-0113, INV-0114).
# Fixed in 2.13.1: numbers are now taken under a lock on the account.
#
# Gives the later invoice of each pair the account's next number. Only drafts
# are renumbered: a sent invoice keeps its number, because the client has it.
# Those are listed for the customer to decide.
#
#   bin/rails runner scripts/20261104_ticket_187_renumber_duplicate_invoices.rb
#   APPLY=1 bin/rails runner scripts/20261104_ticket_187_renumber_duplicate_invoices.rb

ACCOUNT_IDS = [ 27704 ].freeze
APPLY = ENV["APPLY"] == "1"

puts APPLY ? "Applying." : "Dry run: nothing will be saved. Set APPLY=1 to save."

ActiveRecord::Base.transaction do
  Account.find(ACCOUNT_IDS).each do |account|
    shared = account.invoices.group(:number).having("COUNT(*) > 1").pluck(:number)

    if shared.empty?
      puts "account #{account.id}: no duplicate invoice numbers"
      next
    end

    shared.each do |number|
      first, *later = account.invoices.where(number:).order(:created_at, :id).to_a

      later.each do |invoice|
        if invoice.draft?
          new_number = account.next_invoice_number!
          puts "account #{account.id} invoice #{invoice.id} number: #{invoice.number.inspect} -> #{new_number.inspect}"
          invoice.update!(number: new_number)
        else
          puts "account #{account.id} invoice #{invoice.id} (#{invoice.status}) keeps #{invoice.number}, shared with invoice #{first.id}"
        end
      end
    end
  end

  raise ActiveRecord::Rollback unless APPLY
end
