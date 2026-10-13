module Billing
  # Billing → Payment method: the card Tallyleaf charges for the plan.
  #
  # Stripe holds the card. We show its brand, last four digits and expiry,
  # and never store or show the full number. Changing it happens on Stripe's
  # billing portal.
  class PaymentMethodsController < ApplicationController
    before_action :require_billing_access

    def show
      @card = default_card
    end

    def edit
      portal = Stripe::BillingPortal::Session.create(
        customer: current_account.stripe_customer_id,
        return_url: billing_payment_method_url
      )
      redirect_to portal.url, allow_other_host: true
    end

    private
      def default_card
        customer = Stripe::Customer.retrieve(
          id: current_account.stripe_customer_id,
          expand: [ "invoice_settings.default_payment_method" ]
        )
        customer.invoice_settings.default_payment_method&.card
      end
  end
end
