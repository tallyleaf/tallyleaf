module Webhooks
  # Stripe's webhooks for Tallyleaf's own subscriptions. No session and no
  # CSRF token: the signature over the raw body proves the request is from
  # Stripe. Anything raised while handling an event is a 500, and Stripe
  # sends the event again later.
  class StripeController < ActionController::Base
    skip_forgery_protection

    def create
      event = Stripe::Webhook.construct_event(
        request.raw_post,
        request.headers["Stripe-Signature"],
        Rails.application.credentials.dig(:stripe, :webhook_secret)
      )

      Billing::SubscriptionSync.call(event) if Billing::SubscriptionSync.handles?(event.type)
      head :ok
    rescue JSON::ParserError, Stripe::SignatureVerificationError
      head :bad_request
    end
  end
end
