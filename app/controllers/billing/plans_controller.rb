module Billing
  # Billing → Plan. Changing plan moves the Stripe subscription to the new
  # price and charges (or credits) the prorated difference straight away.
  # accounts.plan isn't changed here: it follows from Stripe's webhooks
  # (Billing::SubscriptionSync), once the change is paid for.
  class PlansController < ApplicationController
    before_action :require_billing_access

    def show
      @plans = Plan.all
      @subscription = current_account.subscription
    end

    def update
      plan = Plan.find(params.expect(:plan))

      if plan.seat_limit && current_account.seats_used > plan.seat_limit
        extra = current_account.seats_used - plan.seat_limit
        redirect_to billing_plan_path,
          alert: "#{plan} allows #{plan.seat_limit} seats. Remove #{helpers.pluralize(extra, "person")} from the team first."
        return
      end

      stripe_subscription = change_price(plan)
      payment_intent = stripe_subscription.latest_invoice&.payment_intent

      if payment_intent&.status == "requires_action"
        # The card's bank wants the cardholder to authenticate (3-D Secure).
        # Stripe's invoice page asks them; the plan changes once it's paid.
        redirect_to stripe_subscription.latest_invoice.hosted_invoice_url, allow_other_host: true
      else
        redirect_to billing_plan_path, notice: "Your plan is changing to #{plan}. It can take a minute to show here."
      end
    end

    private
      def change_price(plan)
        subscription_id = current_account.subscription.stripe_subscription_id
        item = Stripe::Subscription.retrieve(subscription_id).items.data.first

        Stripe::Subscription.update(subscription_id,
          items: [ { id: item.id, price: plan.stripe_price_id } ],
          proration_behavior: "always_invoice",
          payment_behavior: "allow_incomplete",
          expand: [ "latest_invoice.payment_intent" ])
      end
  end
end
