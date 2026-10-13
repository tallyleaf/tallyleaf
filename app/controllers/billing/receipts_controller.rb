module Billing
  # Billing → Receipts: what Tallyleaf has charged the account for its plan.
  # Not to be confused with Invoices, which an account sends its own clients.
  class ReceiptsController < ApplicationController
    before_action :require_billing_access

    def index
      @payments = current_account.payments.newest_first
    end

    # The receipt PDF is Stripe's.
    def show
      payment = current_account.payments.find(params[:id])
      redirect_to Stripe::Invoice.retrieve(payment.stripe_invoice_id).invoice_pdf, allow_other_host: true
    end
  end
end
