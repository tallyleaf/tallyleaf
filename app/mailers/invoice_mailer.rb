class InvoiceMailer < ActionMailer::Base
  default from: "Tallyleaf <invoices@tallyleaf.example>"

  def issued(invoice)
    @invoice = invoice
    attachments["#{invoice.number}.pdf"] = InvoicePdf.new(invoice).render

    mail to: invoice.client_email, subject: "Invoice #{invoice.number} from #{invoice.account.name}"
  end
end
