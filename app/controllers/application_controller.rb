class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  before_action :require_sign_in

  helper_method :current_user, :current_account, :current_membership

  private
    def current_user
      @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
    end

    # One person can belong to several accounts and works in one at a time:
    # the membership they signed in through.
    def current_membership
      @current_membership ||= current_user&.memberships&.includes(:account)&.find_by(account_id: session[:account_id])
    end

    def current_account
      current_membership&.account
    end

    def require_sign_in
      redirect_to new_session_path unless current_membership
    end

    # Billing (the plan, receipts, the payment method) is for owners and
    # billing admins. Members can still create and send invoices.
    def require_billing_access
      return if current_membership.billing_access?

      render "shared/forbidden", status: :forbidden,
        locals: { message: "Only owners and billing admins can see billing." }
    end
end
