module Billing
  # Keeps each account's plan in step with its Stripe subscription.
  #
  # Stripe holds the subscription: which price the account pays and whether
  # it has paid. accounts.plan is our copy, and it sets the seat limit, so
  # every Stripe event that can change it comes through here, from
  # Webhooks::StripeController.
  #
  # Stripe can send an event twice, or out of order. Handling an event twice
  # changes nothing.
  class SubscriptionSync
    EVENTS = %w[
      customer.subscription.created
      customer.subscription.updated
      invoice.payment_succeeded
    ].freeze

    def self.handles?(event_type)
      EVENTS.include?(event_type)
    end

    def self.call(event)
      new(event).call
    end

    def initialize(event)
      @event = event
    end

    def call
      case @event.type
      when "customer.subscription.created", "customer.subscription.updated"
        subscription_changed(@event.data.object)
      when "invoice.payment_succeeded"
        payment_succeeded(@event.data.object)
      end
    end

    private
      def subscription_changed(stripe_subscription)
        account = Account.find_by!(stripe_customer_id: stripe_subscription.customer)
        plan = Plan.for_price(stripe_subscription.items.data.first.price.id)
        return unless plan

        subscription = account.subscription || account.build_subscription
        subscription.update!(
          stripe_subscription_id: stripe_subscription.id,
          plan: plan.name,
          status: stripe_subscription.status,
          current_period_end: Time.zone.at(stripe_subscription.current_period_end)
        )

        # Renewals and card changes update the subscription too. Only a new
        # price changes the plan.
        return unless price_changed?

        # Don't hand over a bigger plan before it's paid for.
        return if subscription.payment_pending?

        apply_plan(account, plan)
      end

      def price_changed?
        return true if @event.type == "customer.subscription.created"

        previous = @event.data.to_hash[:previous_attributes] || {}
        previous.key?(:items)
      end

      def payment_succeeded(stripe_invoice)
        subscription = Subscription.find_by(stripe_subscription_id: stripe_invoice.subscription)
        record_payment(subscription.account, stripe_invoice) if subscription
      end

      def apply_plan(account, plan)
        account.update!(plan: plan.name) unless account.plan == plan.name
      end

      def record_payment(account, stripe_invoice)
        account.payments.find_or_create_by!(stripe_invoice_id: stripe_invoice.id) do |payment|
          payment.amount = BigDecimal(stripe_invoice.amount_paid) / 100
          payment.currency = stripe_invoice.currency
          payment.status = "paid"
          payment.description = stripe_invoice.lines.data.map(&:description).compact.join("; ")
          payment.card_authentication = card_authentication_for(stripe_invoice)
          payment.paid_at = Time.zone.at(stripe_invoice.status_transitions.paid_at)
        end
      end

      # Stripe records on the charge whether the cardholder had to
      # authenticate. An invoice paid from account credit has no charge.
      def card_authentication_for(stripe_invoice)
        return unless stripe_invoice.charge

        charge = Stripe::Charge.retrieve(stripe_invoice.charge)
        "3d_secure" if charge.payment_method_details&.card&.three_d_secure
      end
  end
end
