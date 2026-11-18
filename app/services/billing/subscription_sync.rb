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
      invoice.paid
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
      when "invoice.paid"
        invoice_paid(@event.data.object)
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

        # Renewals and card changes update the subscription too, and they
        # must not move the account: support puts accounts on a plan by hand
        # (a trial of Scale, a plan agreed with sales), and a renewal would
        # undo that. Only a new price changes the plan.
        return unless price_changed?

        # An upgrade whose payment needs card authentication (3-D Secure)
        # sends this event with the new price while the payment is still
        # incomplete (status past_due). The customer hasn't paid for the new
        # plan yet, and may never, so the account keeps its current plan
        # until invoice_paid applies the new one.
        return if subscription.payment_pending?

        apply_plan(account, plan)
      end

      def price_changed?
        return true if @event.type == "customer.subscription.created"

        previous = @event.data.to_hash[:previous_attributes] || {}
        previous.key?(:items)
      end

      # Records the payment, and applies the plan when the invoice paid for a
      # change of plan.
      #
      # This is what moves an account upgraded through 3-D Secure (2.14.1).
      # Before 2.14.1 only the subscription events were handled: the plan was
      # held back while the payment was incomplete, as above, and the event
      # that followed the payment changed only the subscription's status,
      # which isn't a new price. Those accounts kept their old plan and seat
      # limit while Stripe billed them for the new one, and nothing since
      # moves them: a renewal leaves the plan alone. Stripe won't send the
      # upgrade's events again, so each needs a one-off repair: see
      # scripts/README.md.
      def invoice_paid(stripe_invoice)
        subscription = Subscription.find_by(stripe_subscription_id: stripe_invoice.subscription)
        return unless subscription

        record_payment(subscription.account, stripe_invoice)
        return unless plan_change?(stripe_invoice)

        if (plan = plan_paid_for(stripe_invoice))
          subscription.update!(plan: plan.name, status: "active")
          apply_plan(subscription.account, plan)
        end
      end

      def apply_plan(account, plan)
        account.update!(plan: plan.name) unless account.plan == plan.name
      end

      # Stripe says why it made an invoice. A renewal's is subscription_cycle
      # and, like a renewal's subscription event, leaves the plan alone.
      def plan_change?(stripe_invoice)
        stripe_invoice.billing_reason == "subscription_update"
      end

      # The plan an invoice charged for. An upgrade's invoice also carries a
      # credit for the unused time on the old plan, with a negative amount.
      def plan_paid_for(stripe_invoice)
        charged = stripe_invoice.lines.data.select { |line| line.amount.positive? }
        charged.filter_map { |line| Plan.for_price(line.price&.id) }.last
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
